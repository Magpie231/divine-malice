class_name SeaGrid
extends RefCounted
## The boats' chart (roadmap 55): which water is deep enough to sail, in
## cells of STEP terrain cells, and routes across it. Made by the terrain
## when first needed and thrown away when the land changes shape.

## Terrain cells per chart cell.
const STEP := 2
## Water must be at least this deep all over a cell to sail it (metres).
const DRAUGHT := 1.0
const SNAP_SEARCH := 10
const SMOOTH_LOOKAHEAD := 12

var terrain: Terrain
var astar := AStarGrid2D.new()
var size := 0
var cell := 4.0


func _init(source: Terrain) -> void:
	terrain = source
	size = ceili(float(terrain.cells) / STEP)
	cell = terrain.cell_size * STEP
	astar.region = Rect2i(0, 0, size, size)
	astar.cell_size = Vector2(cell, cell)
	astar.offset = Vector2(-terrain.half_extent + cell * 0.5, -terrain.half_extent + cell * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	# As _deep, for every cell at once, reading the heights directly.
	var h := terrain.heights
	var across := terrain.verts_per_side
	var last := across - 1
	for j: int in size:
		for i: int in size:
			var deep := true
			for dj: int in STEP + 1:
				var row := mini(j * STEP + dj, last) * across
				for di: int in STEP + 1:
					if h[row + mini(i * STEP + di, last)] > -DRAUGHT:
						deep = false
						break
				if not deep:
					break
			if not deep:
				astar.set_point_solid(Vector2i(i, j), true)


func _deep(ci: int, cj: int) -> bool:
	var last := terrain.verts_per_side - 1
	for dj: int in STEP + 1:
		for di: int in STEP + 1:
			var i := mini(ci * STEP + di, last)
			var j := mini(cj * STEP + dj, last)
			if terrain.get_vertex_height(i, j) > -DRAUGHT:
				return false
	return true


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + terrain.half_extent) / cell), floori((p.z + terrain.half_extent) / cell))


func is_sailable(c: Vector2i) -> bool:
	return astar.is_in_boundsv(c) and not astar.is_point_solid(c)


## The nearest open water to [param p], as a point at sea level, or
## Vector3.INF if there is none close.
func nearest_water(p: Vector3) -> Vector3:
	var c := cell_of(p).clamp(Vector2i.ZERO, Vector2i(size - 1, size - 1))
	var best := Vector2i(-1, -1)
	var best_d := INF
	for ring: int in SNAP_SEARCH + 1:
		for dj: int in range(-ring, ring + 1):
			for di: int in range(-ring, ring + 1):
				if absi(di) != ring and absi(dj) != ring:
					continue
				var n := c + Vector2i(di, dj)
				if is_sailable(n):
					var d := _centre(n).distance_squared_to(Vector2(p.x, p.z))
					if d < best_d:
						best_d = d
						best = n
		if best.x >= 0:
			break
	if best.x < 0:
		return Vector3.INF
	var at := _centre(best)
	return Vector3(at.x, 0.0, at.y)


## A route over open water from [param from] to [param to] (both at sea),
## as points at sea level; empty if there is none.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := cell_of(from)
	var b := cell_of(to)
	if not is_sailable(a):
		var w := nearest_water(from)
		if w == Vector3.INF:
			return out
		a = cell_of(w)
	if not is_sailable(b):
		var w := nearest_water(to)
		if w == Vector3.INF:
			return out
		b = cell_of(w)
	var points := astar.get_point_path(a, b)
	if points.is_empty():
		return out
	points[points.size() - 1] = _centre(b)
	var current := Vector2(from.x, from.z)
	var index := -1
	var last := points.size() - 1
	while index < last:
		var j := mini(last, index + SMOOTH_LOOKAHEAD)
		while j > index + 1 and not line_clear(current, points[j]):
			j -= 1
		current = points[j]
		out.append(Vector3(current.x, 0.0, current.y))
		index = j
	return out


func line_clear(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / (cell * 0.5))
	for k: int in range(1, steps + 1):
		var p := a.lerp(b, float(k) / steps)
		if not is_sailable(cell_of(Vector3(p.x, 0.0, p.y))):
			return false
	return true


func _centre(c: Vector2i) -> Vector2:
	return Vector2(-terrain.half_extent + (c.x + 0.5) * cell, -terrain.half_extent + (c.y + 0.5) * cell)
