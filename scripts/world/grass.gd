class_name Grass
extends Node3D
## The island's grass: tufts of it over the green ground near the camera,
## swaying in the wind, parting under the god hand and rimed in a cold snap
## (design, "The island's look"; bible, "Fidelity and budgets"). It grows
## where the ground is drawn as grass and thins with the lush and bare
## patches of the ground's own variation; it is cleared from rock, cooled
## lava, sand, worn earth round buildings, trodden paths and corrupted
## ground, and from under anything built. When the ground is redrawn (a
## path worn in, a building raised, corruption spreading, the land torn up)
## the patches there are grown again.
##
## Drawn as square patches of PATCH metres, each a single multimesh, kept
## over the ground in front of the eye and built a few a frame, nearest
## first. The tuft is the artist's (WI-51) or a placeholder fan of blades.
##
## Each patch also carries the ground's clutter (roadmap 53): wildflowers
## dotted through the lush grass and pebbles on stony ground, worn earth and
## paths, each its own small multimesh under the patch (WI-62).

const PATCH := 16.0
## Candidate tufts sit on a jittered grid this fine (metres).
const SPACING := 0.62
## Building patches may take this long a frame (milliseconds); at least
## one is built.
const BUILD_BUDGET_MS := 2.5
## The patches wanted are worked out this often (seconds).
const REVIEW_EVERY := 0.2
## How far from the eye the grass is drawn (metres). It is whole out to
## the near distance and thins out to nothing by the far one, each tuft
## going at its own distance, so it fades in a smooth gradient rather than
## at an edge. The near distance follows the camera's distance (within
## these bounds), so a close view keeps grass out towards the horizon and a
## view from far up lets it go: it never grows as the camera pulls back.
const FADE_NEAR_MIN := 55.0
const FADE_NEAR_MAX := 115.0
const FADE_SPAN := 1.7
const FADE_FAR_MAX := 180.0
## The drawn patches cover a circle this share of the grass's reach over the
## ground, centred this share ahead of the eye: the wedge the camera sees.
const COVER := 0.8
const AHEAD := 0.45
## Clutter candidates sit on jittered grids this fine (metres).
const FLOWER_SPACING := 1.7
const PEBBLE_SPACING := 1.3
## Undergrowth (environment pass, roadmap 60): bushes in the woods and at
## their edges, and a few out in the open.
const SHRUB_SPACING := 2.6
## Wildflower colours (bible, "Wildflowers"): ochre, chalk, indigo, coral.
const FLOWER_COLOURS: Array[Color] = [Color(0.85, 0.65, 0.2), Color(0.91, 0.89, 0.82), Color(0.42, 0.36, 0.65), Color(0.85, 0.35, 0.3)]

static var current: Grass

@export var terrain: Terrain
@export var god_camera: GodCamera
## How thick the grass grows, 0 (none) to 1 (full): an option for slow
## machines.
@export_range(0.0, 1.0) var density := 1.0

var _patches := {}  # Vector2i -> MultiMeshInstance3D
var _queue: Array[Vector2i] = []
var _material: ShaderMaterial
var _mesh: Mesh
var _flower_material: ShaderMaterial
var _flower_mesh: Mesh
var _pebble_material: StandardMaterial3D
var _pebble_mesh: Mesh
var _shrub_material: ShaderMaterial
var _shrub_mesh: Mesh
var _review := 0.0
## Seconds the grass has been drawing: a patch's build time is kept in its
## tufts so a new patch grows in rather than popping.
var _draw_time := 0.0
var _reach := 80.0
var _focus := Vector3.ZERO
var _fade_near := 60.0
var _fade_far := 100.0
var _footprints: Array[Rect2] = []
var _footprints_stale := true
var _base := Color(0.17, 0.19, 0.08)
var _tip := Color(0.47, 0.47, 0.24)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	add_to_group("grass")
	density = clampf(float(Settings.get_value("grass")), 0.0, 1.0)
	_mesh = tuft_mesh()
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/grass.gdshader")
	_pick_colours()
	_material.set_shader_parameter("base_color", _base)
	_material.set_shader_parameter("tip_color", _tip)
	var blades := load(Assets.GRASS_BLADES) as Texture2D if ResourceLoader.exists(Assets.GRASS_BLADES) else null
	if blades:
		_material.set_shader_parameter("blades", blades)
		_material.set_shader_parameter("has_blades", true)
	_flower_mesh = flower_mesh()
	_flower_material = _material.duplicate() as ShaderMaterial
	_flower_material.set_shader_parameter("flowers", true)
	_flower_material.set_shader_parameter("has_blades", false)
	_shrub_mesh = shrub_mesh()
	_shrub_material = _material.duplicate() as ShaderMaterial
	_shrub_material.set_shader_parameter("has_blades", false)
	_shrub_material.set_shader_parameter("keep_normals", true)
	_shrub_material.set_shader_parameter("sway", 0.3)
	_pebble_mesh = pebble_mesh()
	_pebble_material = StandardMaterial3D.new()
	_pebble_material.vertex_color_use_as_albedo = true
	_pebble_material.roughness = 0.85
	_pebble_material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	if terrain:
		terrain.ground_redrawn.connect(regrow)
		terrain.reshaped.connect(regrow)
	for node in get_tree().get_nodes_in_group("settlements"):
		_watch(node as Settlement)
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	_draw_time += delta
	_update_uniforms()
	_review -= delta
	if _review <= 0.0:
		_review = REVIEW_EVERY
		review()
	var start := Time.get_ticks_usec()
	while not _queue.is_empty():
		var key: Vector2i = _queue.pop_front()
		if _wanted(key):
			_build(key)
		if Time.get_ticks_usec() - start > BUILD_BUDGET_MS * 1000.0:
			break


