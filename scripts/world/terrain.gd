class_name Terrain
extends Node3D
## The island. Owns the heightmap, builds the chunked render meshes and the
## physics collider, and answers height, normal and ray queries for the rest
## of the game. Units are metres; the island is centred on the origin and
## sea level is y = 0. Smaller islands lie offshore round it (roadmap 55):
## see [member islets] and [method landmass_at].

## The land changed shape within this world-space rectangle (x, z): see
## [method reshape] and LandShaper.
signal reshaped(region: Rect2)
## The ground's look was redrawn within this world-space rectangle (x, z):
## wear, paths, corruption, basalt or a new shape. The grass follows it.
signal ground_redrawn(region: Rect2)

## Corruption's colours on the plain ground (bible: mauve ash, purple-black scorch).
const CORRUPT_ASH := Color(0.55, 0.44, 0.53)
const CORRUPT_SCORCH := Color(0.16, 0.10, 0.18)
## Cooled lava on the plain ground (bible: basalt).
const BASALT := Color(0.11, 0.10, 0.11)
const CHUNK_CELLS := 32
const SEA_LEVEL := 0.0
const COLLISION_LAYER := 1

@export var cells: int = 384
@export var cell_size: float = 2.0
@export var map_seed: int = 1337
@export var plains_height: float = 4.0
@export var max_hill_height: float = 70.0
@export var sea_floor: float = -18.0

## Vertex heights, row-major: index = j * verts_per_side + i, where i runs
## along +X and j along +Z.
var heights := PackedFloat32Array()
## The next terrain made takes its island from here instead of generating
## one: a saved game's seed, heights and wear (see SaveGame).
static var pending_load: Dictionary = {}
## The seed the next new island is made from (-1: [member map_seed] as
## set, so the first island is always the same one). See [method new_island].
static var next_seed := -1
var verts_per_side: int = 0
var half_extent: float = 0.0
## The home island's radius in metres with one good god (its coast is
## ragged round it). It grows with the gods: see [method radius_for].
const HOME_RADIUS := 205.0
## This island's home radius: [constant HOME_RADIUS] grown for the number
## of good gods when it was made (roadmap 76), or as saved.
var home_radius := HOME_RADIUS
var _base_cells := 0
## The smaller islands offshore, as (x, z, radius), from the seed.
var islets: Array[Vector3] = []
var _landmass := PackedInt32Array()
var _landmass_dirty := true
var _landmass_total := 0
## Labelling the landmasses takes a pass over the whole map; callers that
## allow it make do with labels this old (milliseconds) while the coast
## moves (see landmass_at).
const COAST_LAG_MS := 1000
var _landmass_made := 0
## Land smaller than this many cells (a rock, a sandbar) isn't a landmass.
const MIN_LANDMASS_CELLS := 40
var _sea_grid: SeaGrid

var _chunks: Array[MeshInstance3D] = []
var _chunks_per_side: int = 0
## The ground's collider, one tile per drawn chunk (see _build_collider).
var _collider_tiles: Array[HeightMapShape3D] = []
## Must match MAX_CLOUD_SHADOWS in shaders/terrain.gdshader.
const MAX_CLOUD_SHADOWS := 16
var _material: Material = StandardMaterial3D.new()
var _frost := 0.0
## How worn the ground is at each vertex (0 to 1): bare earth around
## buildings. Shown by the textured ground only.
var wear := PackedFloat32Array()
## How trodden the ground is at each vertex (0 to 1): paths worn by feet.
## Grass grows back over paths nobody walks.
var paths := PackedFloat32Array()
var _variation_image: Image
## How corrupted the ground is at each vertex (0 to 1): the god's mark on
## the land (see Corruption). Drawn as mauve ash, then purple-black scorch.
var corruption := PackedFloat32Array()
var _corrupt := {}  # vertex index -> true, for every vertex with any corruption
## How much cooled lava covers the ground at each vertex (0 to 1): black
## basalt where a volcano's lava ran. It stays.
var basalt := PackedFloat32Array()
var _corrupt_shown := {}  # vertex index -> the value last drawn
var _dirty_chunks := {}  # chunk index -> true, waiting to be redrawn
var _redraw_timer := 0.0
var _regrow_timer := 0.0
var _regrow_chunk := 0
var _tint_noise := FastNoiseLite.new()
const SPREAD_NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
var _shore_points := PackedVector3Array()
var _nav: NavGrid
## While the land is held (see hold), what catching up its changes need
## waits: the vertices changed so far, as (i0, j0) to (i1, j1) inclusive.
var _hold := 0
var _held := Rect2i()
var _held_any := false
## Changes of the land above this height (metres), before and after, leave
## the coast as it was: the landmasses, the boats' chart and the shore.
const COAST_HEIGHT := 2.0
var _height_image: Image
var _height_texture: ImageTexture
## Chunks to redraw soon because the land under them moved.
var _reshaped_chunks := {}
## How long a frame may spend redrawing land that moved (milliseconds),
## after the first chunk.
const RESHAPE_REDRAW_MS := 4.0
var _grid_index_cache := {}  # Vector2i(w, d) -> PackedInt32Array


func _ready() -> void:
	var saved := pending_load
	pending_load = {}
	if heights.is_empty() and not saved.is_empty():
		# Loading a saved game: the island as it was left, dug and flattened.
		map_seed = saved.seed
		# The size of the saved island (smaller before the islets came).
		var side := int(round(sqrt(float(saved.heights.size()))))
		cells = int(saved.get("cells", side - 1))
		home_radius = float(saved.get("home_radius", HOME_RADIUS))
		verts_per_side = cells + 1
		half_extent = cells * cell_size * 0.5
		heights = saved.heights
		wear = saved.wear
		if saved.has("paths"):
			paths = saved.paths
		if saved.has("corruption"):
			corruption = saved.corruption
		if saved.has("basalt"):
			basalt = saved.basalt
		islets.clear()
		if half_extent > home_radius * 1.5:
			islets = islet_layout()
	if heights.is_empty() and next_seed >= 0:
		map_seed = next_seed
		next_seed = -1
	if heights.is_empty():
		generate()
	build()


## The next terrain made is a fresh island, not the one before: for "A new
## island" and Enter on the verdict. A loaded game keeps its own seed.
static func new_island() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	next_seed = rng.randi_range(0, 0x7FFFFFFF)


## The home island's radius for [param gods] good gods: 15% more for each
## after the first (roadmap 76).
static func radius_for(gods: int) -> float:
	return HOME_RADIUS * (1.0 + Balance.ISLAND_GROWTH_PER_GOD * maxi(gods - 1, 0))


## How much bigger the map was made than the scene asked for, by area
## (1 unless it grew for the gods): what scattering over the whole map is
## scaled by, so the woods stay as thick.
func map_scale() -> float:
	return pow(float(cells) / _base_cells, 2.0) if _base_cells > 0 else 1.0


## How much more land this island has than the one-god island, by area:
## what wild things and props are scaled by.
func area_scale() -> float:
	return pow(home_radius / HOME_RADIUS, 2.0)


## Grows a full-sized world for [member IslandRules.good_gods]: the home
## island's radius, and the map round it so the channel and the islets
## still fit. A small world (tests) is left as it is.
func _size_for_gods() -> void:
	if cells * cell_size * 0.5 <= HOME_RADIUS * 1.5:
		return
	home_radius = radius_for(IslandRules.good_gods)
	_base_cells = cells
	var needed := home_radius * 1.18 + Balance.ISLET_MAX_REACH
	cells = maxi(cells, ceili(needed * 2.0 / cell_size / 2.0) * 2)


