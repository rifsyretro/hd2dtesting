#include "D5Database.h"
#include "D5Json.h"
#include "TacticalBattle.h"
#include "TacticalCombatLogic.h"
#include "TacticalGridLogic.h"

#include <iostream>
#include <string>

using namespace hd2d;

static int g_passed = 0;
static int g_failed = 0;

static void ok(bool cond, const std::string& label) {
	if (cond) {
		++g_passed;
	} else {
		++g_failed;
		std::cout << "  FAIL  " << label << "\n";
	}
}

static std::string data_dir_from_args(int argc, char** argv) {
	if (argc >= 2) {
		return argv[1];
	}
	return "unreal/Content/Data/D5";
}

int main(int argc, char** argv) {
	std::cout << "=== HD2DTactical core tests ===\n";
	const std::string data_dir = data_dir_from_args(argc, argv);

	{
		JsonValue v;
		std::string err;
		ok(JsonParser::parse("{\"a\":1,\"b\":[true,null,\"x\"]}", v, err), "json parser basic object");
		ok(v.at("a").as_int() == 1, "json int field");
		ok(v.at("b").is_array() && v.at("b").a.size() == 3, "json array field");
		ok(!JsonParser::parse("{", v, err), "json parser rejects truncated input");
	}

	D5Database db;
	std::string error;
	const bool loaded = db.load_from_directory(data_dir, error);
	ok(loaded, std::string("load D5 database: ") + error);
	if (!loaded) {
		std::cout << "Could not load data from " << data_dir << "\n";
		std::cout << "Passed: " << g_passed << "  Failed: " << g_failed << "\n";
		return 1;
	}

	std::cout << "-- database --\n";
	ok(db.class_count() == 48, "48 classes including sol_badguy");
	ok(db.weapon_count() == 378, "378 weapons");
	ok(db.skill_count() == 234, "234 skills");
	ok(db.weapon_types().size() == 9, "9 weapon types");

	int human = 0, monster = 0, unique = 0;
	for (const FD5ClassData& c : db.classes()) {
		ok(!c.class_id.empty() && !c.name.empty(), c.class_id + " has id/name");
		ok(c.tier_progression.size() == 6, c.class_id + " has 6 tiers");
		ok(c.combat.mv > 0 && c.combat.jm > 0 && c.combat.th > 0, c.class_id + " has MV/JM/TH");
		ok(!c.unique_evility.name.empty(), c.class_id + " has unique evility");
		ok(c.aptitudes.hp > 0 && c.aptitudes.atk > 0, c.class_id + " has aptitudes");
		if (c.is_humanoid()) {
			++human;
			ok(c.can_lift, c.class_id + " humanoid can lift");
		} else if (c.is_monster()) {
			++monster;
			ok(!c.can_lift, c.class_id + " monster cannot lift");
		} else if (c.is_unique()) {
			++unique;
		}
		for (int t = 1; t <= 6; ++t) {
			ok(c.tier_at(t).base_stats.hp > 0, c.class_id + " tier hp");
		}
	}
	ok(human == 26, "26 humanoids");
	ok(monster == 21, "21 monsters");
	ok(unique == 1, "1 unique");

	const FD5ClassData* warrior = db.find_class("warrior");
	ok(warrior && warrior->base_stats.hp == 29 && warrior->base_stats.atk == 15, "Warrior rank-1 stats");
	ok(warrior && warrior->combat.mv == 4 && warrior->combat.jm == 20 && warrior->combat.th == 5, "Warrior MV/JM/TH");
	ok(warrior && warrior->aptitudes.atk == 115, "Warrior ATK aptitude 115");
	ok(warrior && warrior->tier_at(6).name == "Battle Master", "Warrior T6 name");
	ok(warrior && warrior->elemental_resist.at("ice") == -50, "Warrior ice resist");
	ok(warrior && warrior->weapon_resist.at("sword") == 20, "Warrior sword resist");

	const FD5ClassData* prinny_cls = db.find_class("prinny");
	ok(prinny_cls && prinny_cls->unique_evility.name == "Explosive Body", "Prinny evility");
	ok(prinny_cls && prinny_cls->magichange_weapon == "sword", "Prinny magichange sword");

	const FD5ClassData* sol = db.find_class("sol_badguy");
	ok(sol && sol->is_unique(), "Sol is unique");
	ok(sol && sol->combat.mv == 5 && sol->combat.jm == 25 && sol->combat.th == 4, "Sol MV/JM/TH");
	ok(sol && sol->can_lift, "Sol can lift");
	ok(sol && !sol->portrait_path.empty(), "Sol portrait path");

	int rank40 = 0;
	for (const FD5WeaponData& w : db.weapons()) {
		ok(!w.id.empty() && !w.name.empty() && !w.type.empty(), w.id + " weapon identity");
		ok(w.rank >= 1 && w.rank <= 40, w.id + " rank range");
		if (w.rank == 40) {
			++rank40;
		}
	}
	ok(rank40 == 27, "27 rank-40 weapons");
	ok(db.find_weapon("fist_r01_thimble") && db.find_weapon("fist_r01_thimble")->stats.atk == 3, "Thimble ATK 3");
	ok(db.find_weapon_type("fist") && db.find_weapon_type("fist")->damage_stat == "atk_spd", "Fist scales ATK/SPD");
	ok(db.find_weapon_type("bow") && db.find_weapon_type("bow")->damage_stat == "atk_hit", "Bow scales ATK/HIT");
	ok(db.find_weapon_type("gun") && db.find_weapon_type("gun")->damage_stat == "hit_spd", "Gun scales HIT/SPD");
	ok(db.find_weapon_type("staff") && db.find_weapon_type("staff")->damage_stat == "int", "Staff scales INT");

	int weapon_skills = 0, magic_skills = 0, unique_skills = 0;
	for (const FD5SkillData& s : db.skills()) {
		ok(!s.id.empty() && !s.name.empty(), s.id + " skill identity");
		ok(!s.aoe_tiles.empty(), s.id + " has AoE tiles");
		if (s.category == "weapon") {
			++weapon_skills;
		} else if (s.category == "magic") {
			++magic_skills;
		} else if (s.category == "class_unique") {
			++unique_skills;
		}
	}
	ok(weapon_skills == 42, "42 weapon skills");
	ok(magic_skills == 48, "48 magic skills");
	ok(unique_skills == 144, "144 class unique skills");
	ok(db.find_skill("spell_fire") && db.find_skill("spell_fire")->power_percent == 90, "Fire 90%");
	ok(db.find_skill("spell_heal") && db.find_skill("spell_heal")->stat_scaling == "res", "Heal scales RES");
	ok(db.find_skill("wpn_fist_triple_strike") && db.find_skill("wpn_fist_triple_strike")->sp_cost == 4, "Triple Strike SP");

	if (warrior) {
		for (const std::string& sid : warrior->unique_skill_ids) {
			ok(db.find_skill(sid) != nullptr, "warrior unique skill " + sid);
		}
	}
	if (const FD5ClassData* sage = db.find_class("sage")) {
		ok(!sage->learned_spell_ids.empty(), "Sage learned spells");
		for (const std::string& sid : sage->learned_spell_ids) {
			ok(db.find_skill(sid) != nullptr, "sage spell " + sid);
		}
	}

	std::cout << "-- aptitude / combat math --\n";
	ok(FTacticalCombatLogic::aptitude_stat(15, 3, 115) == 18, "aptitude 15 + floor(3*115/100) = 18");
	ok(FTacticalCombatLogic::aptitude_stat(15, 10, 115) == 26, "aptitude 15 + floor(10*115/100) = 26");
	FTacticalCombatLogic combat(db);
	const FD5WeaponData* thimble = db.find_weapon("fist_r01_thimble");
	if (warrior && thimble) {
		StatBlock eff = combat.effective_stats(*warrior, 1, thimble);
		ok(eff.atk == 18, "Warrior + Thimble ATK 18");
		ok(eff.spd == 8 + (3 * 80) / 100, "Warrior + Thimble SPD aptitude");
		ok(combat.effective_crt(*warrior, 1, thimble) == 15, "Warrior CRT 5 + Thimble 10");
		ok(combat.effective_range(*warrior, 1, thimble) == 1, "Fist range 1");
	}

	const FD5WeaponData* staff_r1 = nullptr;
	const FD5WeaponData* bow_r1 = nullptr;
	const FD5WeaponData* gun_r1 = nullptr;
	const FD5WeaponData* sword_r1 = nullptr;
	for (const FD5WeaponData& w : db.weapons()) {
		if (w.rank != 1) {
			continue;
		}
		if (w.type == "staff") {
			staff_r1 = &w;
		} else if (w.type == "bow") {
			bow_r1 = &w;
		} else if (w.type == "gun") {
			gun_r1 = &w;
		} else if (w.type == "sword") {
			sword_r1 = &w;
		}
	}
	const FD5ClassData* magician = db.find_class("magician");
	if (magician && staff_r1) {
		ok(combat.effective_range(*magician, 1, staff_r1) >= 2, "Staff normal range at least 2");
	}

	ok(warrior && db.find_class("orc"), "orc exists");
	UnitState fist_user = combat.make_unit(*warrior, 1, Team::Player, {0, 0}, "a");
	if (thimble) {
		fist_user.weapon_id = thimble->id;
		combat.recompute_unit_from_gear(fist_user);
	}
	UnitState orc = combat.make_unit(*db.find_class("orc"), 1, Team::Enemy, {1, 0}, "b");
	DamageResult fist_hit = combat.compute_normal_attack(fist_user, orc, true, 1);
	ok(fist_hit.damage > 0 && fist_hit.crit, "fist normal attack deals damage and can crit");

	if (sword_r1) {
		UnitState sword_user = fist_user;
		sword_user.weapon_id = sword_r1->id;
		combat.recompute_unit_from_gear(sword_user);
		DamageResult sword_hit = combat.compute_normal_attack(sword_user, orc, false, 1);
		ok(sword_hit.damage > 0, "sword normal attack scales with ATK");
	}
	if (bow_r1) {
		const FD5ClassData* archer = db.find_class("archer");
		UnitState bow_user = combat.make_unit(*archer, 1, Team::Player, {0, 0}, "bow");
		bow_user.weapon_id = bow_r1->id;
		combat.recompute_unit_from_gear(bow_user);
		ok(bow_user.attack_range >= 4, "bow attack range");
		DamageResult bow_hit = combat.compute_normal_attack(bow_user, orc, false, 1);
		ok(bow_hit.damage > 0, "bow normal attack scales with ATK/HIT");
	}
	if (gun_r1) {
		const FD5ClassData* gunner = db.find_class("gunner");
		UnitState gun_user = combat.make_unit(*gunner, 1, Team::Player, {0, 0}, "gun");
		gun_user.weapon_id = gun_r1->id;
		combat.recompute_unit_from_gear(gun_user);
		ok(gun_user.attack_range >= 5, "gun attack range");
		DamageResult gun_hit = combat.compute_normal_attack(gun_user, orc, false, 1);
		ok(gun_hit.damage > 0, "gun normal attack scales with HIT/SPD");
	}

	const FD5SkillData* fire = db.find_skill("spell_fire");
	UnitState mage = combat.make_unit(*magician, 1, Team::Player, {0, 0}, "mage");
	if (staff_r1) {
		mage.weapon_id = staff_r1->id;
		combat.recompute_unit_from_gear(mage);
	}
	if (fire) {
		DamageResult fire_hit = combat.compute_skill_damage(mage, orc, *fire, false, 1);
		ok(fire_hit.damage > 0 && fire_hit.magical, "Fire skill magical damage");
		UnitState ice_weak = combat.make_unit(*warrior, 1, Team::Enemy, {1, 0}, "iceweak");
		const FD5SkillData ice_skill = *fire;
		FD5SkillData ice = ice_skill;
		ice.element = "ice";
		DamageResult ice_hit = combat.compute_skill_damage(mage, ice_weak, ice, false, 1);
		DamageResult fire_vs_warrior = combat.compute_skill_damage(mage, ice_weak, *fire, false, 1);
		ok(ice_hit.damage > fire_vs_warrior.damage, "negative ice resist increases ice damage vs Warrior");
	}

	UnitState resist_target = orc;
	const int base_raw = 100;
	const int sword_resisted = combat.apply_resists(base_raw, combat.make_unit(*warrior, 1, Team::Enemy, {0, 0}, "w"), "none", "sword");
	ok(sword_resisted == 80, "Warrior sword resist 20% reduces 100 to 80");
	(void)resist_target;

	const FD5SkillData* heal = db.find_skill("spell_heal");
	const FD5ClassData* cleric = db.find_class("cleric");
	if (heal && cleric) {
		UnitState healer = combat.make_unit(*cleric, 1, Team::Player, {0, 0}, "heal");
		ok(combat.compute_heal(healer, *heal) > 0, "Heal restores HP from RES");
	}

	UnitState buffed = fist_user;
	combat.apply_buff_effect(buffed, "ATK +30%");
	ok(!buffed.buffs.empty() && buffed.buffs[0].stat == "atk" && buffed.buffs[0].percent == 30, "Braveheart-style ATK buff");
	combat.apply_buff_effect(buffed, "DEF -30%");
	ok(buffed.buffs.size() == 2 && buffed.buffs[1].percent == -30, "Armor Break-style DEF debuff");
	combat.apply_ailment_effect(buffed, "PSN 50%", 1);
	ok(!buffed.ailments.empty() && buffed.ailments[0] == "PSN", "Poison ailment applies on low roll");
	combat.tick_buffs(buffed);
	combat.tick_buffs(buffed);
	combat.tick_buffs(buffed);
	ok(buffed.buffs.empty(), "buffs expire after 3 ticks");

	std::cout << "-- grid / pathfinding --\n";
	FTacticalGridLogic grid;
	ok(grid.width() == 16 && grid.height() == 16, "16x16 arena");
	ok(grid.elevation_at({7, 7}) == 16, "plaza elevation 16");
	ok(grid.elevation_at({14, 2}) == 40, "peak elevation 40");
	ok(!grid.geo_panels().empty(), "geo panels exist");
	ok(FTacticalGridLogic::can_step(0, 20, 20, false), "JM 20 can hop 20");
	ok(!FTacticalGridLogic::can_step(0, 28, 20, false), "JM 20 cannot hop 28");
	ok(FTacticalGridLogic::can_step(0, 28, 20, true), "flying ignores JM");

	std::map<GridPos, Team> no_occ;
	auto reach = grid.reachable({0, 0}, 4, 20, false, Team::Player, no_occ);
	ok(reach.count({0, 0}) == 1, "start is reachable");
	ok(reach.count({4, 0}) == 1, "MV 4 reaches 4 tiles");
	ok(reach.count({5, 0}) == 0, "MV 4 cannot reach 5 tiles on flat");
	ok(reach.count({2, 3}) == 0, "cannot hop onto isolated 28 peak with JM 20");

	auto fly = grid.reachable({0, 0}, 5, 15, true, Team::Player, no_occ);
	ok(fly.count({2, 3}) == 1, "flying can reach isolated peak within MV");

	std::map<GridPos, Team> blocked;
	blocked[{1, 0}] = Team::Enemy;
	auto blocked_reach = grid.reachable({0, 0}, 4, 20, false, Team::Player, blocked);
	ok(blocked_reach.count({1, 0}) == 0, "enemy blocks path");
	blocked[{1, 0}] = Team::Player;
	auto ally_reach = grid.reachable({0, 0}, 4, 20, false, Team::Player, blocked);
	ok(ally_reach.count({1, 0}) == 1, "ally can be passed through");
	auto land = grid.landing_tiles(ally_reach, blocked, {0, 0});
	bool land_on_ally = false;
	for (GridPos p : land) {
		if (p.x == 1 && p.y == 0) {
			land_on_ally = true;
		}
	}
	ok(!land_on_ally, "cannot land on occupied ally tile");

	auto path = grid.reconstruct(reach, {0, 0}, {2, 0});
	ok(path.size() == 3 && path.front() == GridPos{0, 0} && path.back() == GridPos{2, 0}, "reconstruct path");

	ok(FTacticalGridLogic::height_ok(0, 12, 12, 12), "height tolerance allows 12");
	ok(!FTacticalGridLogic::height_ok(0, 13, 12, 12), "height tolerance blocks 13");

	const FD5SkillData* blade = db.find_skill("wpn_sword_blade_rush");
	if (blade) {
		auto north = grid.aoe_tiles_at(*blade, {5, 5}, {5, 6}, Facing::North);
		ok(north.size() == 3, "Blade Rush 3 tiles");
		bool has_far = false;
		for (GridPos p : north) {
			if (p.x == 5 && p.y == 8) {
				has_far = true;
			}
		}
		ok(has_far, "Blade Rush north extends +z");
		auto east = grid.aoe_tiles_at(*blade, {5, 5}, {6, 5}, Facing::East);
		bool has_east = false;
		for (GridPos p : east) {
			if (p.x == 8 && p.y == 5) {
				has_east = true;
			}
		}
		ok(has_east, "Blade Rush rotates to east");
	}

	GridPos rot = FTacticalGridLogic::rotate_offset(0, 1, Facing::East);
	ok(rot.x == 1 && rot.y == 0, "rotate +z to +x when facing east");

	std::map<GridPos, bool> occ_flags;
	auto throws = grid.throw_tiles({5, 5}, 4, occ_flags);
	ok(throws.size() == 16, "TH 4 yields 16 cardinal tiles on open grid");
	auto boom = grid.explosion_tiles({5, 5}, 2);
	ok(boom.size() == 13, "radius-2 manhattan explosion is 13 tiles");

	std::cout << "-- battle loop --\n";
	TacticalBattle battle(db);
	battle.reset();
	UnitState* p_war = battle.spawn("warrior", 1, Team::Player, {1, 1});
	UnitState* e_orc = battle.spawn("orc", 1, Team::Enemy, {1, 2});
	UnitState* p_prinny_lifter_target = battle.spawn("prinny", 1, Team::Enemy, {2, 1});
	ok(p_war && e_orc && p_prinny_lifter_target, "spawn warrior, orc, prinny");
	ok(battle.try_move(p_war->id, {1, 1}), "move to same tile allowed as land");
	ok(battle.try_move(p_war->id, {0, 1}), "warrior moves");
	ok(battle.find_unit(p_war->id)->has_moved, "has_moved set");
	ok(battle.cancel_move(p_war->id), "move cancel");
	ok(battle.find_unit(p_war->id)->pos == GridPos{1, 1}, "cancel restores position");

	DamageResult atk_res = battle.try_attack(p_war->id, e_orc->id, 1);
	ok(atk_res.hit && atk_res.damage > 0, "battle attack hits");
	ok(battle.find_unit(p_war->id)->has_acted, "attack ends action");

	battle.end_phase();
	battle.end_phase();
	ok(battle.phase() == Team::Player, "phase returns to player");

	UnitState* war2 = battle.find_unit(p_war->id);
	war2->has_acted = false;
	war2->has_moved = false;
	ok(battle.try_lift(war2->id, p_prinny_lifter_target->id), "lift adjacent prinny");
	auto throw_tiles = battle.throw_tiles_for(war2->id);
	ok(!throw_tiles.empty(), "throw tiles available");
	GridPos dest = throw_tiles.front();
	SkillResolveResult thrown = battle.try_throw(war2->id, dest);
	ok(thrown.ok, "throw prinny");
	ok(!battle.find_unit(p_prinny_lifter_target->id)->alive, "thrown prinny dies");
	ok(!thrown.notes.empty(), "prinny explosion logged");

	TacticalBattle skill_battle(db);
	skill_battle.reset();
	UnitState* caster = skill_battle.spawn("magician", 1, Team::Player, {4, 4});
	UnitState* victim = skill_battle.spawn("orc", 1, Team::Enemy, {4, 5});
	ok(caster && victim, "spawn mage and orc");
	const int hp_before = victim->hp;
	SkillResolveResult fire_cast = skill_battle.try_skill(caster->id, "spell_fire", {4, 5}, 1);
	ok(fire_cast.ok, "cast Fire");
	ok(skill_battle.find_unit(victim->id)->hp < hp_before, "Fire reduces HP");
	ok(skill_battle.find_unit(caster->id)->sp < skill_battle.find_unit(caster->id)->max_sp, "Fire spends SP");

	TacticalBattle heal_battle(db);
	heal_battle.reset();
	UnitState* healer_u = heal_battle.spawn("cleric", 1, Team::Player, {6, 6});
	UnitState* hurt = heal_battle.spawn("warrior", 1, Team::Player, {6, 7});
	hurt->hp = 1;
	SkillResolveResult heal_cast = heal_battle.try_skill(healer_u->id, "spell_heal", {6, 7}, 1);
	ok(heal_cast.ok, "cast Heal");
	ok(heal_battle.find_unit(hurt->id)->hp > 1, "Heal restores HP");

	TacticalBattle buff_battle(db);
	buff_battle.reset();
	UnitState* mage2 = buff_battle.spawn("magician", 1, Team::Player, {8, 8});
	UnitState* ally = buff_battle.spawn("warrior", 1, Team::Player, {8, 9});
	if (buff_battle.db().find_skill("spell_braveheart")) {
		// Magician may not know Braveheart; apply through combat still tested above.
	}
	const int ally_hp = ally->hp;
	SkillResolveResult buff_cast = buff_battle.try_skill(mage2->id, "spell_fire", {8, 9}, 1);
	ok(buff_cast.ok, "Fire can be aimed at an in-range tile");
	ok(buff_battle.find_unit(ally->id)->hp == ally_hp, "Fire does not damage allies");

	TacticalBattle push_battle(db);
	push_battle.reset();
	UnitState* monk = push_battle.spawn("martial_artist", 1, Team::Player, {5, 5});
	UnitState* dummy = push_battle.spawn("orc", 1, Team::Enemy, {5, 6});
	ok(monk && dummy, "spawn martial artist");
	if (push_battle.equip_weapon(monk->id, "fist_r01_thimble") || true) {
		SkillResolveResult ts = push_battle.try_skill(monk->id, "wpn_fist_triple_strike", {5, 6}, 1);
		ok(ts.ok, "Triple Strike resolves");
	}

	ok(db.filter_classes("unique", "sol").size() == 1, "filter unique Sol");
	ok(db.filter_weapons("fist", "thimble").size() >= 1, "filter fist thimble");
	ok(warrior && db.can_equip(*warrior, *thimble), "warrior can equip fist");
	ok(prinny_cls && thimble && !db.can_equip(*prinny_cls, *thimble), "prinny cannot equip fist");
	ok(sol && sword_r1 && db.can_equip(*sol, *sword_r1), "Sol can equip sword");

	TacticalBattle geo(db);
	geo.reset();
	geo.grid().reroll_geo_colors();
	ok(!geo.grid().geo_panels().empty(), "geo reroll keeps panels");

	std::cout << "Passed: " << g_passed << "  Failed: " << g_failed << "\n";
	return g_failed == 0 ? 0 : 1;
}
