class_name Volcano
extends Node3D
## The Volcano great miracle. The ground rumbles and swells into a cone
## where the god points, with a crater in its top; then it blows. Molten
## lava churns in the crater, a column of ash and embers climbs into the
## sky, burning bombs of lava rain down all round, and tongues of lava pour
## over the rim and run downhill, burning and wrecking whatever they reach
## and boiling the sea. When the eruption ends the crater cools and smokes.
## The mountain stays, and so does the black rock where the lava ran.
## Frees itself once the crater has cooled; its flows go their own way.

var center := Vector3.ZERO
var terrain: Terrain
var flows: Array[LavaFlow] = []

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _erupted := false
var _ended := false
var _next_bomb := 0.0
var _next_fear := 0.0
var _next_puff := 0.0
var _flows_started := 0
var _first_heading := 0.0
var _bombs: Array[Dictionary] = []  # {node, from, to, t, time, peak}
var _killed := 0
var _pool: MeshInstance3D
var _pool_material: ShaderMaterial
var _plume: Node3D
var _light: OmniLight3D


## A volcano rising at [param at].
static func create(at: Vector3, ground: Terrain, seed_value: int) -> Volcano:
	var v := Volcano.new()
	v.center = at
	v.terrain = ground
	v._rng.seed = seed_value
	v._first_heading = v._rng.randf() * TAU
	return v


func _ready() -> void:
	if LandShaper.current:
		LandShaper.current.shape(center, Balance.VOLCANO_RADIUS, Balance.VOLCANO_HEIGHT, Balance.VOLCANO_RISE_TIME)
		LandShaper.current.shape(center, Balance.VOLCANO_CRATER_RADIUS, -Balance.VOLCANO_CRATER_DEPTH, Balance.VOLCANO_RISE_TIME)
	Sound.play(&"quake", center)
	Events.shake_ground(center, 0.6, Balance.VOLCANO_RISE_TIME)
	Events.terrify(center, Balance.FEAR_OF_MIRACLE * 1.5, Balance.MIRACLE_FEAR_RADIUS * 2.0)
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)
	_make_pool()


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the volcano on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	_time += dt
	var vent := vent_point()
	if _pool:
		# High enough that the lake's edge is hidden under the crater's walls.
		_pool.global_position = vent + Vector3.UP * 1.6
	if not _erupted:
		# Rumbling and rising: dust and smoke puff from the swelling top.
		_next_puff -= dt
		if _next_puff <= 0.0:
			_next_puff = 1.2
			Effects.quake_dust(get_parent(), vent)
		if _time >= Balance.VOLCANO_RISE_TIME:
			_erupt()
	elif not _ended:
		var t := _time - Balance.VOLCANO_RISE_TIME
		while _flows_started < Balance.LAVA_FLOWS.size() and t >= Balance.LAVA_FLOWS[_flows_started]:
			_pour()
		_next_bomb -= dt
		while _next_bomb <= 0.0:
			_next_bomb += Balance.VOLCANO_BOMB_EVERY * _rng.randf_range(0.6, 1.4)
			_throw_bomb()
		_next_fear -= dt
		if _next_fear <= 0.0:
			_next_fear = Balance.VOLCANO_FEAR_EVERY
			Events.terrify(center, Balance.VOLCANO_FEAR, Balance.MIRACLE_FEAR_RADIUS * 1.5)
		if _light:
			_light.light_energy = 6.0 + sin(_time * 7.0) * 1.2 + sin(_time * 2.3) * 1.5
		if t >= Balance.VOLCANO_ERUPT_TIME:
			_end_eruption()
	else:
		var cooling := clampf((_time - Balance.VOLCANO_RISE_TIME - Balance.VOLCANO_ERUPT_TIME) / Balance.VOLCANO_COOL_TIME, 0.0, 1.0)
		if _pool_material:
			_pool_material.set_shader_parameter("heat", 1.0 - cooling)
		if _light:
			_light.light_energy = 6.0 * (1.0 - cooling)
		if cooling >= 1.0 and _bombs.is_empty():
			queue_free()
	_fly_bombs(dt)


## The bottom of the crater, where the lava wells up.
func vent_point() -> Vector3:
	var y := terrain.height_at(center.x, center.z) if terrain else center.y
	return Vector3(center.x, y, center.z)


## Whether it is erupting now.
func is_erupting() -> bool:
	return _erupted and not _ended


## How many it has killed so far, bombs and lava together.
func killed() -> int:
	var total := _killed
	for flow in flows:
		if is_instance_valid(flow):
			total += flow.killed()
	return total


func _erupt() -> void:
	_erupted = true
	var vent := vent_point()
	if _pool_material:
		_pool_material.set_shader_parameter("heat", 1.0)
	Sound.play(&"eruption", vent)
	Events.shake_ground(vent, 1.0, 4.0)
	Events.terrify(center, Balance.FEAR_OF_MIRACLE * 2.0, Balance.MIRACLE_FEAR_RADIUS * 2.0)
	Effects.explosion(get_parent(), vent + Vector3.UP * 2.0, 6.0)
	if terrain:
		terrain.add_basalt(center, Balance.VOLCANO_CRATER_RADIUS * 1.5)
	if Corruption.current:
		Corruption.current.blot(center, Balance.VOLCANO_RADIUS * 0.6, 0.8)
	_plume = Effects.ash_plume(get_parent(), vent)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.omni_range = 40.0
	_light.light_energy = 6.0
	_light.shadow_enabled = false
	add_child(_light)
	_light.global_position = vent + Vector3.UP * 6.0