## Fills [member heights] with a procedural island for [member map_seed].
func generate() -> void:
	_size_for_gods()
	verts_per_side = cells + 1
	half_extent = cells * cell_size * 0.5
	heights.resize(verts_per_side * verts_per_side)

	var hills := FastNoiseLite.new()
	hills.seed = map_seed
	hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	hills.fractal_type = FastNoiseLite.FRACTAL_FBM
	hills.fractal_octaves = 5
	hills.frequency = 0.0035
	var coast := FastNoiseLite.new()
	coast.seed = map_seed + 101
	coast.fractal_octaves = 3
	coast.frequency = 0.006
	var plains := FastNoiseLite.new()
	plains.seed = map_seed + 202
	plains.frequency = 0.012

	# The home island keeps its size in a bigger sea; a small world (tests)
	# is all island, as before.
	var island_radius := minf(home_radius, half_extent * 0.8)
	islets.clear()
	if half_extent > home_radius * 1.5:
		islets = islet_layout()
	for j: int in verts_per_side:
		for i: int in verts_per_side:
			var x := i * cell_size - half_extent
			var z := j * cell_size - half_extent
			# 0 at and beyond the coast, rising to 1 in the middle, with a
			# ragged shoreline from the coast noise.
			var r := Vector2(x, z).length() / island_radius + coast.get_noise_2d(x, z) * 0.3
			var inland := clampf(1.0 - r, 0.0, 1.0)
			var shore := smoothstep(0.0, 0.22, inland)
			var h := lerpf(sea_floor, plains_height + plains.get_noise_2d(x, z) * 2.5, shore)
			var hill := maxf(hills.get_noise_2d(x, z) + 0.05, 0.0)
			h += pow(hill, 1.5) * max_hill_height * smoothstep(0.12, 0.5, inland)
			for islet: Vector3 in islets:
				var d := Vector2(x - islet.x, z - islet.y).length()
				if d > islet.z * 1.5:
					continue
				var ri := d / islet.z + coast.get_noise_2d(x * 1.7, z * 1.7) * 0.28
				var land := clampf(1.0 - ri, 0.0, 1.0)
				var hi := lerpf(sea_floor, plains_height * 0.8 + plains.get_noise_2d(x, z) * 2.0, smoothstep(0.0, 0.3, land))
				hi += pow(maxf(hills.get_noise_2d(x * 1.4, z * 1.4) + 0.15, 0.0), 1.4) * 24.0 * smoothstep(0.2, 0.7, land)
				h = maxf(h, hi)
			heights[j * verts_per_side + i] = h


## Where the offshore islands lie for this seed, as (x, z, radius): three
## or four of them round the home island (one more for each good god after
## the first), a channel of 50 to 70 m off its nominal coast, each 30 to
## 55 m in radius, clear of each other and the map's edge.
func islet_layout() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed + 777
	var count := rng.randi_range(3, 4) + roundi((home_radius / HOME_RADIUS - 1.0) / Balance.ISLAND_GROWTH_PER_GOD)
	var start := rng.randf() * TAU
	var extent := cells * cell_size * 0.5
	for k: int in count:
		var radius := rng.randf_range(30.0, 55.0)
		var angle := start + k * TAU / count + rng.randf_range(-0.35, 0.35)
		var reach := home_radius * 1.18 + rng.randf_range(15.0, 35.0) + radius
		reach = minf(reach, extent - radius - 15.0)
		out.append(Vector3(cos(angle) * reach, sin(angle) * reach, radius))
	return out


## Which piece of land [param x], [param z] stands on: 0 for the home
## island (or whatever land holds the middle), other numbers for the rest,
## -1 for the sea. Worked out again when the land changes shape.
## [param lag_ok]: labels up to COAST_LAG_MS old will do while the coast
## moves (for callers asking every step, such as a villager deciding whether
## to wait for a boat), rather than labelling the whole map again.
func landmass_at(x: float, z: float, lag_ok := false) -> int:
	if _landmass_stale(lag_ok):
		_label_landmasses()
	var i := clampi(floori((x + half_extent) / cell_size), 0, cells - 1)
	var j := clampi(floori((z + half_extent) / cell_size), 0, cells - 1)
	return _landmass[j * cells + i]


## How many separate pieces of land there are ([param lag_ok]: see
## [method landmass_at]).
func landmass_count(lag_ok := false) -> int:
	if _landmass_stale(lag_ok):
		_label_landmasses()
	return _landmass_total


## How many cells (each [member cell_size] square) the landmass
## [param mass] covers.
func landmass_cells(mass: int) -> int:
	if _landmass_dirty or _landmass.size() != cells * cells:
		_label_landmasses()
	if mass < 0:
		return 0
	var n := 0
	for c in _landmass:
		if c == mass:
			n += 1
	return n


## The vertices of the landmass [param mass], and of the shallows round it
## out to [param margin] vertices: everything the Drowning takes down.
func landmass_vertices(mass: int, margin := 2) -> PackedInt32Array:
	if _landmass_dirty or _landmass.size() != cells * cells:
		_label_landmasses()
	var mark := PackedByteArray()
	mark.resize(verts_per_side * verts_per_side)
	for c: int in cells * cells:
		if _landmass[c] != mass:
			continue
		var ci := c % cells
		var cj := c / cells
		for j: int in range(maxi(cj - margin, 0), mini(cj + 1 + margin, cells) + 1):
			for i: int in range(maxi(ci - margin, 0), mini(ci + 1 + margin, cells) + 1):
				mark[j * verts_per_side + i] = 1
	var out := PackedInt32Array()
	for k: int in mark.size():
		if mark[k] == 1:
			out.append(k)
	return out


## Sets the heights of the vertices [param indices] to [param values] (one
## each) at once, and everything that depends on them catches up. For the
## miracles that move a whole island (see LandShaper.move).
func set_vertex_heights(indices: PackedInt32Array, values: PackedFloat32Array) -> void:
	if indices.is_empty():
		return
	var i0 := verts_per_side
	var j0 := verts_per_side
	var i1 := -1
	var j1 := -1
	var coast := false
	for n: int in indices.size():
		var k := indices[n]
		var was := heights[k]
		heights[k] = maxf(values[n], sea_floor)
		if minf(was, heights[k]) < COAST_HEIGHT:
			coast = true
		var i := k % verts_per_side
		var j := k / verts_per_side
		i0 = mini(i0, i)
		i1 = maxi(i1, i)
		j0 = mini(j0, j)
		j1 = maxi(j1, j)
	_heights_changed(i0, i1, j0, j1, false, coast)


## Keeps the cooled lava at each of the vertices [param indices] at or
## under [param caps] (one each): a raised island's black rock weathering
## to sand and green.
func cap_basalt(indices: PackedInt32Array, caps: PackedFloat32Array) -> void:
	if basalt.is_empty():
		return
	for n: int in indices.size():
		var k := indices[n]
		var was := basalt[k]
		if was <= caps[n] + 0.001:
			continue
		basalt[k] = maxf(caps[n], 0.0)
		if was - basalt[k] > 0.02 or basalt[k] <= 0.0:
			_mark_vertex_dirty(k % verts_per_side, k / verts_per_side)


