class_name Critter
extends Grabbable
## The island's smaller wild things (roadmap 78): rabbits, foxes, wolves and
## seals, each living from a CritterHome. Like the goat and the bear, each
## walks as a frozen kinematic body moved by tick(); only one the god has
## thrown is handed to physics. The hand can pick any of them up, a thrown
## rabbit dies, a fox set down in a goat pen kills a goat, a wolf set down
## anywhere is enraged, and a seal set down far inland can't get back.
## Fireballs and lightning kill them (Critter.blast). See the design,
## roadmap 78.
##
## - Rabbits graze round their warren and bolt underground at anyone near.
## - Foxes hunt rabbits by day and raid a village once a night: a penned
##   kid, an unwatched goat, or food from an unwatched store. Wary of all.
## - Wolves hunt as a pack: goats, rabbits and foxes, and at night anyone
##   alone outside a village. They howl at dusk and midnight.
## - Seals bask on their beach by day, fish at night, and flop into the sea
##   when anyone comes near.

enum Kind { RABBIT, FOX, WOLF, SEAL }
enum State { REST, ROAM, HIDDEN, FLEE, HUNT, FEED, RAID, HOME, ROUSED, SWIM, HELD, AIRBORNE, PLACING, DEAD }

const PLACE_TIME := 0.4
## How much larger than life the rabbit model is drawn.
const RABBIT_READ_SCALE := 2.0
## How often each animal looks about for danger (seconds).
const SCAN_EVERY := 0.4
## Bible: rabbit, fox, wolf and seal coats, and their pale parts.
const COATS := {
	Kind.RABBIT: Color(0.46, 0.39, 0.31),
	Kind.FOX: Color(0.72, 0.38, 0.16),
	Kind.WOLF: Color(0.40, 0.38, 0.34),
	Kind.SEAL: Color(0.42, 0.43, 0.45),
}
const PALE := Color(0.86, 0.82, 0.74)
const DARK := Color(0.08, 0.07, 0.07)
const NAMES := {Kind.RABBIT: "rabbit", Kind.FOX: "fox", Kind.WOLF: "wolf", Kind.SEAL: "seal"}
const GROUPS := {Kind.RABBIT: &"rabbits", Kind.FOX: &"foxes", Kind.WOLF: &"wolves", Kind.SEAL: &"seals"}
const SOUNDS := {Kind.RABBIT: &"rabbit_squeal", Kind.FOX: &"fox_bark", Kind.WOLF: &"wolf_snarl", Kind.SEAL: &"seal_bark"}
## Collision box, hold offset and mass.
const BODY := {
	Kind.RABBIT: [Vector3(0.25, 0.3, 0.45), 0.3, 3.0],
	Kind.FOX: [Vector3(0.3, 0.45, 0.8), 0.45, 8.0],
	Kind.WOLF: [Vector3(0.5, 0.8, 1.4), 0.8, 40.0],
	Kind.SEAL: [Vector3(0.5, 0.5, 1.6), 0.4, 90.0],
}

var kind := Kind.RABBIT
var state := State.REST
var home: CritterHome
var terrain: Terrain
var hits := 1
## Seconds until it next goes hunting.
var hunger := 0.0
## Seconds of rage left, while roused.
var rage := 0.0
var kills := 0
## What it is after: a rabbit, a fox, a goat, a villager or a store.
var prey: Node3D
## A Blood Night pack hunting this village's people (wolves).
var raid_village: Settlement
## Seconds left before a seal stranded inland dies (0: not stranded).
var stranded := 0.0
## The day a fox last raided a village.
var raided_day := -1
## Where the god's Call of the Wild summoned it (INF when it wasn't).
var called_to := Vector3.INF

var _rng := RandomNumberGenerator.new()
var _dest := Vector3.ZERO
var _timer := 0.0
var _strike_timer := 0.0
var _scan := 0.0
var _quiet := 0.0
var _fishing := false
var _visual: Node3D
var _anim: AnimationPlayer
var _legs: Array[Node3D] = []
var _body: Node3D
var _phase := 0.0
var _moving := false
var _running := false
var _rest_time := 0.0
var _landed := false
var _thrown_speed := 0.0
var _place_from := Vector3.ZERO
var _place_to := Vector3.ZERO
var _dead_for := 0.0
var _blocked := false
var _oneshot := 0.0


func _ready() -> void:
	idle_when_still = false
	super()
	add_to_group("critters")
	add_to_group(GROUPS[kind])
	collision_layer = VILLAGER_LAYER
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var spec: Array = BODY[kind]
	hold_offset = spec[1]
	mass = spec[2]
	throw_multiplier = 1.0 if kind != Kind.SEAL else 0.7
	hits = Balance.WOLF_HITS if kind == Kind.WOLF else 1
	var shape := BoxShape3D.new()
	shape.size = spec[0]
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = (spec[0] as Vector3).y * 0.5
	add_child(collision)
	_rng.seed = get_instance_id()
	_timer = _rng.randf_range(0.0, 4.0)
	_scan = _rng.randf_range(0.0, SCAN_EVERY)
	_build_visual()


func is_alive() -> bool:
	return state != State.DEAD


func is_on_foot() -> bool:
	return state not in [State.HELD, State.AIRBORNE, State.PLACING, State.DEAD]


func is_hidden() -> bool:
	return state == State.HIDDEN


