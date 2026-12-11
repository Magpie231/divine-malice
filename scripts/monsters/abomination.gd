class_name Abomination
extends Grabbable
## An Abomination (Magpie's call): two dead people and a goat, sewn together
## at the morgue by its morticians (see Morgue) and stood up again. It
## lurks by the morgue until the god carries it into a good village, or
## sends every one off at once (the "unleash" action), and there it hunts
## the good god's people: it lurches after the nearest, strikes them down
## or flings them aside, and roars, which terrifies and awes the whole
## village. Armed soldiers can hack it apart; otherwise it falls apart by
## itself after a few minutes. Design, "Spending people", The morgue.
##
## Like a goat, it walks as a frozen kinematic body moved by tick(); only a
## thrown one is handed to physics.

enum State { LURK, MARCH, HUNT, HELD, AIRBORNE, PLACING, DEAD }

const PLACE_TIME := 0.4
const HEIGHT := 2.4
## Seconds the heap it falls into lies about before it is gone.
const HEAP_TIME := 40.0
## Bible: stitched skin (grey-violet dead flesh), patches, the stitching.
const FLESH := Color(0.54, 0.48, 0.47)
const PATCH := Color(0.38, 0.33, 0.36)
const STITCH := Color(0.16, 0.06, 0.07)

var state := State.LURK
## The village whose morgue sewed it: it is that god's.
var owner_village: Settlement
var terrain: Terrain
## Where it lurks when it has nothing to do.
var home := Vector3.ZERO
## Seconds before it comes apart by itself.
var life := Balance.ABOM_LIFETIME
## Blows it can still take.
var hits := Balance.ABOM_HITS
## The good village it was sent against, if marching.
var target: Settlement
var kills := 0

var _rng := RandomNumberGenerator.new()
var _dest := Vector3.ZERO
var _timer := 0.0
var _strike_timer := 0.0
var _roar_timer := 2.0
var _visual: Node3D
var _anim: AnimationPlayer
var _limbs: Array[Node3D] = []
var _body: Node3D
var _phase := 0.0
var _moving := false
var _rest_time := 0.0
var _landed := false
var _place_from := Vector3.ZERO
var _place_to := Vector3.ZERO
var _dead_for := 0.0
var _strike_anim := 0.0


func _ready() -> void:
	idle_when_still = false  # It walks by script, frozen or not.
	super()
	add_to_group("abominations")
	collision_layer = VILLAGER_LAYER
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	mass = 160.0
	throw_multiplier = 0.8
	hold_offset = 2.0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.55
	shape.height = HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT * 0.5
	add_child(collision)
	_rng.seed = get_instance_id()
	_build_visual()
	_timer = _rng.randf_range(1.0, 3.0)
	if home == Vector3.ZERO:
		home = global_position


func is_alive() -> bool:
	return state != State.DEAD


func is_on_foot() -> bool:
	return state in [State.LURK, State.MARCH, State.HUNT]


func is_hunting() -> bool:
	return state == State.HUNT


func can_grab() -> bool:
	return super() and is_alive()


func describe() -> String:
	if not is_alive():
		return "What is left of an Abomination"
	var doing := "lurking"
	match state:
		State.MARCH:
			doing = "lurching off to %s" % target.village_name if target and is_instance_valid(target) else "lurching off"
		State.HUNT:
			var where := Settlement.hostile_at(get_tree(), global_position)
			doing = "loose in %s" % where.village_name if where else "hunting"
	return "An Abomination, %s (%d kills, %d blows from falling apart)" % [doing, kills, hits]


## How many Abominations of [param village] are still standing.
static func count_of(scene_tree: SceneTree, village: Settlement) -> int:
	var n := 0
	for node in scene_tree.get_nodes_in_group("abominations"):
		var a := node as Abomination
		if a and a.is_alive() and not a.is_queued_for_deletion() and a.owner_village == village:
			n += 1
	return n


## [param village]'s Abominations with nothing to do (lurking, not held).
static func idle_of(scene_tree: SceneTree, village: Settlement) -> Array[Abomination]:
	var out: Array[Abomination] = []
	for node in scene_tree.get_nodes_in_group("abominations"):
		var a := node as Abomination
		if a and a.state == State.LURK and not a.is_queued_for_deletion() and a.owner_village == village:
			out.append(a)
	return out