## Lays cooled lava at each of the vertices [param indices], at least
## [param amounts] (one each): a raised island's raw new rock.
func set_basalt(indices: PackedInt32Array, amounts: PackedFloat32Array) -> void:
	if basalt.is_empty():
		return
	for n: int in indices.size():
		var k := indices[n]
		if amounts[n] > basalt[k] + 0.02:
			basalt[k] = minf(amounts[n], 1.0)
			_mark_vertex_dirty(k % verts_per_side, k / verts_per_side)


func _landmass_stale(lag_ok: bool) -> bool:
	if _landmass.size() != cells * cells:
		return true
	if not _landmass_dirty:
		return false
	return not lag_ok or Time.get_ticks_msec() - _landmass_made >= COAST_LAG_MS


func _label_landmasses() -> void:
	_landmass_dirty = false
	_landmass_made = Time.get_ticks_msec()
	var total := cells * cells
	_landmass.resize(total)
	_landmass.fill(-2)
	var land := PackedByteArray()
	land.resize(total)
	var floor_sum := NavGrid.MIN_LAND * 4.0  # The four corners' mean, times four.
	for j: int in cells:
		var k := j * verts_per_side
		var c := j * cells
		for i: int in cells:
			land[c + i] = 1 if heights[k + i] + heights[k + i + 1] + heights[k + i + verts_per_side] + heights[k + i + verts_per_side + 1] >= floor_sum else 0
	# The land under the middle of the map is always 0: it is seeded first.
	var next := 0
	var centre := (cells / 2) * cells + cells / 2
	var stack := PackedInt32Array()
	stack.resize(total)
	var members := PackedInt32Array()
	members.resize(total)
	for n: int in total + 1:
		var seed_cell := centre if n == 0 else n - 1
		if land[seed_cell] == 0 or _landmass[seed_cell] != -2:
			continue
		_landmass[seed_cell] = next
		stack[0] = seed_cell
		var top := 1
		var count := 0
		while top > 0:
			top -= 1
			var c := stack[top]
			members[count] = c
			count += 1
			var ci := c % cells
			if ci > 0 and land[c - 1] == 1 and _landmass[c - 1] == -2:
				_landmass[c - 1] = next
				stack[top] = c - 1
				top += 1
			if ci < cells - 1 and land[c + 1] == 1 and _landmass[c + 1] == -2:
				_landmass[c + 1] = next
				stack[top] = c + 1
				top += 1
			if c >= cells and land[c - cells] == 1 and _landmass[c - cells] == -2:
				_landmass[c - cells] = next
				stack[top] = c - cells
				top += 1
			if c < total - cells and land[c + cells] == 1 and _landmass[c + cells] == -2:
				_landmass[c + cells] = next
				stack[top] = c + cells
				top += 1
		if count < MIN_LANDMASS_CELLS and next > 0:
			for m: int in count:
				_landmass[members[m]] = -3  # A rock or a sandbar: nobody sails for it.
			continue
		next += 1
	_landmass_total = next
	for c: int in total:
		if _landmass[c] < -1:
			_landmass[c] = -1


## The boats' chart of the sea (see SeaGrid), made when first needed and
## made again when the land changes shape.
func sea_grid() -> SeaGrid:
	if _sea_grid == null:
		_sea_grid = SeaGrid.new(self)
	return _sea_grid


## The point on the water's edge of landmass [param mass] nearest to
## [param from], or Vector3.INF if it has no shore.
func shore_of(mass: int, from: Vector3) -> Vector3:
	if _shore_points.is_empty():
		_find_shore_points()
	var best := Vector3.INF
	var best_d := INF
	for p in _shore_points:
		var d := Vector2(p.x - from.x, p.z - from.z).length_squared()
		if d < best_d and _mass_near(p) == mass:
			best_d = d
			best = p
	return best


