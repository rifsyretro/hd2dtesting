#pragma once

#include "D5Types.h"

#include <map>
#include <string>
#include <vector>

namespace hd2d {

struct ReachNode {
	int cost = 0;
	GridPos parent;
};

class FTacticalGridLogic {
public:
	static constexpr int kWidth = 16;
	static constexpr int kHeight = 16;
	static constexpr float kTile = 100.f;
	static constexpr float kElevScale = 4.5f;

	FTacticalGridLogic();

	void setup_arena();
	void setup_flat(int width = kWidth, int height = kHeight);
	void set_elevation(GridPos pos, int value);
	int elevation_at(GridPos pos) const;
	bool in_bounds(GridPos pos) const;

	int width() const { return width_; }
	int height() const { return height_; }

	const std::map<GridPos, int>& elevations() const { return elevations_; }
	const std::vector<GeoPanel>& geo_panels() const { return geo_panels_; }
	GridPos base_panel() const { return base_panel_; }

	static bool can_step(int from_h, int to_h, int jump_height, bool flying);
	static bool height_ok(int from_h, int to_h, int height_up, int height_down);

	std::map<GridPos, ReachNode> reachable(
		GridPos start,
		int move_range,
		int jump_height,
		bool flying,
		Team mover_team,
		const std::map<GridPos, Team>& occupants) const;

	std::vector<GridPos> landing_tiles(
		const std::map<GridPos, ReachNode>& reach,
		const std::map<GridPos, Team>& occupants,
		GridPos start) const;

	std::vector<GridPos> reconstruct(const std::map<GridPos, ReachNode>& reach, GridPos start, GridPos goal) const;

	std::vector<GridPos> tiles_in_range(GridPos origin, int range, const std::string& range_type, Facing facing) const;

	static GridPos rotate_offset(int dx, int dz, Facing facing);
	static Facing facing_from_delta(GridPos from, GridPos to);
	static GridPos facing_step(Facing facing);

	std::vector<GridPos> aoe_tiles_at(
		const FD5SkillData& skill,
		GridPos caster,
		GridPos target,
		Facing facing) const;

	std::vector<GridPos> throw_tiles(GridPos origin, int throw_range, const std::map<GridPos, bool>& occupied) const;
	std::vector<GridPos> explosion_tiles(GridPos center, int radius) const;

	void reroll_geo_colors();
	bool destroy_geo_symbol_at(GridPos pos);

private:
	int width_ = kWidth;
	int height_ = kHeight;
	std::map<GridPos, int> elevations_;
	std::vector<GeoPanel> geo_panels_;
	GridPos base_panel_{1, 14};
};

}  // namespace hd2d
