class_name Bear
extends Grabbable
## A bear (roadmap 51): it lives in a cave in the hills (BearCave), sleeps
## off its last meal there, and comes out hungry to hunt goats and the
## unwary (anyone alone within reach of its cave). It runs its prey down,
## mauls it, eats, and goes home. The god can pick it up and throw it, or
## set it down in a village, where it wakes in a rage and mauls whoever is
## near. Armed soldiers can kill it. See the design's "Wildlife".
##
## Like a goat, it walks as a frozen kinematic body moved by tick(); only a
## thrown bear is handed to physics.

enum State { DEN, PROWL, HUNT, FEED, HOME, ROUSED, HELD, AIRBORNE, PLACING, DEAD }

const PLACE_TIME := 0.4
## Barred this close to its den, a bear going home counts itself there
## (metres).
const BLOCKED_HOME := 4.0
## Bible: bear fur, muzzle, claws.
const FUR := Color(0.23, 0.16, 0.11)
const MUZZLE := Color(0.42, 0.32, 0.22)
const CLAW := Color(0.85, 0.80, 0.70)

var state := State.DEN
var cave: BearCave
var terrain: Terrain
var hits := Balance.BEAR_HITS
## Seconds until it goes hunting again.
var hunger := Balance.BEAR_HUNT_INTERVAL
## Seconds of rage left, while roused.
var rage := 0.0
## Where the god's Call of the Wild summoned it (INF when it wasn't).
var called_to := Vector3.INF
var kills := 0
## What it is after: a Goat or a Villager.
var prey: Node3D

var _rng := RandomNumberGenerator.new()
var _dest := Vector3.ZERO
var _timer := 0.0
var _strike_timer := 0.0
var _roar_timer := 0.0
var _scare_timer := 0.0
var _visual: Node3D
var _body: Node3D
var _anim: AnimationPlayer
var _legs: Array[Node3D] = []
var _head: Node3D
var _phase := 0.0
var _moving := false
var _running := false
var _rest_time := 0.0
var _landed := false
var _place_from := Vector3.ZERO
var _place_to := Vector3.ZERO
var _dead_for := 0.0
var _rear := 0.0
## Whether the last step towards somewhere was barred (water, a cliff)
## rather than taken.
var _blocked := false


func _ready() -> void:
	idle_when_still = false  # It walks by script, frozen or not.
	super()
	add_to_group("bears")
	collision_layer = VILLAGER_LAYER
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	mass = 300.0
	throw_multiplier = 0.7
	hold_offset = 1.1
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.1, 2.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.6
	add_child(collision)
	_rng.seed = get_instance_id()
	_build_visual()


func is_alive() -> bool:
	return state != State.DEAD


func is_on_foot() -> bool:
	return state in [State.DEN, State.PROWL, State.HUNT, State.FEED, State.HOME, State.ROUSED]


func is_roused() -> bool:
	return state == State.ROUSED


func is_hunting() -> bool:
	return state == State.HUNT or state == State.ROUSED


func can_grab() -> bool:
	return super() and is_alive()


func describe() -> String:
	if not is_alive():
		return "A dead bear"
	var doing := "asleep in its cave"
	match state:
		State.PROWL:
			doing = "prowling"
		State.HUNT:
			doing = "hunting"
		State.FEED:
			doing = "eating"
		State.HOME:
			doing = "going home"
		State.ROUSED:
			doing = "in a rage"
		State.HELD, State.AIRBORNE, State.PLACING:
			doing = "furious"
	var tally := " (%d kills)" % kills if kills > 0 else ""
	return "A bear, %s%s" % [doing, tally]


## Where it sleeps: its cave's mouth, or where it stands if it has none.
func den_point() -> Vector3:
	if cave and is_instance_valid(cave):
		return cave.mouth_point()
	return global_position


# --- The hand -----------------------------------------------------------