## The landmass a shore point belongs to: its own cell's, or a neighbour's
## if its cell is mostly water.
func _mass_near(p: Vector3) -> int:
	for o: Vector2 in [Vector2.ZERO, Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		var m := landmass_at(p.x + o.x * cell_size * 0.6, p.z + o.y * cell_size * 0.6)
		if m >= 0:
			return m
	return -1


## A point a few steps up the beach from [param p] (a shore point), where
## someone can stand dry.
func inland_of(p: Vector3, step := 2.5) -> Vector3:
	var best := p
	best.y = height_at(p.x, p.z)
	for k: int in 8:
		var a := k * TAU / 8.0
		var q := p + Vector3(cos(a), 0.0, sin(a)) * step
		q.y = height_at(q.x, q.z)
		if q.y > best.y:
			best = q
	return best


## Builds render meshes and the collider from [member heights].
func build() -> void:
	_tint_noise.seed = map_seed + 303
	_tint_noise.frequency = 0.03
	if wear.size() != heights.size():
		wear.resize(heights.size())
		wear.fill(0.0)
	if paths.size() != heights.size():
		paths.resize(heights.size())
		paths.fill(0.0)
	if corruption.size() != heights.size():
		corruption.resize(heights.size())
		corruption.fill(0.0)
	if basalt.size() != heights.size():
		basalt.resize(heights.size())
		basalt.fill(0.0)
	_corrupt.clear()
	_corrupt_shown.clear()
	for k: int in corruption.size():
		if corruption[k] > 0.0:
			_corrupt[k] = true
			_corrupt_shown[k] = corruption[k]
	var textured := _textured_material()
	if textured:
		_material = textured
	else:
		var plain := _material as StandardMaterial3D
		if plain == null:
			plain = StandardMaterial3D.new()
			_material = plain
		plain.vertex_color_use_as_albedo = true
		plain.vertex_color_is_srgb = true
		plain.roughness = 0.95
	for chunk in _chunks:
		chunk.queue_free()
	_chunks.clear()
	_chunks_per_side = ceili(float(cells) / CHUNK_CELLS)
	for cz: int in _chunks_per_side:
		for cx: int in _chunks_per_side:
			var chunk := MeshInstance3D.new()
			chunk.name = "Chunk_%d_%d" % [cx, cz]
			chunk.material_override = _material
			add_child(chunk)
			_chunks.append(chunk)
			_rebuild_chunk(cx, cz)
	_build_collider()


## Walkability and pathfinding over this terrain, created on first use.
func nav() -> NavGrid:
	if _nav == null:
		_nav = NavGrid.new(self)
	return _nav


func get_vertex_height(i: int, j: int) -> float:
	i = clampi(i, 0, verts_per_side - 1)
	j = clampi(j, 0, verts_per_side - 1)
	return heights[j * verts_per_side + i]


func vertex_position(i: int, j: int) -> Vector3:
	return Vector3(i * cell_size - half_extent, get_vertex_height(i, j), j * cell_size - half_extent)


## Ground height at a world position (bilinear). Off the map it is the sea floor.
func height_at(x: float, z: float) -> float:
	var gx := (x + half_extent) / cell_size
	var gz := (z + half_extent) / cell_size
	if gx < 0.0 or gz < 0.0 or gx > cells or gz > cells:
		return sea_floor
	var i := mini(int(gx), cells - 1)
	var j := mini(int(gz), cells - 1)
	var fx := gx - i
	var fz := gz - j
	var h00 := get_vertex_height(i, j)
	var h10 := get_vertex_height(i + 1, j)
	var h01 := get_vertex_height(i, j + 1)
	var h11 := get_vertex_height(i + 1, j + 1)
	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


func normal_at(x: float, z: float) -> Vector3:
	var e := cell_size
	var dx := height_at(x + e, z) - height_at(x - e, z)
	var dz := height_at(x, z + e) - height_at(x, z - e)
	return Vector3(-dx, 2.0 * e, -dz).normalized()


func is_inside(x: float, z: float) -> bool:
	return absf(x) <= half_extent and absf(z) <= half_extent


## Marches a ray against the heightmap. Returns {position, normal} or an
## empty dictionary if the ray never reaches the ground.
func raycast(origin: Vector3, direction: Vector3, max_distance := 4000.0) -> Dictionary:
	var dir := direction.normalized()
	var min_step := cell_size * 0.25
	var prev_t := 0.0
	var above := origin.y - height_at(origin.x, origin.z)
	if above <= 0.0:
		return {"position": origin, "normal": normal_at(origin.x, origin.z)}
	var t := 0.0
	while t < max_distance:
		t += clampf(above * 0.4, min_step, 25.0)
		var p := origin + dir * t
		above = p.y - height_at(p.x, p.z)
		if above <= 0.0:
			# Refine between the last point above ground and this one.
			var lo := prev_t
			var hi := t
			for _k: int in 16:
				var mid := (lo + hi) * 0.5
				var m := origin + dir * mid
				if m.y - height_at(m.x, m.z) > 0.0:
					lo = mid
				else:
					hi = mid
			var hit := origin + dir * hi
			return {"position": hit, "normal": normal_at(hit.x, hit.z)}
		prev_t = t
		# Rays heading up and away from everything can stop early.
		if dir.y >= 0.0 and p.y > max_hill_height + 50.0:
			break
	return {}


## True if (x, z) is land within [param radius] metres of the sea.
func is_near_water(x: float, z: float, radius: float) -> bool:
	for k: int in 8:
		var a := k * TAU / 8.0
		if height_at(x + cos(a) * radius, z + sin(a) * radius) < -0.3:
			return true
	return false


## True if [param point] is low ground right by the sea (good for fishing).
func is_shore(point: Vector3) -> bool:
	var h := height_at(point.x, point.z)
	return h < 2.5 and is_near_water(point.x, point.z, 8.0)


## The nearest spot on the water's edge to [param from], or Vector3.INF.
func nearest_shore(from: Vector3, max_distance: float) -> Vector3:
	if _shore_points.is_empty():
		_find_shore_points()
	var best := Vector3.INF
	var best_d := max_distance
	for p in _shore_points:
		var d := Vector2(p.x - from.x, p.z - from.z).length()
		if d < best_d:
			best_d = d
			best = p
	return best


## Levels the ground around [param center] to [param height] within
## [param radius] metres, blending back into the land over [param margin].
## Ground inside any of the [param keep] rectangles (x/z) is left as it is.
## Rebuilds the affected meshes and the collider.
func flatten(center: Vector3, radius: float, height: float, margin := 6.0, keep: Array[Rect2] = []) -> void:
	var reach := radius + margin
	var i0 := clampi(floori((center.x - reach + half_extent) / cell_size), 0, cells)
	var i1 := clampi(ceili((center.x + reach + half_extent) / cell_size), 0, cells)
	var j0 := clampi(floori((center.z - reach + half_extent) / cell_size), 0, cells)
	var j1 := clampi(ceili((center.z + reach + half_extent) / cell_size), 0, cells)
	var coast := false
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p := vertex_position(i, j)
			var d := Vector2(p.x - center.x, p.z - center.z).length()
			var w := 1.0 - smoothstep(radius, reach, d)
			for rect in keep:
				if rect.has_point(Vector2(p.x, p.z)):
					w = 0.0
					break
			if w > 0.0:
				var k := j * verts_per_side + i
				heights[k] = lerpf(p.y, height, w)
				if minf(p.y, heights[k]) < COAST_HEIGHT:
					coast = true
	_heights_changed(i0, i1, j0, j1, true, coast)


## Raises the ground within [param radius] of [param center] by up to
## [param rise] metres at the centre (lowers it, if negative), easing to
## nothing at the edge. The ground never sinks below the sea floor.
## Returns the vertices touched. The land is low resolution (one height
## every [member cell_size] metres), so shapes narrower than a few cells
## come out blunt.
func reshape(center: Vector3, radius: float, rise: float) -> Rect2i:
	var i0 := clampi(floori((center.x - radius + half_extent) / cell_size), 0, cells)
	var i1 := clampi(ceili((center.x + radius + half_extent) / cell_size), 0, cells)
	var j0 := clampi(floori((center.z - radius + half_extent) / cell_size), 0, cells)
	var j1 := clampi(ceili((center.z + radius + half_extent) / cell_size), 0, cells)
	var coast := false
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p := vertex_position(i, j)
			var d := Vector2(p.x - center.x, p.z - center.z).length()
			if d >= radius:
				continue
			var k := j * verts_per_side + i
			heights[k] = maxf(p.y + rise * 0.5 * (1.0 + cos(PI * d / radius)), sea_floor)
			if minf(p.y, heights[k]) < COAST_HEIGHT:
				coast = true
	_heights_changed(i0, i1, j0, j1, false, coast)
	return Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1)


## Everything that depends on the heights between vertices
## ([param i0], [param j0]) and ([param i1], [param j1]) catches up: the
## paths, the shore, the collider, the water's view of the sea bed and the
## drawn ground ([param now]: redrawn at once, otherwise over the next few
## frames). [param coast]: the change may have moved the coast (see
## [constant COAST_HEIGHT]). While the land is held, all but the drawn
## ground waits for [method release].
func _heights_changed(i0: int, i1: int, j0: int, j1: int, now: bool, coast := true) -> void:
	if coast:
		_shore_points.clear()
		_landmass_dirty = true
		_sea_grid = null
	if not _chunks.is_empty():
		# Normals depend on neighbouring heights, so take one vertex extra each way.
		var c0 := Vector2i(maxi(i0 - 1, 0) / CHUNK_CELLS, maxi(j0 - 1, 0) / CHUNK_CELLS)
		var c1 := Vector2i(mini((i1 + 1) / CHUNK_CELLS, _chunks_per_side - 1), mini((j1 + 1) / CHUNK_CELLS, _chunks_per_side - 1))
		for cz: int in range(c0.y, c1.y + 1):
			for cx: int in range(c0.x, c1.x + 1):
				if now:
					_rebuild_chunk(cx, cz)
				else:
					_reshaped_chunks[cz * _chunks_per_side + cx] = true
	var changed := Rect2i(i0, j0, i1 - i0, j1 - j0)
	if _hold > 0:
		_held = _held.merge(changed) if _held_any else changed
		_held_any = true
		return
	_catch_up(changed)


## Holds back the catching up after changes of the land (the paths, the
## collider, the water's view of the sea bed, the grass) until
## [method release], so that many changes in one step (an earthquake's
## dozens of shapings) cost one. Holds nest.
func hold() -> void:
	_hold += 1


func release() -> void:
	_hold = maxi(_hold - 1, 0)
	if _hold == 0 and _held_any:
		_held_any = false
		_catch_up(_held)


