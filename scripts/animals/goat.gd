class_name Goat
extends Grabbable
## A goat: wild in a herd, or kept in a village's pen. It grazes and
## ambles, runs from anything frightening and, given a big enough fright,
## stampedes with its herd, trampling people and fields in its way. The hand
## can pick it up, throw it, pen it or lay it on an altar. It catches the
## plague as people do, and passes it on. See the design's "Animals".
##
## Like a villager, a goat on its feet is a frozen kinematic body moved
## over the terrain by tick(); only a thrown goat is handed to physics.

enum State { GRAZE, WALK, FLEE, STAMPEDE, HELD, AIRBORNE, PLACING, DEAD }

## Coats, picked per goat: dark brown, grey, black, cream.
const COATS := [Color(0.30, 0.21, 0.14), Color(0.46, 0.43, 0.40), Color(0.12, 0.11, 0.11), Color(0.74, 0.69, 0.57)]
## Bible: sickness.
const SICK_TINT := Color(0.55, 0.60, 0.22)
const PLACE_TIME := 0.4

var state := State.GRAZE
## The wild herd it belongs to, or -1 (penned, or not yet in one).
var herd := -1
## The pen it lives in, if it is a village's.
var pen: GoatPen
var kid := false
## Seconds since it was born (kids grow up at Balance.GOAT_GROW_TIME).
var age := 0.0
var health := Villager.Health.WELL
var health_time := 0.0
var cause := ""
var terrain: Terrain
var coat := 0

var _rng := RandomNumberGenerator.new()
var _dest := Vector3.ZERO
var _timer := 0.0
var _run_dir := Vector3.FORWARD
var _visual: Node3D
var _anim: AnimationPlayer
var _legs: Array[Node3D] = []
var _head: Node3D
var _coat_material: StandardMaterial3D
var _phase := 0.0
var _moving := false
var _rest_time := 0.0
var _landed := false
var _place_from := Vector3.ZERO
var _place_to := Vector3.ZERO
var _dead_for := 0.0
var _cough_in := 0.0
## What this stampede has already trampled (instance ids).
var _trampled := {}


func _ready() -> void:
	idle_when_still = false  # Goats walk by script, frozen or not.
	super()
	add_to_group("goats")
	collision_layer = VILLAGER_LAYER
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	mass = 40.0
	hold_offset = 0.9
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.45, 0.8, 1.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.45
	add_child(collision)
	_rng.seed = get_instance_id()
	if coat < 0 or coat >= COATS.size():
		coat = _rng.randi_range(0, COATS.size() - 1)
	_build_visual()
	_timer = _rng.randf_range(0.0, 4.0)
	_apply_size()


func is_alive() -> bool:
	return state != State.DEAD


## On its own four feet, doing goat things (not held, flying or dead).
func is_on_foot() -> bool:
	return state in [State.GRAZE, State.WALK, State.FLEE, State.STAMPEDE]


func is_stampeding() -> bool:
	return state == State.STAMPEDE


## Shown when the god's hand hovers or selects it.
func describe() -> String:
	var what := "A kid" if kid else "A goat"
	var where := "of the pen" if pen else ("wild" if herd >= 0 else "loose")
	var how := ""
	match health:
		Villager.Health.SICK:
			how = ", sick"
		Villager.Health.INCUBATING:
			how = ""  # Nobody can tell yet.
	if not is_alive():
		return "A dead goat"
	return "%s, %s%s" % [what, where, how]


# --- The hand -----------------------------------------------------------

func grab() -> void:
	var was_on_foot := is_on_foot()
	super()
	if not is_alive():
		return
	state = State.HELD
	_moving = false
	if was_on_foot:
		Sound.play(&"bleat", global_position)
		if Herds.current and herd >= 0:
			Herds.current.alarm(herd, global_position, self)


func release(velocity: Vector3) -> void:
	super(velocity)
	if not is_alive():
		return
	state = State.AIRBORNE
	_rest_time = 0.0
	_landed = false
	collision_mask = RESTING_MASK | VILLAGER_LAYER


