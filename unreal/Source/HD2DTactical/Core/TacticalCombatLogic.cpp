#include "TacticalCombatLogic.h"

#include <algorithm>
#include <cctype>
#include <cstdlib>

namespace hd2d {
namespace {

int clampi(int v, int lo, int hi) {
	return v < lo ? lo : (v > hi ? hi : v);
}

std::string upper_copy(std::string s) {
	for (char& c : s) {
		c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
	}
	return s;
}

bool starts_with(const std::string& s, const std::string& prefix) {
	return s.size() >= prefix.size() && s.compare(0, prefix.size(), prefix) == 0;
}

int parse_percent_token(const std::string& effect, int fallback) {
	const auto pct = effect.find('%');
	if (pct == std::string::npos) {
		return fallback;
	}
	size_t i = pct;
	while (i > 0 && (std::isdigit(static_cast<unsigned char>(effect[i - 1])) || effect[i - 1] == '-' || effect[i - 1] == '+')) {
		--i;
	}
	return std::atoi(effect.c_str() + i);
}

}  // namespace

int FTacticalCombatLogic::aptitude_stat(int base, int weapon_stat, int aptitude) {
	return base + (weapon_stat * aptitude) / 100;
}

StatBlock FTacticalCombatLogic::effective_stats(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const {
	const TierProgression& tp = cls.tier_at(tier);
	const StatBlock w = weapon ? weapon->stats : StatBlock{};
	StatBlock out;
	out.hp = aptitude_stat(tp.base_stats.hp, w.hp, tp.aptitudes.hp);
	out.sp = aptitude_stat(tp.base_stats.sp, w.sp, tp.aptitudes.sp);
	out.atk = aptitude_stat(tp.base_stats.atk, w.atk, tp.aptitudes.atk);
	out.def = aptitude_stat(tp.base_stats.def, w.def, tp.aptitudes.def);
	out.intel = aptitude_stat(tp.base_stats.intel, w.intel, tp.aptitudes.intel);
	out.res = aptitude_stat(tp.base_stats.res, w.res, tp.aptitudes.res);
	out.hit = aptitude_stat(tp.base_stats.hit, w.hit, tp.aptitudes.hit);
	out.spd = aptitude_stat(tp.base_stats.spd, w.spd, tp.aptitudes.spd);
	return out;
}

int FTacticalCombatLogic::effective_mv(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const {
	return cls.tier_at(tier).combat.mv + (weapon ? weapon->mv : 0);
}

int FTacticalCombatLogic::effective_jm(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const {
	return cls.tier_at(tier).combat.jm + (weapon ? weapon->jm : 0);
}

int FTacticalCombatLogic::effective_crt(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const {
	return cls.tier_at(tier).combat.crt + (weapon ? weapon->crt : 0);
}

int FTacticalCombatLogic::effective_range(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const {
	const int class_range = cls.tier_at(tier).combat.range;
	if (!weapon) {
		return class_range;
	}
	return std::max(class_range, weapon->range);
}

int FTacticalCombatLogic::buffed_stat(const UnitState& unit, const std::string& stat, int raw) const {
	int percent = 0;
	for (const BuffState& b : unit.buffs) {
		if (b.stat == stat) {
			percent += b.percent;
		}
	}
	if (stat == "atk" && unit.class_id == "sol_badguy" && unit.max_hp > 0 && unit.hp * 2 <= unit.max_hp) {
		percent += 20;
	}
	return std::max(1, raw + (raw * percent) / 100);
}

int FTacticalCombatLogic::offense_for_scaling(const UnitState& unit, const std::string& scaling, const FD5WeaponData* weapon) const {
	const int atk = buffed_stat(unit, "atk", unit.stats.atk);
	const int intel = buffed_stat(unit, "int", unit.stats.intel);
	const int hit = buffed_stat(unit, "hit", unit.stats.hit);
	const int spd = buffed_stat(unit, "spd", unit.stats.spd);
	const int def = buffed_stat(unit, "def", unit.stats.def);
	const int res = buffed_stat(unit, "res", unit.stats.res);
	std::string use = scaling;
	if (use == "weapon_stat") {
		const std::string type = weapon ? weapon->type : unit.weapon_type;
		if (const FD5WeaponTypeData* wt = db_.find_weapon_type(type)) {
			use = wt->damage_stat;
		} else {
			use = "atk";
		}
	}
	if (use == "atk") {
		return atk;
	}
	if (use == "int") {
		return intel;
	}
	if (use == "hit") {
		return hit;
	}
	if (use == "spd") {
		return spd;
	}
	if (use == "def") {
		return def;
	}
	if (use == "res") {
		return res;
	}
	if (use == "atk_spd") {
		return (atk + spd) / 2;
	}
	if (use == "atk_hit") {
		return (atk + hit) / 2;
	}
	if (use == "hit_spd") {
		return (hit + spd) / 2;
	}
	return atk;
}

bool FTacticalCombatLogic::is_magical_scaling(const std::string& scaling, const std::string& weapon_type) const {
	if (scaling == "int" || scaling == "res") {
		return true;
	}
	if (scaling == "weapon_stat") {
		if (const FD5WeaponTypeData* wt = db_.find_weapon_type(weapon_type)) {
			return wt->damage_stat == "int";
		}
	}
	return weapon_type == "staff" || weapon_type == "monster_mag";
}

int FTacticalCombatLogic::defense_for(const UnitState& target, bool magical) const {
	return magical ? buffed_stat(target, "res", target.stats.res) : buffed_stat(target, "def", target.stats.def);
}

int FTacticalCombatLogic::apply_resists(int damage, const UnitState& target, const std::string& element, const std::string& weapon_type) const {
	int dmg = damage;
	if (!element.empty() && element != "none") {
		auto it = target.elemental_resist.find(element);
		const int resist = it == target.elemental_resist.end() ? 0 : it->second;
		dmg = dmg * (100 - resist) / 100;
	}
	std::string resist_key = weapon_type;
	if (resist_key == "monster_phys" || resist_key == "monster_mag") {
		resist_key = "monster";
	}
	if (!resist_key.empty()) {
		auto it = target.weapon_resist.find(resist_key);
		const int resist = it == target.weapon_resist.end() ? 0 : it->second;
		dmg = dmg * (100 - resist) / 100;
	}
	return std::max(1, dmg);
}

int FTacticalCombatLogic::hit_chance(const UnitState& attacker, const UnitState& target) {
	return clampi(70 + (attacker.stats.hit - target.stats.spd) * 3, 35, 99);
}

DamageResult FTacticalCombatLogic::compute_normal_attack(
	const UnitState& attacker, const UnitState& target, bool force_crit, int roll_1_100) const {
	DamageResult r;
	const FD5WeaponData* weapon = attacker.weapon_id.empty() ? nullptr : db_.find_weapon(attacker.weapon_id);
	std::string scaling = "atk";
	const std::string type = weapon ? weapon->type : attacker.weapon_type;
	if (const FD5WeaponTypeData* wt = db_.find_weapon_type(type)) {
		scaling = wt->damage_stat;
		if (type == "staff" || type == "monster_mag") {
			scaling = "atk";  // normal attacks stay ATK-based
		}
	}
	r.magical = false;
	const int offense = offense_for_scaling(attacker, scaling, weapon);
	const int defense = defense_for(target, false);
	int raw = offense - defense / 2;
	raw = std::max(1, raw);
	raw = apply_resists(raw, target, "none", type);
	r.hit_chance = hit_chance(attacker, target);
	r.hit = roll_1_100 <= r.hit_chance;
	r.crit = force_crit || (r.hit && roll_1_100 <= attacker.crt);
	if (r.crit) {
		raw = raw * 3 / 2;
	}
	r.damage = r.hit ? std::max(1, raw) : 0;
	return r;
}

DamageResult FTacticalCombatLogic::compute_skill_damage(
	const UnitState& attacker,
	const UnitState& target,
	const FD5SkillData& skill,
	bool force_crit,
	int roll_1_100) const {
	DamageResult r;
	const FD5WeaponData* weapon = attacker.weapon_id.empty() ? nullptr : db_.find_weapon(attacker.weapon_id);
	r.magical = is_magical_scaling(skill.stat_scaling, weapon ? weapon->type : attacker.weapon_type);
	const int power = skill.has_power ? skill.power_percent : 100;
	const int offense = offense_for_scaling(attacker, skill.stat_scaling, weapon);
	const int defense = defense_for(target, r.magical);
	int raw = (offense * power) / 100 - defense / 2;
	raw = std::max(1, raw);
	const std::string wtype = weapon ? weapon->type : attacker.weapon_type;
	raw = apply_resists(raw, target, skill.element, r.magical ? std::string() : wtype);
	r.hit_chance = hit_chance(attacker, target);
	r.hit = skill.stat_scaling == "none" ? true : (roll_1_100 <= r.hit_chance);
	r.crit = force_crit || (r.hit && skill.has_power && roll_1_100 <= attacker.crt);
	if (r.crit) {
		raw = raw * 3 / 2;
	}
	r.damage = r.hit ? std::max(1, raw) : 0;
	return r;
}

int FTacticalCombatLogic::compute_heal(const UnitState& caster, const FD5SkillData& skill) const {
	const FD5WeaponData* weapon = caster.weapon_id.empty() ? nullptr : db_.find_weapon(caster.weapon_id);
	const int power = skill.has_power ? skill.power_percent : 100;
	const int offense = offense_for_scaling(caster, skill.stat_scaling == "none" ? "res" : skill.stat_scaling, weapon);
	return std::max(1, (offense * power) / 100);
}

bool FTacticalCombatLogic::can_attack(const UnitState& attacker, const UnitState& target, int range) {
	if (!attacker.alive || !target.alive) {
		return false;
	}
	if (attacker.team == target.team) {
		return false;
	}
	if (!attacker.lifted_by.empty() || !target.lifted_by.empty()) {
		return false;
	}
	const int dist = manhattan(attacker.pos, target.pos);
	return dist >= 1 && dist <= range;
}

bool FTacticalCombatLogic::can_lift(const UnitState& lifter, const UnitState& target) {
	if (!lifter.alive || !target.alive) {
		return false;
	}
	if (!lifter.can_lift || lifter.has_acted) {
		return false;
	}
	if (!lifter.lifted_id.empty() || !target.lifted_by.empty()) {
		return false;
	}
	if (lifter.id == target.id) {
		return false;
	}
	return manhattan(lifter.pos, target.pos) == 1;
}

int FTacticalCombatLogic::prinny_explosion_damage(const UnitState& prinny) {
	return std::max(1, prinny.hp / 2);
}

void FTacticalCombatLogic::apply_damage(UnitState& target, int amount) const {
	target.hp = std::max(0, target.hp - std::max(0, amount));
	target.alive = target.hp > 0;
}

void FTacticalCombatLogic::apply_heal(UnitState& target, int amount) const {
	if (!target.alive) {
		return;
	}
	target.hp = std::min(target.max_hp, target.hp + std::max(0, amount));
}

void FTacticalCombatLogic::apply_buff_effect(UnitState& target, const std::string& effect) const {
	const std::string e = upper_copy(effect);
	std::string stat;
	if (starts_with(e, "ATK") || e.find("ATK") != std::string::npos) {
		stat = "atk";
	} else if (e.find("DEF") != std::string::npos) {
		stat = "def";
	} else if (e.find("INT") != std::string::npos) {
		stat = "int";
	} else if (e.find("RES") != std::string::npos) {
		stat = "res";
	} else if (e.find("HIT") != std::string::npos) {
		stat = "hit";
	} else if (e.find("SPD") != std::string::npos) {
		stat = "spd";
	}
	if (stat.empty()) {
		return;
	}
	BuffState b;
	b.stat = stat;
	b.percent = parse_percent_token(effect, e.find('-') != std::string::npos ? -30 : 30);
	b.turns_left = 3;
	target.buffs.push_back(b);
}

void FTacticalCombatLogic::apply_ailment_effect(UnitState& target, const std::string& effect, int roll_1_100) const {
	const std::string e = upper_copy(effect);
	std::string ail;
	if (e.find("PSN") != std::string::npos) {
		ail = "PSN";
	} else if (e.find("PRZ") != std::string::npos) {
		ail = "PRZ";
	} else if (e.find("AMN") != std::string::npos) {
		ail = "AMN";
	} else if (e.find("CHM") != std::string::npos) {
		ail = "CHM";
	} else if (e.find("SLP") != std::string::npos) {
		ail = "SLP";
	}
	if (ail.empty()) {
		return;
	}
	const int chance = parse_percent_token(effect, 50);
	if (roll_1_100 <= chance) {
		if (std::find(target.ailments.begin(), target.ailments.end(), ail) == target.ailments.end()) {
			target.ailments.push_back(ail);
		}
	}
}

void FTacticalCombatLogic::tick_buffs(UnitState& unit) const {
	for (BuffState& b : unit.buffs) {
		--b.turns_left;
	}
	unit.buffs.erase(
		std::remove_if(unit.buffs.begin(), unit.buffs.end(), [](const BuffState& b) { return b.turns_left <= 0; }),
		unit.buffs.end());
}

void FTacticalCombatLogic::apply_poison_tick(UnitState& unit) const {
	if (std::find(unit.ailments.begin(), unit.ailments.end(), "PSN") != unit.ailments.end()) {
		apply_damage(unit, std::max(1, unit.max_hp / 10));
	}
}

std::string FTacticalCombatLogic::weapon_type_of(const UnitState& unit) const {
	if (!unit.weapon_id.empty()) {
		if (const FD5WeaponData* w = db_.find_weapon(unit.weapon_id)) {
			return w->type;
		}
	}
	return unit.weapon_type;
}

UnitState FTacticalCombatLogic::make_unit(
	const FD5ClassData& cls, int tier, Team team, GridPos pos, const std::string& id) const {
	UnitState u;
	u.id = id;
	u.class_id = cls.class_id;
	u.display_name = cls.name;
	u.tier = clampi(tier, 1, 6);
	u.tier_name = cls.tier_at(u.tier).name;
	u.team = team;
	u.pos = pos;
	u.pre_move_pos = pos;
	u.flying = cls.flying;
	u.can_lift = cls.can_lift;
	u.humanoid = !cls.is_monster();
	u.evility_name = cls.unique_evility.name;
	u.evility_desc = cls.unique_evility.description;
	u.portrait_path = cls.portrait_path;
	u.elemental_resist = cls.elemental_resist;
	u.weapon_resist = cls.weapon_resist;
	u.aptitudes = cls.tier_at(u.tier).aptitudes;
	u.weapon_id = db_.default_weapon_id_for(cls);
	recompute_unit_from_gear(u);
	u.hp = u.max_hp;
	u.sp = u.max_sp;
	u.alive = true;
	for (const std::string& sid : cls.unique_skill_ids) {
		u.skill_ids.push_back(sid);
	}
	for (const std::string& sid : cls.learned_spell_ids) {
		u.skill_ids.push_back(sid);
	}
	return u;
}

void FTacticalCombatLogic::recompute_unit_from_gear(UnitState& unit) const {
	const FD5ClassData* cls = db_.find_class(unit.class_id);
	if (!cls) {
		return;
	}
	const FD5WeaponData* weapon = unit.weapon_id.empty() ? nullptr : db_.find_weapon(unit.weapon_id);
	if (weapon && !db_.can_equip(*cls, *weapon)) {
		weapon = nullptr;
		unit.weapon_id.clear();
	}
	const int old_max = unit.max_hp;
	unit.stats = effective_stats(*cls, unit.tier, weapon);
	unit.aptitudes = cls->tier_at(unit.tier).aptitudes;
	unit.mv = effective_mv(*cls, unit.tier, weapon);
	unit.jm = effective_jm(*cls, unit.tier, weapon);
	unit.th = cls->tier_at(unit.tier).combat.th;
	unit.counter = cls->tier_at(unit.tier).combat.counter;
	if (weapon) {
		if (const FD5WeaponTypeData* wt = db_.find_weapon_type(weapon->type)) {
			unit.counter += wt->counter_bonus;
		}
		unit.weapon_type = weapon->type;
	}
	unit.crt = effective_crt(*cls, unit.tier, weapon);
	unit.attack_range = effective_range(*cls, unit.tier, weapon);
	unit.max_hp = std::max(1, unit.stats.hp);
	unit.max_sp = std::max(0, unit.stats.sp);
	if (old_max > 0 && unit.hp > 0) {
		unit.hp = std::min(unit.hp + (unit.max_hp - old_max), unit.max_hp);
	} else {
		unit.hp = unit.max_hp;
	}
	unit.sp = std::min(unit.sp == 0 ? unit.max_sp : unit.sp, unit.max_sp);
}

}  // namespace hd2d