## [param changed]: the vertices changed, (i0, j0) to (i1, j1) inclusive.
func _catch_up(changed: Rect2i) -> void:
	var i0 := changed.position.x
	var j0 := changed.position.y
	var i1 := changed.end.x
	var j1 := changed.end.y
	if _nav:
		_nav.refresh(Rect2i(i0 - 1, j0 - 1, i1 - i0 + 2, j1 - j0 + 2))
	if _chunks.is_empty():
		return
	_update_collider(i0, i1, j0, j1)
	if _height_texture:
		_height_image.set_data(verts_per_side, verts_per_side, false, Image.FORMAT_RF, heights.to_byte_array())
		_height_texture.update(_height_image)
	var corner := vertex_position(i0, j0)
	reshaped.emit(Rect2(corner.x, corner.z, (i1 - i0) * cell_size, (j1 - j0) * cell_size))


func _find_shore_points() -> void:
	var stride := 2
	for j: int in range(0, verts_per_side, stride):
		for i: int in range(0, verts_per_side, stride):
			var p := vertex_position(i, j)
			if p.y > 0.3 and p.y < 1.5 and is_near_water(p.x, p.z, 4.0):
				_shore_points.append(p)


## The heightmap as a single-channel float texture (used by the water shader).
## Kept up to date when the land changes shape.
func make_height_texture() -> ImageTexture:
	if _height_texture == null:
		_height_image = Image.create_from_data(verts_per_side, verts_per_side, false, Image.FORMAT_RF, heights.to_byte_array())
		_height_texture = ImageTexture.create_from_image(_height_image)
	return _height_texture


func _rebuild_chunk(cx: int, cz: int) -> void:
	var i0 := cx * CHUNK_CELLS
	var j0 := cz * CHUNK_CELLS
	var side := CHUNK_CELLS * cell_size
	ground_redrawn.emit(Rect2(i0 * cell_size - half_extent, j0 * cell_size - half_extent, side, side))
	var w := mini(i0 + CHUNK_CELLS, cells) - i0 + 1
	var d := mini(j0 + CHUNK_CELLS, cells) - j0 + 1
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()  # x: corruption, y: basalt, for the shader
	var uv2s := PackedVector2Array()  # x: how trodden into a path
	positions.resize(w * d)
	uv2s.resize(w * d)
	normals.resize(w * d)
	colors.resize(w * d)
	uvs.resize(w * d)
	for j: int in d:
		for i: int in w:
			var k := j * w + i
			var p := vertex_position(i0 + i, j0 + j)
			var n := _grid_normal(i0 + i, j0 + j)
			positions[k] = p
			normals[k] = n
			var c := _ground_color(p, n)
			var k_all := (j0 + j) * verts_per_side + i0 + i
			c.a = maxf(wear[k_all], smoothstep(0.12, 0.85, paths[k_all]) * 0.85)
			var rot := corruption[k_all]
			if rot > 0.0:
				# The plain (untextured) ground shows it in its vertex colour.
				var tint := CORRUPT_ASH.lerp(CORRUPT_SCORCH, smoothstep(0.45, 0.9, rot))
				c = Color(c.r, c.g, c.b).lerp(tint, smoothstep(0.05, 0.4, rot) * 0.85)
				c.a = maxf(wear[k_all], smoothstep(0.12, 0.85, paths[k_all]) * 0.85)
			var rock := basalt[k_all]
			if rock > 0.0:
				var worn := c.a
				c = Color(c.r, c.g, c.b).lerp(BASALT, smoothstep(0.1, 0.6, rock) * 0.9)
				c.a = worn
			uvs[k] = Vector2(rot, rock)
			uv2s[k] = Vector2(paths[k_all], 0.0)
			colors[k] = c
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = _grid_indices(w, d)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_chunks[cz * _chunks_per_side + cx].mesh = mesh


## The triangles of a chunk [param w] by [param d] vertices, the same for
## every chunk of that size, so made once.
func _grid_indices(w: int, d: int) -> PackedInt32Array:
	var key := Vector2i(w, d)
	if _grid_index_cache.has(key):
		return _grid_index_cache[key]
	var indices := PackedInt32Array()
	indices.resize((w - 1) * (d - 1) * 6)
	var n_idx := 0
	for j: int in d - 1:
		for i: int in w - 1:
			var a := j * w + i
			var b := a + 1
			var c := a + w
			var e := c + 1
			# Clockwise when seen from above (Godot's front-face winding).
			indices[n_idx] = a
			indices[n_idx + 1] = b
			indices[n_idx + 2] = c
			indices[n_idx + 3] = b
			indices[n_idx + 4] = e
			indices[n_idx + 5] = c
			n_idx += 6
	_grid_index_cache[key] = indices
	return indices


## A footstep (every metre and a half or so) at [param at]: the ground
## there is trodden a little more. Busy routes wear into bare-earth paths.
func tread(at: Vector3, amount := Balance.PATH_TREAD) -> void:
	if paths.is_empty():
		return
	var i := clampi(roundi((at.x + half_extent) / cell_size), 0, cells)
	var j := clampi(roundi((at.z + half_extent) / cell_size), 0, cells)
	var k := j * verts_per_side + i
	var before := paths[k]
	paths[k] = minf(1.0, before + amount)
	for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var ii := i + o.x
		var jj := j + o.y
		if ii >= 0 and jj >= 0 and ii <= cells and jj <= cells:
			var kk := jj * verts_per_side + ii
			paths[kk] = minf(1.0, paths[kk] + amount * 0.25)
	# Only redraw when the path would look different.
	if floori(before * 8.0) != floori(paths[k] * 8.0) and not _chunks.is_empty():
		_dirty_chunks[mini(j / CHUNK_CELLS, _chunks_per_side - 1) * _chunks_per_side + mini(i / CHUNK_CELLS, _chunks_per_side - 1)] = true


## A path already worn from [param from] to [param to] (a village's first
## routes, before anyone has walked them): trodden to [param amount] along
## a gentle bend, fading at its sides. Feet keep it; grass takes it back
## if nobody does.
func lay_path(from: Vector3, to: Vector3, amount := 0.9) -> void:
	if paths.is_empty():
		return
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var length := flat.length()
	if length < 1.0:
		return
	# A bend to one side or the other, the same for the same two ends.
	var side := Vector2(-flat.y, flat.x) / length
	var lean := (fposmod(from.x * 12.9898 + from.z * 78.233 + to.x * 37.719 + to.z * 4.581, 2.0) - 1.0) * 0.14
	var mid := Vector2(from.x + to.x, from.z + to.z) * 0.5 + side * length * lean
	var steps := ceili(length / (cell_size * 0.5))
	var touched := Rect2i(Vector2i(cells, cells), Vector2i.ZERO)
	for n: int in steps + 1:
		var t := float(n) / steps
		var a := Vector2(from.x, from.z).lerp(mid, t)
		var b := mid.lerp(Vector2(to.x, to.z), t)
		var at := a.lerp(b, t)
		var i := clampi(roundi((at.x + half_extent) / cell_size), 0, cells)
		var j := clampi(roundi((at.y + half_extent) / cell_size), 0, cells)
		for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ii := i + o.x
			var jj := j + o.y
			if ii < 0 or jj < 0 or ii > cells or jj > cells:
				continue
			var kk := jj * verts_per_side + ii
			paths[kk] = maxf(paths[kk], amount * (1.0 if o == Vector2i.ZERO else 0.45))
		touched = touched.merge(Rect2i(i - 1, j - 1, 3, 3)) if touched.size != Vector2i.ZERO else Rect2i(i - 1, j - 1, 3, 3)
	if _chunks.is_empty():
		return
	for cz: int in range(maxi(touched.position.y, 0) / CHUNK_CELLS, mini(touched.end.y, cells) / CHUNK_CELLS + 1):
		for cx: int in range(maxi(touched.position.x, 0) / CHUNK_CELLS, mini(touched.end.x, cells) / CHUNK_CELLS + 1):
			if cx < _chunks_per_side and cz < _chunks_per_side:
				_dirty_chunks[cz * _chunks_per_side + cx] = true