## Works out which patches are wanted in front of the eye: queues the
## missing ones (nearest first) and drops those well out of reach.
func review() -> void:
	if god_camera and god_camera.camera:
		var eye := god_camera.camera.global_position
		_fade_near = clampf(god_camera.distance, FADE_NEAR_MIN, FADE_NEAR_MAX)
		_fade_far = minf(_fade_near * FADE_SPAN, FADE_FAR_MAX)
		# How far over the ground the grass reaches before it is gone.
		var high := maxf(eye.y - god_camera.focus.y, 0.0)
		var across := sqrt(maxf(_fade_far * _fade_far - high * high, 0.0))
		var ahead := -god_camera.camera.global_basis.z
		ahead.y = 0.0
		ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.ZERO
		_reach = across * COVER
		_focus = Vector3(eye.x, god_camera.focus.y, eye.z) + ahead * across * AHEAD
	var lo := Vector2i(floori((_focus.x - _reach) / PATCH), floori((_focus.z - _reach) / PATCH))
	var hi := Vector2i(floori((_focus.x + _reach) / PATCH), floori((_focus.z + _reach) / PATCH))
	var missing: Array[Vector2i] = []
	for z: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if not _patches.has(key) and _wanted(key) and not _queue.has(key):
				missing.append(key)
	missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _distance(a) < _distance(b))
	_queue.append_array(missing)
	for key: Vector2i in _patches.keys():
		if _distance(key) > _reach + PATCH * 1.5:
			(_patches[key] as Node).queue_free()
			_patches.erase(key)


## Grows the patches overlapping [param region] (x, z) again.
func regrow(region: Rect2) -> void:
	_footprints_stale = true
	var lo := Vector2i(floori(region.position.x / PATCH), floori(region.position.y / PATCH))
	var hi := Vector2i(floori(region.end.x / PATCH), floori(region.end.y / PATCH))
	for z: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if _patches.has(key) and not _queue.has(key):
				_queue.push_front(key)


## Changes how thick the grass grows (the Grass option) and grows it again.
func set_density(amount: float) -> void:
	if is_equal_approx(amount, density):
		return
	density = amount
	for key: Vector2i in _patches:
		if not _queue.has(key):
			_queue.append(key)


## How many tufts are drawn now.
func tuft_count() -> int:
	var count := 0
	for key: Vector2i in _patches:
		count += ((_patches[key] as MultiMeshInstance3D).multimesh as MultiMesh).instance_count
	return count


## How many tufts stand inside [param rect] (x, z).
func tufts_in(rect: Rect2) -> int:
	var count := 0
	for key: Vector2i in _patches:
		var spots: PackedVector2Array = (_patches[key] as Node).get_meta(&"spots", PackedVector2Array())
		for spot: Vector2 in spots:
			if rect.has_point(spot):
				count += 1
	return count


## The patch at [param key] (its multimesh instance), or null.
func patch(key: Vector2i) -> MultiMeshInstance3D:
	return _patches.get(key)


