#pragma once

#include "D5Types.h"

#include <string>
#include <unordered_map>
#include <vector>

namespace hd2d {

class D5Database {
public:
	bool load_from_directory(const std::string& dir, std::string& error);
	void register_sol_badguy();

	const FD5ClassData* find_class(const std::string& id) const;
	const FD5WeaponData* find_weapon(const std::string& id) const;
	const FD5SkillData* find_skill(const std::string& id) const;
	const FD5WeaponTypeData* find_weapon_type(const std::string& id) const;

	const std::vector<FD5ClassData>& classes() const { return classes_; }
	const std::vector<FD5WeaponData>& weapons() const { return weapons_; }
	const std::vector<FD5SkillData>& skills() const { return skills_; }
	const std::vector<FD5WeaponTypeData>& weapon_types() const { return weapon_types_; }

	std::vector<const FD5ClassData*> filter_classes(const std::string& category, const std::string& query) const;
	std::vector<const FD5WeaponData*> filter_weapons(const std::string& type, const std::string& query) const;
	std::vector<const FD5SkillData*> skills_for_unit(const FD5ClassData& cls, const std::string& equipped_weapon_type) const;

	std::string default_weapon_id_for(const FD5ClassData& cls) const;
	bool can_equip(const FD5ClassData& cls, const FD5WeaponData& weapon) const;

	int class_count() const { return static_cast<int>(classes_.size()); }
	int weapon_count() const { return static_cast<int>(weapons_.size()); }
	int skill_count() const { return static_cast<int>(skills_.size()); }

private:
	bool parse_classes(const std::string& path, std::string& error);
	bool parse_weapons(const std::string& path, std::string& error);
	bool parse_skills(const std::string& path, std::string& error);
	void rebuild_indexes();

	std::vector<FD5ClassData> classes_;
	std::vector<FD5WeaponData> weapons_;
	std::vector<FD5SkillData> skills_;
	std::vector<FD5WeaponTypeData> weapon_types_;
	std::unordered_map<std::string, size_t> class_index_;
	std::unordered_map<std::string, size_t> weapon_index_;
	std::unordered_map<std::string, size_t> skill_index_;
	std::unordered_map<std::string, size_t> weapon_type_index_;
};

std::string join_path(const std::string& a, const std::string& b);

}  // namespace hd2d
