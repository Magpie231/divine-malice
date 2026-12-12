class_name FishShoal
extends Node3D
## A shoal of fish in the sea (roadmap 79): a dark, glittering patch just
## under the surface that drifts slowly in water 3 to 15 m deep (deeper and
## farther out in the cold). Fishers take from the nearest one; a shoal
## fished below a quarter of its fish thins and moves away from the shore,
## and grows back a fish every few seconds. Birds wheel low over it, fewer
## as it thins. The hand can scoop a whole
## shoal out of the sea (it comes up as a net of fish), after which it is
## gone for three minutes. Saved by Wildlife. See the design, roadmap 79.

## Bible: the dark backs of fish under water.
const BACKS := Color(0.05, 0.09, 0.12)
## Fish drawn in the placeholder.
const DRAWN := 22
## How far across a shoal is at full size (m).
const SPREAD := 10.0

var terrain: Terrain
var size := 80
var fish := 80.0
## Seconds until a scooped-up shoal is back.
var gone_for := 0.0

var _goal := Vector3.INF
var _rng := RandomNumberGenerator.new()
var _visual: Node3D
var _multimesh: MultiMesh
var _offsets: PackedVector3Array = []
var _clock := 0.0
var _birds: MultiMesh
## Per bird: orbit radius, angle, angular speed, height.
var _orbits: Array[Vector4] = []


func _ready() -> void:
	add_to_group("fish_shoals")
	_rng.seed = get_instance_id()
	_build_visual()
	_build_birds()
	_show_size()


func is_present() -> bool:
	return gone_for <= 0.0 and fish >= 1.0


func fullness() -> float:
	return clampf(fish / maxf(size, 1.0), 0.0, 1.0)


## Takes up to [param amount] fish. A shoal fished thin moves off.
func take(amount: int) -> int:
	if not is_present():
		return 0
	var got := mini(amount, floori(fish))
	fish -= got
	if fullness() < Balance.SHOAL_THIN:
		_goal = Vector3.INF  # Off somewhere quieter.
	_show_size()
	return got


## The hand scoops the shoal out of the sea: it is gone for a while, and
## the hand holds a net of its fish.
func scoop() -> FishNet:
	if not is_present():
		return null
	var net := FishNet.new()
	net.food = Balance.SHOAL_SCOOP_FOOD
	gone_for = Balance.SHOAL_SCOOP_GONE
	visible = false
	get_parent().add_child(net)
	net.global_position = global_position + Vector3.UP * 0.5
	Sound.play(&"splash", global_position)
	return net


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the shoal by [param dt] seconds: it grows back and drifts.
func step(dt: float) -> void:
	_clock += dt
	if visible:
		_wheel_birds(dt)
	if gone_for > 0.0:
		gone_for -= dt
		if gone_for <= 0.0:
			fish = size * 0.5  # Another comes in, smaller.
			visible = true
			_show_size()
		return
	fish = minf(size, fish + dt / Balance.SHOAL_REGROW_TIME)
	if _goal == Vector3.INF or Vector2(_goal.x - global_position.x, _goal.z - global_position.z).length() < 1.0:
		_goal = _next_goal()
		if _goal == Vector3.INF:
			_goal = global_position
	var to := Vector3(_goal.x - global_position.x, 0.0, _goal.z - global_position.z)
	var d := to.length()
	if d > 0.01:
		var speed := Balance.SHOAL_DRIFT_SPEED * (2.0 if fullness() < Balance.SHOAL_THIN else 1.0)
		global_position += to / d * minf(speed * dt, d)
	global_position.y = Terrain.SEA_LEVEL
	_show_size()


## Somewhere to drift to: water of the right depth within 25 m, farther
## from the land when the shoal is thin.
func _next_goal() -> Vector3:
	if terrain == null:
		return Vector3.INF
	var thin := fullness() < Balance.SHOAL_THIN
	for _try: int in 20:
		var a := _rng.randf() * TAU
		var p := global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(8.0, 25.0)
		if not good_water(terrain, p):
			continue
		if thin and terrain.height_at(p.x, p.z) > terrain.height_at(global_position.x, global_position.z):
			continue  # Out into deeper water, away from the nets.
		return p
	return Vector3.INF


## Whether a shoal may swim at [param p]: deep enough (deeper in the cold)
## and within reach of the land.
static func good_water(terrain: Terrain, p: Vector3) -> bool:
	if not terrain.is_inside(p.x, p.z):
		return false
	var depth := -terrain.height_at(p.x, p.z)
	var shallowest := Balance.SHOAL_COLD_DEPTH if cold() else Balance.SHOAL_DEPTH.x
	var deepest := Balance.SHOAL_DEPTH.y * (2.0 if cold() else 1.0)
	if depth < shallowest or depth > deepest:
		return false
	return terrain.nearest_shore(p, Balance.SHOAL_REACH) != Vector3.INF


## The cold season: a cold snap, or the hungry months.
static func cold() -> bool:
	if Weather.current and Weather.current.cold > 0.3:
		return true
	return Seasons.current != null and Seasons.current.season() == Seasons.Season.HUNGRY