## Sends every lurking Abomination of [param village] off to the nearest
## good village. Returns how many went.
static func unleash(scene_tree: SceneTree, village: Settlement) -> int:
	var sent := 0
	for a in idle_of(scene_tree, village):
		if a.march():
			sent += 1
	return sent


## Off to the nearest unconverted good village. Returns whether there is one.
func march() -> bool:
	var best: Settlement = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival == null or rival.is_converted or rival.is_queued_for_deletion() or rival == owner_village:
			continue
		var store := rival.store_for(global_position)
		if store == null:
			continue
		var d := _flat(store.global_position, global_position)
		if d < best_d:
			best_d = d
			best = rival
	if best == null:
		return false
	target = best
	_dest = best.store_for(global_position).global_position
	state = State.MARCH
	roar()
	return true


# --- The hand -----------------------------------------------------------

func grab() -> void:
	super()
	if not is_alive():
		return
	state = State.HELD
	_moving = false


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


## Set down (or landed) at [param point]: in a good village it starts
## hunting; anywhere else it lurks there.
func _settle_at(point: Vector3) -> void:
	home = point
	target = null
	if Settlement.hostile_at(get_tree(), point):
		state = State.HUNT
		roar()
	else:
		state = State.LURK
		_timer = _rng.randf_range(1.0, 3.0)


# --- Fighting -----------------------------------------------------------

## A blow from a soldier, a rock or a fall. It comes apart at the last.
func take_hit(how := "hacked") -> void:
	if not is_alive():
		return
	hits -= 1
	Sound.play(&"thud", global_position, -3.0)
	if hits <= 0:
		fall_apart(how)


## Bellows: the good village it is in is terrified, and awed.
func roar() -> void:
	Sound.play(&"abomination_roar", global_position)
	_roar_timer = Balance.ABOM_ROAR_TIME * _rng.randf_range(0.8, 1.2)
	if _anim and _anim.has_animation(&"roar"):
		_anim.play(&"roar")
	if Settlement.hostile_at(get_tree(), global_position):
		Events.terrify(global_position, Balance.ABOM_ROAR_FEAR, Balance.ABOM_ROAR_RADIUS, true)


## Comes apart at the seams into a heap of parts.
func fall_apart(how := "worn") -> void:
	if not is_alive():
		return
	state = State.DEAD
	_moving = false
	Sound.play(&"splat", global_position, -2.0)
	var where := Settlement.hostile_at(get_tree(), global_position)
	if how == "hacked" and where:
		Settlement.tell(where, Quips.abomination_hacked(where.village_name))
	elif how == "worn":
		Settlement.tell(owner_village, Quips.abomination_worn())
	if _anim and _anim.has_animation(&"collapse"):
		_anim.play(&"collapse")
	elif _visual:
		_visual.rotation.x = PI * 0.5
		_visual.position.y = 0.4
		_visual.scale = Vector3(1.2, 1.0, 0.6)
	if not is_held and freeze and terrain:
		var p := global_position
		global_position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)


func _strike(v: Villager) -> void:
	_strike_timer = Balance.ABOM_STRIKE_TIME
	_strike_anim = 0.5
	_face(v.global_position)
	Sound.play(&"strike", global_position)
	if _anim and _anim.has_animation(&"strike"):
		_anim.play(&"strike")
	var away := v.global_position - global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	if _rng.randf() < Balance.ABOM_KILL_CHANCE:
		kills += 1
		v.die("mauled")
	else:
		v.add_fear(0.3)
		v.knock(away * Balance.ABOM_KNOCK + Vector3.UP * 3.5, true)
	Events.terrify(global_position, 0.12, 12.0, true)


