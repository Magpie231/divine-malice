class_name Hellfire
extends Node3D
## The first great miracle: burning stones rain down over an area for a
## while, each bursting like a small fireball where it lands. The wind
## leans the fall. Frees itself once the last stone has landed.

const FALL_TIME := 1.1
const FALL_HEIGHT := 70.0
## How far the wind pushes the start of each fall, per metre per second.
const WIND_LEAN := 2.5

var center := Vector3.ZERO
var terrain: Terrain

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _dropped := 0
var _falling: Array[Dictionary] = []  # {node, from, to, t}


## A rain of fire centred on [param at]. [param ground] gives the height
## of the land (stones that land in the sea fizzle).
static func create(at: Vector3, ground: Terrain, seed_value: int) -> Hellfire:
	var h := Hellfire.new()
	h.center = at
	h.terrain = ground
	h._rng.seed = seed_value
	return h


func _ready() -> void:
	Events.terrify(center, Balance.FEAR_OF_MIRACLE * 1.5, Balance.MIRACLE_FEAR_RADIUS * 1.5)


func _physics_process(delta: float) -> void:
	_time += delta
	var interval := Balance.HELLFIRE_TIME / Balance.HELLFIRE_STONES
	while _dropped < Balance.HELLFIRE_STONES and _time >= _dropped * interval:
		_drop()
	for k: int in range(_falling.size() - 1, -1, -1):
		var stone := _falling[k]
		stone.t += delta / FALL_TIME
		var node: Node3D = stone.node
		var t: float = minf(stone.t, 1.0)
		node.global_position = (stone.from as Vector3).lerp(stone.to, t * t)
		if stone.t >= 1.0:
			_falling.remove_at(k)
			node.queue_free()
			_land(stone.to)
	if _dropped >= Balance.HELLFIRE_STONES and _falling.is_empty():
		queue_free()


## Stones still to land.
func remaining() -> int:
	return Balance.HELLFIRE_STONES - _dropped + _falling.size()


func _drop() -> void:
	_dropped += 1
	# Uniform over the disc, so the middle isn't hit far more than the edge.
	var a := _rng.randf() * TAU
	var r := sqrt(_rng.randf()) * Balance.HELLFIRE_RADIUS
	var to := center + Vector3(cos(a) * r, 0.0, sin(a) * r)
	to.y = terrain.height_at(to.x, to.z) if terrain else center.y
	var wind := Weather.current.wind if Weather.current else Vector2.ZERO
	var from := to + Vector3(-wind.x * WIND_LEAN, FALL_HEIGHT, -wind.y * WIND_LEAN)
	var node := _make_stone()
	# Placed before it enters the tree (the parent may sit anywhere).
	node.position = from
	get_parent().add_child(node)
	_falling.append({"node": node, "from": from, "to": to, "t": 0.0})


func _land(point: Vector3) -> void:
	if point.y < 0.0:
		MiracleEffects.fizzle(get_parent(), Vector3(point.x, 0.0, point.z))
	else:
		MiracleEffects.fireball_blast(get_parent(), point, Balance.HELLFIRE_BLAST_RADIUS, Balance.HELLFIRE_KILL_RADIUS)
		if Corruption.current:
			Corruption.current.blot(point, Balance.CORRUPT_HELLFIRE_RADIUS, Balance.CORRUPT_HELLFIRE)
		if LandShaper.current:
			LandShaper.current.shape(point, Balance.LAND_CRATER_RADIUS, -Balance.LAND_CRATER_DEPTH, Balance.LAND_CRATER_TIME)


## A burning stone: the fireball's art, smaller, or a glowing placeholder.
func _make_stone() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FIREBALL)
	if custom:
		custom.scale = Vector3.ONE * 0.8
		return custom
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.10, 0.05)
	material.emission_enabled = true
	material.emission = Effects.FLAME_COLOR
	material.emission_energy_multiplier = 2.0
	mesh.material_override = material
	root.add_child(mesh)
	var trail := Effects.flames(Vector3(1.0, 1.4, 1.0))
	trail.position.y = -0.5
	root.add_child(trail)
	return root