func grab() -> void:
	super()
	if not is_alive():
		return
	state = State.HELD
	prey = null
	_moving = false
	Sound.play(&"bear_roar", global_position, -4.0)


func release(velocity: Vector3) -> void:
	super(velocity)
	if not is_alive():
		return
	state = State.AIRBORNE
	_rest_time = 0.0
	_landed = false
	collision_mask = RESTING_MASK | VILLAGER_LAYER


func drop_at(point: Vector3) -> void:
	if not is_alive():
		super(point)
		return
	is_held = false
	_place_from = global_position
	_place_to = Vector3(point.x, terrain.height_at(point.x, point.z) if terrain else point.y, point.z)
	_timer = PLACE_TIME
	state = State.PLACING


## Wherever the god put it down, it wakes in a rage.
func _settle_at(point: Vector3) -> void:
	rouse()
	var village := Settlement.hostile_at(get_tree(), point)
	if village == null and Settlement.player and Settlement.player.in_influence(point):
		village = Settlement.player
	if village:
		Settlement.tell(village, Quips.bear_set_down())


## In a rage for BEAR_RAGE_TIME: it hunts anyone near, wary or not.
func rouse() -> void:
	if not is_alive() or is_held:
		return
	var was := state
	state = State.ROUSED
	rage = Balance.BEAR_RAGE_TIME
	prey = null
	if was != State.ROUSED:
		roar()


## The god's Call of the Wild (roadmap 81): it comes running to
## [param point] in a rage for [param seconds] and goes for whoever is
## there. Returns whether it answered.
func answer_call(point: Vector3, seconds: float) -> bool:
	if not is_alive() or is_held or state in [State.AIRBORNE, State.PLACING]:
		return false
	var was := state
	state = State.ROUSED
	rage = seconds
	prey = null
	called_to = point
	if was != State.ROUSED:
		roar()
	return true


## Someone to maul where the god called it: the nearest person within
## WILD_FIGHT of the call.
func _called_prey() -> Node3D:
	var best: Node3D = null
	var best_d := Balance.WILD_FIGHT
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.spectral or v.indoors:
			continue
		var d := _flat(v.global_position, called_to)
		if d < best_d:
			best_d = d
			best = v
	return best


## Rears up and bellows: everyone near is frightened, and goats and birds
## take fright too.
func roar() -> void:
	_roar_timer = Balance.BEAR_ROAR_TIME * _rng.randf_range(0.8, 1.2)
	_rear = 0.9
	Sound.play(&"bear_roar", global_position)
	if _anim and _anim.has_animation(&"roar"):
		_anim.play(&"roar")
	Events.terrify(global_position, Balance.BEAR_ROAR_FEAR, Balance.BEAR_ROAR_RADIUS, true)


# --- Fighting -----------------------------------------------------------

## A blow from a soldier or a hard landing.
func take_hit(how := "speared", from: Node3D = null) -> void:
	if not is_alive():
		return
	hits -= 1
	Sound.play(&"thud", global_position, -3.0)
	if hits <= 0:
		die(how)
		return
	if from and from is Villager and state != State.ROUSED:
		prey = from
		state = State.HUNT


func die(how: String) -> void:
	if not is_alive():
		return
	state = State.DEAD
	prey = null
	_moving = false
	if how != "saved":
		Sound.play(&"bear_roar", global_position, -8.0, 0.1, 0.6)
	if how == "speared":
		var where := Settlement.hostile_at(get_tree(), global_position)
		Settlement.tell(where, Quips.bear_killed(where != null))
	if _anim and _anim.has_animation(&"dead"):
		_anim.play(&"dead")
	elif _visual:
		_visual.rotation.z = PI * 0.5
		_visual.position.y = 0.45
	if not is_held and freeze and terrain:
		var p := global_position
		global_position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)


