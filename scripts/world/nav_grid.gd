class_name NavGrid
extends RefCounted
## Walkability for villagers. One cell per terrain cell: the sea and
## building footprints are solid, and steep ground costs more to cross.
## Paths come from Godot's native AStarGrid2D and are then smoothed with
## line-of-sight checks so villagers walk in straight lines where they can.

## Cells whose average height is below this are sea.
const MIN_LAND := 0.15
## Extra cost per unit of slope (height change per metre).
const SLOPE_COST := 3.0
## How far (in cells) to look for walkable ground near a blocked point.
const SNAP_SEARCH := 8
## How many path points ahead the smoother tries to skip to.
const SMOOTH_LOOKAHEAD := 16

var terrain: Terrain
var astar := AStarGrid2D.new()
## Goes up whenever walkability changes, so walkers know to re-plan.
var version := 0

var _blocked := {}   # Vector2i -> number of footprints covering the cell
var _blockers := {}  # key -> Array[Vector2i]


func _init(source: Terrain) -> void:
	terrain = source
	astar.region = Rect2i(0, 0, terrain.cells, terrain.cells)
	astar.cell_size = Vector2(terrain.cell_size, terrain.cell_size)
	var first_centre := -terrain.half_extent + terrain.cell_size * 0.5
	astar.offset = Vector2(first_centre, first_centre)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	refresh(astar.region)


## Recomputes walkability and cost for the cells in [param region].
func refresh(region: Rect2i) -> void:
	region = region.intersection(astar.region)
	for j: int in range(region.position.y, region.end.y):
		for i: int in range(region.position.x, region.end.x):
			var h00 := terrain.get_vertex_height(i, j)
			var h10 := terrain.get_vertex_height(i + 1, j)
			var h01 := terrain.get_vertex_height(i, j + 1)
			var h11 := terrain.get_vertex_height(i + 1, j + 1)
			var cell := Vector2i(i, j)
			var solid := (h00 + h10 + h01 + h11) * 0.25 < MIN_LAND or _blocked.has(cell)
			astar.set_point_solid(cell, solid)
			if not solid:
				var rise := maxf(maxf(h00, h10), maxf(h01, h11)) - minf(minf(h00, h10), minf(h01, h11))
				astar.set_point_weight_scale(cell, 1.0 + rise / terrain.cell_size * SLOPE_COST)
	version += 1


## Marks every cell that overlaps a world-space rectangle (x/z) as
## blocked, under [param key] so it can be unblocked later.
func block_rect(key: int, rect: Rect2) -> void:
	unblock(key)
	var covered: Array[Vector2i] = []
	var r := _cells_touching(rect)
	var cell_extent := Vector2(terrain.cell_size, terrain.cell_size)
	for j: int in range(r.position.y, r.end.y):
		for i: int in range(r.position.x, r.end.x):
			if rect.intersects(Rect2(_centre(Vector2i(i, j)) - cell_extent * 0.5, cell_extent)):
				var cell := Vector2i(i, j)
				covered.append(cell)
				_blocked[cell] = _blocked.get(cell, 0) + 1
	_blockers[key] = covered
	refresh(r)


func unblock(key: int) -> void:
	if not _blockers.has(key):
		return
	var cells: Array[Vector2i] = _blockers[key]
	_blockers.erase(key)
	for cell in cells:
		_blocked[cell] -= 1
		if _blocked[cell] <= 0:
			_blocked.erase(cell)
	for cell in cells:
		refresh(Rect2i(cell, Vector2i.ONE))


func cell_of(p: Vector3) -> Vector2i:
	return _cell_of_2d(Vector2(p.x, p.z))


func is_walkable(cell: Vector2i) -> bool:
	return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)


## The nearest walkable cell to [param cell], or (-1, -1) if none is close.
func nearest_walkable(cell: Vector2i) -> Vector2i:
	cell = cell.clamp(Vector2i.ZERO, astar.region.end - Vector2i.ONE)
	if is_walkable(cell):
		return cell
	for ring: int in range(1, SNAP_SEARCH + 1):
		for dj: int in range(-ring, ring + 1):
			for di: int in range(-ring, ring + 1):
				if absi(di) != ring and absi(dj) != ring:
					continue
				var c := cell + Vector2i(di, dj)
				if is_walkable(c):
					return c
	return Vector2i(-1, -1)


## A walkable route from [param from] to [param to] as world points. It
## ends exactly at [param to] when that can be reached; otherwise it goes as
## close as it can on walkable ground. Empty if there is no way at all.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var result := PackedVector3Array()
	var a := nearest_walkable(cell_of(from))
	var b := nearest_walkable(cell_of(to))
	if a.x < 0 or b.x < 0:
		return result
	var start := Vector2(from.x, from.z)
	var goal := Vector2(to.x, to.z)
	var goal_ok := b == cell_of(to)
	if goal_ok and line_clear(start, goal):
		result.append(_to_world(goal))
		return result
	var points := astar.get_point_path(a, b, true)
	if points.is_empty():
		return result
	var last := points.size() - 1
	if goal_ok and astar.get_point_position(b).is_equal_approx(points[last]):
		points[last] = goal
	var current := start
	var index := -1
	while index < last:
		var j := mini(last, index + SMOOTH_LOOKAHEAD)
		while j > index + 1 and not line_clear(current, points[j]):
			j -= 1
		current = points[j]
		result.append(_to_world(current))
		index = j
	return result


## True if a straight walk from [param a] to [param b] stays on walkable cells.
func line_clear(a: Vector2, b: Vector2) -> bool:
	var step := terrain.cell_size * 0.4
	var n := ceili(a.distance_to(b) / step)
	for k: int in range(1, n + 1):
		if not is_walkable(_cell_of_2d(a.lerp(b, float(k) / n))):
			return false
	return true


func _cell_of_2d(p: Vector2) -> Vector2i:
	return Vector2i(
		floori((p.x + terrain.half_extent) / terrain.cell_size),
		floori((p.y + terrain.half_extent) / terrain.cell_size))


func _centre(cell: Vector2i) -> Vector2:
	return astar.offset + Vector2(cell) * terrain.cell_size


func _cells_touching(rect: Rect2) -> Rect2i:
	var lo := _cell_of_2d(rect.position) - Vector2i.ONE
	var hi := _cell_of_2d(rect.end) + Vector2i(2, 2)
	return Rect2i(lo, hi - lo).intersection(astar.region)


func _to_world(p: Vector2) -> Vector3:
	return Vector3(p.x, terrain.height_at(p.x, p.y), p.y)