## The nearest shoal with fish in it within [param reach] of [param from].
static func nearest(scene_tree: SceneTree, from: Vector3, reach: float) -> FishShoal:
	var best: FishShoal = null
	var best_d := reach
	for node in scene_tree.get_nodes_in_group("fish_shoals"):
		var shoal := node as FishShoal
		if shoal == null or not shoal.is_present() or shoal.is_queued_for_deletion():
			continue
		var d := Vector2(shoal.global_position.x - from.x, shoal.global_position.z - from.z).length()
		if d < best_d:
			best_d = d
			best = shoal
	return best


## The shoal under [param point], if any.
static func at_point(scene_tree: SceneTree, point: Vector3) -> FishShoal:
	var shoal := nearest(scene_tree, point, SPREAD * 0.7)
	return shoal


func capture() -> Dictionary:
	return {"at": global_position, "size": size, "fish": fish, "gone": gone_for}


func apply(data: Dictionary) -> void:
	size = int(data.get("size", size))
	fish = float(data.get("fish", size))
	gone_for = float(data.get("gone", 0.0))
	visible = gone_for <= 0.0
	_show_size()


# --- Look ---------------------------------------------------------------

## The shoal's look grows and shrinks with the fish left (0.6 to 1.4).
func _show_size() -> void:
	if _visual:
		_visual.scale = Vector3.ONE * lerpf(0.6, 1.4, fullness())
	if _birds:
		_birds.visible_instance_count = birds_shown()


## How many birds wheel over it: all of them over a full shoal, none over
## an empty one.
func birds_shown() -> int:
	return 0 if not is_present() else clampi(ceili(Balance.SHOAL_BIRDS * fullness()), 1, Balance.SHOAL_BIRDS)


## Birds circling low over the shoal (the wildlife's bird and its
## wing-beat shader), diving now and then.
func _build_birds() -> void:
	_birds = MultiMesh.new()
	_birds.transform_format = MultiMesh.TRANSFORM_3D
	_birds.use_custom_data = true
	_birds.mesh = BirdFlock.bird_mesh()
	_birds.instance_count = Balance.SHOAL_BIRDS
	var turn := 1.0 if _rng.randf() < 0.5 else -1.0
	for i: int in Balance.SHOAL_BIRDS:
		_orbits.append(Vector4(_rng.randf_range(3.0, 7.5), _rng.randf() * TAU, turn * _rng.randf_range(0.5, 0.85), _rng.randf_range(6.0, 10.0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Birds"
	mmi.multimesh = _birds
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bird.gdshader")
	mat.set_shader_parameter("color", BirdFlock.PLUMAGE)
	mmi.material_override = mat
	mmi.custom_aabb = AABB(Vector3(-12, 0, -12), Vector3(24, 14, 24))
	add_child(mmi)
	_wheel_birds(0.0)


## Where bird [param i] is, over the shoal. Now and then one drops
## towards the water and climbs again.
func bird_at(i: int) -> Vector3:
	var o := _orbits[i]
	var dip := maxf(sin(_clock * 0.35 + i * 2.1), 0.0)
	return Vector3(cos(o.y) * o.x, o.w - 4.5 * pow(dip, 6.0), sin(o.y) * o.x)


func _wheel_birds(dt: float) -> void:
	if _birds == null:
		return
	for i: int in _orbits.size():
		var o := _orbits[i]
		o.y = wrapf(o.y + o.z * dt, 0.0, TAU)
		_orbits[i] = o
		var at := bird_at(i)
		var dip := maxf(sin(_clock * 0.35 + i * 2.1), 0.0)
		var ahead := Vector3(-sin(o.y), 0.0, cos(o.y)) * signf(o.z)
		var basis := Basis.from_euler(Vector3(0.0, atan2(-ahead.x, -ahead.z), -0.35 * signf(o.z)))
		_birds.set_instance_transform(i, Transform3D(basis, at))
		var flap := clampf(0.3 + 0.5 * sin(_clock * 0.9 + i * 1.3) + 1.5 * pow(dip, 4.0), 0.0, 1.0)
		_birds.set_instance_custom_data(i, Color(float(i) * 2.399, flap, 0.0, 0.0))


func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.FX_FISH_SHOAL)
	if custom:
		for node: Node in [custom as Node] + custom.find_children("*", "", true, false):
			if node is CPUParticles3D or node is GPUParticles3D:
				node.set("emitting", true)
		_visual = custom
		add_child(custom)
		return
	# Dark fish shapes circling just under the surface.
	_visual = Node3D.new()
	add_child(_visual)
	var body := SphereMesh.new()
	body.radius = 0.5
	body.height = 1.0
	body.radial_segments = 6
	body.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(BACKS, 0.75)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body.material = material
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.mesh = body
	_multimesh.instance_count = DRAWN
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _multimesh
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(mmi)
	for k: int in DRAWN:
		# Radius, angle and speed of each fish's circling.
		_offsets.append(Vector3(sqrt(_rng.randf()) * SPREAD * 0.45, _rng.randf() * TAU, _rng.randf_range(0.25, 0.6) * (1.0 if k % 3 else -1.0)))


func _process(_delta: float) -> void:
	if _multimesh == null or not visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	for k: int in DRAWN:
		var o := _offsets[k]
		var a := o.y + t * o.z
		var p := Vector3(cos(a) * o.x, -0.12, sin(a) * o.x)
		var heading := a + (PI * 0.5 if o.z > 0.0 else -PI * 0.5)
		var basis := Basis(Vector3.UP, -heading).scaled(Vector3(0.18, 0.06, 0.55))
		_multimesh.set_instance_transform(k, Transform3D(basis, p))