## Set down gently: it floats to the ground, then belongs wherever it
## landed (a pen, the altar, or the wild).
func drop_at(point: Vector3) -> void:
	if not is_alive():
		super(point)
		return
	is_held = false
	_place_from = global_position
	var altar := _altar_near(point)
	if altar:
		_place_to = altar.slab_point()
	else:
		_place_to = Vector3(point.x, terrain.height_at(point.x, point.z) if terrain else point.y, point.z)
	_timer = PLACE_TIME
	state = State.PLACING


## Where it ended up decides whose it is.
func _settle_at(point: Vector3) -> void:
	var altar := _altar_near(point)
	if altar:
		altar.receive_goat(self)
		return
	var near_pen := GoatPen.with_room_near(get_tree(), point, self)
	if near_pen:
		join_pen(near_pen)
	elif pen == null or not pen.contains(point, 2.0):
		pen = null
		if Herds.current:
			Herds.current.join_nearest(self)
	state = State.GRAZE
	_timer = _rng.randf_range(1.0, 3.0)


## Joins [param new_pen]'s goats: the village's now.
func join_pen(new_pen: GoatPen) -> void:
	pen = new_pen
	herd = -1


func _altar_near(point: Vector3) -> Altar:
	for node in get_tree().get_nodes_in_group("altars"):
		var altar := node as Altar
		if altar and Vector2(altar.global_position.x - point.x, altar.global_position.z - point.z).length() <= Altar.SLAB_RADIUS + 1.5:
			return altar
	return null


# --- Frights ------------------------------------------------------------

## Something frightening of [param amount] happened at [param point].
func frighten(point: Vector3, amount: float) -> void:
	if not is_on_foot():
		return
	if amount >= Balance.GOAT_STAMPEDE_FEAR and herd >= 0 and Herds.current:
		Herds.current.stampede(herd, point)
		return
	flee_from(point)


## Runs from [param point] for a few seconds.
func flee_from(point: Vector3) -> void:
	if not is_on_foot() or state == State.STAMPEDE:
		return
	var away := Vector3(global_position.x - point.x, 0.0, global_position.z - point.z)
	_run_dir = away.normalized() if away.length() > 0.1 else Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
	_timer = Balance.GOAT_FLEE_TIME * _rng.randf_range(0.8, 1.2)
	state = State.FLEE


## Off flat out along [param direction], trampling whatever is in the way.
## Penned goats only run about their yard.
func stampede(direction: Vector3) -> void:
	if not is_on_foot():
		return
	if pen:
		flee_from(global_position - direction)
		return
	_run_dir = Vector3(direction.x, 0.0, direction.z).normalized()
	_timer = Balance.GOAT_STAMPEDE_TIME * _rng.randf_range(0.9, 1.1)
	_trampled.clear()
	state = State.STAMPEDE


func _calm() -> void:
	var was := state
	state = State.GRAZE
	_timer = _rng.randf_range(2.0, 5.0)
	if was == State.STAMPEDE and herd >= 0 and Herds.current:
		Herds.current.settle(herd)


# --- Plague -------------------------------------------------------------

func can_catch() -> bool:
	return is_alive() and health == Villager.Health.WELL


## Catches the plague, if it can. Returns whether it did.
func infect() -> bool:
	if not can_catch():
		return false
	health = Villager.Health.INCUBATING
	health_time = Balance.PLAGUE_INCUBATION * _rng.randf_range(0.7, 1.3)
	return true


func _illness(delta: float) -> void:
	if health != Villager.Health.INCUBATING and health != Villager.Health.SICK:
		return
	health_time -= delta
	if health == Villager.Health.SICK:
		_cough_in -= delta
		if _cough_in <= 0.0:
			_cough_in = _rng.randf_range(4.0, 9.0)
			Sound.play(&"cough", global_position, -6.0, 0.08, 1.5)
	if health_time > 0.0:
		return
	if health == Villager.Health.INCUBATING:
		health = Villager.Health.SICK
		health_time = Balance.PLAGUE_SICK_TIME * _rng.randf_range(0.8, 1.2)
		_tint()
		return
	if _rng.randf() < Balance.GOAT_PLAGUE_DEATH:
		die("plague")
	else:
		health = Villager.Health.IMMUNE
		_tint()


# --- Death --------------------------------------------------------------

