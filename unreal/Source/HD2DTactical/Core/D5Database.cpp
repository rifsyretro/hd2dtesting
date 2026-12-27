#include "D5Database.h"

#include "D5Json.h"

#include <algorithm>
#include <cctype>

namespace hd2d {
namespace {

std::string lower_copy(std::string s) {
	for (char& c : s) {
		c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
	}
	return s;
}

bool contains_ci(const std::string& hay, const std::string& needle) {
	if (needle.empty()) {
		return true;
	}
	return lower_copy(hay).find(lower_copy(needle)) != std::string::npos;
}

StatBlock parse_stats(const JsonValue& obj) {
	StatBlock s;
	s.hp = json_int(obj, "hp");
	s.sp = json_int(obj, "sp");
	s.atk = json_int(obj, "atk");
	s.def = json_int(obj, "def");
	s.intel = json_int(obj, "int");
	s.res = json_int(obj, "res");
	s.hit = json_int(obj, "hit");
	s.spd = json_int(obj, "spd");
	return s;
}

CombatBlock parse_combat(const JsonValue& obj) {
	CombatBlock c;
	c.mv = json_int(obj, "mv", 4);
	c.jm = json_int(obj, "jm", 20);
	c.range = json_int(obj, "range", 1);
	c.th = json_int(obj, "th", 4);
	c.counter = json_int(obj, "counter", 1);
	c.crt = json_int(obj, "crt", 5);
	return c;
}

std::map<std::string, std::string> parse_string_map(const JsonValue& obj) {
	std::map<std::string, std::string> out;
	if (!obj.is_object()) {
		return out;
	}
	for (const auto& kv : obj.o) {
		if (kv.second.is_string()) {
			out[kv.first] = kv.second.s;
		}
	}
	return out;
}

std::map<std::string, int> parse_int_map(const JsonValue& obj) {
	std::map<std::string, int> out;
	if (!obj.is_object()) {
		return out;
	}
	for (const auto& kv : obj.o) {
		if (kv.second.is_number()) {
			out[kv.first] = kv.second.as_int();
		}
	}
	return out;
}

std::vector<std::string> parse_string_array(const JsonValue& arr) {
	std::vector<std::string> out;
	if (!arr.is_array()) {
		return out;
	}
	for (const JsonValue& v : arr.a) {
		if (v.is_string()) {
			out.push_back(v.s);
		}
	}
	return out;
}

ClassCategory parse_category(const std::string& raw) {
	const std::string s = lower_copy(raw);
	if (s == "monster") {
		return ClassCategory::Monster;
	}
	if (s == "unique") {
		return ClassCategory::Unique;
	}
	return ClassCategory::Humanoid;
}

std::string forte_from_mastery(const FD5ClassData& cls) {
	if (cls.is_unique()) {
		return "Sword / Fist";
	}
	if (cls.is_monster()) {
		int phys = 0;
		int mag = 0;
		auto git = cls.weapon_mastery_growth.find("monster_phys");
		auto mit = cls.weapon_mastery_growth.find("monster_mag");
		if (git != cls.weapon_mastery_growth.end()) {
			phys = git->second;
		}
		if (mit != cls.weapon_mastery_growth.end()) {
			mag = mit->second;
		}
		return mag > phys ? "monster_mag" : "monster_phys";
	}
	std::string best = "sword";
	int best_g = -1;
	for (const auto& kv : cls.weapon_mastery_growth) {
		if (kv.first == "armor") {
			continue;
		}
		if (kv.second > best_g) {
			best_g = kv.second;
			best = kv.first;
		}
	}
	return best;
}

FD5ClassData parse_class(const JsonValue& obj) {
	FD5ClassData c;
	c.class_id = json_string(obj, "class_id");
	c.name = json_string(obj, "name");
	c.category = parse_category(json_string(obj, "category", "humanoid"));
	c.flying = json_bool(obj, "flying");
	c.can_lift = json_bool(obj, "can_lift", c.category != ClassCategory::Monster);
	if (!json_is_null_or_missing(obj, "magichange_weapon")) {
		c.magichange_weapon = json_string(obj, "magichange_weapon");
	}
	c.tiers = parse_string_array(obj.at("tiers"));
	c.base_stats = parse_stats(obj.at("base_stats"));
	c.aptitudes = parse_stats(obj.at("aptitudes"));
	c.combat = parse_combat(obj.at("combat"));
	c.weapon_mastery = parse_string_map(obj.at("weapon_mastery"));
	c.weapon_mastery_growth = parse_int_map(obj.at("weapon_mastery_growth"));
	c.elemental_resist = parse_int_map(obj.at("elemental_resist"));
	c.weapon_resist = parse_int_map(obj.at("weapon_resist"));
	c.unique_evility.name = json_string(obj.at("unique_evility"), "name");
	c.unique_evility.description = json_string(obj.at("unique_evility"), "description");
	if (obj.at("common_evilities").is_array()) {
		for (const JsonValue& ev : obj.at("common_evilities").a) {
			EvilityData e;
			e.name = json_string(ev, "name");
			e.description = json_string(ev, "description");
			e.cost = json_int(ev, "cost");
			e.requirement = json_string(ev, "requirement");
			c.common_evilities.push_back(e);
		}
	}
	c.unique_skill_ids = parse_string_array(obj.at("unique_skill_ids"));
	c.learned_spell_ids = parse_string_array(obj.at("learned_spell_ids"));
	if (obj.at("tier_progression").is_array()) {
		for (const JsonValue& t : obj.at("tier_progression").a) {
			TierProgression tp;
			tp.tier = json_int(t, "tier", 1);
			tp.name = json_string(t, "name");
			tp.base_stats = parse_stats(t.at("base_stats"));
			tp.aptitudes = parse_stats(t.at("aptitudes"));
			tp.combat = parse_combat(t.at("combat"));
			tp.weapon_mastery = parse_string_map(t.at("weapon_mastery"));
			tp.weapon_mastery_growth = parse_int_map(t.at("weapon_mastery_growth"));
			c.tier_progression.push_back(tp);
		}
	}
	c.weapon_forte = forte_from_mastery(c);
	return c;
}

}  // namespace

std::string join_path(const std::string& a, const std::string& b) {
	if (a.empty()) {
		return b;
	}
	const char last = a.back();
	if (last == '/' || last == '\\') {
		return a + b;
	}
	return a + "/" + b;
}

bool D5Database::load_from_directory(const std::string& dir, std::string& error) {
	classes_.clear();
	weapons_.clear();
	skills_.clear();
	weapon_types_.clear();
	if (!parse_classes(join_path(dir, "classes_d5.json"), error)) {
		return false;
	}
	if (!parse_weapons(join_path(dir, "weapons_d5.json"), error)) {
		return false;
	}
	if (!parse_skills(join_path(dir, "skills_d5.json"), error)) {
		return false;
	}
	register_sol_badguy();
	rebuild_indexes();
	error.clear();
	return true;
}

void D5Database::register_sol_badguy() {
	for (const FD5ClassData& c : classes_) {
		if (c.class_id == "sol_badguy") {
			return;
		}
	}
	FD5ClassData sol;
	sol.class_id = "sol_badguy";
	sol.name = "Sol Badguy";
	sol.category = ClassCategory::Unique;
	sol.flying = false;
	sol.can_lift = true;
	sol.portrait_path = "assets/portraits/unique/sol_badguy.png";
	sol.weapon_forte = "Sword / Fist";
	sol.unique_evility.name = "Flame of Corruption";
	sol.unique_evility.description = "Increase ATK by 20% while HP is at or below 50%.";
	sol.elemental_resist = {{"fire", 25}, {"wind", 0}, {"ice", -25}, {"star", 0}};
	sol.weapon_resist = {{"fist", 10}, {"sword", 10}, {"spear", 0}, {"bow", 0}, {"gun", -10}, {"axe", 0}, {"staff", -20}, {"monster", 10}};
	sol.weapon_mastery = {{"fist", "A"}, {"sword", "A"}, {"spear", "C"}, {"bow", "D"}, {"gun", "E"}, {"axe", "B"}, {"staff", "E"}, {"armor", "C"}};
	sol.weapon_mastery_growth = {{"fist", 18}, {"sword", 20}, {"spear", 10}, {"bow", 4}, {"gun", 2}, {"axe", 12}, {"staff", 2}, {"armor", 10}};
	sol.unique_skill_ids = {};
	sol.learned_spell_ids = {};

	const int hp[6] = {38, 41, 44, 47, 50, 53};
	const int sp[6] = {12, 13, 14, 15, 16, 17};
	const int atk[6] = {22, 24, 26, 28, 30, 32};
	const int def[6] = {16, 17, 18, 19, 20, 21};
	const int intel[6] = {10, 11, 12, 13, 14, 15};
	const int res[6] = {12, 13, 14, 15, 16, 17};
	const int hit[6] = {16, 17, 18, 19, 20, 21};
	const int spd[6] = {18, 19, 20, 21, 22, 23};
	const int crt[6] = {8, 8, 9, 9, 10, 10};
	const char* names[6] = {"Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy"};

	for (int i = 0; i < 6; ++i) {
		TierProgression tp;
		tp.tier = i + 1;
		tp.name = names[i];
		tp.base_stats = {hp[i], sp[i], atk[i], def[i], intel[i], res[i], hit[i], spd[i]};
		tp.aptitudes = {120, 90, 130, 110, 80, 90, 110, 120};
		tp.combat = {5, 25, 1, 4, 3, crt[i]};
		tp.weapon_mastery = sol.weapon_mastery;
		tp.weapon_mastery_growth = sol.weapon_mastery_growth;
		sol.tier_progression.push_back(tp);
		sol.tiers.push_back(names[i]);
	}
	sol.base_stats = sol.tier_progression[0].base_stats;
	sol.aptitudes = sol.tier_progression[0].aptitudes;
	sol.combat = sol.tier_progression[0].combat;
	classes_.push_back(sol);
}

bool D5Database::parse_classes(const std::string& path, std::string& error) {
	JsonValue root;
	if (!JsonParser::parse_file(path, root, error)) {
		return false;
	}
	if (!root.at("classes").is_array()) {
		error = "classes_d5.json missing classes array";
		return false;
	}
	for (const JsonValue& item : root.at("classes").a) {
		classes_.push_back(parse_class(item));
	}
	return true;
}

bool D5Database::parse_weapons(const std::string& path, std::string& error) {
	JsonValue root;
	if (!JsonParser::parse_file(path, root, error)) {
		return false;
	}
	if (root.at("weapon_types").is_object()) {
		for (const auto& kv : root.at("weapon_types").o) {
			FD5WeaponTypeData t;
			t.id = json_string(kv.second, "id", kv.first);
			t.name = json_string(kv.second, "name");
			t.damage_stat = json_string(kv.second, "damage_stat");
			t.base_range = json_int(kv.second, "base_range", 1);
			t.equip_categories = parse_string_array(kv.second.at("equip_categories"));
			t.counter_bonus = json_int(kv.second, "counter_bonus");
			t.notes = json_string(kv.second, "notes");
			weapon_types_.push_back(t);
		}
	}
	if (!root.at("weapons").is_array()) {
		error = "weapons_d5.json missing weapons array";
		return false;
	}
	for (const JsonValue& item : root.at("weapons").a) {
		FD5WeaponData w;
		w.id = json_string(item, "id");
		w.name = json_string(item, "name");
		w.type = json_string(item, "type");
		w.rank = json_int(item, "rank", 1);
		w.has_shop_rank = !json_is_null_or_missing(item, "shop_rank");
		w.shop_rank = json_int(item, "shop_rank");
		w.obtain_method = json_string(item, "obtain_method");
		w.has_price = !json_is_null_or_missing(item, "price");
		w.price = json_int(item, "price");
		w.stats = parse_stats(item.at("stats"));
		w.mv = json_int(item, "mv");
		w.jm = json_int(item, "jm");
		w.crt = json_int(item, "crt");
		w.range = json_int(item, "range", 1);
		w.other = json_string(item, "other");
		w.flavor_text = json_string(item, "flavor_text");
		weapons_.push_back(w);
	}
	return true;
}

bool D5Database::parse_skills(const std::string& path, std::string& error) {
	JsonValue root;
	if (!JsonParser::parse_file(path, root, error)) {
		return false;
	}
	if (!root.at("skills").is_array()) {
		error = "skills_d5.json missing skills array";
		return false;
	}
	for (const JsonValue& item : root.at("skills").a) {
		FD5SkillData s;
		s.id = json_string(item, "id");
		s.name = json_string(item, "name");
		s.category = json_string(item, "category");
		s.subcategory = json_string(item, "subcategory");
		s.weapon_type = json_string(item, "weapon_type");
		s.class_id = json_string(item, "class_id");
		s.has_mastery_required = !json_is_null_or_missing(item, "mastery_required");
		s.mastery_required = json_int(item, "mastery_required");
		s.learn_method = json_string(item, "learn_method");
		s.has_learn_level = !json_is_null_or_missing(item, "learn_level");
		s.learn_level = json_int(item, "learn_level");
		s.sp_cost = json_int(item, "sp_cost");
		s.power_grade = json_string(item, "power_grade");
		s.has_power = !json_is_null_or_missing(item, "power_percent");
		s.power_percent = json_int(item, "power_percent");
		s.stat_scaling = json_string(item, "stat_scaling", "none");
		s.element = json_string(item, "element", "none");
		s.range = json_int(item, "range");
		s.range_type = json_string(item, "range_type");
		s.has_height = !json_is_null_or_missing(item, "height_up") && !json_is_null_or_missing(item, "height_down");
		s.height_up = s.has_height ? json_int(item, "height_up") : 99;
		s.height_down = s.has_height ? json_int(item, "height_down") : 99;
		s.aoe_shape = json_string(item, "aoe_shape");
		if (item.at("aoe_tiles").is_array()) {
			for (const JsonValue& tile : item.at("aoe_tiles").a) {
				if (tile.is_array() && tile.a.size() >= 2) {
					s.aoe_tiles.emplace_back(tile.a[0].as_int(), tile.a[1].as_int());
				}
			}
		}
		s.target_type = json_string(item, "target_type");
		s.effects = parse_string_array(item.at("effects"));
		s.raw_effect_col = json_string(item, "raw_effect_col");
		s.description = json_string(item, "description");
		skills_.push_back(s);
	}
	return true;
}

void D5Database::rebuild_indexes() {
	class_index_.clear();
	weapon_index_.clear();
	skill_index_.clear();
	weapon_type_index_.clear();
	for (size_t i = 0; i < classes_.size(); ++i) {
		class_index_[classes_[i].class_id] = i;
	}
	for (size_t i = 0; i < weapons_.size(); ++i) {
		weapon_index_[weapons_[i].id] = i;
	}
	for (size_t i = 0; i < skills_.size(); ++i) {
		skill_index_[skills_[i].id] = i;
	}
	for (size_t i = 0; i < weapon_types_.size(); ++i) {
		weapon_type_index_[weapon_types_[i].id] = i;
	}
}

const FD5ClassData* D5Database::find_class(const std::string& id) const {
	auto it = class_index_.find(id);
	return it == class_index_.end() ? nullptr : &classes_[it->second];
}

const FD5WeaponData* D5Database::find_weapon(const std::string& id) const {
	auto it = weapon_index_.find(id);
	return it == weapon_index_.end() ? nullptr : &weapons_[it->second];
}

const FD5SkillData* D5Database::find_skill(const std::string& id) const {
	auto it = skill_index_.find(id);
	return it == skill_index_.end() ? nullptr : &skills_[it->second];
}

const FD5WeaponTypeData* D5Database::find_weapon_type(const std::string& id) const {
	auto it = weapon_type_index_.find(id);
	return it == weapon_type_index_.end() ? nullptr : &weapon_types_[it->second];
}

std::vector<const FD5ClassData*> D5Database::filter_classes(const std::string& category, const std::string& query) const {
	std::vector<const FD5ClassData*> out;
	const std::string cat = lower_copy(category);
	for (const FD5ClassData& c : classes_) {
		if (!cat.empty() && cat != "all" && lower_copy(category_name(c.category)) != cat) {
			continue;
		}
		if (!contains_ci(c.name, query) && !contains_ci(c.class_id, query)) {
			continue;
		}
		out.push_back(&c);
	}
	return out;
}

std::vector<const FD5WeaponData*> D5Database::filter_weapons(const std::string& type, const std::string& query) const {
	std::vector<const FD5WeaponData*> out;
	const std::string t = lower_copy(type);
	for (const FD5WeaponData& w : weapons_) {
		if (!t.empty() && t != "all" && lower_copy(w.type) != t) {
			continue;
		}
		if (!contains_ci(w.name, query) && !contains_ci(w.id, query)) {
			continue;
		}
		out.push_back(&w);
	}
	return out;
}

std::vector<const FD5SkillData*> D5Database::skills_for_unit(const FD5ClassData& cls, const std::string& equipped_weapon_type) const {
	std::vector<const FD5SkillData*> out;
	auto add_id = [&](const std::string& id) {
		if (const FD5SkillData* s = find_skill(id)) {
			out.push_back(s);
		}
	};
	for (const std::string& id : cls.unique_skill_ids) {
		add_id(id);
	}
	for (const std::string& id : cls.learned_spell_ids) {
		add_id(id);
	}
	if (!equipped_weapon_type.empty()) {
		for (const FD5SkillData& s : skills_) {
			if (s.category == "weapon" && s.weapon_type == equipped_weapon_type) {
				out.push_back(&s);
			}
		}
	}
	if (cls.is_unique()) {
		for (const FD5SkillData& s : skills_) {
			if (s.category == "weapon" && (s.weapon_type == "sword" || s.weapon_type == "fist")) {
				bool already = false;
				for (const FD5SkillData* existing : out) {
					if (existing->id == s.id) {
						already = true;
						break;
					}
				}
				if (!already) {
					out.push_back(&s);
				}
			}
		}
	}
	return out;
}

bool D5Database::can_equip(const FD5ClassData& cls, const FD5WeaponData& weapon) const {
	const bool monster_weapon = weapon.type == "monster_phys" || weapon.type == "monster_mag";
	if (cls.is_monster()) {
		return monster_weapon;
	}
	return !monster_weapon;
}

std::string D5Database::default_weapon_id_for(const FD5ClassData& cls) const {
	std::string type = cls.weapon_forte;
	if (cls.is_unique()) {
		type = "sword";
	}
	if (cls.is_monster()) {
		type = cls.weapon_forte.empty() ? "monster_phys" : cls.weapon_forte;
	}
	for (const FD5WeaponData& w : weapons_) {
		if (w.type == type && w.rank == 1) {
			return w.id;
		}
	}
	return {};
}

}  // namespace hd2d