## The good god's soldiers within reach hack at it.
func _soldiers_strike(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.settlement == null or v.settlement == owner_village or not v.settlement.good:
			continue
		if not v.is_armed_soldier() or _flat(v.global_position, global_position) > Balance.ABOM_REACH + 0.6:
			continue
		if _rng.randf() < Balance.ABOM_SOLDIER_HIT * delta:
			take_hit("hacked")
			if not is_alive():
				return


## The nearest of the good god's living people within ABOM_HUNT_RADIUS.
func find_prey() -> Villager:
	var best: Villager = null
	var best_d := Balance.ABOM_HUNT_RADIUS
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.spectral or v.indoors or v.spy_for:
			continue  # A spy is the god's own, whatever village they pass for.
		var s := v.settlement
		if s == null or s == owner_village or not s.good or s.is_converted:
			continue
		var d := _flat(v.global_position, global_position)
		if d < best_d and (terrain == null or terrain.height_at(v.global_position.x, v.global_position.z) > 0.3):
			best_d = d
			best = v
	return best


# --- Simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_dead_for += delta
		if _dead_for >= HEAP_TIME and not is_held:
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


## Advances it by [param delta] seconds.
func tick(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		fall_apart("worn")
		return
	_moving = false
	_strike_timer -= delta
	_strike_anim = maxf(_strike_anim - delta, 0.0)
	match state:
		State.LURK:
			if Settlement.hostile_at(get_tree(), global_position):
				state = State.HUNT
			else:
				_timer -= delta
				if _timer <= 0.0:
					var a := _rng.randf() * TAU
					var to := home + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.5, 4.0)
					_dest = to if _can_stand(to) else home
					_timer = _rng.randf_range(4.0, 9.0)
				_moving = not _step_towards(_dest, Balance.ABOM_MARCH_SPEED * 0.4, delta)
		State.MARCH:
			if Settlement.hostile_at(get_tree(), global_position):
				state = State.HUNT
				roar()
			elif target == null or not is_instance_valid(target) or target.is_converted:
				if not march():
					state = State.LURK
					home = global_position
			else:
				_moving = true
				if _step_towards(_dest, Balance.ABOM_MARCH_SPEED, delta):
					state = State.HUNT  # Arrived, or the way is barred.
		State.HUNT:
			_tick_hunt(delta)
		State.PLACING:
			_timer -= delta
			var k := 1.0 - clampf(_timer / PLACE_TIME, 0.0, 1.0)
			global_position = _place_from.lerp(_place_to, k)
			if _timer <= 0.0:
				if terrain and terrain.height_at(_place_to.x, _place_to.z) < -Balance.DROWN_DEPTH:
					fall_apart("drowned")  # Set down gently in deep water: it goes under all the same.
				else:
					_settle_at(_place_to)
	_animate(delta)


func _tick_hunt(delta: float) -> void:
	var village := Settlement.hostile_at(get_tree(), global_position)
	_roar_timer -= delta
	if _roar_timer <= 0.0 and village:
		roar()
	_soldiers_strike(delta)
	if not is_alive():
		return
	var prey := find_prey()
	if prey == null:
		if village == null:
			# Nobody left to hunt, and out of the village: lurk here.
			state = State.LURK
			home = global_position
			return
		var store := village.store_for(global_position)
		if store and _flat(store.global_position, global_position) > 6.0:
			_moving = not _step_towards(store.global_position, Balance.ABOM_MARCH_SPEED, delta)
		return
	var d := _flat(prey.global_position, global_position)
	if d <= Balance.ABOM_REACH:
		_face(prey.global_position)
		if _strike_timer <= 0.0:
			_strike(prey)
		return
	_moving = true
	if _step_towards(prey.global_position, Balance.ABOM_SPEED, delta):
		_moving = false


func _step_towards(goal: Vector3, speed: float, delta: float) -> bool:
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


## Dry and not too steep. Unlike a goat it shoulders through walls' edges,
## but not through deep water.
func _can_stand(p: Vector3) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.z) or terrain.height_at(p.x, p.z) < 0.3:
		return false
	return terrain.normal_at(p.x, p.z).y > 0.5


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
		fall_apart("drowned")
		return
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = 0
	global_position = Vector3(p.x, ground, p.z)
	rotation = Vector3(0.0, rotation.y, 0.0)
	_settle_at(global_position)


## Thrown: it bowls over whoever it hits, and a hard landing knocks a few
## stitches loose.
func _on_body_entered(body: Node) -> void:
	if state != State.AIRBORNE:
		super(body)
		return
	if not _landed and _last_speed > 4.0:
		Sound.play(&"thud", global_position)
		if _last_speed > Balance.LETHAL_IMPACT_SPEED:
			take_hit("splat")
			take_hit("splat")
	_landed = true
	if body is Villager and (body as Villager).is_alive() and _last_speed > Balance.CRUSH_SPEED:
		(body as Villager).die("bowled")


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Saving -------------------------------------------------------------

func capture(villages: Array) -> Dictionary:
	return {"at": global_transform, "home": home, "life": life, "hits": hits, "kills": kills,
		"village": villages.find(owner_village), "target": villages.find(target), "state": state}