## Builds every wanted patch at once (for tests and screenshots).
func build_all() -> void:
	review()
	while not _queue.is_empty():
		var key: Vector2i = _queue.pop_front()
		if _wanted(key):
			_build(key)


## How thickly grass grows at [param x], [param z], 0 to 1: where the ground
## is drawn as grass, less on the high tops, none on rock, lava, worn earth,
## paths or corrupted ground, or under anything built.
func weight_at(x: float, z: float) -> float:
	if terrain == null or not terrain.is_inside(x, z):
		return 0.0
	if _footprints_stale:
		_refresh_footprints()
	return _weight(x, z, terrain.height_at(x, z), _footprints)


func _weight(x: float, z: float, h: float, rects: Array[Rect2]) -> float:
	if h < 1.4:
		return 0.0
	var w := smoothstep(1.4, 3.0, h) * (1.0 - smoothstep(32.0, 50.0, h))
	var stone := terrain.stone_at(x, z)
	w *= (1.0 - stone) * (1.0 - stone)
	w *= 1.0 - smoothstep(0.05, 0.45, terrain.wear_at(x, z))
	w *= 1.0 - smoothstep(0.08, 0.5, terrain.path_at(x, z))
	w *= 1.0 - smoothstep(0.08, 0.45, terrain.corruption_at(x, z))
	if w <= 0.0:
		return 0.0
	var here := Vector2(x, z)
	for rect: Rect2 in rects:
		if rect.has_point(here):
			return 0.0
	# Thick in the lush patches, thin in the bare ones (as the ground shows).
	var v := terrain.variation_at(x, z)
	return w * lerpf(0.35, 1.0, smoothstep(0.2, 0.75, v))


# --- Building patches ---------------------------------------------------

func _build(key: Vector2i) -> void:
	if _footprints_stale:
		_refresh_footprints()
	var old: MultiMeshInstance3D = _patches.get(key)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) ^ (terrain.map_seed if terrain else 0)
	var origin := Vector2(key) * PATCH
	var bounds := Rect2(origin, Vector2(PATCH, PATCH))
	var rects: Array[Rect2] = []
	for rect: Rect2 in _footprints:
		if rect.intersects(bounds):
			rects.append(rect)
	var steps := ceili(PATCH / SPACING)
	# The ground's terms (height, rock, wear, paths, corruption, the lush
	# pattern) change slowly: weigh them on a coarse grid and blend between.
	var grid := 9
	var cell := PATCH / (grid - 1)
	var weights := PackedFloat32Array()
	var lushes := PackedFloat32Array()
	weights.resize(grid * grid)
	lushes.resize(grid * grid)
	var any := false
	var none: Array[Rect2] = []
	for gz: int in grid:
		for gx: int in grid:
			var px := origin.x + gx * cell
			var pz := origin.y + gz * cell
			var w := 0.0
			var lush := 0.5
			if terrain.is_inside(px, pz):
				w = _weight(px, pz, terrain.height_at(px, pz), none)
				lush = terrain.variation_at(px, pz)
			weights[gz * grid + gx] = w
			lushes[gz * grid + gx] = lush
			any = any or w > 0.0
	if not any:
		steps = 0
	var transforms: Array[Transform3D] = []
	var colours: Array[Color] = []
	var customs: Array[Color] = []
	# A patch grown again (the ground redrawn) keeps its first build time.
	var born := float(old.get_meta(&"born", _draw_time)) if is_instance_valid(old) else _draw_time
	for sz: int in steps:
		for sx: int in steps:
			var x := origin.x + (sx + rng.randf()) * SPACING
			var z := origin.y + (sz + rng.randf()) * SPACING
			var keep := rng.randf()
			var fx := clampf((x - origin.x) / cell, 0.0, grid - 1.001)
			var fz := clampf((z - origin.y) / cell, 0.0, grid - 1.001)
			var ix := floori(fx)
			var iz := floori(fz)
			var tx := fx - ix
			var tz := fz - iz
			var k := iz * grid + ix
			var w := lerpf(lerpf(weights[k], weights[k + 1], tx), lerpf(weights[k + grid], weights[k + grid + 1], tx), tz) * density
			if keep >= w:
				continue
			var here := Vector2(x, z)
			var built := false
			for rect: Rect2 in rects:
				if rect.has_point(here):
					built = true
					break
			if built or not terrain.is_inside(x, z):
				continue
			var y := terrain.height_at(x, z)
			var lush := lerpf(lerpf(lushes[k], lushes[k + 1], tx), lerpf(lushes[k + grid], lushes[k + grid + 1], tx), tz)
			var size := rng.randf_range(0.75, 1.2) * lerpf(0.85, 1.25, lush) * lerpf(0.7, 1.0, w)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.85, 1.25), size))
			transforms.append(Transform3D(basis, Vector3(x, y - 0.05, z)))
			# Lush grass is deeper green, the thin stuff drier and yellower.
			var shade := rng.randf_range(0.88, 1.12)
			var dry := 1.0 - smoothstep(0.25, 0.7, lush)
			colours.append(Color(0.5 * shade * (1.0 + dry * 0.12), 0.5 * shade * (1.0 - dry * 0.04), 0.5 * shade * (1.0 - dry * 0.2)))
			customs.append(Color(rng.randf(), 0.55 * basis.get_scale().y, rng.randf(), born))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = transforms.size()
	for k: int in transforms.size():
		mm.set_instance_transform(k, transforms[k])
		mm.set_instance_color(k, colours[k])
		mm.set_instance_custom_data(k, customs[k])
	var node := old
	if node == null or not is_instance_valid(node):
		node = MultiMeshInstance3D.new()
		node.name = "Patch_%d_%d" % [key.x, key.y]
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 2.0
		add_child(node)
	node.set_meta(&"born", born)
	node.multimesh = mm
	var spots := PackedVector2Array()
	spots.resize(transforms.size())
	for k: int in transforms.size():
		spots[k] = Vector2(transforms[k].origin.x, transforms[k].origin.z)
	node.set_meta(&"spots", spots)
	_build_clutter(node, key, rects)
	_patches[key] = node