## How corrupted the ground is at [param x], [param z] (0 to 1).
func corruption_at(x: float, z: float) -> float:
	if corruption.is_empty():
		return 0.0
	var i := clampi(roundi((x + half_extent) / cell_size), 0, cells)
	var j := clampi(roundi((z + half_extent) / cell_size), 0, cells)
	return corruption[j * verts_per_side + i]


## How much cooled lava covers the ground at [param x], [param z] (0 to 1).
func basalt_at(x: float, z: float) -> float:
	if basalt.is_empty():
		return 0.0
	var i := clampi(roundi((x + half_extent) / cell_size), 0, cells)
	var j := clampi(roundi((z + half_extent) / cell_size), 0, cells)
	return basalt[j * verts_per_side + i]


## How much bare rock is at the ground here, 0 (soil) to 1 (rock): cliffs
## and steep slopes, the high tops, and cooled lava. Matches where the
## ground is drawn as rock.
func stone_at(x: float, z: float) -> float:
	var steep := 1.0 - smoothstep(0.66, 0.8, normal_at(x, z).y)
	var high := smoothstep(24.0, 50.0, height_at(x, z))
	return clampf(maxf(maxf(steep, high), basalt_at(x, z)), 0.0, 1.0)


## Lays cooled lava over the ground within [param radius] of
## [param center], up to [param amount] at the centre, less at the edge.
func add_basalt(center: Vector3, radius: float, amount := 1.0) -> void:
	if basalt.is_empty() or radius <= 0.0:
		return
	var i0 := clampi(floori((center.x - radius + half_extent) / cell_size), 0, cells)
	var i1 := clampi(ceili((center.x + radius + half_extent) / cell_size), 0, cells)
	var j0 := clampi(floori((center.z - radius + half_extent) / cell_size), 0, cells)
	var j1 := clampi(ceili((center.z + radius + half_extent) / cell_size), 0, cells)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var x := i * cell_size - half_extent
			var z := j * cell_size - half_extent
			var f := clampf(1.4 * (1.0 - Vector2(x - center.x, z - center.z).length() / radius), 0.0, 1.0)
			if f <= 0.0:
				continue
			var k := j * verts_per_side + i
			var was := basalt[k]
			basalt[k] = minf(1.0, maxf(was, amount * f))
			if basalt[k] - was > 0.03:
				_mark_vertex_dirty(i, j)


## Corrupts the ground within [param radius] of [param center]: by up to
## [param amount] at the centre, less towards the edge, and never past
## [param ceiling] there (so a steady seep settles into a cone).
func add_corruption(center: Vector3, radius: float, amount: float, ceiling := 1.0) -> void:
	if corruption.is_empty() or radius <= 0.0:
		return
	var i0 := clampi(floori((center.x - radius + half_extent) / cell_size), 0, cells)
	var i1 := clampi(ceili((center.x + radius + half_extent) / cell_size), 0, cells)
	var j0 := clampi(floori((center.z - radius + half_extent) / cell_size), 0, cells)
	var j1 := clampi(ceili((center.z + radius + half_extent) / cell_size), 0, cells)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var x := i * cell_size - half_extent
			var z := j * cell_size - half_extent
			var f := 1.0 - Vector2(x - center.x, z - center.z).length() / radius
			if f <= 0.0:
				continue
			var k := j * verts_per_side + i
			var limit := ceiling * f
			if corruption[k] < limit:
				corruption[k] = minf(limit, corruption[k] + amount * f)
				_touch_corruption(k)


## One step of corruption creeping and fading, [param dt] seconds long.
## Where it is at least [param spread_min] it creeps into its neighbours,
## each [param falloff] less, but only inside [param circles] (x, z,
## radius: the god's influence). Outside them it fades by [param fade] a
## second.
##
## Within the [param boosts] circles (idols) it creeps even outside the
## influence, by [param boost]'s own (spread_min, falloff, rate).
func spread_corruption(dt: float, circles: Array[Vector3], spread_min: float, falloff: float, rate: float, fade: float, boosts: Array[Vector3] = [], boost := Vector3.ZERO) -> void:
	var changes := {}
	for key: int in _corrupt.keys():
		var c := corruption[key]
		var i := key % verts_per_side
		var j := key / verts_per_side
		var boosted := not boosts.is_empty() and _in_circles(i, j, boosts)
		if not boosted and not _in_circles(i, j, circles):
			changes[key] = maxf(0.0, c - fade * dt)
			continue
		if c < (boost.x if boosted else spread_min):
			continue
		var fall := boost.y if boosted else falloff
		var step := minf((boost.z if boosted else rate) * dt, 1.0)
		for o: Vector2i in SPREAD_NEIGHBOURS:
			var ii := i + o.x
			var jj := j + o.y
			if ii < 0 or jj < 0 or ii > cells or jj > cells:
				continue
			var nk := jj * verts_per_side + ii
			# Diagonals are further away, and some ground gives way more
			# easily than other ground, so the rot spreads in a ragged
			# blot rather than a square.
			var target := c - fall * (1.414 if o.x != 0 and o.y != 0 else 1.0) * _rot_grain(ii, jj)
			var n: float = changes.get(nk, corruption[nk])
			if n < target and (_in_circles(ii, jj, circles) or (boosted and _in_circles(ii, jj, boosts))):
				changes[nk] = n + (target - n) * step
	for key: int in changes:
		corruption[key] = changes[key]
		_touch_corruption(key)


## How easily the ground at vertex ([param i], [param j]) gives way to
## the rot: a multiplier on the falloff, 0.55 (gives way) to 1.65 (holds).
func _rot_grain(i: int, j: int) -> float:
	var n := _tint_noise.get_noise_2d(i * 7.3, j * 7.3) * 0.5 + 0.5
	return 0.55 + 1.1 * n


## How many vertices carry any corruption.
func corrupted_vertex_count() -> int:
	return _corrupt.size()


func _in_circles(i: int, j: int, circles: Array[Vector3]) -> bool:
	var x := i * cell_size - half_extent
	var z := j * cell_size - half_extent
	for c in circles:
		if (x - c.x) * (x - c.x) + (z - c.y) * (z - c.y) <= c.z * c.z:
			return true
	return false


## Keeps the index of corrupted vertices, and redraws when it would show.
func _touch_corruption(k: int) -> void:
	if corruption[k] > 0.0:
		_corrupt[k] = true
	else:
		_corrupt.erase(k)
	if absf(corruption[k] - _corrupt_shown.get(k, 0.0)) >= 0.04 or (corruption[k] == 0.0 and _corrupt_shown.has(k)):
		if corruption[k] > 0.0:
			_corrupt_shown[k] = corruption[k]
		else:
			_corrupt_shown.erase(k)
		_mark_vertex_dirty(k % verts_per_side, k / verts_per_side)