static func restore(entry: Dictionary, villages: Array, parent: Node, land: Terrain) -> Abomination:
	var a := Abomination.new()
	var k := int(entry.get("village", -1))
	a.owner_village = villages[k] if k >= 0 and k < villages.size() else null
	var t := int(entry.get("target", -1))
	a.target = villages[t] if t >= 0 and t < villages.size() else null
	a.terrain = land
	a.home = entry.home
	a.life = entry.life
	a.hits = entry.hits
	a.kills = int(entry.get("kills", 0))
	parent.add_child(a)
	a.global_transform = entry.at
	var s := int(entry.get("state", State.LURK))
	if s == State.MARCH and a.target:
		a.state = State.MARCH
		a._dest = a.target.store_for(a.global_position).global_position if a.target.store_for(a.global_position) else a.home
	elif s == State.HUNT:
		a.state = State.HUNT
	else:
		a.state = State.LURK
	return a


# --- Look ---------------------------------------------------------------

## The artist's model (clips: idle, walk, strike, roar, held, collapse), or
## a placeholder: a hunched, lopsided body of patched grey flesh with black
## stitching, a goat's skull for a head, one long human arm and one goat's
## leg for the other, and mismatched legs, one a man's and one a goat's.
func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.ABOMINATION)
	if custom:
		_visual = custom
		add_child(custom)
		_anim = custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		return
	_visual = Node3D.new()
	add_child(_visual)
	var flesh := VillageStyle.material(FLESH)
	var patch := VillageStyle.material(PATCH)
	var stitch := VillageStyle.material(STITCH)
	var goat := VillageStyle.material(Goat.COATS[2])
	var bone := VillageStyle.material(Color(0.86, 0.82, 0.70))
	var cloth := VillageStyle.material(Color(0.42, 0.30, 0.22))
	# Legs: a man's on the left, a goat's (bent back) on the right.
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.28, 1.05, 0.0)
		_visual.add_child(hip)
		_limbs.append(hip)
		var leg := BoxMesh.new()
		if side < 0.0:
			leg.size = Vector3(0.24, 1.05, 0.24)
			VillageStyle._add(hip, leg, Vector3(0.0, -0.52, 0.0), flesh)
		else:
			leg.size = Vector3(0.16, 0.6, 0.16)
			var upper := VillageStyle._add(hip, leg, Vector3(0.0, -0.25, -0.08), goat)
			upper.rotation.x = 0.35
			var lower := VillageStyle._add(hip, leg, Vector3(0.0, -0.75, 0.06), goat)
			lower.rotation.x = -0.35
			var hoof := BoxMesh.new()
			hoof.size = Vector3(0.16, 0.1, 0.2)
			VillageStyle._add(hip, hoof, Vector3(0.0, -1.0, 0.0), VillageStyle.material(Color(0.1, 0.08, 0.07)))
	_body = Node3D.new()
	_body.position = Vector3(0.0, 1.05, 0.0)
	_body.rotation.x = -0.35  # Hunched.
	_visual.add_child(_body)
	var torso := BoxMesh.new()
	torso.size = Vector3(0.95, 0.95, 0.55)
	VillageStyle._add(_body, torso, Vector3(0.0, 0.5, 0.0), flesh)
	var hump := BoxMesh.new()
	hump.size = Vector3(0.55, 0.45, 0.45)
	VillageStyle._add(_body, hump, Vector3(0.22, 0.95, 0.12), patch)  # A second back.
	var skin_patch := BoxMesh.new()
	skin_patch.size = Vector3(0.45, 0.4, 0.04)
	VillageStyle._add(_body, skin_patch, Vector3(-0.2, 0.55, -0.29), patch)
	var wrap := BoxMesh.new()
	wrap.size = Vector3(1.0, 0.25, 0.6)
	VillageStyle._add(_body, wrap, Vector3(0.0, 0.08, 0.0), cloth)
	# Stitches: dark seams across the front and round the patch.
	var seam := BoxMesh.new()
	seam.size = Vector3(0.04, 0.85, 0.02)
	VillageStyle._add(_body, seam, Vector3(0.05, 0.5, -0.29), stitch)
	var tie := BoxMesh.new()
	tie.size = Vector3(0.16, 0.025, 0.025)
	for k: int in 6:
		VillageStyle._add(_body, tie, Vector3(0.05, 0.15 + k * 0.14, -0.295), stitch)
	var neck_seam := BoxMesh.new()
	neck_seam.size = Vector3(0.5, 0.05, 0.5)
	VillageStyle._add(_body, neck_seam, Vector3(0.0, 1.0, -0.05), stitch)
	# The head: a goat's skull on a man's neck, set crooked.
	var head := Node3D.new()
	head.position = Vector3(-0.1, 1.15, -0.15)
	head.rotation = Vector3(0.3, 0.2, -0.25)
	_body.add_child(head)
	var skull := BoxMesh.new()
	skull.size = Vector3(0.26, 0.28, 0.48)
	VillageStyle._add(head, skull, Vector3(0.0, 0.1, -0.12), bone)
	var horn := CylinderMesh.new()
	horn.top_radius = 0.01
	horn.bottom_radius = 0.06
	horn.height = 0.5
	horn.radial_segments = 5
	for x: float in [-0.1, 0.1]:
		var h := VillageStyle._add(head, horn, Vector3(x, 0.35, 0.05), bone)
		h.rotation = Vector3(1.0, 0.0, x * 4.0)
	var socket := BoxMesh.new()
	socket.size = Vector3(0.07, 0.07, 0.04)
	for x: float in [-0.08, 0.08]:
		VillageStyle._add(head, socket, Vector3(x, 0.15, -0.36), VillageStyle.material(Color(0.04, 0.02, 0.02)))
	# Arms: a man's arm, far too long, on the left; a goat's leg on the right.
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.58, 0.9, 0.0)
		_body.add_child(shoulder)
		_limbs.append(shoulder)
		var arm := BoxMesh.new()
		if side < 0.0:
			arm.size = Vector3(0.18, 1.5, 0.18)
			VillageStyle._add(shoulder, arm, Vector3(0.0, -0.72, 0.0), flesh)
			var hand := BoxMesh.new()
			hand.size = Vector3(0.24, 0.3, 0.12)
			VillageStyle._add(shoulder, hand, Vector3(0.0, -1.55, 0.0), flesh)
			var band := BoxMesh.new()
			band.size = Vector3(0.2, 0.03, 0.2)
			VillageStyle._add(shoulder, band, Vector3(0.0, -0.4, 0.0), stitch)
		else:
			arm.size = Vector3(0.14, 1.0, 0.14)
			VillageStyle._add(shoulder, arm, Vector3(0.0, -0.5, 0.0), goat)
			var hoof := BoxMesh.new()
			hoof.size = Vector3(0.14, 0.12, 0.18)
			VillageStyle._add(shoulder, hoof, Vector3(0.0, -1.05, 0.0), VillageStyle.material(Color(0.1, 0.08, 0.07)))
			var band := BoxMesh.new()
			band.size = Vector3(0.18, 0.03, 0.18)
			VillageStyle._add(shoulder, band, Vector3(0.0, -0.05, 0.0), stitch)