## Scatters the patch's wildflowers and pebbles, each a child multimesh
## of [param node].
func _build_clutter(node: MultiMeshInstance3D, key: Vector2i, rects: Array[Rect2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) ^ 0x5eed ^ (terrain.map_seed if terrain else 0)
	var origin := Vector2(key) * PATCH
	var flowers: Array[Transform3D] = []
	var flower_colours: Array[Color] = []
	var steps := ceili(PATCH / FLOWER_SPACING)
	for sz: int in steps:
		for sx: int in steps:
			var x := origin.x + (sx + rng.randf()) * FLOWER_SPACING
			var z := origin.y + (sz + rng.randf()) * FLOWER_SPACING
			var keep := rng.randf()
			if not terrain.is_inside(x, z):
				continue
			var y := terrain.height_at(x, z)
			# Flowers like the lush grass, in drifts.
			var lush := terrain.variation_at(x, z)
			var chance := _weight(x, z, y, rects) * smoothstep(0.5, 0.8, lush) * 0.55 * density
			if keep >= chance:
				continue
			var size := rng.randf_range(0.8, 1.25)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size, size))
			flowers.append(Transform3D(basis, Vector3(x, y - 0.03, z)))
			# Neighbouring flowers share a colour, so they grow in drifts.
			var pick := int(floor(x / 9.0) * 7.0 + floor(z / 9.0) * 3.0 + (1.0 if rng.randf() < 0.2 else 0.0)) % FLOWER_COLOURS.size()
			flower_colours.append(FLOWER_COLOURS[absi(pick)] * rng.randf_range(0.9, 1.08))
	var pebbles: Array[Transform3D] = []
	var pebble_colours: Array[Color] = []
	steps = ceili(PATCH / PEBBLE_SPACING)
	for sz: int in steps:
		for sx: int in steps:
			var x := origin.x + (sx + rng.randf()) * PEBBLE_SPACING
			var z := origin.y + (sz + rng.randf()) * PEBBLE_SPACING
			var keep := rng.randf()
			if not terrain.is_inside(x, z):
				continue
			var y := terrain.height_at(x, z)
			if y < 0.6:
				continue
			var stone := terrain.stone_at(x, z)
			var worn := maxf(terrain.wear_at(x, z), terrain.path_at(x, z))
			# Stones at the foot of rock, along paths and on bare earth.
			var chance := (smoothstep(0.1, 0.5, stone) * 0.7 + smoothstep(0.15, 0.6, worn) * 0.25 + 0.03) * density
			if keep >= chance:
				continue
			var here := Vector2(x, z)
			var built := false
			for rect: Rect2 in rects:
				if rect.has_point(here):
					built = true
					break
			if built:
				continue
			var size := rng.randf_range(0.6, 1.6)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.7, 1.1), size))
			pebbles.append(Transform3D(basis, Vector3(x, y - 0.02, z)))
			var g := rng.randf_range(0.36, 0.52)
			# The bible's greys are sRGB: instance colours are linear, and raw they read near white.
			pebble_colours.append(Color(g * 1.04, g, g * 0.94).srgb_to_linear())
	var shrubs: Array[Transform3D] = []
	var shrub_colours: Array[Color] = []
	steps = ceili(PATCH / SHRUB_SPACING)
	var map_seed := terrain.map_seed if terrain else 0
	for sz: int in steps:
		for sx: int in steps:
			var x := origin.x + (sx + rng.randf()) * SHRUB_SPACING
			var z := origin.y + (sz + rng.randf()) * SHRUB_SPACING
			var keep := rng.randf()
			if not terrain.is_inside(x, z):
				continue
			var y := terrain.height_at(x, z)
			var woods := Woodland.forest_at(map_seed, x, z)
			var chance := _weight(x, z, y, rects) * (woods * 0.75 + 0.025) * density
			if keep >= chance:
				continue
			var size := rng.randf_range(0.7, 1.3) * lerpf(0.8, 1.2, woods)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.75, 1.15), size))
			shrubs.append(Transform3D(basis, Vector3(x, y - 0.08, z)))
			var g := rng.randf_range(0.36, 0.5)
			shrub_colours.append(Color(g * 0.85, g, g * 0.7))
	_clutter_child(node, "Flowers", _flower_mesh, _flower_material, flowers, flower_colours, true)
	_clutter_child(node, "Pebbles", _pebble_mesh, _pebble_material, pebbles, pebble_colours, false)
	_clutter_child(node, "Shrubs", _shrub_mesh, _shrub_material, shrubs, shrub_colours, true, 1.0)


