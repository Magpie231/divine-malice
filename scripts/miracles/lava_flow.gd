class_name LavaFlow
extends MeshInstance3D
## A tongue of lava pouring down from a volcano's rim: it finds its own way
## downhill a point at a time, drawn as a glowing strip over the ground by
## the lava shader. Whatever it reaches burns, buildings are wrecked, and
## anyone standing in it while it is still hot dies. Where it stops it
## cools, darkens and goes, leaving black basalt on the land (Terrain). If
## it reaches the sea it boils it and builds a little new land.
## Every flow is in the group "lava_flows".

## The way it has run, as points on the ground, from the rim.
var points := PackedVector3Array()
## When each point was laid, in the flow's own seconds.
var laid := PackedFloat32Array()
var width := Balance.LAVA_WIDTH
## Seconds since it began to pour.
var age := 0.0
## Whether it has stopped (pooled on the flat, run its length, or met the sea).
var stopped := false

var _terrain: Terrain
var _material: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _dir := Vector3.FORWARD
var _length := 0.0
var _advance := 0.0
var _burn := 0.0
var _sea_land := 0
var _widths := PackedFloat32Array()
var _killed := {}


## A flow starting at [param start] on the rim and setting off along
## [param heading].
static func create(start: Vector3, heading: Vector3, ground: Terrain, seed_value: int) -> LavaFlow:
	var f := LavaFlow.new()
	f._terrain = ground
	f._rng.seed = seed_value
	f._dir = Vector3(heading.x, 0.0, heading.z).normalized()
	if f._dir.length() < 0.5:
		f._dir = Vector3.FORWARD
	f._add_point(start)
	return f