## Kills bears within [param kill_radius] of [param point] and flings the
## rest within [param radius], who land in a rage (a fireball, lightning).
static func blast(scene_tree: SceneTree, point: Vector3, kill_radius: float, radius: float, strength: float, how: String) -> void:
	for node in scene_tree.get_nodes_in_group("bears"):
		var bear := node as Bear
		if bear == null or not bear.is_alive() or bear.is_held:
			continue
		var d := bear.global_position.distance_to(point)
		if d <= kill_radius:
			bear.die(how)
		elif d <= radius:
			var away := bear.global_position - point
			away.y = 0.0
			var dir := away.normalized() if away.length() > 0.01 else Vector3.RIGHT
			bear.release((dir + Vector3.UP * 0.8) * strength * (1.0 - 0.6 * d / radius))


func _strike(target: Node3D) -> void:
	_strike_timer = Balance.BEAR_STRIKE_TIME
	_rear = maxf(_rear, 0.45)
	_face(target.global_position)
	Sound.play(&"strike", global_position, -2.0)
	if _anim and _anim.has_animation(&"strike"):
		_anim.play(&"strike")
	var goat := target as Goat
	if goat:
		goat.die("mauled")
		kills += 1
		return
	var v := target as Villager
	if v == null:
		return
	var away := v.global_position - global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	if _rng.randf() < Balance.BEAR_KILL_CHANCE:
		kills += 1
		v.die("bear")
	else:
		v.add_fear(0.35)
		v.knock(away * Balance.BEAR_KNOCK + Vector3.UP * 3.5, true)
	Events.terrify(global_position, 0.2, 14.0, is_roused())