func is_roused() -> bool:
	return state == State.ROUSED


func can_grab() -> bool:
	return super() and is_alive() and state != State.HIDDEN


func describe() -> String:
	var what: String = NAMES[kind]
	if not is_alive():
		return "A dead %s" % what
	var doing := "about"
	match state:
		State.REST:
			doing = "stranded and dying" if stranded > 0.0 else ({Kind.RABBIT: "grazing", Kind.FOX: "asleep", Kind.WOLF: "lying up", Kind.SEAL: "basking"}[kind] as String)
		State.ROAM:
			doing = "grazing"
		State.FLEE:
			doing = "running"
		State.HUNT:
			doing = "hunting"
		State.FEED:
			doing = "eating"
		State.RAID:
			doing = "up to no good"
		State.HOME:
			doing = "going home"
		State.ROUSED:
			doing = "in a rage"
		State.SWIM:
			doing = "fishing" if _fishing else "in the water, watching"
		State.HELD, State.AIRBORNE, State.PLACING:
			doing = "furious" if kind == Kind.WOLF else "terrified"
	var tally := " (%d kills)" % kills if kills > 0 else ""
	return "A %s, %s%s" % [what, doing, tally]


## Where it rests: its home, or where it stands if it has none.
func home_point() -> Vector3:
	if home and is_instance_valid(home):
		return home.rest_point(_rng)
	return global_position


## Heads back to a resting place at home.
func go_home() -> void:
	state = State.HOME
	_dest = home_point()


func _home_center() -> Vector3:
	return home.global_position if home and is_instance_valid(home) else global_position


# --- The hand -----------------------------------------------------------

func grab() -> void:
	super()
	if not is_alive():
		return
	_show(true)
	state = State.HELD
	prey = null
	_moving = false
	stranded = 0.0
	Sound.play(SOUNDS[kind], global_position, -3.0)


func release(velocity: Vector3) -> void:
	super(velocity)
	if not is_alive():
		return
	state = State.AIRBORNE
	_thrown_speed = velocity.length()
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


## Set down (or landed) at [param point].
func _settle_at(point: Vector3) -> void:
	if terrain and kind != Kind.SEAL and terrain.height_at(point.x, point.z) < -Balance.DROWN_DEPTH:
		die("drowned")
		return
	match kind:
		Kind.RABBIT:
			bolt(point + Vector3(0.1, 0.0, 0.1))
		Kind.FOX:
			var pen := GoatPen.at_point(get_tree(), point)
			if pen:
				var victim: Goat = null
				for goat in pen.goats():
					if goat.is_alive() and not goat.is_held:
						victim = goat
						break
				if victim:
					victim.die("fox")
					kills += 1
					Settlement.tell(Settlement.owner_of(pen), Quips.fox_in_pen())
			_run_home()
		Kind.WOLF:
			rouse()
			var village := Settlement.hostile_at(get_tree(), point)
			if village == null and Settlement.player and Settlement.player.in_influence(point):
				village = Settlement.player
			if village:
				Settlement.tell(village, Quips.wolf_set_down())
		Kind.SEAL:
			var water := _water_near(Balance.SEAL_INLAND)
			if water == Vector3.INF:
				stranded = Balance.SEAL_STRANDED_TIME
				state = State.REST
			else:
				_to_water()


# --- Frights ------------------------------------------------------------

## Something frightening at [param point]: the small and the shy run; a
## wolf pack on the hunt is not put off.
func frighten(point: Vector3) -> void:
	if not is_on_foot():
		return
	match kind:
		Kind.RABBIT:
			bolt(point)
		Kind.FOX:
			_flee(point)
		Kind.SEAL:
			_to_water()
		Kind.WOLF:
			if state in [State.REST, State.ROAM, State.HOME]:
				_flee(point)


## A rabbit runs for its burrow (or just away, if home is far or gone).
func bolt(from: Vector3) -> void:
	if not is_on_foot() or state == State.HIDDEN:
		_quiet = 0.0
		return
	if home and is_instance_valid(home) and _flat(global_position, home.global_position) < 30.0:
		_dest = home.global_position
		state = State.FLEE
		_timer = 6.0
	else:
		_flee(from)


