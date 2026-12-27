#include "TacticalBattle.h"

#include <algorithm>
#include <cstdlib>

namespace hd2d {
namespace {

bool has_effect(const FD5SkillData& skill, const std::string& token) {
	for (const std::string& e : skill.effects) {
		if (e.find(token) != std::string::npos) {
			return true;
		}
	}
	return false;
}

int effect_distance(const FD5SkillData& skill, const std::string& prefix) {
	for (const std::string& e : skill.effects) {
		if (e.rfind(prefix, 0) == 0) {
			return std::atoi(e.c_str() + prefix.size());
		}
	}
	return 0;
}

}  // namespace

TacticalBattle::TacticalBattle(D5Database& db) : db_(db), combat_(db) {
	setup_arena();
}

void TacticalBattle::reset() {
	units_.clear();
	next_id_ = 1;
	phase_ = Team::Player;
	selected_id_.clear();
	mode_ = "idle";
	log_.clear();
	setup_arena();
}

void TacticalBattle::setup_arena() {
	grid_.setup_arena();
}

UnitState* TacticalBattle::find_unit(const std::string& id) {
	auto it = units_.find(id);
	return it == units_.end() ? nullptr : &it->second;
}

const UnitState* TacticalBattle::find_unit(const std::string& id) const {
	auto it = units_.find(id);
	return it == units_.end() ? nullptr : &it->second;
}

UnitState* TacticalBattle::unit_at(GridPos pos) {
	for (auto& kv : units_) {
		UnitState& u = kv.second;
		if (u.alive && u.lifted_by.empty() && u.pos == pos) {
			return &u;
		}
	}
	return nullptr;
}

const UnitState* TacticalBattle::unit_at(GridPos pos) const {
	for (const auto& kv : units_) {
		const UnitState& u = kv.second;
		if (u.alive && u.lifted_by.empty() && u.pos == pos) {
			return &u;
		}
	}
	return nullptr;
}

std::map<GridPos, Team> TacticalBattle::occupants() const {
	std::map<GridPos, Team> occ;
	for (const auto& kv : units_) {
		const UnitState& u = kv.second;
		if (u.alive && u.lifted_by.empty()) {
			occ[u.pos] = u.team;
		}
	}
	return occ;
}

std::map<GridPos, bool> TacticalBattle::occupied_flags() const {
	std::map<GridPos, bool> occ;
	for (const auto& kv : units_) {
		const UnitState& u = kv.second;
		if (u.alive && u.lifted_by.empty()) {
			occ[u.pos] = true;
		}
	}
	return occ;
}

UnitState* TacticalBattle::spawn(const std::string& class_id, int tier, Team team, GridPos pos) {
	if (!grid_.in_bounds(pos) || unit_at(pos)) {
		return nullptr;
	}
	const FD5ClassData* cls = db_.find_class(class_id);
	if (!cls) {
		return nullptr;
	}
	const std::string id = "u" + std::to_string(next_id_++);
	units_[id] = combat_.make_unit(*cls, tier, team, pos, id);
	add_log("Spawned " + cls->name + " T" + std::to_string(tier) + " at (" + std::to_string(pos.x) + "," +
		std::to_string(pos.y) + ")");
	return &units_[id];
}

void TacticalBattle::clear_units() {
	units_.clear();
	selected_id_.clear();
	mode_ = "idle";
	next_id_ = 1;
	add_log("Cleared all units.");
}

void TacticalBattle::spawn_sample_squad() {
	clear_units();
	spawn("warrior", 1, Team::Player, {2, 13});
	spawn("cleric", 1, Team::Player, {3, 13});
	spawn("magician", 2, Team::Player, {1, 12});
	spawn("sol_badguy", 1, Team::Player, {2, 12});
	spawn("prinny", 1, Team::Enemy, {12, 3});
	spawn("orc", 1, Team::Enemy, {13, 4});
	spawn("imp", 1, Team::Enemy, {11, 4});
	add_log("Sample squad deployed.");
}

bool TacticalBattle::select(const std::string& id) {
	if (!units_.count(id)) {
		return false;
	}
	selected_id_ = id;
	return true;
}

UnitState* TacticalBattle::selected() {
	return selected_id_.empty() ? nullptr : find_unit(selected_id_);
}

bool TacticalBattle::try_move(const std::string& id, GridPos goal) {
	UnitState* u = find_unit(id);
	if (!u || u->has_acted || u->team != phase_ || !u->alive) {
		return false;
	}
	const auto land = landing_for(id);
	if (std::find(land.begin(), land.end(), goal) == land.end()) {
		return false;
	}
	if (!u->has_moved) {
		u->pre_move_pos = u->pos;
	}
	u->facing = FTacticalGridLogic::facing_from_delta(u->pos, goal);
	u->pos = goal;
	u->has_moved = true;
	if (!u->lifted_id.empty()) {
		if (UnitState* lifted = find_unit(u->lifted_id)) {
			lifted->pos = goal;
		}
	}
	add_log(u->display_name + " moved to (" + std::to_string(goal.x) + "," + std::to_string(goal.y) + ")");
	return true;
}

bool TacticalBattle::cancel_move(const std::string& id) {
	UnitState* u = find_unit(id);
	if (!u || u->has_acted || !u->has_moved) {
		return false;
	}
	if (UnitState* blocker = unit_at(u->pre_move_pos)) {
		if (blocker->id != u->id) {
			return false;
		}
	}
	u->pos = u->pre_move_pos;
	u->has_moved = false;
	if (!u->lifted_id.empty()) {
		if (UnitState* lifted = find_unit(u->lifted_id)) {
			lifted->pos = u->pos;
		}
	}
	add_log(u->display_name + " cancelled move.");
	return true;
}

DamageResult TacticalBattle::try_attack(const std::string& attacker_id, const std::string& target_id, int roll) {
	DamageResult fail;
	fail.hit = false;
	UnitState* atk = find_unit(attacker_id);
	UnitState* tgt = find_unit(target_id);
	if (!atk || !tgt) {
		return fail;
	}
	if (atk->has_acted || atk->team != phase_) {
		return fail;
	}
	if (!FTacticalCombatLogic::can_attack(*atk, *tgt, atk->attack_range)) {
		return fail;
	}
	if (!FTacticalGridLogic::height_ok(grid_.elevation_at(atk->pos), grid_.elevation_at(tgt->pos), 24, 24)) {
		return fail;
	}
	DamageResult result = combat_.compute_normal_attack(*atk, *tgt, false, roll);
	if (result.hit) {
		combat_.apply_damage(*tgt, result.damage);
		add_log(atk->display_name + " hit " + tgt->display_name + " for " + std::to_string(result.damage) +
			(result.crit ? " CRIT" : ""));
	} else {
		add_log(atk->display_name + " missed " + tgt->display_name);
	}
	atk->has_acted = true;
	atk->has_moved = true;
	atk->facing = FTacticalGridLogic::facing_from_delta(atk->pos, tgt->pos);
	mode_ = "idle";
	return result;
}

bool TacticalBattle::try_lift(const std::string& lifter_id, const std::string& target_id) {
	UnitState* lifter = find_unit(lifter_id);
	UnitState* target = find_unit(target_id);
	if (!lifter || !target) {
		return false;
	}
	if (lifter->team != phase_) {
		return false;
	}
	if (!FTacticalCombatLogic::can_lift(*lifter, *target)) {
		return false;
	}
	lifter->lifted_id = target_id;
	target->lifted_by = lifter_id;
	target->pos = lifter->pos;
	mode_ = "throw";
	add_log(lifter->display_name + " lifted " + target->display_name);
	return true;
}

bool TacticalBattle::drop_lifted(const std::string& lifter_id) {
	UnitState* lifter = find_unit(lifter_id);
	if (!lifter || lifter->lifted_id.empty()) {
		return false;
	}
	UnitState* lifted = find_unit(lifter->lifted_id);
	if (lifted) {
		lifted->lifted_by.clear();
		lifted->pos = lifter->pos;
	}
	lifter->lifted_id.clear();
	mode_ = "idle";
	return true;
}

void TacticalBattle::explode_prinny(UnitState& prinny, SkillResolveResult& result) {
	const int dmg = FTacticalCombatLogic::prinny_explosion_damage(prinny);
	const auto tiles = grid_.explosion_tiles(prinny.pos, 2);
	for (const GridPos& pos : tiles) {
		UnitState* victim = unit_at(pos);
		if (!victim || victim->id == prinny.id) {
			continue;
		}
		combat_.apply_damage(*victim, dmg);
		result.hit_ids.push_back(victim->id);
		result.amounts.push_back(dmg);
		if (victim->class_id == "prinny" && victim->alive == false) {
			// chain handled below if still marked
		}
		if (victim->class_id == "prinny") {
			UnitState copy = *victim;
			victim->hp = 0;
			victim->alive = false;
			explode_prinny(*victim, result);
			(void)copy;
		}
	}
	prinny.hp = 0;
	prinny.alive = false;
	result.notes.push_back("Prinny explosion " + std::to_string(dmg));
	add_log(prinny.display_name + " exploded for " + std::to_string(dmg));
}

SkillResolveResult TacticalBattle::try_throw(const std::string& lifter_id, GridPos dest) {
	SkillResolveResult result;
	UnitState* lifter = find_unit(lifter_id);
	if (!lifter || lifter->lifted_id.empty()) {
		result.reason = "not_lifting";
		return result;
	}
	const auto tiles = throw_tiles_for(lifter_id);
	if (std::find(tiles.begin(), tiles.end(), dest) == tiles.end()) {
		result.reason = "range";
		return result;
	}
	UnitState* thrown = find_unit(lifter->lifted_id);
	if (!thrown) {
		result.reason = "missing";
		return result;
	}
	thrown->pos = dest;
	thrown->lifted_by.clear();
	lifter->lifted_id.clear();
	lifter->has_acted = true;
	lifter->has_moved = true;
	mode_ = "idle";
	result.ok = true;
	add_log(lifter->display_name + " threw " + thrown->display_name);
	if (thrown->class_id == "prinny") {
		explode_prinny(*thrown, result);
	}
	return result;
}

void TacticalBattle::apply_push(UnitState& target, GridPos from, int distance) {
	Facing f = FTacticalGridLogic::facing_from_delta(from, target.pos);
	GridPos step = FTacticalGridLogic::facing_step(f);
	if (target.pos == from) {
		step = {0, -1};
	}
	for (int i = 0; i < distance; ++i) {
		GridPos nxt{target.pos.x + step.x, target.pos.y + step.y};
		if (!grid_.in_bounds(nxt) || unit_at(nxt)) {
			break;
		}
		target.pos = nxt;
	}
}

void TacticalBattle::apply_pull(UnitState& target, GridPos toward, int distance) {
	Facing f = FTacticalGridLogic::facing_from_delta(target.pos, toward);
	GridPos step = FTacticalGridLogic::facing_step(f);
	for (int i = 0; i < distance; ++i) {
		GridPos nxt{target.pos.x + step.x, target.pos.y + step.y};
		if (!grid_.in_bounds(nxt) || nxt == toward || unit_at(nxt)) {
			break;
		}
		target.pos = nxt;
	}
}

SkillResolveResult TacticalBattle::try_skill(
	const std::string& caster_id, const std::string& skill_id, GridPos target, int roll) {
	SkillResolveResult result;
	UnitState* caster = find_unit(caster_id);
	const FD5SkillData* skill = db_.find_skill(skill_id);
	if (!caster || !skill) {
		result.reason = "missing";
		return result;
	}
	if (caster->has_acted || caster->team != phase_ || !caster->alive) {
		result.reason = "acted";
		return result;
	}
	if (caster->sp < skill->sp_cost) {
		result.reason = "sp";
		return result;
	}
	int range = skill->range;
	if (skill->range_type == "variable_spell") {
		if (caster->weapon_type == "staff" || caster->weapon_type == "monster_mag") {
			range += 1;
		}
	}
	const auto range_tiles = grid_.tiles_in_range(caster->pos, range, skill->range_type, caster->facing);
	if (skill->range_type != "self" && std::find(range_tiles.begin(), range_tiles.end(), target) == range_tiles.end() &&
		target != caster->pos) {
		result.reason = "range";
		return result;
	}
	if (skill->has_height && target != caster->pos) {
		if (!FTacticalGridLogic::height_ok(
				grid_.elevation_at(caster->pos), grid_.elevation_at(target), skill->height_up, skill->height_down)) {
			result.reason = "height";
			return result;
		}
	}

	caster->sp -= skill->sp_cost;
	result.sp_spent = skill->sp_cost;
	caster->facing = FTacticalGridLogic::facing_from_delta(caster->pos, target);

	if (has_effect(*skill, "reroll_geo_panels")) {
		grid_.reroll_geo_colors();
		result.notes.push_back("Geo panels rerolled");
	}
	if (has_effect(*skill, "destroy_geo_symbol")) {
		grid_.destroy_geo_symbol_at(target);
		result.notes.push_back("Geo symbol destroyed");
	}
	if (has_effect(*skill, "warp_to_panel")) {
		if (!unit_at(target) || unit_at(target)->id == caster->id) {
			caster->pos = target;
			result.notes.push_back("Warped");
		}
	}

	const auto aoe = grid_.aoe_tiles_at(*skill, caster->pos, target, caster->facing);
	const bool healing = has_effect(*skill, "restore_hp") || skill->subcategory == "healing";
	for (const GridPos& pos : aoe) {
		UnitState* victim = unit_at(pos);
		if (!victim) {
			continue;
		}
		if (healing && (victim->team == caster->team || skill->target_type == "ally" || skill->target_type == "any")) {
			const int amount = combat_.compute_heal(*caster, *skill);
			combat_.apply_heal(*victim, amount);
			result.hit_ids.push_back(victim->id);
			result.amounts.push_back(amount);
			continue;
		}
		if (skill->target_type == "ally" && victim->team != caster->team) {
			continue;
		}
		if (skill->target_type == "enemy" && victim->team == caster->team) {
			continue;
		}
		if (skill->target_type == "self" && victim->id != caster->id) {
			continue;
		}
		if (skill->has_power) {
			DamageResult dmg = combat_.compute_skill_damage(*caster, *victim, *skill, false, roll);
			if (dmg.hit) {
				combat_.apply_damage(*victim, dmg.damage);
				result.hit_ids.push_back(victim->id);
				result.amounts.push_back(dmg.damage);
			}
		}
		for (const std::string& effect : skill->effects) {
			if (effect.find('%') != std::string::npos && effect.find("PSN") == std::string::npos &&
				effect.find("PRZ") == std::string::npos && effect.find("AMN") == std::string::npos &&
				effect.find("CHM") == std::string::npos && effect.find("SLP") == std::string::npos) {
				combat_.apply_buff_effect(*victim, effect);
			}
			combat_.apply_ailment_effect(*victim, effect, roll);
			if (effect == "cure_ailments") {
				victim->ailments.clear();
			}
		}
		const int push = effect_distance(*skill, "push_");
		if (push > 0) {
			apply_push(*victim, caster->pos, push);
		}
		if (has_effect(*skill, "move_target_behind_user")) {
			apply_pull(*victim, caster->pos, manhattan(caster->pos, victim->pos) + 1);
		}
	}

	caster->has_acted = true;
	caster->has_moved = true;
	result.ok = true;
	mode_ = "idle";
	add_log(caster->display_name + " used " + skill->name);
	return result;
}

bool TacticalBattle::equip_weapon(const std::string& unit_id, const std::string& weapon_id) {
	UnitState* u = find_unit(unit_id);
	const FD5WeaponData* w = db_.find_weapon(weapon_id);
	const FD5ClassData* cls = u ? db_.find_class(u->class_id) : nullptr;
	if (!u || !w || !cls || !db_.can_equip(*cls, *w)) {
		return false;
	}
	u->weapon_id = weapon_id;
	combat_.recompute_unit_from_gear(*u);
	add_log(u->display_name + " equipped " + w->name);
	return true;
}

void TacticalBattle::wait_unit(const std::string& id) {
	if (UnitState* u = find_unit(id)) {
		u->has_acted = true;
		u->has_moved = true;
	}
}

void TacticalBattle::end_phase() {
	phase_ = phase_ == Team::Player ? Team::Enemy : Team::Player;
	for (auto& kv : units_) {
		UnitState& u = kv.second;
		combat_.tick_buffs(u);
		combat_.apply_poison_tick(u);
		if (u.team == phase_) {
			u.has_moved = false;
			u.has_acted = false;
			u.pre_move_pos = u.pos;
		}
	}
	selected_id_.clear();
	mode_ = "idle";
	add_log(phase_ == Team::Player ? "Player phase" : "Enemy phase");
}

std::vector<GridPos> TacticalBattle::landing_for(const std::string& id) const {
	const UnitState* u = find_unit(id);
	if (!u) {
		return {};
	}
	const auto reach = grid_.reachable(u->pos, u->mv, u->jm, u->flying, u->team, occupants());
	return grid_.landing_tiles(reach, occupants(), u->pos);
}

std::vector<GridPos> TacticalBattle::path_to(const std::string& id, GridPos goal) const {
	const UnitState* u = find_unit(id);
	if (!u) {
		return {};
	}
	const auto reach = grid_.reachable(u->pos, u->mv, u->jm, u->flying, u->team, occupants());
	return grid_.reconstruct(reach, u->pos, goal);
}

std::vector<GridPos> TacticalBattle::attack_tiles_for(const std::string& id) const {
	const UnitState* u = find_unit(id);
	if (!u) {
		return {};
	}
	return grid_.tiles_in_range(u->pos, u->attack_range, "free", u->facing);
}

std::vector<GridPos> TacticalBattle::skill_range_for(const std::string& id, const std::string& skill_id) const {
	const UnitState* u = find_unit(id);
	const FD5SkillData* skill = db_.find_skill(skill_id);
	if (!u || !skill) {
		return {};
	}
	int range = skill->range;
	if (skill->range_type == "variable_spell" && (u->weapon_type == "staff" || u->weapon_type == "monster_mag")) {
		range += 1;
	}
	return grid_.tiles_in_range(u->pos, range, skill->range_type, u->facing);
}

std::vector<GridPos> TacticalBattle::skill_aoe_for(const std::string& id, const std::string& skill_id, GridPos target) const {
	const UnitState* u = find_unit(id);
	const FD5SkillData* skill = db_.find_skill(skill_id);
	if (!u || !skill) {
		return {};
	}
	return grid_.aoe_tiles_at(*skill, u->pos, target, u->facing);
}

std::vector<GridPos> TacticalBattle::throw_tiles_for(const std::string& id) const {
	const UnitState* u = find_unit(id);
	if (!u) {
		return {};
	}
	return grid_.throw_tiles(u->pos, u->th, occupied_flags());
}

void TacticalBattle::add_log(const std::string& text) {
	log_.push_back({text});
	if (log_.size() > 200) {
		log_.erase(log_.begin());
	}
}

}  // namespace hd2d