## Marks every chunk that draws vertex ([param i], [param j]) for redrawing.
func _mark_vertex_dirty(i: int, j: int) -> void:
	if _chunks.is_empty():
		return
	for cz: int in [j / CHUNK_CELLS, (j - 1) / CHUNK_CELLS]:
		for cx: int in [i / CHUNK_CELLS, (i - 1) / CHUNK_CELLS]:
			if cx >= 0 and cz >= 0 and cx < _chunks_per_side and cz < _chunks_per_side:
				_dirty_chunks[cz * _chunks_per_side + cx] = true


## How worn the ground is at [param x], [param z] (0 to 1): the bare red
## earth round buildings.
func wear_at(x: float, z: float) -> float:
	if wear.is_empty():
		return 0.0
	var fx := clampf((x + half_extent) / cell_size, 0.0, float(cells))
	var fz := clampf((z + half_extent) / cell_size, 0.0, float(cells))
	var i := mini(floori(fx), cells - 1)
	var j := mini(floori(fz), cells - 1)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(wear[j * verts_per_side + i], wear[j * verts_per_side + i + 1], tx)
	var b := lerpf(wear[(j + 1) * verts_per_side + i], wear[(j + 1) * verts_per_side + i + 1], tx)
	return lerpf(a, b, tz)


## How trodden the ground is at [param x], [param z] (0 to 1).
func path_at(x: float, z: float) -> float:
	if paths.is_empty():
		return 0.0
	var i := clampi(roundi((x + half_extent) / cell_size), 0, cells)
	var j := clampi(roundi((z + half_extent) / cell_size), 0, cells)
	return paths[j * verts_per_side + i]


func _process(delta: float) -> void:
	if _chunks.is_empty():
		return
	# Redraw a couple of trodden chunks at a time, not all at once.
	_redraw_timer -= delta
	# Land that moved is redrawn quickly: at least a chunk a frame, more
	# while there is time (RESHAPE_REDRAW_MS).
	var start := Time.get_ticks_usec()
	while not _reshaped_chunks.is_empty():
		var moved: int = _reshaped_chunks.keys()[0]
		_reshaped_chunks.erase(moved)
		_dirty_chunks.erase(moved)
		_rebuild_chunk(moved % _chunks_per_side, moved / _chunks_per_side)
		if Time.get_ticks_usec() - start > RESHAPE_REDRAW_MS * 1000.0:
			break
	if _redraw_timer <= 0.0 and not _dirty_chunks.is_empty():
		_redraw_timer = 0.5
		for _k: int in 2:
			if _dirty_chunks.is_empty():
				break
			var index: int = _dirty_chunks.keys()[0]
			_dirty_chunks.erase(index)
			_rebuild_chunk(index % _chunks_per_side, index / _chunks_per_side)
	# Grass creeps back over paths, one chunk a second.
	_regrow_timer -= delta
	if _regrow_timer <= 0.0:
		_regrow_timer = Balance.PATH_REGROW_INTERVAL
		regrow_chunk(_regrow_chunk)
		_regrow_chunk = (_regrow_chunk + 1) % (_chunks_per_side * _chunks_per_side)


## Lets grass grow back over the paths in chunk [param index].
func regrow_chunk(index: int) -> void:
	var cx := index % _chunks_per_side
	var cz := index / _chunks_per_side
	var any := false
	for j: int in range(cz * CHUNK_CELLS, mini((cz + 1) * CHUNK_CELLS, cells) + 1):
		for i: int in range(cx * CHUNK_CELLS, mini((cx + 1) * CHUNK_CELLS, cells) + 1):
			var k := j * verts_per_side + i
			if paths[k] > 0.0:
				paths[k] = paths[k] * Balance.PATH_REGROW if paths[k] > 0.02 else 0.0
				any = true
	if any:
		_dirty_chunks[index] = true


## Wears the ground bare within [param radius] of [param center], fading
## out over [param margin] (trampled earth around buildings).
## Paints soft cloud shadows: one (x, z, radius, darkness) disc per cloud,
## cast from Cloud.ALTITUDE along [param toward_sun]. Only the textured
## ground draws them.
## Lays a cold snap's frost over the ground: 0 is none, 1 a hard frost.
var _season := Vector4(1.0, 1.0, 1.0, 0.0)


func set_frost(amount: float) -> void:
	var shader := _material as ShaderMaterial
	if shader and not is_equal_approx(_frost, amount):
		_frost = amount
		shader.set_shader_parameter("frost", amount)


## Tints the grass for the season (roadmap 64): (r, g, b) the tint and a
## how much of it.
func set_season(tint: Vector4) -> void:
	var shader := _material as ShaderMaterial
	if shader and not _season.is_equal_approx(tint):
		_season = tint
		shader.set_shader_parameter("season", tint)


## Tints the land round each village by its mood: one (x, z, radius, mood)
## per village, mood from -1 (despair, grey) to 1 (hope, gold).
func set_moods(zones: PackedVector4Array, fears := PackedFloat32Array()) -> void:
	var shader := _material as ShaderMaterial
	if shader == null:
		return
	var count := mini(zones.size(), 8)
	zones.resize(8)
	fears.resize(8)
	shader.set_shader_parameter("moods", zones)
	shader.set_shader_parameter("mood_fear", fears)
	shader.set_shader_parameter("mood_count", count)


func set_cloud_shadows(discs: PackedVector4Array, toward_sun: Vector3) -> void:
	var shader := _material as ShaderMaterial
	if shader == null:
		return
	var count := mini(discs.size(), MAX_CLOUD_SHADOWS)
	discs.resize(MAX_CLOUD_SHADOWS)
	shader.set_shader_parameter("cloud_shadows", discs)
	shader.set_shader_parameter("cloud_count", count)
	shader.set_shader_parameter("cloud_altitude", Cloud.ALTITUDE)
	var height := maxf(toward_sun.y, 0.2)
	shader.set_shader_parameter("sun_slope", Vector2(toward_sun.x, toward_sun.z) / height)


func add_wear(center: Vector3, radius: float, margin := 4.0) -> void:
	if wear.size() != heights.size():
		wear.resize(heights.size())
		wear.fill(0.0)
	var reach := radius + margin
	var i0 := clampi(floori((center.x - reach + half_extent) / cell_size), 0, cells)
	var i1 := clampi(ceili((center.x + reach + half_extent) / cell_size), 0, cells)
	var j0 := clampi(floori((center.z - reach + half_extent) / cell_size), 0, cells)
	var j1 := clampi(ceili((center.z + reach + half_extent) / cell_size), 0, cells)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p := vertex_position(i, j)
			var d := Vector2(p.x - center.x, p.z - center.z).length()
			var w := 1.0 - smoothstep(radius, reach, d)
			var k := j * verts_per_side + i
			wear[k] = maxf(wear[k], w)
	if _chunks.is_empty():
		return
	var c0 := Vector2i(i0 / CHUNK_CELLS, j0 / CHUNK_CELLS)
	var c1 := Vector2i(mini(i1 / CHUNK_CELLS, _chunks_per_side - 1), mini(j1 / CHUNK_CELLS, _chunks_per_side - 1))
	for cz: int in range(c0.y, c1.y + 1):
		for cx: int in range(c0.x, c1.x + 1):
			_rebuild_chunk(cx, cz)