func _clutter_child(node: MultiMeshInstance3D, child_name: String, mesh: Mesh, material: Material, transforms: Array[Transform3D], colours: Array[Color], custom: bool, height := 0.4) -> void:
	var child := node.get_node_or_null(child_name) as MultiMeshInstance3D
	if child == null:
		child = MultiMeshInstance3D.new()
		child.name = child_name
		child.material_override = material
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		child.extra_cull_margin = 1.0
		node.add_child(child)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k: int in transforms.size():
		mm.set_instance_transform(k, transforms[k])
		mm.set_instance_color(k, colours[k])
		if custom:
			var o := transforms[k].origin
			mm.set_instance_custom_data(k, Color(fposmod(o.x * 0.37, 1.0), height * transforms[k].basis.get_scale().y, fposmod(sin(o.x * 12.9898 + o.z * 78.233) * 43758.5453, 1.0), 0.0))
	child.multimesh = mm
	# Kept beside the multimesh, which doesn't hand its transforms back on
	# every renderer (the headless one returns none).
	var spots := PackedVector2Array()
	spots.resize(transforms.size())
	for k: int in transforms.size():
		spots[k] = Vector2(transforms[k].origin.x, transforms[k].origin.z)
	child.set_meta(&"spots", spots)


## How many flowers, pebbles and bushes lie in [param rect] of the built
## patches, as {flowers, pebbles, shrubs}.
func clutter_in(rect: Rect2) -> Dictionary:
	var out := {"flowers": 0, "pebbles": 0, "shrubs": 0}
	for node: MultiMeshInstance3D in _patches.values():
		if not is_instance_valid(node):
			continue
		for child_name: String in ["Flowers", "Pebbles", "Shrubs"]:
			var child := node.get_node_or_null(child_name)
			if child == null:
				continue
			for p: Vector2 in child.get_meta(&"spots", PackedVector2Array()):
				if rect.has_point(p):
					out[child_name.to_lower()] += 1
	return out


func _wanted(key: Vector2i) -> bool:
	if _distance(key) > _reach + PATCH * 0.75:
		return false
	if terrain == null:
		return false
	var centre := (Vector2(key) + Vector2(0.5, 0.5)) * PATCH
	var extent := terrain.half_extent + PATCH
	return absf(centre.x) < extent and absf(centre.y) < extent


func _distance(key: Vector2i) -> float:
	var centre := (Vector2(key) + Vector2(0.5, 0.5)) * PATCH
	return centre.distance_to(Vector2(_focus.x, _focus.z))


# --- Keeping up with the world -------------------------------------------

