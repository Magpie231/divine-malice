class_name LocustSwarm
extends Node3D
## The Locust Swarm (roadmap 81): a churning cloud of insects set down where
## the god points. It eats every field within LOCUST_RADIUS bare over
## LOCUST_EAT_TIME seconds, then drifts downwind for LOCUST_DRIFT_TIME
## seconds, eating whatever fields it passes over. It frightens the people
## under it without hurting them. Rain, a cold snap or a fire within its
## reach kills it. Frees itself once it has gone.

## How high the swarm flies, and how dark the shadow it throws on the
## ground (the terrain's cloud shadows; it reads from the god's height).
const FLIGHT := 5.0
const SHADOW := 0.5

var terrain: Terrain
var time := 0.0
## Fields stripped bare.
var eaten := 0
var dead := false
## Whether the good villages blame the god for it (always: an island event
## sends one unbidden and they blame you anyway, roadmap 73).
var signed := false
## How it ended: "" (it flew off), "rain", "cold" or "fire".
var ended := ""
## Field -> the swarm's age when it strips it.
var _due := {}
var _done := {}
var _rng := RandomNumberGenerator.new()
var _fx: Node3D
var _scan := 0.0


static func create(at: Vector3, ground: Terrain, seed_value: int) -> LocustSwarm:
	var swarm := LocustSwarm.new()
	swarm.terrain = ground
	swarm._rng.seed = seed_value
	swarm.position = Vector3(at.x, maxf(at.y, 0.0), at.z)
	return swarm


func _ready() -> void:
	add_to_group("locust_swarms")
	_fx = MiracleEffects.locusts()
	_fx.scale = Vector3.ONE * (Balance.LOCUST_RADIUS * 2.0 / 20.0)
	add_child(_fx)
	if _fx.get_node_or_null(^"Core") == null:
		# The artist's swarm is too fine to read from the god's height.
		var core := MiracleEffects.locust_core(220, Balance.LOCUST_RADIUS * 0.55)
		core.position.y = FLIGHT / _fx.scale.y
		core.scale = Vector3.ONE / _fx.scale
		_fx.add_child(core)
	Sound.attach_loop(self, &"locusts_loop")
	Events.terrify(global_position, Balance.FEAR_OF_MIRACLE * 0.4, Balance.LOCUST_RADIUS * 1.5, signed)


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the swarm on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	if dead:
		return
	time += dt
	var why := killer()
	if why != "":
		end(why)
		return
	if time >= Balance.LOCUST_EAT_TIME + Balance.LOCUST_DRIFT_TIME:
		end("")
		return
	if time > Balance.LOCUST_EAT_TIME:
		_drift(dt)
	_eat()
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.5
		_frighten(0.5)


## What kills it here and now: "rain", "cold", "fire" or "" (nothing).
func killer() -> String:
	var sky := Weather.current
	if sky and sky.rain_at(global_position) > 0.0:
		return "rain"
	if sky and sky.is_freezing():
		return "cold"
	if FireSystem.current and not FireSystem.current.burning_near(global_position, Balance.LOCUST_RADIUS).is_empty():
		return "fire"
	return ""


## Downwind, at a pace set by the wind.
func _drift(dt: float) -> void:
	var wind := Weather.current.wind if Weather.current else Vector2.ZERO
	var dir := wind.normalized() if wind.length() > 0.1 else Vector2.RIGHT
	var speed := clampf(wind.length() * 0.4, Balance.LOCUST_DRIFT_MIN, Balance.LOCUST_DRIFT_MAX)
	var p := global_position + Vector3(dir.x, 0.0, dir.y) * speed * dt
	p.y = maxf(terrain.height_at(p.x, p.z), 0.0) if terrain else p.y
	global_position = p


## Every field under it is stripped, one by one while it settles and at
## once as it drifts over.
func _eat() -> void:
	for node in get_tree().get_nodes_in_group("fields"):
		var field := node as Field
		if field == null or _done.has(field) or field.is_queued_for_deletion():
			continue
		var d := Vector2(field.global_position.x - global_position.x, field.global_position.z - global_position.z).length()
		if d > Balance.LOCUST_RADIUS + field.footprint_radius() * 0.5:
			continue
		if not _due.has(field):
			var left := Balance.LOCUST_EAT_TIME - time
			_due[field] = time + (_rng.randf_range(0.5, left) if left > 1.0 else _rng.randf_range(0.5, 3.0))
		if time < _due[field]:
			continue
		_done[field] = true
		if field.strip(Balance.LOCUST_FALLOW):
			eaten += 1


## Those under it are frightened and some run from it; nobody is hurt.
func _frighten(dt: float) -> void:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.indoors:
			continue
		var d := Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length()
		if d > Balance.LOCUST_RADIUS:
			continue
		v.add_fear(Balance.LOCUST_FEAR * dt)
		if _rng.randf() < Balance.LOCUST_FLEE * dt:
			v.flee_from(global_position)


## The swarm is gone: [param why] says how ("" if it simply flew off).
func end(why: String) -> void:
	if dead:
		return
	dead = true
	ended = why
	Events.say(Quips.locusts_gone(eaten, why))
	for child in get_children():
		if child is AudioStreamPlayer3D:
			child.queue_free()
	if _fx and is_instance_valid(_fx):
		Effects.stop_looping(_fx, 3.0)
	var tween := create_tween()
	tween.tween_interval(3.2)
	tween.tween_callback(queue_free)