## The large-scale variation pattern the ground shader blends by (lush
## grass where it is high, bare patches where low), made once.
func _variation() -> Image:
	if _variation_image == null:
		var noise := FastNoiseLite.new()
		noise.seed = map_seed + 707
		noise.frequency = 0.02
		noise.fractal_octaves = 3
		_variation_image = noise.get_seamless_image(256, 256)
	return _variation_image


## The ground's variation pattern at [param x], [param z], 0 to 1, as the
## ground shader samples it (variation_scale 0.008 over 256 pixels).
func variation_at(x: float, z: float) -> float:
	var image := _variation()
	var px := posmod(roundi(x * 0.008 * 256.0), 256)
	var pz := posmod(roundi(z * 0.008 * 256.0), 256)
	return image.get_pixel(px, pz).r


## The textured ground (WI-04), or null if any texture is missing or can't
## be read (as on a headless run): then the vertex colours stand in. The
## ambient-occlusion maps are optional, used only when every layer has one.
func _textured_material() -> ShaderMaterial:
	var arrays := {}
	# The dry grass set (WI-74) joins as a seventh layer when it is all there.
	var extra: Array[String] = []
	if Assets.TERRAIN_MAPS.all(func(m: String) -> bool: return ResourceLoader.exists(Assets.TERRAIN_TEXTURE % [Assets.TERRAIN_DRY, m])):
		extra.append(Assets.TERRAIN_DRY)
	for map: String in ["albedo", "normal", "roughness"]:
		var array := _layer_array(map, extra)
		if array == null:
			return null
		arrays[map] = array
	var variation := ImageTexture.create_from_image(_variation())
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/terrain.gdshader")
	material.set_shader_parameter("albedo_layers", arrays.albedo)
	material.set_shader_parameter("normal_layers", arrays.normal)
	material.set_shader_parameter("roughness_layers", arrays.roughness)
	var ao := _layer_array("ao", extra)
	if ao:
		material.set_shader_parameter("ao_layers", ao)
		material.set_shader_parameter("has_ao", true)
	material.set_shader_parameter("variation", variation)
	material.set_shader_parameter("has_dry", not extra.is_empty())
	return material


## One map of every ground layer as a texture array, or null if any layer
## lacks it or can't be read. [param extra] layers follow the six.
func _layer_array(map: String, extra: Array[String] = []) -> Texture2DArray:
	var images: Array[Image] = []
	for layer: String in Assets.TERRAIN_LAYERS + extra:
		var path := Assets.TERRAIN_TEXTURE % [layer, map]
		if not ResourceLoader.exists(path):
			return null
		var texture := load(path) as Texture2D
		var image := texture.get_image() if texture else null
		if image == null or image.is_empty():
			return null
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		if not images.is_empty() and image.get_size() != images[0].get_size():
			image.resize(images[0].get_width(), images[0].get_height())
		image.generate_mipmaps()
		images.append(image)
	var array := Texture2DArray.new()
	if array.create_from_images(images) != OK:
		return null
	return array


func _grid_normal(i: int, j: int) -> Vector3:
	var dx := get_vertex_height(i + 1, j) - get_vertex_height(i - 1, j)
	var dz := get_vertex_height(i, j + 1) - get_vertex_height(i, j - 1)
	return Vector3(-dx, 2.0 * cell_size, -dz).normalized()


## Placeholder ground colouring by height and slope, until the terrain gets
## a proper splat-map shader and textures (see AGENTS.md).
func _ground_color(p: Vector3, n: Vector3) -> Color:
	var v := _tint_noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5
	# Muted, storm-lit palette from the approved style frames (docs/art).
	var sea_bed := Color(0.30, 0.30, 0.25)
	var sand := Color(0.72, 0.65, 0.50)
	var grass := Color(0.30, 0.32, 0.16).lerp(Color(0.40, 0.38, 0.19), v)
	var high_grass := Color(0.27, 0.29, 0.17)
	var rock := Color(0.40, 0.38, 0.40).lerp(Color(0.50, 0.47, 0.48), v)
	var c := sea_bed.lerp(sand, smoothstep(-6.0, -0.5, p.y))
	c = c.lerp(grass, smoothstep(1.2, 2.8, p.y))
	c = c.lerp(high_grass, smoothstep(18.0, 40.0, p.y))
	c = c.lerp(rock, 1.0 - smoothstep(0.66, 0.8, n.y))
	c = c.lerp(rock, smoothstep(48.0, 62.0, p.y))
	return c


func _build_collider() -> void:
	var old := get_node_or_null("Collider")
	if old:
		old.free()
	# One tile per drawn chunk, so the land moving rebuilds only the tiles it
	# touches. Each shape spaces its samples 1 unit apart round its centre,
	# so it is scaled up uniformly by cell_size and the heights are divided
	# to compensate. Neighbouring tiles share their edge samples.
	var holder := Node3D.new()
	holder.name = "Collider"
	_collider_tiles.clear()
	for tz: int in _chunks_per_side:
		for tx: int in _chunks_per_side:
			var i0 := tx * CHUNK_CELLS
			var j0 := tz * CHUNK_CELLS
			var w := mini(i0 + CHUNK_CELLS, cells) - i0 + 1
			var d := mini(j0 + CHUNK_CELLS, cells) - j0 + 1
			var shape := HeightMapShape3D.new()
			shape.map_width = w
			shape.map_depth = d
			shape.map_data = _tile_heights(tx, tz)
			var body := StaticBody3D.new()
			body.collision_layer = COLLISION_LAYER
			body.collision_mask = 0
			body.position = Vector3((i0 + (w - 1) * 0.5) * cell_size - half_extent, 0.0, (j0 + (d - 1) * 0.5) * cell_size - half_extent)
			var collision := CollisionShape3D.new()
			collision.shape = shape
			collision.scale = Vector3.ONE * cell_size
			body.add_child(collision)
			holder.add_child(body)
			_collider_tiles.append(shape)
	add_child(holder)


## The collider's heights for tile ([param tx], [param tz]).
func _tile_heights(tx: int, tz: int) -> PackedFloat32Array:
	var i0 := tx * CHUNK_CELLS
	var j0 := tz * CHUNK_CELLS
	var w := mini(i0 + CHUNK_CELLS, cells) - i0 + 1
	var d := mini(j0 + CHUNK_CELLS, cells) - j0 + 1
	var out := PackedFloat32Array()
	out.resize(w * d)
	var down := 1.0 / cell_size
	for j: int in d:
		var row := (j0 + j) * verts_per_side + i0
		for i: int in w:
			out[j * w + i] = heights[row + i] * down
	return out


## Moves the collider's ground between vertices ([param i0], [param j0])
## and ([param i1], [param j1]) to the new heights, rebuilding only the
## tiles that hold them, in place: whatever rests on it stays put.
func _update_collider(i0: int, i1: int, j0: int, j1: int) -> void:
	if _collider_tiles.size() != _chunks_per_side * _chunks_per_side or get_node_or_null("Collider") == null:
		_build_collider()
		return
	# A vertex on a tile's edge belongs to the tile before it too.
	for tz: int in range(maxi((j0 - 1) / CHUNK_CELLS, 0), mini(j1 / CHUNK_CELLS, _chunks_per_side - 1) + 1):
		for tx: int in range(maxi((i0 - 1) / CHUNK_CELLS, 0), mini(i1 / CHUNK_CELLS, _chunks_per_side - 1) + 1):
			_collider_tiles[tz * _chunks_per_side + tx].map_data = _tile_heights(tx, tz)