func _animate(delta: float) -> void:
	if _anim:
		var clip := &"idle"
		match state:
			State.MARCH, State.HUNT:
				clip = &"walk" if _moving else &"idle"
			State.LURK:
				clip = &"walk" if _moving else &"idle"
			State.HELD, State.AIRBORNE:
				clip = &"held"
			State.DEAD:
				clip = &"collapse"
		var busy := _anim.current_animation in [&"strike", &"roar"] and _anim.is_playing()
		if not busy and _anim.has_animation(clip) and _anim.current_animation != clip:
			_anim.play(clip)
		return
	if _limbs.size() < 4:
		return
	var flailing := state == State.HELD or state == State.AIRBORNE
	_phase += delta * (5.5 if _moving else 1.2) + (delta * 12.0 if flailing else 0.0)
	var swing := 0.55 if _moving else 0.08
	if flailing:
		swing = 0.9
	# A lurching limp: the goat's leg takes a short, quick step.
	_limbs[0].rotation.x = sin(_phase) * swing
	_limbs[1].rotation.x = -sin(_phase * 1.0 + 0.6) * swing * 0.6
	_limbs[2].rotation.x = -sin(_phase) * swing * 0.7 - (1.6 * _strike_anim / 0.5)
	_limbs[3].rotation.x = sin(_phase * 1.3) * swing * 0.9
	if _body:
		_body.rotation.z = sin(_phase) * (0.12 if _moving else 0.04)
		_body.position.y = 1.05 + absf(sin(_phase)) * (0.08 if _moving else 0.0)