func _flee(from: Vector3) -> void:
	var away := Vector3(global_position.x - from.x, 0.0, global_position.z - from.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	_dest = global_position + away * 18.0
	state = State.FLEE
	_timer = 4.0
	prey = null


func _run_home() -> void:
	state = State.FLEE
	_dest = home_point()
	_timer = 10.0


## The nearest living person within [param radius] who could be a danger
## (out of doors, on their feet), or null.
func _person_near(radius: float, from := Vector3.INF) -> Villager:
	var at := global_position if from == Vector3.INF else from
	var best: Villager = null
	var best_d := radius
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.indoors or v.spectral:
			continue
		var d := _flat(v.global_position, at)
		if v.is_stalking():
			d *= 2.0  # A hunter creeping up is noticed at half the distance.
		if d < best_d:
			best_d = d
			best = v
	return best


func _hunter_near(radius: float, from: Vector3) -> Node3D:
	for group: StringName in [&"foxes", &"wolves"]:
		for node in get_tree().get_nodes_in_group(group):
			var c := node as Critter
			if c and c.is_on_foot() and c.state in [State.HUNT, State.ROUSED] and _flat(c.global_position, from) < radius:
				return c
	return null


# --- Fighting -----------------------------------------------------------

## A blow from a soldier or a hard landing.
func take_hit(how := "speared", from: Node3D = null) -> void:
	if not is_alive():
		return
	hits -= 1
	Sound.play(&"thud", global_position, -6.0)
	if hits <= 0:
		die(how)
		return
	if kind == Kind.WOLF and from is Villager and state != State.ROUSED:
		prey = from
		state = State.HUNT


func die(how: String) -> void:
	if not is_alive():
		return
	_show(true)
	state = State.DEAD
	prey = null
	_moving = false
	stranded = 0.0
	if how not in ["saved", "caught"]:
		Sound.play(SOUNDS[kind], global_position, -8.0, 0.1, 0.7)
	if how == "speared" and kind == Kind.WOLF:
		var where := Settlement.hostile_at(get_tree(), global_position)
		Settlement.tell(where, Quips.wolf_killed())
	if _anim and _anim.has_animation(&"dead"):
		_anim.play(&"dead")
	elif _visual:
		_visual.rotation.z = PI * 0.5
		_visual.position.y = (BODY[kind][0] as Vector3).x * 0.4
	if not is_held and freeze and terrain:
		var p := global_position
		global_position = Vector3(p.x, maxf(terrain.height_at(p.x, p.z), Terrain.SEA_LEVEL - 0.3), p.z)


## Kills the wild things within [param kill_radius] of [param point] and
## flings the rest within [param radius] (a fireball, lightning).
static func blast(scene_tree: SceneTree, point: Vector3, kill_radius: float, radius: float, strength: float, how: String) -> void:
	for node in scene_tree.get_nodes_in_group("critters"):
		var c := node as Critter
		if c == null or not c.is_alive() or c.is_held:
			continue
		var d := c.global_position.distance_to(point)
		if d <= kill_radius:
			c.die(how)
		elif d <= radius:
			if c.is_hidden():
				continue
			var away := c.global_position - point
			away.y = 0.0
			var dir := away.normalized() if away.length() > 0.01 else Vector3.RIGHT
			c.release((dir + Vector3.UP * 0.8) * strength * (1.0 - 0.6 * d / radius))


## A rabbit, fox, goat or person taken down.
func _strike(target: Node3D) -> void:
	_strike_timer = Balance.WOLF_STRIKE_TIME
	_face(target.global_position)
	_play_once(&"pounce" if kind == Kind.FOX else &"strike")
	if target is Critter:
		(target as Critter).die("caught")
		kills += 1
		return
	if target is Goat:
		(target as Goat).die("mauled" if kind == Kind.WOLF else "fox")
		kills += 1
		return
	var v := target as Villager
	if v == null:
		return
	Sound.play(&"wolf_snarl", global_position, -2.0)
	var away := v.global_position - global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	if _rng.randf() < (Balance.WILD_FOX_KILL if kind == Kind.FOX else Balance.WOLF_KILL_CHANCE):
		kills += 1
		v.die("fox" if kind == Kind.FOX else "wolves")
	else:
		v.add_fear(0.25)
		v.knock(away * Balance.WOLF_KNOCK + Vector3.UP * 2.5, true)
	Events.terrify(global_position, 0.15, 12.0, is_roused())


## Armed soldiers within reach (of any village) spear a wolf.
func _soldiers_strike(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or not v.stands_and_fights():
			continue
		if _flat(v.global_position, global_position) > Balance.WOLF_REACH + 0.6:
			continue
		if _rng.randf() < Balance.WOLF_SOLDIER_HIT * delta:
			take_hit("speared", v)
			if not is_alive():
				return


## Set down by the hand or hurt: a wolf goes for anyone near for
## WOLF_RAGE_TIME seconds.
func rouse() -> void:
	if not is_alive() or is_held:
		return
	state = State.ROUSED
	rage = Balance.WOLF_RAGE_TIME
	prey = null
	Sound.play(&"wolf_snarl", global_position)
	Events.terrify(global_position, 0.2, 15.0, true)


## The god's Call of the Wild (roadmap 81): a wolf or a fox comes running
## to [param point] in a rage for [param seconds] and goes for whoever is
## there. Returns whether it answered.
func answer_call(point: Vector3, seconds: float) -> bool:
	if not is_alive() or is_held or kind in [Kind.RABBIT, Kind.SEAL] or state in [State.AIRBORNE, State.PLACING]:
		return false
	state = State.ROUSED
	rage = seconds
	prey = null
	called_to = point
	if kind == Kind.WOLF:
		howl(true)
	return true


## Someone to attack where the god called it: the nearest person within
## WILD_FIGHT of the call.
func _called_prey() -> Node3D:
	var best: Node3D = null
	var best_d := Balance.WILD_FIGHT
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if not _prey_alive(v):
			continue
		var d := _flat(v.global_position, called_to)
		if d < best_d:
			best_d = d
			best = v
	return best


func _run_speed() -> float:
	return Balance.FOX_RUN_SPEED if kind == Kind.FOX else Balance.WOLF_RUN_SPEED


func _reach() -> float:
	return Balance.FOX_REACH if kind == Kind.FOX else Balance.WOLF_REACH


## Sitting back on its haunches and howling (the pack leader is heard).
func howl(loud: bool) -> void:
	if not is_on_foot():
		return
	_play_once(&"howl")
	if loud:
		Sound.play(&"wolf_howl", global_position, 0.0, 0.05)


# --- Prey ---------------------------------------------------------------

## A wolf's meal within [param reach] of [param from]: a goat, a rabbit
## above ground or a fox, or (at night, or when [param anyone]) a person:
## anyone when [param anyone], otherwise one outside every village's reach
## with at most WOLF_DARE others near.
func find_prey(from: Vector3, reach: float, anyone := false, night := false) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for group: StringName in [&"goats", &"rabbits", &"foxes"]:
		for node in get_tree().get_nodes_in_group(group):
			var beast := node as Node3D
			if not _prey_alive(beast):
				continue
			var d := _flat(beast.global_position, from)
			if d < best_d:
				best_d = d
				best = beast
	if not (anyone or night):
		return best
	var people := get_tree().get_nodes_in_group("villagers")
	for node in people:
		var v := node as Villager
		if not _prey_alive(v):
			continue
		var d := _flat(v.global_position, from)
		if d >= best_d or (terrain and terrain.height_at(v.global_position.x, v.global_position.z) < 0.3):
			continue
		if not anyone:
			if _in_any_village(v.global_position) or _company(v, people) > Balance.WOLF_DARE:
				continue
		best_d = d
		best = v
	return best


func _in_any_village(point: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("settlements"):
		if (node as Settlement).in_influence(point):
			return true
	return false


static func _company(v: Villager, people: Array) -> int:
	var n := 0
	for node in people:
		var other := node as Villager
		if other and other != v and other.is_alive() and _flat(other.global_position, v.global_position) < Balance.WOLF_COMPANY:
			n += 1
	return n


static func _prey_alive(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target is Goat:
		return (target as Goat).is_alive() and not (target as Goat).is_held
	if target is Critter:
		var c := target as Critter
		return c.is_on_foot() and not c.is_hidden() and c.state != State.SWIM
	if target is Villager:
		var v := target as Villager
		return v.is_alive() and not v.is_held and not v.indoors and not v.spectral
	return false


## Packmates lying up near this wolf join its hunt.
func _rally(target: Node3D) -> void:
	if home == null or not is_instance_valid(home):
		return
	for mate in home.living():
		if mate != self and mate.state in [State.REST, State.ROAM, State.HOME] and _flat(mate.global_position, global_position) < 40.0:
			mate.prey = target
			mate.state = State.HUNT


# --- Simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_dead_for += delta
		if _dead_for >= Balance.CRITTER_DEAD_TIME and not is_held:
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


## Advances the animal by [param delta] seconds.
func tick(delta: float) -> void:
	_moving = false
	_running = false
	_strike_timer -= delta
	_oneshot = maxf(_oneshot - delta, 0.0)
	if state == State.PLACING:
		_timer -= delta
		var k := 1.0 - clampf(_timer / PLACE_TIME, 0.0, 1.0)
		global_position = _place_from.lerp(_place_to, k)
		if _timer <= 0.0:
			_settle_at(_place_to)
		_animate(delta)
		return
	_scan -= delta
	var look := _scan <= 0.0
	if look:
		_scan = SCAN_EVERY
	match kind:
		Kind.RABBIT:
			_tick_rabbit(delta, look)
		Kind.FOX:
			_tick_fox(delta, look)
		Kind.WOLF:
			_tick_wolf(delta, look)
		Kind.SEAL:
			_tick_seal(delta, look)
	if is_alive():
		_animate(delta)


func _tick_rabbit(delta: float, look: bool) -> void:
	match state:
		State.HIDDEN:
			if look:
				if _person_near(Balance.RABBIT_SHY, _home_center()) or _hunter_near(Balance.RABBIT_SHY * 1.5, _home_center()):
					_quiet = 0.0
			_quiet += delta
			if _quiet >= Balance.RABBIT_HIDE_TIME:
				_show(true)
				global_position = _ground(home_point())
				state = State.ROAM
				_timer = 0.0
			return
		State.FLEE:
			_running = true
			_moving = true
			_timer -= delta
			if _step_towards(_dest, Balance.RABBIT_RUN_SPEED, delta) or _timer <= 0.0:
				if home and is_instance_valid(home) and _flat(global_position, home.global_position) < 2.0:
					_show(false)
					state = State.HIDDEN
					_quiet = 0.0
				else:
					state = State.ROAM
			return
		_:
			state = State.ROAM if state != State.REST else state
	if look:
		var danger: Node3D = _person_near(Balance.RABBIT_SHY)
		if danger == null:
			danger = _hunter_near(Balance.RABBIT_SHY, global_position)
		if danger:
			bolt(danger.global_position)
			return
	_graze(delta, Balance.RABBIT_RANGE, Balance.RABBIT_HOP_SPEED)


## Wanders about its home in short goes, pausing between them.
func _graze(delta: float, reach: float, speed: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if _dest == Vector3.ZERO or _flat(global_position, _dest) < 0.4:
		_timer = _rng.randf_range(2.0, 7.0)
		var a := _rng.randf() * TAU
		_dest = _home_center() + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(2.0, reach)
		return
	_moving = true
	if _step_towards(_dest, speed, delta):
		_dest = global_position
		_timer = _rng.randf_range(2.0, 7.0)


func _tick_fox(delta: float, look: bool) -> void:
	if state == State.ROUSED:
		_tick_wolf_hunt(delta)  # Called by the god: it hunts like a wolf.
		return
	if look and state != State.FLEE and _person_near(Balance.FOX_SHY):
		var who := _person_near(Balance.FOX_SHY)
		_flee(who.global_position)
		Sound.play(&"fox_bark", global_position, -6.0)
		return
	var night := DayNight.current != null and DayNight.current.is_night()
	match state:
		State.REST, State.ROAM:
			hunger -= delta
			if night and raided_day != _today():
				prey = _raid_target()
				raided_day = _today()
				if prey:
					state = State.RAID
					return
			if not night and hunger <= 0.0:
				hunger = Balance.FOX_HUNT_INTERVAL * _rng.randf_range(0.8, 1.2)
				prey = _nearest_in(&"rabbits", _home_center(), Balance.FOX_HUNT_RANGE)
				if prey:
					state = State.HUNT
		State.HUNT:
			if not _prey_alive(prey) or _flat(prey.global_position, _home_center()) > Balance.FOX_HUNT_RANGE * 1.5:
				prey = null
				go_home()
				return
			if _flat(prey.global_position, global_position) <= Balance.FOX_REACH:
				_strike(prey)
				prey = null
				state = State.FEED
				_timer = 8.0
				return
			_running = true
			_moving = true
			if _step_towards(prey.global_position, Balance.FOX_RUN_SPEED, delta) and _blocked:
				go_home()
		State.RAID:
			_tick_raid(delta)
		State.FEED:
			_timer -= delta
			if _timer <= 0.0:
				go_home()
		State.FLEE:
			_running = true
			_moving = true
			_timer -= delta
			if _step_towards(_dest, Balance.FOX_RUN_SPEED, delta) or _timer <= 0.0:
				go_home()
		State.HOME:
			_moving = true
			if _step_towards(_dest, Balance.FOX_WALK_SPEED * 2.0, delta):
				state = State.REST
		_:
			go_home()


## A fox's night raid: the nearest penned kid, then an unwatched goat, then
## an unwatched store with food in it, within FOX_RAID_RANGE of its den.
func _raid_target() -> Node3D:
	var from := _home_center()
	var best: Node3D = null
	var best_d := Balance.FOX_RAID_RANGE
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or not goat.is_alive() or goat.is_held:
			continue
		var d := _flat(goat.global_position, from)
		if d >= best_d:
			continue
		var penned_kid := goat.kid and goat.pen != null and is_instance_valid(goat.pen)
		if not penned_kid and _person_near(Balance.FOX_UNWATCHED, goat.global_position):
			continue
		best_d = d - (100.0 if penned_kid else 0.0)  # A penned kid first.
		best = goat
	if best:
		return best
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if int(village.stock.get("food", 0)) <= 0:
			continue
		for store in village.stores:
			if not is_instance_valid(store):
				continue
			var d := _flat(store.global_position, from)
			if d < best_d and _person_near(Balance.FOX_UNWATCHED, store.global_position) == null:
				best_d = d
				best = store
	return best


func _tick_raid(delta: float) -> void:
	if prey == null or not is_instance_valid(prey) or (prey is Goat and not _prey_alive(prey)):
		prey = null
		go_home()
		return
	_moving = true
	var near := _flat(prey.global_position, global_position) <= (Balance.FOX_REACH if prey is Goat else 4.5)
	if not near:
		if _step_towards(prey.global_position, Balance.FOX_WALK_SPEED * 2.5, delta) and _blocked:
			go_home()
		return
	if prey is Goat:
		var goat := prey as Goat
		var village := Settlement.owner_of(goat.pen) if goat.pen and is_instance_valid(goat.pen) else Settlement.hostile_at(get_tree(), goat.global_position)
		_strike(goat)
		Settlement.tell(village, Quips.fox_took_kid() if goat.kid else Quips.fox_took_goat())
	else:
		var village := Settlement.owner_of(prey)
		if village:
			var took := village.take_resource("food", Balance.FOX_STEAL)
			if took > 0:
				Settlement.tell(village, Quips.fox_stole(took))
				Friendship.blame_theft(village, _rng)  # Somebody must have left it open.
	Sound.play(&"fox_bark", global_position, -4.0)
	prey = null
	_run_home()


func _tick_wolf(delta: float, look: bool) -> void:
	_soldiers_strike(delta)
	if not is_alive():
		return
	var night := DayNight.current != null and DayNight.current.is_night()
	match state:
		State.REST, State.ROAM:
			hunger -= delta
			if raid_village and is_instance_valid(raid_village):
				state = State.HUNT
				return
			if hunger <= 0.0:
				hunger = Balance.WOLF_HUNT_INTERVAL * _rng.randf_range(0.8, 1.2)
				prey = find_prey(_home_center(), Balance.WOLF_HUNT_RANGE, false, night)
				if prey:
					state = State.HUNT
					_rally(prey)
			elif look and _person_near(6.0) and not night:
				_flee(_person_near(6.0).global_position)
		State.HUNT, State.ROUSED:
			_tick_wolf_hunt(delta)
		State.FEED:
			_timer -= delta
			if _timer <= 0.0:
				go_home()
		State.FLEE:
			_running = true
			_moving = true
			_timer -= delta
			if _step_towards(_dest, Balance.WOLF_RUN_SPEED, delta) or _timer <= 0.0:
				go_home()
		State.HOME:
			_moving = true
			if _step_towards(_dest, Balance.WOLF_WALK_SPEED * 2.0, delta):
				state = State.REST
		_:
			go_home()


func _tick_wolf_hunt(delta: float) -> void:
	var enraged := state == State.ROUSED
	if enraged:
		rage -= delta
		if rage <= 0.0:
			called_to = Vector3.INF
			go_home()
			prey = null
			return
	var raiding := raid_village != null and is_instance_valid(raid_village)
	if not _prey_alive(prey):
		prey = null
		if enraged and called_to != Vector3.INF:
			prey = _called_prey()
		elif enraged:
			prey = find_prey(global_position, Balance.WOLF_RAGE_RANGE, true)
		elif raiding:
			prey = _raid_prey()
		if prey == null:
			if raiding and raid_village.storehouse:
				_moving = true
				_running = true
				_step_towards(raid_village.storehouse.global_position, Balance.WOLF_RUN_SPEED, delta)
			elif enraged and called_to != Vector3.INF and _flat(global_position, called_to) > 4.0:
				_moving = true
				_running = true
				_step_towards(called_to, _run_speed(), delta)
			elif not enraged:
				go_home()
			return
	if not enraged and not raiding and _flat(prey.global_position, _home_center()) > Balance.WOLF_GIVE_UP:
		prey = null
		go_home()
		return
	var d := _flat(prey.global_position, global_position)
	if d <= _reach():
		_face(prey.global_position)
		if _strike_timer <= 0.0:
			var target := prey
			_strike(target)
			if not _prey_alive(target) and not enraged and not raiding:
				state = State.FEED
				_timer = Balance.WOLF_FEED_TIME
				prey = null
				if home and is_instance_valid(home):
					for mate in home.living():
						if mate != self and mate.state == State.HUNT and mate.prey == target:
							mate.state = State.FEED
							mate._timer = Balance.WOLF_FEED_TIME
							mate.prey = null
		return
	_moving = true
	_running = true
	if _step_towards(prey.global_position, _run_speed() * (1.1 if enraged else 1.0), delta) and _blocked:
		prey = null
		if not enraged and not raiding:
			go_home()


## On a Blood Night: the nearest of the raided village's people.
func _raid_prey() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for v in raid_village.villagers:
		if not _prey_alive(v):
			continue
		var d := _flat(v.global_position, global_position)
		if d < best_d:
			best_d = d
			best = v
	return best


func _tick_seal(delta: float, look: bool) -> void:
	var night := DayNight.current != null and DayNight.current.is_night(1.0)
	if stranded > 0.0:
		stranded -= delta
		if stranded <= 0.0:
			die("stranded")
		return
	if look and state not in [State.SWIM, State.FLEE] and (_person_near(Balance.SEAL_SHY) != null):
		_to_water()
		Sound.play(&"seal_bark", global_position, -4.0)
		return
	match state:
		State.REST, State.ROAM:
			if night:
				_fishing = true
				_to_water()
		State.FLEE:
			_moving = true
			_timer -= delta
			if _step_towards(_dest, Balance.SEAL_FLOP_SPEED * 1.8, delta) or _timer <= 0.0 or _in_water(global_position):
				state = State.SWIM
				_quiet = 0.0
				_dest = global_position
		State.SWIM:
			_moving = true
			if look and _person_near(Balance.SEAL_SHY, _home_center()):
				_quiet = 0.0
			_quiet += delta
			if _flat(global_position, _dest) < 0.5 or _dest == Vector3.ZERO:
				var a := _rng.randf() * TAU
				var next := global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(3.0, 10.0)
				if _in_water(next) and _flat(next, _home_center()) < 40.0:
					_dest = next
			_swim_towards(_dest, delta)
			if not night and _fishing:
				_fishing = false
			if not night and _quiet >= Balance.SEAL_QUIET_TIME:
				go_home()
		State.HOME:
			_moving = true
			if _in_water(global_position):
				_swim_towards(_dest, delta)
				if not _in_water(_dest) and _flat(global_position, _dest) < 1.0:
					state = State.REST
				elif _flat(global_position, _dest) < 1.0:
					state = State.REST
			elif _step_towards(_dest, Balance.SEAL_FLOP_SPEED, delta):
				state = State.REST
		_:
			go_home()


## A seal makes for the nearest water.
func _to_water() -> void:
	if state == State.SWIM:
		_quiet = 0.0
		return
	var water := _water_near(30.0)
	if water == Vector3.INF:
		return
	_dest = water
	state = State.FLEE
	_timer = 12.0


## The nearest point of open water within [param reach], or INF.
func _water_near(reach: float) -> Vector3:
	if _in_water(global_position):
		return global_position
	for r: float in [2.0, 4.0, 7.0, 10.0, 15.0, 20.0, 25.0, 30.0]:
		if r > reach:
			break
		for k: int in 12:
			var a := k * TAU / 12.0
			var p := global_position + Vector3(cos(a), 0.0, sin(a)) * r
			if _in_water(p):
				return p
	return Vector3.INF


func _in_water(p: Vector3) -> bool:
	return terrain != null and terrain.is_inside(p.x, p.z) and terrain.height_at(p.x, p.z) < -0.4


func _swim_towards(goal: Vector3, delta: float) -> void:
	var flat := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	var d := flat.length()
	if d < 0.2:
		return
	var dir := flat / d
	var next := global_position + dir * minf(Balance.SEAL_SWIM_SPEED * delta, d)
	if terrain and not terrain.is_inside(next.x, next.z):
		return
	var ground := terrain.height_at(next.x, next.z) if terrain else 0.0
	global_position = Vector3(next.x, maxf(ground, Terrain.SEA_LEVEL - 0.35), next.z)
	rotation.y = atan2(-dir.x, -dir.z)


func _today() -> int:
	return DayNight.current.day() if DayNight.current else 0


func _nearest_in(group: StringName, from: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for node in get_tree().get_nodes_in_group(group):
		var n := node as Node3D
		if not _prey_alive(n):
			continue
		var d := _flat(n.global_position, from)
		if d < best_d:
			best_d = d
			best = n
	return best


# --- Moving -------------------------------------------------------------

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
	global_position = _ground(at)
	if facing.length() > 0.01:
		rotation.y = atan2(-facing.x, -facing.z)


func _ground(at: Vector3) -> Vector3:
	var h := terrain.height_at(at.x, at.z) if terrain else at.y
	return Vector3(at.x, maxf(h, Terrain.SEA_LEVEL - 0.35) if kind == Kind.SEAL else h, at.z)


func _face(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = atan2(-to.x, -to.z)


## Dry and not too steep (a seal may go into the shallows).
func _can_stand(p: Vector3) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.z):
		return false
	var h := terrain.height_at(p.x, p.z)
	if kind == Kind.SEAL:
		return true
	if h < 0.3:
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
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = 0
	global_position = _ground(p)
	rotation = Vector3(0.0, rotation.y, 0.0)
	if kind == Kind.RABBIT and _thrown_speed > 3.0:
		die("thrown")
		return
	_settle_at(global_position)


## Thrown: it bowls over a villager only if it is big; a hard landing hurts.
func _on_body_entered(body: Node) -> void:
	if state != State.AIRBORNE:
		super(body)
		return
	if not _landed and _last_speed > Balance.LETHAL_IMPACT_SPEED:
		for _k: int in 2:
			take_hit("splat")
	_landed = true
	if kind in [Kind.WOLF, Kind.SEAL] and body is Villager and (body as Villager).is_alive() and _last_speed > Balance.CRUSH_SPEED * 1.4:
		(body as Villager).knock(_last_velocity * 0.5, true)


## Shown above ground, or gone down its burrow.
func _show(on: bool) -> void:
	if _visual:
		_visual.visible = on
	collision_layer = VILLAGER_LAYER if on else 0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Look ---------------------------------------------------------------

func _play_once(clip: StringName) -> void:
	if _anim and _anim.has_animation(clip):
		_anim.play(clip)
		_oneshot = _anim.get_animation(clip).length
	else:
		_oneshot = 0.6


## The artist's model (WI-81), or a placeholder built from a few shapes:
## a body, a head with ears, four legs and a tail; a seal has flippers.
func _build_visual() -> void:
	var slot: String = {Kind.RABBIT: Assets.RABBIT, Kind.FOX: Assets.FOX, Kind.WOLF: Assets.WOLF, Kind.SEAL: Assets.SEAL}[kind]
	var custom := Assets.instance_or_null(slot)
	if custom:
		_visual = custom
		# True to life a rabbit vanishes into the grass; drawn larger so it
		# reads from the god's height, like the birds.
		if kind == Kind.RABBIT:
			custom.scale = Vector3.ONE * RABBIT_READ_SCALE
		add_child(custom)
		_anim = custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		return
	_visual = make_placeholder(kind, _legs)
	add_child(_visual)
	_body = _visual.get_child(0) as Node3D


## A placeholder for [param which], its leg pivots appended to [param legs].
static func make_placeholder(which: Kind, legs: Array[Node3D] = []) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var coat := VillageStyle.material(COATS[which])
	var pale := VillageStyle.material(PALE)
	var dark := VillageStyle.material(DARK)
	# Length, height of the back, leg length, body radius.
	var dims: Dictionary = {
		Kind.RABBIT: [0.4, 0.26, 0.1, 0.12],
		Kind.FOX: [0.62, 0.38, 0.28, 0.13],
		Kind.WOLF: [1.05, 0.72, 0.5, 0.21],
		Kind.SEAL: [1.55, 0.34, 0.0, 0.28],
	}
	var d: Array = dims[which]
	var length: float = d[0]
	var back: float = d[1]
	var leg_len: float = d[2]
	var radius: float = d[3]
	var trunk := CapsuleMesh.new()
	trunk.radius = radius
	trunk.height = length
	var t := VillageStyle._add(body, trunk, Vector3(0.0, back - radius, 0.0), coat)
	t.rotation.x = PI * 0.5
	if which == Kind.SEAL:
		var belly := CapsuleMesh.new()
		belly.radius = radius * 0.8
		belly.height = length * 0.8
		var b := VillageStyle._add(body, belly, Vector3(0.0, back - radius * 1.3, 0.05), pale)
		b.rotation.x = PI * 0.5
		for side: float in [-1.0, 1.0]:
			var flip := BoxMesh.new()
			flip.size = Vector3(0.3, 0.04, 0.16)
			var f := VillageStyle._add(body, flip, Vector3(side * radius * 1.2, 0.06, -length * 0.22), coat)
			f.rotation.y = side * 0.5
		var fluke := BoxMesh.new()
		fluke.size = Vector3(0.36, 0.04, 0.14)
		VillageStyle._add(body, fluke, Vector3(0.0, 0.08, length * 0.55), coat)
	else:
		var leg := CylinderMesh.new()
		leg.top_radius = radius * 0.32
		leg.bottom_radius = radius * 0.24
		leg.height = leg_len + 0.04
		leg.radial_segments = 6
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var hip := Node3D.new()
			hip.position = Vector3(corner.x * radius * 0.55, leg_len, corner.y * length * 0.32)
			body.add_child(hip)
			VillageStyle._add(hip, leg, Vector3(0.0, -leg_len * 0.5, 0.0), coat)
			legs.append(hip)
	var head := Node3D.new()
	head.position = Vector3(0.0, back + radius * (0.1 if which == Kind.SEAL else 0.35), -length * 0.58)
	body.add_child(head)
	var skull := SphereMesh.new()
	skull.radius = radius * (0.9 if which == Kind.SEAL else 0.75)
	skull.height = skull.radius * 1.8
	VillageStyle._add(head, skull, Vector3.ZERO, coat)
	if which in [Kind.FOX, Kind.WOLF]:
		var snout := CapsuleMesh.new()
		snout.radius = radius * 0.3
		snout.height = radius * 1.6
		var s := VillageStyle._add(head, snout, Vector3(0.0, -radius * 0.15, -radius * 0.8), pale)
		s.rotation.x = PI * 0.5
	for x: float in [-1.0, 1.0]:
		if which != Kind.SEAL:
			var ear := BoxMesh.new()
			var ear_h := radius * (1.6 if which == Kind.RABBIT else 0.8)
			ear.size = Vector3(radius * 0.35, ear_h, radius * 0.12)
			var e := VillageStyle._add(head, ear, Vector3(x * radius * 0.35, radius * 0.5 + ear_h * 0.5, 0.0), _ear_material(which, coat, dark))
			e.rotation.z = x * -0.2
		var eye := SphereMesh.new()
		eye.radius = radius * 0.12
		eye.height = radius * 0.2
		VillageStyle._add(head, eye, Vector3(x * radius * 0.35, radius * 0.15, -radius * 0.55), dark)
	if which != Kind.SEAL:
		var tail := CapsuleMesh.new()
		var tail_len := {Kind.RABBIT: 0.1, Kind.FOX: 0.45, Kind.WOLF: 0.5}[which] as float
		tail.radius = radius * (0.6 if which == Kind.RABBIT else 0.32)
		tail.height = maxf(tail_len, tail.radius * 2.0)
		var tl := VillageStyle._add(body, tail, Vector3(0.0, back - radius * 0.4, length * 0.5 + tail_len * 0.35), pale if which == Kind.RABBIT else coat)
		tl.rotation.x = PI * 0.5 + (0.0 if which == Kind.RABBIT else 0.6)
		if which == Kind.FOX:
			var tip := SphereMesh.new()
			tip.radius = radius * 0.34
			tip.height = radius * 0.6
			VillageStyle._add(body, tip, Vector3(0.0, back - radius * 0.4 - tail_len * 0.28, length * 0.5 + tail_len * 0.7), pale)
	return root


static func _ear_material(which: Kind, coat: Material, dark: Material) -> Material:
	return dark if which == Kind.FOX else coat


func _animate(delta: float) -> void:
	if _anim:
		var clip := &"idle"
		match state:
			State.REST:
				clip = {Kind.RABBIT: &"graze", Kind.FOX: &"sleep", Kind.WOLF: &"idle", Kind.SEAL: &"bask"}[kind]
			State.ROAM:
				clip = (&"hop" if kind == Kind.RABBIT else &"walk") if _moving else (&"graze" if kind == Kind.RABBIT else &"idle")
			State.SWIM:
				clip = &"swim"
			State.HELD, State.AIRBORNE, State.PLACING:
				clip = &"held"
			State.DEAD:
				clip = &"dead"
			_:
				if _moving:
					clip = &"run" if _running else &"walk"
		if kind == Kind.SEAL and clip in [&"walk", &"run"]:
			clip = &"flop"
		if kind == Kind.RABBIT and clip == &"walk":
			clip = &"hop"
		if kind == Kind.SEAL and clip == &"idle":
			clip = &"bask"
		var busy := _oneshot > 0.0 and _anim.is_playing()
		if not busy and _anim.has_animation(clip) and _anim.current_animation != clip:
			_anim.play(clip)
		return
	if _body == null:
		return
	var kicking := state == State.HELD or state == State.AIRBORNE
	var rate := (14.0 if _running else 7.0) if _moving else 0.0
	_phase += delta * (rate + (16.0 if kicking else 0.0))
	var swing := 0.7 if kicking else ((0.8 if _running else 0.45) if _moving else 0.0)
	for k: int in _legs.size():
		var side := 1.0 if (k % 2 == 0) == (k < 2) else -1.0
		_legs[k].rotation.x = sin(_phase) * swing * side
	if kind == Kind.SEAL:
		_body.rotation.x = sin(_phase) * 0.12 if _moving else 0.0
	elif kind == Kind.RABBIT and _moving:
		_body.position.y = absf(sin(_phase)) * 0.12
	else:
		_body.position.y = 0.0
