#pragma once

#include <cstdint>
#include <map>
#include <string>
#include <utility>
#include <vector>

namespace hd2d {

enum class ClassCategory { Humanoid, Monster, Unique };
enum class Team { Player = 0, Enemy = 1 };
enum class Facing { North, East, South, West };

struct StatBlock {
	int hp = 0;
	int sp = 0;
	int atk = 0;
	int def = 0;
	int intel = 0;
	int res = 0;
	int hit = 0;
	int spd = 0;
};

struct CombatBlock {
	int mv = 4;
	int jm = 20;
	int range = 1;
	int th = 4;
	int counter = 1;
	int crt = 5;
};

struct EvilityData {
	std::string name;
	std::string description;
	int cost = 0;
	std::string requirement;
};

struct TierProgression {
	int tier = 1;
	std::string name;
	StatBlock base_stats;
	StatBlock aptitudes;
	CombatBlock combat;
	std::map<std::string, std::string> weapon_mastery;
	std::map<std::string, int> weapon_mastery_growth;
};

struct FD5ClassData {
	std::string class_id;
	std::string name;
	ClassCategory category = ClassCategory::Humanoid;
	bool flying = false;
	bool can_lift = true;
	std::string magichange_weapon;
	std::vector<std::string> tiers;
	StatBlock base_stats;
	StatBlock aptitudes;
	CombatBlock combat;
	std::map<std::string, std::string> weapon_mastery;
	std::map<std::string, int> weapon_mastery_growth;
	std::map<std::string, int> elemental_resist;
	std::map<std::string, int> weapon_resist;
	EvilityData unique_evility;
	std::vector<EvilityData> common_evilities;
	std::vector<std::string> unique_skill_ids;
	std::vector<std::string> learned_spell_ids;
	std::vector<TierProgression> tier_progression;
	std::string portrait_path;
	std::string weapon_forte;

	const TierProgression& tier_at(int tier) const {
		const int idx = tier < 1 ? 0 : (tier > 6 ? 5 : tier - 1);
		if (idx < static_cast<int>(tier_progression.size())) {
			return tier_progression[static_cast<size_t>(idx)];
		}
		static TierProgression fallback;
		return fallback;
	}

	bool is_humanoid() const { return category == ClassCategory::Humanoid; }
	bool is_monster() const { return category == ClassCategory::Monster; }
	bool is_unique() const { return category == ClassCategory::Unique; }
};

struct FD5WeaponTypeData {
	std::string id;
	std::string name;
	std::string damage_stat;
	int base_range = 1;
	std::vector<std::string> equip_categories;
	int counter_bonus = 0;
	std::string notes;
};

struct FD5WeaponData {
	std::string id;
	std::string name;
	std::string type;
	int rank = 1;
	int shop_rank = 0;
	bool has_shop_rank = false;
	std::string obtain_method;
	int price = 0;
	bool has_price = false;
	StatBlock stats;
	int mv = 0;
	int jm = 0;
	int crt = 0;
	int range = 1;
	std::string other;
	std::string flavor_text;
};

struct FD5SkillData {
	std::string id;
	std::string name;
	std::string category;
	std::string subcategory;
	std::string weapon_type;
	std::string class_id;
	int mastery_required = 0;
	bool has_mastery_required = false;
	std::string learn_method;
	int learn_level = 0;
	bool has_learn_level = false;
	int sp_cost = 0;
	std::string power_grade;
	int power_percent = 0;
	bool has_power = false;
	std::string stat_scaling;
	std::string element;
	int range = 1;
	std::string range_type;
	int height_up = 99;
	int height_down = 99;
	bool has_height = true;
	std::string aoe_shape;
	std::vector<std::pair<int, int>> aoe_tiles;
	std::string target_type;
	std::vector<std::string> effects;
	std::string raw_effect_col;
	std::string description;
};

struct GridPos {
	int x = 0;
	int y = 0;

	bool operator==(const GridPos& o) const { return x == o.x && y == o.y; }
	bool operator!=(const GridPos& o) const { return !(*this == o); }
	bool operator<(const GridPos& o) const { return x < o.x || (x == o.x && y < o.y); }
	GridPos operator+(const GridPos& o) const { return {x + o.x, y + o.y}; }
	GridPos operator-(const GridPos& o) const { return {x - o.x, y - o.y}; }
};

struct GeoPanel {
	GridPos pos;
	std::string color;
	std::string effect;
};

struct BuffState {
	std::string stat;
	int percent = 0;
	int turns_left = 3;
};

struct UnitState {
	std::string id;
	std::string class_id;
	std::string display_name;
	std::string tier_name;
	int tier = 1;
	Team team = Team::Player;
	GridPos pos;
	GridPos pre_move_pos;
	Facing facing = Facing::South;

	int hp = 1;
	int max_hp = 1;
	int sp = 0;
	int max_sp = 0;
	StatBlock stats;
	StatBlock aptitudes;
	int mv = 4;
	int jm = 20;
	int th = 4;
	int counter = 1;
	int crt = 5;
	int attack_range = 1;
	bool flying = false;
	bool can_lift = true;
	bool humanoid = true;

	std::string weapon_id;
	std::string weapon_type;
	std::string evility_name;
	std::string evility_desc;
	std::string portrait_path;
	std::map<std::string, int> elemental_resist;
	std::map<std::string, int> weapon_resist;
	std::vector<std::string> skill_ids;

	bool has_moved = false;
	bool has_acted = false;
	bool alive = true;
	std::string lifted_id;
	std::string lifted_by;
	std::vector<BuffState> buffs;
	std::vector<std::string> ailments;
};

inline int manhattan(GridPos a, GridPos b) {
	const int dx = a.x > b.x ? a.x - b.x : b.x - a.x;
	const int dy = a.y > b.y ? a.y - b.y : b.y - a.y;
	return dx + dy;
}

inline const char* category_name(ClassCategory c) {
	switch (c) {
		case ClassCategory::Monster:
			return "monster";
		case ClassCategory::Unique:
			return "unique";
		default:
			return "humanoid";
	}
}

}  // namespace hd2d