func die(how: String) -> void:
	if not is_alive():
		return
	cause = how
	var was_held := is_held
	state = State.DEAD
	_moving = false
	pen = null
	var old_herd := herd
	herd = -1
	if how != "sacrificed":
		Sound.play(&"bleat", global_position, -4.0, 0.08, 0.7)
	if Herds.current and old_herd >= 0:
		Herds.current.alarm(old_herd, global_position, self)
	if _anim and _anim.has_animation(&"dead"):
		_anim.play(&"dead")
	elif _visual:
		_visual.rotation.z = PI * 0.5
		_visual.position.y = 0.25
	if not was_held and freeze:
		var p := global_position
		if terrain:
			global_position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)


## Kills goats within [param kill_radius] of [param point] and flings the
## rest within [param radius] (a fireball, a lightning bolt).
static func blast(scene_tree: SceneTree, point: Vector3, kill_radius: float, radius: float, strength: float, how: String) -> void:
	for node in scene_tree.get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or not goat.is_alive() or goat.is_held:
			continue
		var d := goat.global_position.distance_to(point)
		if d <= kill_radius:
			goat.die(how)
		elif d <= radius:
			var away := goat.global_position - point
			away.y = 0.0
			var dir := away.normalized() if away.length() > 0.01 else Vector3.RIGHT
			goat.release((dir + Vector3.UP * 0.8) * strength * (1.0 - 0.6 * d / radius))


# --- Simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_dead_for += delta
		if _dead_for >= Balance.GOAT_DEAD_TIME and not is_held:
			queue_free()
			return
		if not freeze:
			super(delta)
		return
	if state == State.AIRBORNE:
		super(delta)
		if _landed:
			linear_damp = maxf(linear_damp, 2.0)
			angular_damp = maxf(angular_damp, 6.0)
		_check_rest(delta)
		_animate(delta)
		return
	if is_held:
		_animate(delta)
		return
	tick(delta)


## Kept where it stands for [param seconds] (grazing): held by the horns
## for the knife. A running goat isn't caught this way.
func hold_still(seconds: float) -> void:
	if state == State.GRAZE or state == State.WALK:
		state = State.GRAZE
		_timer = maxf(_timer, seconds)


## Advances the goat by [param delta] seconds.
func tick(delta: float) -> void:
	if kid:
		age += delta
		if age >= Balance.GOAT_GROW_TIME:
			kid = false
			_apply_size()
	_illness(delta)
	if not is_alive():
		return
	_moving = false
	match state:
		State.GRAZE:
			_timer -= delta
			if _timer <= 0.0:
				_pick_wander()
		State.WALK:
			_moving = true
			if _step_towards(_dest, Balance.GOAT_WALK_SPEED * (0.6 if health == Villager.Health.SICK else 1.0), delta):
				state = State.GRAZE
				_timer = _rng.randf_range(3.0, 9.0)
		State.FLEE:
			_moving = true
			_timer -= delta
			if not _run(delta, Balance.GOAT_RUN_SPEED) or _timer <= 0.0:
				_calm()
		State.STAMPEDE:
			_moving = true
			_timer -= delta
			if not _run(delta, Balance.GOAT_STAMPEDE_SPEED):
				_calm()
			else:
				_trample()
				if _timer <= 0.0:
					_calm()
		State.PLACING:
			_timer -= delta
			var k := 1.0 - clampf(_timer / PLACE_TIME, 0.0, 1.0)
			global_position = _place_from.lerp(_place_to, k)
			if _timer <= 0.0:
				if terrain and terrain.height_at(_place_to.x, _place_to.z) < -Balance.DROWN_DEPTH:
					die("drowned")  # Set down gently in deep water: it goes under all the same.
				else:
					_settle_at(_place_to)
	_animate(delta)


## A spot to amble to: about the pen's yard, the herd's grazing ground, or
## near where it stands.
func _pick_wander() -> void:
	var centre := global_position
	if pen and is_instance_valid(pen):
		_dest = pen.yard_point(_rng)
		state = State.WALK
		return
	if herd >= 0 and Herds.current:
		centre = Herds.current.home_of(herd, global_position)
	var a := _rng.randf() * TAU
	var r := _rng.randf() * Balance.HERD_SPREAD
	var to := centre + Vector3(cos(a), 0.0, sin(a)) * r
	if _can_stand(to):
		_dest = to
		state = State.WALK
	else:
		_timer = _rng.randf_range(1.0, 3.0)