## Armed soldiers within reach (of any village) spear it.
func _soldiers_strike(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or not v.stands_and_fights():
			continue
		if _flat(v.global_position, global_position) > Balance.BEAR_REACH + 0.6:
			continue
		if _rng.randf() < Balance.BEAR_SOLDIER_HIT * delta:
			take_hit("speared", v)
			if not is_alive():
				return


## People near a hunting bear run from it (soldiers stand).
func _scare(delta: float) -> void:
	_scare_timer -= delta
	if _scare_timer > 0.0:
		return
	_scare_timer = 1.0
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.stands_and_fights():
			continue
		if _flat(v.global_position, global_position) < Balance.BEAR_SCARE_RADIUS:
			v.flee_from(global_position)


## The nearest thing worth eating: a goat, or (when [param anyone] is
## false) a person with nobody else near; within [param reach] of
## [param from].
func find_prey(from: Vector3, reach: float, anyone := false) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or not goat.is_alive() or goat.is_held:
			continue
		var d := _flat(goat.global_position, from)
		if d < best_d:
			best_d = d
			best = goat
	var people := get_tree().get_nodes_in_group("villagers")
	for node in people:
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.spectral or v.indoors:
			continue
		var d := _flat(v.global_position, from)
		if d >= best_d or (terrain and terrain.height_at(v.global_position.x, v.global_position.z) < 0.3):
			continue
		if not anyone and not _alone(v, people):
			continue
		best_d = d
		best = v
	return best


static func _alone(v: Villager, people: Array) -> bool:
	for node in people:
		var other := node as Villager
		if other == null or other == v or not other.is_alive():
			continue
		if _flat(other.global_position, v.global_position) < Balance.BEAR_ALONE_RADIUS:
			return false
	return true


static func _prey_alive(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target is Goat:
		return (target as Goat).is_alive() and not (target as Goat).is_held
	if target is Villager:
		var v := target as Villager
		return v.is_alive() and not v.is_held and not v.indoors
	return false


# --- Simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_dead_for += delta
		if _dead_for >= Balance.BEAR_DEAD_TIME and not is_held:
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


## Advances the bear by [param delta] seconds.
func tick(delta: float) -> void:
	_moving = false
	_running = false
	_strike_timer -= delta
	_rear = maxf(_rear - delta, 0.0)
	if state in [State.DEN, State.PROWL, State.FEED, State.HOME]:
		# A spear in its side, asleep or not, and it turns on whoever held it.
		var before := state
		_soldiers_strike(delta)
		if state != before:
			if is_alive():
				_animate(delta)
			return
	match state:
		State.DEN:
			hunger -= delta
			if hunger <= 0.0:
				prey = find_prey(den_point(), Balance.BEAR_HUNT_RANGE)
				if prey:
					state = State.HUNT
				else:
					state = State.PROWL
					_timer = 30.0
					hunger = 30.0
		State.PROWL:
			_timer -= delta
			if _timer <= 0.0:
				state = State.HOME
			elif _step_towards(_dest, Balance.BEAR_WALK_SPEED, delta):
				var a := _rng.randf() * TAU
				_dest = den_point() + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(6.0, 25.0)
			else:
				_moving = true
		State.HUNT:
			_tick_hunt(delta, false)
		State.ROUSED:
			rage -= delta
			_roar_timer -= delta
			if _roar_timer <= 0.0:
				roar()
			if rage <= 0.0:
				state = State.HOME
				prey = null
				called_to = Vector3.INF
			else:
				_tick_hunt(delta, true)
		State.FEED:
			_timer -= delta
			if _timer <= 0.0:
				state = State.HOME
		State.HOME:
			_moving = true
			if _step_towards(den_point(), Balance.BEAR_WALK_SPEED, delta):
				_moving = false
				if _blocked and _flat(global_position, den_point()) > BLOCKED_HOME:
					# The way home is barred here: amble off and try again
					# from somewhere else rather than sleep where it stands.
					var a := _rng.randf() * TAU
					_dest = global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(6.0, 15.0)
					state = State.PROWL
					_timer = 8.0
				else:
					state = State.DEN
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


func _tick_hunt(delta: float, enraged: bool) -> void:
	_soldiers_strike(delta)
	if not is_alive():
		return
	_scare(delta)
	if not _prey_alive(prey):
		if enraged and called_to != Vector3.INF:
			prey = _called_prey()
		else:
			prey = find_prey(global_position, Balance.BEAR_RAGE_RANGE, true) if enraged else null
		if prey == null:
			if not enraged:
				state = State.HOME
			elif called_to != Vector3.INF and _flat(global_position, called_to) > 4.0:
				_moving = true
				_running = true
				_step_towards(called_to, Balance.BEAR_SPEED * 1.1, delta)
			return
	if not enraged and _flat(prey.global_position, den_point()) > Balance.BEAR_GIVE_UP:
		prey = null
		state = State.HOME
		return
	var d := _flat(prey.global_position, global_position)
	if d <= Balance.BEAR_REACH:
		_face(prey.global_position)
		if _strike_timer <= 0.0:
			var target := prey
			_strike(target)
			if not _prey_alive(target) and not enraged:
				state = State.FEED
				_timer = Balance.BEAR_FEED_TIME
				hunger = Balance.BEAR_HUNT_INTERVAL * _rng.randf_range(0.8, 1.2)
				prey = null
		return
	_moving = true
	_running = true
	if _step_towards(prey.global_position, Balance.BEAR_SPEED * (1.1 if enraged else 1.0), delta):
		_moving = false
		if _blocked:
			# It can't get at them (across water, up a cliff): it gives up.
			prey = null
			state = State.HOME


## Walks towards [param goal]; true once there or if the way is barred
## (then [member _blocked] says which).
func _step_towards(goal: Vector3, speed: float, delta: float) -> bool:
	_blocked = false
	var flat := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	var d := flat.length()
	if d < 0.4:
		return true
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var dir := (flat / d).rotated(Vector3.UP, turn)
		var next := global_position + dir * minf(speed * delta, d)
		if _can_stand(next):
			_place(next, dir)
			return false
	_blocked = true
	return true


func _place(at: Vector3, facing: Vector3) -> void:
	var ground := terrain.height_at(at.x, at.z) if terrain else at.y
	global_position = Vector3(at.x, ground, at.z)
	if facing.length() > 0.01:
		rotation.y = atan2(-facing.x, -facing.z)


func _face(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = atan2(-to.x, -to.z)


## Dry and not too steep for a bear (steeper than a goat will go).
func _can_stand(p: Vector3) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.z) or terrain.height_at(p.x, p.z) < 0.3:
		return false
	return terrain.normal_at(p.x, p.z).y > 0.45


func _check_rest(delta: float) -> void:
	if linear_velocity.length() < 0.6 and angular_velocity.length() < 1.5:
		_rest_time += delta
	else:
		_rest_time = 0.0
	if _rest_time > 0.3 or sleeping:
		_stand_up()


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


## Thrown: it bowls over whoever it hits, and a hard landing hurts it.
func _on_body_entered(body: Node) -> void:
	if state != State.AIRBORNE:
		super(body)
		return
	if not _landed and _last_speed > 4.0:
		Sound.play(&"thud", global_position)
		if _last_speed > Balance.LETHAL_IMPACT_SPEED:
			for _k: int in Balance.BEAR_LANDING_HITS:
				take_hit("splat")
	_landed = true
	if body is Villager and (body as Villager).is_alive() and _last_speed > Balance.CRUSH_SPEED:
		(body as Villager).die("bowled")


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Saving -------------------------------------------------------------

func capture() -> Dictionary:
	return {"at": global_transform, "hits": hits, "hunger": hunger, "rage": rage, "kills": kills,
		"state": state, "dead_for": _dead_for}


## Puts a saved bear back: asleep, going home, in a rage or dead.
func apply(entry: Dictionary) -> void:
	hits = int(entry.get("hits", Balance.BEAR_HITS))
	hunger = float(entry.get("hunger", Balance.BEAR_HUNT_INTERVAL))
	rage = float(entry.get("rage", 0.0))
	kills = int(entry.get("kills", 0))
	var s := int(entry.get("state", State.DEN))
	if s == State.DEAD:
		_dead_for = float(entry.get("dead_for", 0.0))
		die("saved")
	elif s == State.ROUSED and rage > 0.0:
		state = State.ROUSED
	elif s == State.DEN:
		state = State.DEN
	else:
		state = State.HOME


# --- Look ---------------------------------------------------------------

## The artist's model (clips: idle, sleep, walk, run, strike, roar, held,
## dead), or a placeholder: a heavy, humped body of dark fur on four thick
## legs, a broad head with a pale muzzle and round ears, and pale claws.
func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.BEAR)
	if custom:
		_visual = custom
		add_child(custom)
		_anim = custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		return
	_visual = Node3D.new()
	add_child(_visual)
	_body = Node3D.new()
	_visual.add_child(_body)
	var fur := VillageStyle.material(FUR)
	var muzzle := VillageStyle.material(MUZZLE)
	var claw := VillageStyle.material(CLAW)
	var dark := VillageStyle.material(Color(0.06, 0.05, 0.05))
	var trunk := CapsuleMesh.new()
	trunk.radius = 0.5
	trunk.height = 1.9
	var t := VillageStyle._add(_body, trunk, Vector3(0.0, 0.85, 0.05), fur)
	t.rotation.x = PI * 0.5
	var hump := SphereMesh.new()
	hump.radius = 0.45
	hump.height = 0.7
	VillageStyle._add(_body, hump, Vector3(0.0, 1.18, -0.35), fur)
	var leg := CylinderMesh.new()
	leg.top_radius = 0.16
	leg.bottom_radius = 0.13
	leg.height = 0.62
	leg.radial_segments = 8
	var paw := BoxMesh.new()
	paw.size = Vector3(0.26, 0.1, 0.32)
	for corner: Vector2 in [Vector2(-0.26, -0.6), Vector2(0.26, -0.6), Vector2(-0.26, 0.62), Vector2(0.26, 0.62)]:
		var hip := Node3D.new()
		hip.position = Vector3(corner.x, 0.62, corner.y)
		_body.add_child(hip)
		VillageStyle._add(hip, leg, Vector3(0.0, -0.3, 0.0), fur)
		VillageStyle._add(hip, paw, Vector3(0.0, -0.58, -0.04), fur)
		for c: int in 3:
			var nail := BoxMesh.new()
			nail.size = Vector3(0.04, 0.04, 0.1)
			VillageStyle._add(hip, nail, Vector3(-0.08 + c * 0.08, -0.6, -0.22), claw)
		_legs.append(hip)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 1.05, -1.05)
	_body.add_child(_head)
	var skull := SphereMesh.new()
	skull.radius = 0.3
	skull.height = 0.55
	VillageStyle._add(_head, skull, Vector3.ZERO, fur)
	var snout := CapsuleMesh.new()
	snout.radius = 0.13
	snout.height = 0.42
	var s := VillageStyle._add(_head, snout, Vector3(0.0, -0.07, -0.3), muzzle)
	s.rotation.x = PI * 0.5
	var nose := SphereMesh.new()
	nose.radius = 0.06
	nose.height = 0.08
	VillageStyle._add(_head, nose, Vector3(0.0, -0.04, -0.5), dark)
	var ear := SphereMesh.new()
	ear.radius = 0.09
	ear.height = 0.1
	for x: float in [-0.2, 0.2]:
		VillageStyle._add(_head, ear, Vector3(x, 0.24, 0.04), fur)
	for x: float in [-0.12, 0.12]:
		var eye := SphereMesh.new()
		eye.radius = 0.03
		eye.height = 0.05
		VillageStyle._add(_head, eye, Vector3(x, 0.06, -0.24), dark)
	var tail := SphereMesh.new()
	tail.radius = 0.1
	tail.height = 0.16
	VillageStyle._add(_body, tail, Vector3(0.0, 1.0, 1.0), fur)


