extends RefCounted
## Shared walkable ground for pointer routes, keyboard movement and companions.
## Coordinates are world X/Z. District names never change the loaded scene.

const Layout := preload("res://village_layout.gd")
const Dressing := preload("res://village_dressing.gd")
const Boundary := preload("res://village_boundary.gd")
const BOUNDS := Layout.TOWN_BOUNDS
const NORTH_PATH := Layout.NORTH_PATH
const EAST_PATH := Layout.EAST_PATH
const CHAPEL_GROUNDS := Layout.CHAPEL_GROUNDS
const CELL := 0.4
var grid := AStarGrid2D.new()
var obstacles: Array[Rect2] = []

func _init() -> void:
	for i in 12:
		obstacles.append(Layout.footprint(i).grow(0.16))
	obstacles.append(Layout.CHAPEL_FOOTPRINT.grow(0.16))
	for obstacle in Dressing.obstacles():
		obstacles.append(obstacle.grow(0.08))
	for obstacle in Boundary.footprints():
		obstacles.append(obstacle)
	# Water and railings are blocked; all four walkers cross the deck corridor.
	obstacles.append(Rect2(41.2,EAST_PATH.position.y,7.6,Layout.BRIDGE_WALK.position.y-EAST_PATH.position.y))
	obstacles.append(Rect2(41.2,Layout.BRIDGE_WALK.end.y,7.6,EAST_PATH.end.y-Layout.BRIDGE_WALK.end.y))
	var all_bounds := BOUNDS.merge(NORTH_PATH).merge(EAST_PATH).merge(CHAPEL_GROUNDS)
	var first := Vector2i((all_bounds.position/CELL).floor())-Vector2i.ONE
	var last := Vector2i((all_bounds.end/CELL).ceil())+Vector2i.ONE
	grid.region = Rect2i(first,last-first+Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(grid.region.position.x, grid.region.end.x):
		for y in range(grid.region.position.y, grid.region.end.y):
			grid.set_point_solid(Vector2i(x, y), not can_walk(Vector2(x, y) * CELL))

func can_walk(point: Vector2) -> bool:
	if not BOUNDS.has_point(point) and not NORTH_PATH.has_point(point) and not EAST_PATH.has_point(point) and not CHAPEL_GROUNDS.has_point(point):
		return false
	for obstacle in obstacles:
		if obstacle.has_point(point):
			return false
	return true

func closest(point: Vector2) -> Vector2:
	if can_walk(point):
		return point
	var result := Vector2.INF
	for region in [BOUNDS, NORTH_PATH, EAST_PATH, CHAPEL_GROUNDS]:
		var candidate: Vector2 = point.clamp(region.position+Vector2.ONE*0.05, region.end-Vector2.ONE*0.05)
		if result == Vector2.INF or point.distance_squared_to(candidate) < point.distance_squared_to(result):
			result = candidate
	for pass_index in 4:
		for obstacle in obstacles:
			if not obstacle.has_point(result):
				continue
			var candidates := [Vector2(obstacle.position.x-0.08, result.y), Vector2(obstacle.end.x+0.08, result.y), Vector2(result.x, obstacle.position.y-0.08), Vector2(result.x, obstacle.end.y+0.08)]
			var best := Vector2.INF
			for candidate in candidates:
				if can_walk(candidate) and (best == Vector2.INF or candidate.distance_squared_to(result) < best.distance_squared_to(result)):
					best = candidate
			if best != Vector2.INF:
				result = best
	return result

func slide(from: Vector2, motion: Vector2) -> Vector2:
	var target := from + motion
	if can_walk(target):
		return target
	var horizontal := from + Vector2(motion.x, 0.0)
	if can_walk(horizontal):
		return horizontal
	var vertical := from + Vector2(0.0, motion.y)
	return vertical if can_walk(vertical) else from

func _cell(point: Vector2) -> Vector2i:
	var walkable := closest(point)
	var id := Vector2i((walkable / CELL).round())
	if grid.is_in_boundsv(id) and not grid.is_point_solid(id) and _segment_clear(walkable, Vector2(id)*CELL):
		return id
	for radius in range(1, 5):
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				var candidate := id + Vector2i(dx, dy)
				if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate) and _segment_clear(walkable, Vector2(candidate)*CELL):
					return candidate
	return Vector2i(0, 15)

func _segment_clear(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, int(ceil(from.distance_to(to)/0.08)))
	for i in range(steps+1):
		if not can_walk(from.lerp(to, float(i)/steps)):
			return false
	return true

func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path := grid.get_point_path(_cell(from), _cell(to))
	# Keep the visible starting grid point when skipping it would cut an obstacle
	# corner during a companion's mid-step replan.
	if path.size()>1 and _segment_clear(from, path[1]):
		path.remove_at(0)
	path.append(closest(to))
	return path
