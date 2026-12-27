#pragma once

#include "D5Database.h"
#include "TacticalCombatLogic.h"
#include "TacticalGridLogic.h"

#include <map>
#include <string>
#include <vector>

namespace hd2d {

struct BattleLogEntry {
	std::string text;
};

class TacticalBattle {
public:
	explicit TacticalBattle(D5Database& db);

	void reset();
	void setup_arena();

	FTacticalGridLogic& grid() { return grid_; }
	const FTacticalGridLogic& grid() const { return grid_; }
	FTacticalCombatLogic& combat() { return combat_; }
	D5Database& db() { return db_; }

	UnitState* find_unit(const std::string& id);
	const UnitState* find_unit(const std::string& id) const;
	UnitState* unit_at(GridPos pos);
	const UnitState* unit_at(GridPos pos) const;

	std::map<GridPos, Team> occupants() const;
	std::map<GridPos, bool> occupied_flags() const;

	UnitState* spawn(const std::string& class_id, int tier, Team team, GridPos pos);
	void clear_units();
	void spawn_sample_squad();

	bool select(const std::string& id);
	const std::string& selected_id() const { return selected_id_; }
	UnitState* selected();

	bool try_move(const std::string& id, GridPos goal);
	bool cancel_move(const std::string& id);
	DamageResult try_attack(const std::string& attacker_id, const std::string& target_id, int roll = 1);
	bool try_lift(const std::string& lifter_id, const std::string& target_id);
	bool drop_lifted(const std::string& lifter_id);
	SkillResolveResult try_throw(const std::string& lifter_id, GridPos dest);
	SkillResolveResult try_skill(const std::string& caster_id, const std::string& skill_id, GridPos target, int roll = 1);
	bool equip_weapon(const std::string& unit_id, const std::string& weapon_id);
	void wait_unit(const std::string& id);
	void end_phase();

	std::vector<GridPos> landing_for(const std::string& id) const;
	std::vector<GridPos> path_to(const std::string& id, GridPos goal) const;
	std::vector<GridPos> attack_tiles_for(const std::string& id) const;
	std::vector<GridPos> skill_range_for(const std::string& id, const std::string& skill_id) const;
	std::vector<GridPos> skill_aoe_for(const std::string& id, const std::string& skill_id, GridPos target) const;
	std::vector<GridPos> throw_tiles_for(const std::string& id) const;

	Team phase() const { return phase_; }
	const std::string& mode() const { return mode_; }
	void set_mode(const std::string& mode) { mode_ = mode; }
	const std::vector<BattleLogEntry>& log() const { return log_; }
	void add_log(const std::string& text);

	const std::map<std::string, UnitState>& units() const { return units_; }
	int next_id() const { return next_id_; }

private:
	void explode_prinny(UnitState& prinny, SkillResolveResult& result);
	void apply_push(UnitState& target, GridPos from, int distance);
	void apply_pull(UnitState& target, GridPos toward, int distance);

	D5Database& db_;
	FTacticalGridLogic grid_;
	FTacticalCombatLogic combat_;
	std::map<std::string, UnitState> units_;
	int next_id_ = 1;
	Team phase_ = Team::Player;
	std::string selected_id_;
	std::string mode_ = "idle";
	std::vector<BattleLogEntry> log_;
};

}  // namespace hd2d