func _end_eruption() -> void:
	_ended = true
	if _plume and is_instance_valid(_plume):
		Effects.stop_looping(_plume, 10.0)
	_plume = null


## A tongue of lava over the rim, each a third of the way round from the last.
func _pour() -> void:
	var heading := _first_heading + _flows_started * TAU / Balance.LAVA_FLOWS.size() + _rng.randf_range(-0.4, 0.4)
	_flows_started += 1
	var dir := Vector3(cos(heading), 0.0, sin(heading))
	var start := center + dir * Balance.VOLCANO_CRATER_RADIUS * 0.7
	start.y = terrain.height_at(start.x, start.z) if terrain else center.y
	var flow := LavaFlow.create(start, dir, terrain, _rng.randi())
	get_parent().add_child(flow)
	flows.append(flow)


func _throw_bomb() -> void:
	var a := _rng.randf() * TAU
	var r := lerpf(Balance.VOLCANO_BOMB_MIN, Balance.VOLCANO_BOMB_MAX, sqrt(_rng.randf()))
	var to := center + Vector3(cos(a) * r, 0.0, sin(a) * r)
	to.y = terrain.height_at(to.x, to.z) if terrain else center.y
	var from := vent_point() + Vector3.UP * 2.0
	var node := _make_bomb()
	node.position = from
	get_parent().add_child(node)
	_bombs.append({"node": node, "from": from, "to": to, "t": 0.0, "time": lerpf(1.6, 3.2, r / Balance.VOLCANO_BOMB_MAX), "peak": r * 0.7 + 10.0})


func _fly_bombs(dt: float) -> void:
	for k: int in range(_bombs.size() - 1, -1, -1):
		var bomb := _bombs[k]
		bomb.t += dt / bomb.time
		var t: float = minf(bomb.t, 1.0)
		var node: Node3D = bomb.node
		if is_instance_valid(node):
			var p: Vector3 = (bomb.from as Vector3).lerp(bomb.to, t)
			p.y += bomb.peak * 4.0 * t * (1.0 - t)
			node.global_position = p
			node.rotate_x(dt * 3.0)
		if bomb.t >= 1.0:
			_bombs.remove_at(k)
			if is_instance_valid(node):
				node.queue_free()
			land_bomb(bomb.to)


## A lava bomb comes down at [param point].
func land_bomb(point: Vector3) -> void:
	if point.y < 0.0:
		Effects.steam(get_parent(), Vector3(point.x, 0.2, point.z))
		return
	var tree := get_tree()
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held:
			continue
		var d := v.global_position.distance_to(point)
		if d <= Balance.VOLCANO_BOMB_KILL:
			_killed += 1
			v.die("lava")
		elif d <= Balance.VOLCANO_BOMB_RADIUS:
			var away := (v.global_position - point)
			away.y = 0.0
			v.knock(away.normalized() * 3.0 + Vector3.UP * 3.0, true)
	MiracleEffects.damage_buildings(tree, point, Balance.VOLCANO_BOMB_RADIUS, Balance.VOLCANO_BOMB_DAMAGE)
	if FireSystem.current:
		FireSystem.current.ignite_area(point, Balance.VOLCANO_BOMB_RADIUS * 0.6)
	if terrain:
		terrain.add_basalt(point, 1.8, 0.7)
	Effects.lava_splash(get_parent(), point)
	Sound.play(&"bomb", point)


## A burning lump of lava: the art, or a crusted glowing rock trailing smoke.
func _make_bomb() -> Node3D:
	var custom := Assets.instance_or_null(Assets.LAVA_BOMB)
	if custom:
		return custom
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.6
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.06, 0.04)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.42, 0.1)
	material.emission_energy_multiplier = 2.5
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	root.add_child(Effects.bomb_trail())
	return root


## The crater's pool of lava, drawn by the lava shader.
func _make_pool() -> void:
	_pool = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var size := Balance.VOLCANO_CRATER_RADIUS * 1.1
	plane.size = Vector2(size, size)
	_pool.mesh = plane
	_pool_material = ShaderMaterial.new()
	_pool_material.shader = load("res://shaders/lava.gdshader")
	_pool_material.set_shader_parameter("pool", true)
	# Only a sullen glow until it blows.
	_pool_material.set_shader_parameter("heat", 0.3)
	var rock := Assets.texture_or_null(Assets.LAVA_TEXTURE)
	if rock:
		_pool_material.set_shader_parameter("has_texture", true)
		_pool_material.set_shader_parameter("crust_texture", rock)
	_pool.material_override = _pool_material
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.set_meta(&"fx", true)
	add_child(_pool)
