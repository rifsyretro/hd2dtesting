#include "TacticalGridLogic.h"

#include <algorithm>
#include <cstdlib>
#include <queue>

namespace hd2d {
namespace {
const GridPos kDirs[4] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
}

FTacticalGridLogic::FTacticalGridLogic() {
	setup_arena();
}

void FTacticalGridLogic::setup_flat(int width, int height) {
	width_ = width;
	height_ = height;
	elevations_.clear();
	geo_panels_.clear();
	for (int y = 0; y < height_; ++y) {
		for (int x = 0; x < width_; ++x) {
			elevations_[{x, y}] = 0;
		}
	}
}

void FTacticalGridLogic::setup_arena() {
	setup_flat(kWidth, kHeight);
	base_panel_ = {1, 14};

	for (int i = 0; i < 4; ++i) {
		elevations_[{4 + i, 12}] = 4 * (i + 1);
		elevations_[{4 + i, 11}] = 4 * (i + 1);
	}
	for (int z = 7; z <= 10; ++z) {
		for (int x = 7; x <= 10; ++x) {
			elevations_[{x, z}] = 16;
		}
	}
	for (int z = 3; z <= 5; ++z) {
		for (int x = 12; x <= 14; ++x) {
			elevations_[{x, z}] = 28;
		}
	}
	elevations_[{14, 2}] = 40;
	elevations_[{13, 2}] = 40;
	elevations_[{2, 3}] = 28;
	elevations_[{3, 3}] = 20;

	for (int z = 8; z <= 10; ++z) {
		for (int x = 2; x <= 4; ++x) {
			if (elevations_[{x, z}] == 0) {
				geo_panels_.push_back({{x, z}, "red", "ATK +50%"});
			}
		}
	}
	for (int z = 12; z <= 14; ++z) {
		for (int x = 11; x <= 13; ++x) {
			geo_panels_.push_back({{x, z}, "blue", "EXP +50%"});
		}
	}
}

void FTacticalGridLogic::set_elevation(GridPos pos, int value) {
	if (in_bounds(pos)) {
		elevations_[pos] = value;
	}
}

int FTacticalGridLogic::elevation_at(GridPos pos) const {
	auto it = elevations_.find(pos);
	return it == elevations_.end() ? 0 : it->second;
}

bool FTacticalGridLogic::in_bounds(GridPos pos) const {
	return pos.x >= 0 && pos.y >= 0 && pos.x < width_ && pos.y < height_;
}

bool FTacticalGridLogic::can_step(int from_h, int to_h, int jump_height, bool flying) {
	if (flying) {
		return true;
	}
	const int delta = to_h > from_h ? to_h - from_h : from_h - to_h;
	return delta <= jump_height;
}

bool FTacticalGridLogic::height_ok(int from_h, int to_h, int height_up, int height_down) {
	if (to_h >= from_h) {
		return (to_h - from_h) <= height_up;
	}
	return (from_h - to_h) <= height_down;
}

std::map<GridPos, ReachNode> FTacticalGridLogic::reachable(
	GridPos start,
	int move_range,
	int jump_height,
	bool flying,
	Team mover_team,
	const std::map<GridPos, Team>& occupants) const {
	std::map<GridPos, ReachNode> result;
	if (!in_bounds(start)) {
		return result;
	}
	std::queue<GridPos> q;
	q.push(start);
	result[start] = {0, start};
	while (!q.empty()) {
		const GridPos cur = q.front();
		q.pop();
		const int cost = result[cur].cost;
		if (cost >= move_range) {
			continue;
		}
		const int from_h = elevation_at(cur);
		for (const GridPos& d : kDirs) {
			const GridPos nxt = cur + d;
			if (!in_bounds(nxt) || result.count(nxt)) {
				continue;
			}
			if (!can_step(from_h, elevation_at(nxt), jump_height, flying)) {
				continue;
			}
			auto occ = occupants.find(nxt);
			if (occ != occupants.end() && occ->second != mover_team) {
				continue;
			}
			result[nxt] = {cost + 1, cur};
			q.push(nxt);
		}
	}
	return result;
}

std::vector<GridPos> FTacticalGridLogic::landing_tiles(
	const std::map<GridPos, ReachNode>& reach,
	const std::map<GridPos, Team>& occupants,
	GridPos start) const {
	std::vector<GridPos> tiles;
	for (const auto& kv : reach) {
		if (kv.first == start) {
			tiles.push_back(kv.first);
			continue;
		}
		if (occupants.count(kv.first)) {
			continue;
		}
		tiles.push_back(kv.first);
	}
	return tiles;
}

std::vector<GridPos> FTacticalGridLogic::reconstruct(
	const std::map<GridPos, ReachNode>& reach, GridPos start, GridPos goal) const {
	std::vector<GridPos> path;
	if (!reach.count(goal)) {
		return path;
	}
	GridPos cur = goal;
	int guard = 0;
	while (cur != start && guard < 256) {
		path.push_back(cur);
		cur = reach.at(cur).parent;
		++guard;
	}
	path.push_back(start);
	std::reverse(path.begin(), path.end());
	return path;
}

std::vector<GridPos> FTacticalGridLogic::tiles_in_range(
	GridPos origin, int range, const std::string& range_type, Facing facing) const {
	std::vector<GridPos> tiles;
	if (range_type == "self" || range <= 0) {
		if (in_bounds(origin)) {
			tiles.push_back(origin);
		}
		return tiles;
	}
	if (range_type == "line") {
		const GridPos step = facing_step(facing);
		for (int i = 1; i <= range; ++i) {
			const GridPos p{origin.x + step.x * i, origin.y + step.y * i};
			if (!in_bounds(p)) {
				break;
			}
			tiles.push_back(p);
		}
		return tiles;
	}
	for (int y = 0; y < height_; ++y) {
		for (int x = 0; x < width_; ++x) {
			const GridPos p{x, y};
			const int dist = manhattan(origin, p);
			if (dist >= 1 && dist <= range) {
				if (range_type == "fixed") {
					// Melee/fixed skills still allow any tile in manhattan range.
				}
				tiles.push_back(p);
			}
		}
	}
	return tiles;
}

GridPos FTacticalGridLogic::rotate_offset(int dx, int dz, Facing facing) {
	switch (facing) {
		case Facing::North:
			return {dx, dz};
		case Facing::East:
			return {dz, -dx};
		case Facing::South:
			return {-dx, -dz};
		case Facing::West:
			return {-dz, dx};
	}
	return {dx, dz};
}

Facing FTacticalGridLogic::facing_from_delta(GridPos from, GridPos to) {
	const int dx = to.x - from.x;
	const int dy = to.y - from.y;
	if (dx == 0 && dy == 0) {
		return Facing::South;
	}
	if (std::abs(dx) > std::abs(dy)) {
		return dx > 0 ? Facing::East : Facing::West;
	}
	return dy > 0 ? Facing::North : Facing::South;
}

GridPos FTacticalGridLogic::facing_step(Facing facing) {
	switch (facing) {
		case Facing::North:
			return {0, 1};
		case Facing::East:
			return {1, 0};
		case Facing::South:
			return {0, -1};
		case Facing::West:
			return {-1, 0};
	}
	return {0, -1};
}

std::vector<GridPos> FTacticalGridLogic::aoe_tiles_at(
	const FD5SkillData& skill, GridPos caster, GridPos target, Facing facing) const {
	std::vector<GridPos> tiles;
	if (skill.aoe_shape == "map_wide") {
		for (int y = 0; y < height_; ++y) {
			for (int x = 0; x < width_; ++x) {
				tiles.push_back({x, y});
			}
		}
		return tiles;
	}
	const bool around_self = skill.range_type == "self" || skill.aoe_shape == "self" ||
		skill.aoe_shape == "around_self_4" || skill.aoe_shape == "around_self_8";
	const GridPos origin = around_self ? caster : target;
	Facing use_facing = facing;
	if (!around_self && target != caster) {
		use_facing = facing_from_delta(caster, target);
	}
	if (skill.aoe_tiles.empty()) {
		if (in_bounds(origin)) {
			tiles.push_back(origin);
		}
		return tiles;
	}
	for (const auto& off : skill.aoe_tiles) {
		const GridPos rotated = rotate_offset(off.first, off.second, use_facing);
		const GridPos p{origin.x + rotated.x, origin.y + rotated.y};
		if (in_bounds(p)) {
			tiles.push_back(p);
		}
	}
	return tiles;
}

std::vector<GridPos> FTacticalGridLogic::throw_tiles(
	GridPos origin, int throw_range, const std::map<GridPos, bool>& occupied) const {
	std::vector<GridPos> tiles;
	for (const GridPos& d : kDirs) {
		for (int dist = 1; dist <= throw_range; ++dist) {
			const GridPos p{origin.x + d.x * dist, origin.y + d.y * dist};
			if (!in_bounds(p)) {
				break;
			}
			auto it = occupied.find(p);
			if (it != occupied.end() && it->second) {
				break;
			}
			tiles.push_back(p);
		}
	}
	return tiles;
}

std::vector<GridPos> FTacticalGridLogic::explosion_tiles(GridPos center, int radius) const {
	std::vector<GridPos> tiles;
	for (int y = center.y - radius; y <= center.y + radius; ++y) {
		for (int x = center.x - radius; x <= center.x + radius; ++x) {
			const GridPos p{x, y};
			if (in_bounds(p) && manhattan(center, p) <= radius) {
				tiles.push_back(p);
			}
		}
	}
	return tiles;
}

void FTacticalGridLogic::reroll_geo_colors() {
	static const char* kColors[] = {"red", "blue", "green", "yellow", "purple", "cyan"};
	static const char* kEffects[] = {"ATK +50%", "EXP +50%", "DEF +50%", "Heal 20%", "INVINCIBLE", "MOVE +1"};
	int i = 0;
	for (GeoPanel& panel : geo_panels_) {
		panel.color = kColors[i % 6];
		panel.effect = kEffects[i % 6];
		++i;
	}
}

bool FTacticalGridLogic::destroy_geo_symbol_at(GridPos pos) {
	for (auto it = geo_panels_.begin(); it != geo_panels_.end(); ++it) {
		if (it->pos == pos) {
			const std::string color = it->color;
			geo_panels_.erase(
				std::remove_if(geo_panels_.begin(), geo_panels_.end(),
					[&](const GeoPanel& p) { return p.color == color; }),
				geo_panels_.end());
			return true;
		}
	}
	return false;
}

}  // namespace hd2d