func _ready() -> void:
	add_to_group("lava_flows")
	set_meta(&"fx", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/lava.gdshader")
	_material.set_shader_parameter("cool_time", Balance.LAVA_COOL_TIME)
	var rock := Assets.texture_or_null(Assets.LAVA_TEXTURE)
	if rock:
		_material.set_shader_parameter("has_texture", true)
		_material.set_shader_parameter("crust_texture", rock)
	material_override = _material
	_rebuild()


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the flow on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	age += dt
	if _material:
		_material.set_shader_parameter("now", age)
	if not stopped:
		_advance += Balance.LAVA_SPEED * dt
		var grew := false
		while _advance >= Balance.LAVA_STEP and not stopped:
			_advance -= Balance.LAVA_STEP
			_flow_on()
			grew = true
		if grew:
			_rebuild()
	_burn -= dt
	if _burn <= 0.0:
		_burn = 0.25
		_scald()
	if stopped and not laid.is_empty():
		var cold := age - laid[laid.size() - 1] - Balance.LAVA_COOL_TIME
		if cold > 0.0:
			if _material:
				_material.set_shader_parameter("fade", clampf(1.0 - cold / Balance.LAVA_FADE, 0.0, 1.0))
			if cold >= Balance.LAVA_FADE:
				queue_free()


## How far it has run, in metres.
func length() -> float:
	return _length


## The front of the flow.
func head() -> Vector3:
	return points[points.size() - 1]


## Whether any of it is still hot enough to kill.
func is_hot() -> bool:
	return not laid.is_empty() and age - laid[laid.size() - 1] < Balance.LAVA_DEADLY


## One more point downhill: the lowest ground ahead, within a turn of the way
## it was going, so it meanders but doesn't climb.
func _flow_on() -> void:
	var from := head()
	var best := Vector3.ZERO
	var best_score := INF
	for k: int in 11:
		var turn := deg_to_rad(-75.0 + k * 15.0) + _rng.randf_range(-0.08, 0.08)
		var d := _dir.rotated(Vector3.UP, turn)
		var p := from + d * Balance.LAVA_STEP
		var y := _height(p)
		# Prefer straight on a little, so it doesn't zig-zag on the flat.
		var score := y - from.y + absf(turn) * 0.08
		if score < best_score:
			best_score = score
			best = Vector3(p.x, y, p.z)
	# Pools where every way is uphill.
	if best.y > from.y + 0.25:
		_stop()
		return
	_dir = Vector3(best.x - from.x, 0.0, best.z - from.z).normalized()
	_add_point(best)
	_touch(best)
	if best.y < 0.15:
		_meet_sea(best)
	elif _length >= Balance.LAVA_LENGTH:
		_stop()


func _add_point(p: Vector3) -> void:
	if not points.is_empty():
		_length += Vector2(p.x, p.z).distance_to(Vector2(head().x, head().z))
	points.append(p)
	laid.append(age)
	# Widest a little way down, thinning to the front.
	_widths.append(_rng.randf_range(0.8, 1.15) * clampf(0.55 + _length * 0.06, 0.55, 1.0))


## The front reaches [param p]: the ground goes black, things burn,
## buildings are wrecked.
func _touch(p: Vector3) -> void:
	if _terrain:
		_terrain.add_basalt(p, width * 0.65)
	if not is_inside_tree():
		return
	if FireSystem.current:
		FireSystem.current.ignite_area(p, width * 0.5 + 0.5)
	MiracleEffects.damage_buildings(get_tree(), p, width * 0.5, Balance.LAVA_DAMAGE)


## Lava into the sea: it boils, and a little new land is built.
func _meet_sea(p: Vector3) -> void:
	_sea_land += 1
	if is_inside_tree():
		Effects.lava_steam(get_parent(), Vector3(p.x, 0.2, p.z))
		Sound.play(&"steam", p)
	if LandShaper.current:
		LandShaper.current.shape(p + _dir * 2.0, width * 1.4, Balance.LAVA_SEA_RISE, 3.0)
	if _sea_land >= Balance.LAVA_SEA_LAND:
		_stop()


func _stop() -> void:
	stopped = true


## Anyone standing in it while it is hot dies.
func _scald() -> void:
	if not is_inside_tree() or not is_hot():
		return
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.state == Villager.State.AIRBORNE or _killed.has(v):
			continue
		if distance_to_hot(v.global_position) <= width * 0.5:
			_killed[v] = true
			v.die("lava")


## How far [param p] is, on the ground, from the nearest part of the flow
## that is still hot enough to kill (INF if none is).
func distance_to_hot(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var nearest := INF
	for k: int in points.size():
		if age - laid[k] >= Balance.LAVA_DEADLY:
			continue
		var a := Vector2(points[k].x, points[k].z)
		var b := Vector2(points[mini(k + 1, points.size() - 1)].x, points[mini(k + 1, points.size() - 1)].z)
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		nearest = minf(nearest, q.distance_to(a + ab * t))
	return nearest


## How many it has killed.
func killed() -> int:
	return _killed.size()


func _height(p: Vector3) -> float:
	return _terrain.height_at(p.x, p.z) if _terrain else p.y


func _rebuild() -> void:
	if points.size() < 2:
		mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var rows: Array = []
	for k: int in points.size():
		if k > 0:
			along += points[k].distance_to(points[k - 1])
		var dir := points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]
		dir.y = 0.0
		dir = dir.normalized()
		var side := Vector3(-dir.z, 0.0, dir.x)
		# A rounded front.
		var front := clampf((_length - along) / 2.0 + 0.35, 0.35, 1.0) if not stopped else clampf((_length - along) / 1.5 + 0.5, 0.5, 1.0)
		var half := width * 0.5 * _widths[k] * front
		rows.append([_on_ground(points[k] - side * half), _on_ground(points[k] + side * half), along, laid[k]])
	for k: int in range(1, rows.size()):
		var r0: Array = rows[k - 1]
		var r1: Array = rows[k]
		_vertex(st, r0[0], Vector2(r0[2], 0.0), r0[3])
		_vertex(st, r1[0], Vector2(r1[2], 0.0), r1[3])
		_vertex(st, r1[1], Vector2(r1[2], 1.0), r1[3])
		_vertex(st, r0[0], Vector2(r0[2], 0.0), r0[3])
		_vertex(st, r1[1], Vector2(r1[2], 1.0), r1[3])
		_vertex(st, r0[1], Vector2(r0[2], 1.0), r0[3])
	mesh = st.commit()


func _vertex(st: SurfaceTool, p: Vector3, uv: Vector2, when: float) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(uv)
	st.set_uv2(Vector2(when, 0.0))
	st.add_vertex(to_local(p))


func _on_ground(p: Vector3) -> Vector3:
	var y := _height(p)
	return Vector3(p.x, maxf(y, 0.05) + 0.12, p.z)