func _animate(delta: float) -> void:
	if _anim:
		var clip := &"idle"
		match state:
			State.DEN:
				clip = &"sleep"
			State.PROWL, State.HOME:
				clip = &"walk" if _moving else &"idle"
			State.HUNT, State.ROUSED:
				clip = &"run" if _running else &"idle"
			State.HELD, State.AIRBORNE:
				clip = &"held"
			State.DEAD:
				clip = &"dead"
		var busy := _anim.current_animation in [&"roar", &"strike"] and _anim.is_playing()
		if not busy and _anim.has_animation(clip) and _anim.current_animation != clip:
			_anim.play(clip)
		return
	if _legs.is_empty() or _body == null:
		return
	var kicking := state == State.HELD or state == State.AIRBORNE
	var sleeping_now := state == State.DEN
	_phase += delta * ((11.0 if _running else 5.0) if _moving else 0.0) + delta * (16.0 if kicking else 0.0)
	var swing := 0.0
	if kicking:
		swing = 0.7
	elif _moving:
		swing = 0.75 if _running else 0.4
	for k: int in _legs.size():
		# A bear ambles: the two legs on a side move together.
		var side := 1.0 if k % 2 == 0 else -1.0
		_legs[k].rotation.x = sin(_phase) * swing * side
	var smooth := 1.0 - exp(-6.0 * delta)
	_body.position.y = lerpf(_body.position.y, -0.45 if sleeping_now else 0.0, smooth)
	_body.rotation.x = lerpf(_body.rotation.x, -0.75 * clampf(_rear / 0.45, 0.0, 1.0) if _rear > 0.0 else 0.0, 1.0 - exp(-10.0 * delta))
	if _head:
		_head.rotation.x = lerpf(_head.rotation.x, 0.35 if sleeping_now or state == State.FEED else 0.0, smooth)