func _update_uniforms() -> void:
	var weather := Weather.current
	if weather:
		_uniform("wind", weather.wind)
		_uniform("frost", clampf(inverse_lerp(Balance.COLD_BITES * 0.5, Balance.COLD_BITES, weather.cold), 0.0, 1.0))
	if Seasons.current:
		_uniform("season", Seasons.current.tint())
	_uniform("draw_time", _draw_time)
	_uniform("fade_near", _fade_near)
	_uniform("fade_far", _fade_far)
	# The pebbles dither away over the same stretch, a little sooner.
	_pebble_material.distance_fade_max_distance = _fade_near * 0.8
	_pebble_material.distance_fade_min_distance = _fade_far * 0.85
	var hand := get_tree().get_first_node_in_group("god_hand") as Node3D
	if hand and hand.visible and terrain:
		var p := hand.global_position
		var above := p.y - terrain.height_at(p.x, p.z)
		_uniform("hand", Vector4(p.x, p.y, p.z, 1.0 - smoothstep(3.0, 14.0, above)))
	else:
		_uniform("hand", Vector4(0.0, -1000.0, 0.0, 0.0))


## Sets [param param] on the grass and the flowers alike.
func _uniform(param: StringName, value: Variant) -> void:
	_material.set_shader_parameter(param, value)
	if _flower_material:
		_flower_material.set_shader_parameter(param, value)
	if _shrub_material:
		_shrub_material.set_shader_parameter(param, value)


func _refresh_footprints() -> void:
	_footprints_stale = false
	_footprints.clear()
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village:
			for rect: Rect2 in village.all_footprints():
				_footprints.append(rect.grow(0.6))
			break  # all_footprints covers every village.


func _watch(village: Settlement) -> void:
	if village and not village.influence_changed.is_connected(_on_built):
		village.influence_changed.connect(_on_built)


func _on_node_added(node: Node) -> void:
	if node is Settlement:
		_watch.call_deferred(node)


## Something was built or knocked down: grow every patch again, a few a
## frame (the footprints changed).
func _on_built() -> void:
	_footprints_stale = true
	for key: Vector2i in _patches:
		if not _queue.has(key):
			_queue.append(key)


## Takes the grass colours from the ground's own grass texture (WI-04), so
## the tufts match the earth they stand on.
func _pick_colours() -> void:
	var total := Color(0, 0, 0)
	var found := 0
	for layer: String in ["grass", "lush_grass"]:
		var path := Assets.TERRAIN_TEXTURE % [layer, "albedo"]
		if not ResourceLoader.exists(path):
			continue
		var texture := load(path) as Texture2D
		var image := texture.get_image() if texture else null
		if image == null or image.is_empty():
			continue
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		image.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		total += image.get_pixel(0, 0)
		found += 1
	if found == 0:
		return
	var average := total / float(found)
	# The ground shader grades its albedo (0.86, 0.84, 0.80); follow it.
	average = Color(average.r * 0.86, average.g * 0.84, average.b * 0.80)
	_base = average * 0.78
	_tip = Color(average.r * 1.3, average.g * 1.28, average.b * 1.05)


# --- The tuft ----------------------------------------------------------