## Walks towards [param goal]; true once there (or if the way is barred).
func _step_towards(goal: Vector3, speed: float, delta: float) -> bool:
	var flat := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	var d := flat.length()
	if d < 0.3:
		return true
	var step := flat / d * minf(speed * delta, d)
	var next := global_position + step
	if not _can_stand(next):
		return true
	_place(next, flat)
	return false


## Runs along _run_dir, swerving round water and walls. False if it can't.
func _run(delta: float, speed: float) -> bool:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var dir := _run_dir.rotated(Vector3.UP, turn)
		var next := global_position + dir * speed * delta
		if pen and is_instance_valid(pen) and not pen.contains(next, -0.6):
			continue  # The fence.
		if _can_stand(next):
			_run_dir = dir
			_place(next, dir)
			return true
	return false


func _place(at: Vector3, facing: Vector3) -> void:
	var ground := terrain.height_at(at.x, at.z) if terrain else at.y
	global_position = Vector3(at.x, ground, at.z)
	if facing.length() > 0.01:
		rotation.y = atan2(-facing.x, -facing.z)


## Dry, not too steep, and not inside a wall.
func _can_stand(p: Vector3) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.z) or terrain.height_at(p.x, p.z) < 0.4:
		return false
	if terrain.normal_at(p.x, p.z).y < 0.6:
		return false
	var nav := terrain.nav()
	return nav == null or nav.is_walkable(nav.cell_of(p))


## A stampede knocks people off their feet and flattens crops.
func _trample() -> void:
	var p := global_position
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or _trampled.has(v.get_instance_id()):
			continue
		if Vector2(v.global_position.x - p.x, v.global_position.z - p.z).length() > Balance.GOAT_TRAMPLE_REACH:
			continue
		_trampled[v.get_instance_id()] = true
		v.add_fear(Balance.GOAT_TRAMPLE_FEAR)
		v.knock(_run_dir * Balance.GOAT_TRAMPLE_KNOCK + Vector3.UP * 3.0, true)
	for node in get_tree().get_nodes_in_group("fields"):
		var field := node as Field
		if field == null or _trampled.has(field.get_instance_id()) or not field.contains(p):
			continue
		_trampled[field.get_instance_id()] = true
		if field.trample() and Herds.current:
			Herds.current.report_trampled(field)


func _check_rest(delta: float) -> void:
	if linear_velocity.length() < 0.6 and angular_velocity.length() < 1.5:
		_rest_time += delta
	else:
		_rest_time = 0.0
	if _rest_time > 0.3 or sleeping:
		_stand_up()


## Back on its feet after a throw, or drowned if it came down in deep water.
func _stand_up() -> void:
	var p := global_position
	var ground := terrain.height_at(p.x, p.z) if terrain else p.y
	if ground < -Balance.DROWN_DEPTH:
		die("drowned")
		return
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = 0
	global_position = Vector3(p.x, ground, p.z)
	rotation = Vector3(0.0, rotation.y, 0.0)
	_settle_at(global_position)


func _on_body_entered(body: Node) -> void:
	if state != State.AIRBORNE:
		super(body)
		return
	if not _landed and _last_speed > 4.0 and _last_speed <= Balance.LETHAL_IMPACT_SPEED:
		Sound.play(&"thud", global_position, linear_to_db(clampf(_last_speed / Balance.LETHAL_IMPACT_SPEED, 0.3, 1.0)))
	_landed = true
	if body is Villager and (body as Villager).is_alive() and _last_speed > Balance.CRUSH_SPEED:
		(body as Villager).die("bowled")
	if _last_speed > Balance.LETHAL_IMPACT_SPEED:
		Sound.play(&"splat", global_position)
		die("splat")


# --- Look ---------------------------------------------------------------

func _apply_size() -> void:
	if _visual:
		_visual.scale = Vector3.ONE * (Balance.GOAT_KID_SCALE if kid else 1.0)


func _tint() -> void:
	if _coat_material == null:
		return
	var base: Color = COATS[coat]
	_coat_material.albedo_color = base.lerp(SICK_TINT, 0.45) if health == Villager.Health.SICK else base


