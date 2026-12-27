#pragma once

#include "D5Database.h"
#include "D5Types.h"
#include "TacticalGridLogic.h"

#include <string>
#include <vector>

namespace hd2d {

struct DamageResult {
	int damage = 0;
	bool crit = false;
	bool magical = false;
	int hit_chance = 100;
	bool hit = true;
};

struct SkillResolveResult {
	bool ok = false;
	std::string reason;
	int sp_spent = 0;
	std::vector<std::string> hit_ids;
	std::vector<int> amounts;
	std::vector<std::string> notes;
};

class FTacticalCombatLogic {
public:
	explicit FTacticalCombatLogic(const D5Database& db) : db_(db) {}

	static int aptitude_stat(int base, int weapon_stat, int aptitude);
	StatBlock effective_stats(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const;
	int effective_mv(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const;
	int effective_jm(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const;
	int effective_crt(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const;
	int effective_range(const FD5ClassData& cls, int tier, const FD5WeaponData* weapon) const;

	int offense_for_scaling(const UnitState& unit, const std::string& scaling, const FD5WeaponData* weapon) const;
	int defense_for(const UnitState& target, bool magical) const;
	int apply_resists(int damage, const UnitState& target, const std::string& element, const std::string& weapon_type) const;
	int buffed_stat(const UnitState& unit, const std::string& stat, int raw) const;

	DamageResult compute_normal_attack(const UnitState& attacker, const UnitState& target, bool force_crit, int roll_1_100) const;
	DamageResult compute_skill_damage(
		const UnitState& attacker,
		const UnitState& target,
		const FD5SkillData& skill,
		bool force_crit,
		int roll_1_100) const;
	int compute_heal(const UnitState& caster, const FD5SkillData& skill) const;

	static int hit_chance(const UnitState& attacker, const UnitState& target);
	static bool can_attack(const UnitState& attacker, const UnitState& target, int range);
	static bool can_lift(const UnitState& lifter, const UnitState& target);
	static int prinny_explosion_damage(const UnitState& prinny);

	void apply_damage(UnitState& target, int amount) const;
	void apply_heal(UnitState& target, int amount) const;
	void apply_buff_effect(UnitState& target, const std::string& effect) const;
	void apply_ailment_effect(UnitState& target, const std::string& effect, int roll_1_100) const;
	void tick_buffs(UnitState& unit) const;
	void apply_poison_tick(UnitState& unit) const;

	bool is_magical_scaling(const std::string& scaling, const std::string& weapon_type) const;
	std::string weapon_type_of(const UnitState& unit) const;

	UnitState make_unit(const FD5ClassData& cls, int tier, Team team, GridPos pos, const std::string& id) const;
	void recompute_unit_from_gear(UnitState& unit) const;

private:
	const D5Database& db_;
};

}  // namespace hd2d