## The artist's tuft (WI-51), or a placeholder: a fan of seven bent,
## tapering blades about half a metre tall (short enough that people's legs
## still show). UV.y runs from 1 at the base to 0 at
## the tips, which the shader sways by.
static func tuft_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.GRASS_TUFT)
	if custom:
		for node in custom.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh:
				custom.free()
				return mesh
		custom.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 7
	for b: int in blades:
		var angle := b * TAU / blades + sin(b * 2.3) * 0.4
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var height := 0.42 + 0.16 * absf(sin(b * 1.7))
		var root := out * (0.08 + 0.07 * absf(cos(b * 3.1)))
		var lean := 0.2 + 0.12 * absf(sin(b * 0.9))
		var width := 0.085
		var base_l := root - side * width
		var base_r := root + side * width
		var mid := root + out * lean * 0.45 + Vector3.UP * height * 0.55
		var mid_l := mid - side * width * 0.7
		var mid_r := mid + side * width * 0.7
		var tip := root + out * lean + Vector3.UP * height
		for tri: Array in [[base_l, 1.0, base_r, 1.0, mid_r, 0.45], [base_l, 1.0, mid_r, 0.45, mid_l, 0.45], [mid_l, 0.45, mid_r, 0.45, tip, 0.0]]:
			for k: int in 3:
				st.set_uv(Vector2(0.5, tri[k * 2 + 1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(tri[k * 2])
	return st.commit()


## The artist's flowers (WI-62), or a placeholder: three thin stalks, each
## topped with a cross of small petal cards. Drawn with the grass shader,
## which colours the petals (UV.y near 0) by the instance's colour.
static func flower_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.FLOWER_TUFT)
	if custom:
		for node in custom.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh:
				custom.free()
				return mesh
		custom.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in 3:
		var angle := s * TAU / 3.0 + 0.5
		var out := Vector3(cos(angle), 0.0, sin(angle)) * (0.05 + 0.04 * s)
		var height := 0.32 + 0.1 * s
		var top := out * 1.6 + Vector3.UP * height
		var side := Vector3(-out.z, 0.0, out.x).normalized() * 0.012
		for tri: Array in [[out - side, 1.0, out + side, 1.0, top + side, 0.12], [out - side, 1.0, top + side, 0.12, top - side, 0.12]]:
			for k: int in 3:
				st.set_uv(Vector2(0.5, tri[k * 2 + 1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(tri[k * 2])
		# The head: two crossed petal cards, tipped a little to the sky.
		var r := 0.07
		for a: float in [0.0, PI * 0.5]:
			var u := Vector3(cos(a + angle), 0.0, sin(a + angle)) * r
			var v := Vector3(-u.z, 0.0, u.x) * 0.5 + Vector3.UP * r * 0.6
			var quad := [top - u - v, top + u - v, top + u + v, top - u + v]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(0.5, 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(quad[idx])
	return st.commit()


## The artist's bush (WI-71), or a placeholder: a low, lumpy mound of
## foliage about 1.4 m across and 1 m tall, its UV.y running from 1 at the
## base to 0 at the top so the grass shader sways and shades it.
static func shrub_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.BUSH)
	if custom:
		for node in custom.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh:
				custom.free()
				return mesh
		custom.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lumps := [Vector3(0.0, 0.42, 0.0), Vector3(0.38, 0.3, 0.12), Vector3(-0.3, 0.32, 0.2), Vector3(0.05, 0.3, -0.35)]
	for c: Vector3 in lumps:
		var r := rng.randf_range(0.36, 0.5)
		var sphere := SphereMesh.new()
		sphere.radius = r
		sphere.height = r * 1.5
		sphere.radial_segments = 8
		sphere.rings = 4
		var arrays := sphere.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in indices:
			var v: Vector3 = verts[i]
			# Knobbly, so it reads as leaves rather than a ball.
			var bump := 1.0 + (sin(v.x * 31.0 + c.x * 7.0) * sin(v.z * 27.0 + v.y * 19.0)) * 0.12
			var p: Vector3 = c + v * bump
			p.y = maxf(p.y, 0.0)
			st.set_normal(normals[i])
			st.set_uv(Vector2(0.5, clampf(1.0 - p.y / 1.0, 0.0, 1.0)))
			st.add_vertex(p)
	return st.commit()


## The artist's pebbles (WI-62), or a placeholder: three or four lumpy,
## flattened stones in a little cluster about 0.4 m across.
static func pebble_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.PEBBLES)
	if custom:
		for node in custom.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh:
				custom.free()
				return mesh
		custom.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for s: int in 4:
		var centre := Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
		var radius := rng.randf_range(0.04, 0.09)
		var squash := rng.randf_range(0.45, 0.7)
		var ring := 6
		var top := centre + Vector3.UP * radius * squash * 1.3
		var points: Array[Vector3] = []
		for k: int in ring:
			var a := k * TAU / ring
			var r := radius * rng.randf_range(0.8, 1.2)
			points.append(centre + Vector3(cos(a) * r, radius * squash * 0.5, sin(a) * r))
		for k: int in ring:
			var a := points[k]
			var b := points[(k + 1) % ring]
			var n := (a - centre + b - centre).normalized() + Vector3.UP * 0.6
			for p: Vector3 in [top, b, a]:
				st.set_normal((p - centre).normalized() if p != top else Vector3.UP)
				st.add_vertex(p)
			for p: Vector3 in [a, b, b - Vector3.UP * radius * squash * 0.7, a, b - Vector3.UP * radius * squash * 0.7, a - Vector3.UP * radius * squash * 0.7]:
				st.set_normal(n.normalized())
				st.add_vertex(p)
	return st.commit()