## The artist's model if there is one (its clips are played by name: idle,
## walk, run, graze, held, dead), or a placeholder: a boxy body on four
## swinging legs, a head with swept-back horns and a beard, and a tail.
func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.GOAT)
	if custom:
		_visual = custom
		add_child(custom)
		_anim = custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		return
	_visual = Node3D.new()
	add_child(_visual)
	_coat_material = StandardMaterial3D.new()
	_coat_material.albedo_color = COATS[coat]
	_coat_material.roughness = 0.95
	var dark := VillageStyle.material(Color(0.10, 0.08, 0.07))
	var horn := VillageStyle.material(Color(0.55, 0.50, 0.40))
	var body := BoxMesh.new()
	body.size = Vector3(0.38, 0.38, 0.85)
	VillageStyle._add(_visual, body, Vector3(0.0, 0.62, 0.0), _coat_material)
	var leg := BoxMesh.new()
	leg.size = Vector3(0.08, 0.46, 0.08)
	for corner: Vector2 in [Vector2(-0.13, -0.32), Vector2(0.13, -0.32), Vector2(-0.13, 0.32), Vector2(0.13, 0.32)]:
		var hip := Node3D.new()
		hip.position = Vector3(corner.x, 0.46, corner.y)
		_visual.add_child(hip)
		VillageStyle._add(hip, leg, Vector3(0.0, -0.23, 0.0), _coat_material)
		var hoof := BoxMesh.new()
		hoof.size = Vector3(0.09, 0.06, 0.1)
		VillageStyle._add(hip, hoof, Vector3(0.0, -0.44, 0.0), dark)
		_legs.append(hip)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.78, -0.42)
	_visual.add_child(_head)
	var neck := BoxMesh.new()
	neck.size = Vector3(0.18, 0.3, 0.18)
	var n := VillageStyle._add(_head, neck, Vector3(0.0, 0.08, -0.04), _coat_material)
	n.rotation.x = 0.5
	var skull := BoxMesh.new()
	skull.size = Vector3(0.18, 0.18, 0.32)
	VillageStyle._add(_head, skull, Vector3(0.0, 0.2, -0.2), _coat_material)
	var horn_mesh := CylinderMesh.new()
	horn_mesh.top_radius = 0.01
	horn_mesh.bottom_radius = 0.035
	horn_mesh.height = 0.28
	horn_mesh.radial_segments = 5
	for x: float in [-0.06, 0.06]:
		var h := VillageStyle._add(_head, horn_mesh, Vector3(x, 0.38, -0.12), horn)
		h.rotation = Vector3(0.9, 0.0, x * 3.0)
	var beard := BoxMesh.new()
	beard.size = Vector3(0.06, 0.14, 0.05)
	VillageStyle._add(_head, beard, Vector3(0.0, 0.06, -0.33), dark)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.06, 0.16, 0.05)
	var t := VillageStyle._add(_visual, tail, Vector3(0.0, 0.84, 0.44), dark)
	t.rotation.x = -0.5


func _animate(delta: float) -> void:
	if _anim:
		var clip := &"idle"
		match state:
			State.WALK:
				clip = &"walk"
			State.FLEE, State.STAMPEDE:
				clip = &"run"
			State.GRAZE:
				clip = &"graze"
			State.HELD, State.AIRBORNE:
				clip = &"held"
			State.DEAD:
				clip = &"dead"
		if _anim.has_animation(clip) and _anim.current_animation != clip:
			_anim.play(clip)
		return
	if _legs.is_empty():
		return
	var running := state == State.FLEE or state == State.STAMPEDE
	var kicking := state == State.HELD or state == State.AIRBORNE
	_phase += delta * (14.0 if running else (7.0 if _moving else 0.0) + (18.0 if kicking else 0.0))
	var swing := 0.0
	if kicking:
		swing = 0.6
	elif _moving:
		swing = 0.7 if running else 0.4
	for k: int in _legs.size():
		var side := 1.0 if k % 3 == 0 else -1.0  # Diagonal pairs together.
		_legs[k].rotation.x = sin(_phase) * swing * side
	if _head:
		var grazing := state == State.GRAZE and _timer > 1.0
		_head.rotation.x = lerpf(_head.rotation.x, 0.9 if grazing else (-0.25 if running else 0.0), 1.0 - exp(-6.0 * delta))
