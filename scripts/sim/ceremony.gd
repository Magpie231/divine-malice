class_name Ceremony
extends Node3D
## A ceremony the god orders at an altar (the C menu). Its people gather
## and walk round the altar in a slow procession to the drums, then the
## god takes what it is owed, and something lasts afterwards.
##
## - Feast of Fear: the whole village, fed from the store round a bonfire.
##   At the end the god takes one of them on the slab (the most despairing);
##   the rest come away lighter of heart and more afraid, and for a while
##   fear turns to despair far more slowly in them.
## - Blood Night: only at night, and only the kneeling ring. They walk the
##   ring, then die one after another; the moon turns red, and until dawn
##   every death inside the god's influence feeds it, and every soul on the
##   island is dragged to the temple.
##
## A ceremony isn't saved: one under way when the game is saved has ended
## when it loads.

enum Kind { FEAST, BLOOD_NIGHT, ANOINT }
enum Phase { GATHER, PROCESSION, CLIMAX, DONE }

const MENU := [Kind.FEAST, Kind.BLOOD_NIGHT, Kind.ANOINT]

var kind := Kind.FEAST
var village: Settlement
var altar: Altar
var phase := Phase.GATHER
var attendees: Array[Villager] = []
## The one the god takes at a feast.
var victim: Villager

var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _angle := {}  # Villager -> their place round the ring (radians)
var _radius := {}  # Villager -> how far out they walk
var _arrived := {}  # Villager -> true once at their first place
var _to_kill: Array[Villager] = []
var _kill_timer := 0.0
var _fire: Node3D
var _drums: AudioStreamPlayer3D


static func display_name(k: Kind) -> String:
	match k:
		Kind.FEAST:
			return "Feast of Fear"
		Kind.ANOINT:
			return "Anoint a Prophet"
	return "Blood Night"


## What it costs, for the menu.
static func cost_text(k: Kind) -> String:
	if k == Kind.FEAST:
		return "%d belief, %d food" % [roundi(Balance.FEAST_BELIEF), Balance.FEAST_FOOD]
	if k == Kind.ANOINT:
		return "%d belief" % roundi(Balance.PROPHET_COST)
	return "%d belief + %d, at night" % [roundi(Balance.BLOOD_NIGHT_BELIEF), Balance.RITUAL_SIZE]


## What it does, for the menu.
static func summary(k: Kind) -> String:
	if k == Kind.FEAST:
		return "the village feasts round the altar; the god takes one. Despair lifts"
	if k == Kind.ANOINT:
		return "the one who fears you most is raised up to preach terror, at home and among the good"
	return "the ring dies under a red moon. Until dawn, every death feeds you"


## The ceremony under way in [param in_village], or null.
static func running(in_village: Settlement) -> Ceremony:
	if in_village == null or not in_village.is_inside_tree():
		return null
	for node in in_village.get_tree().get_nodes_in_group("ceremonies"):
		var c := node as Ceremony
		if c and c.village == in_village and not c.is_queued_for_deletion():
			return c
	return null


## Why [param k] can't be held in [param in_village] now ("" if it can).
static func check(k: Kind, in_village: Settlement) -> String:
	if in_village == null:
		return Quips.no_altar_for_ceremony()
	if k == Kind.ANOINT:
		return Prophet.check_anoint(in_village)
	if running(in_village):
		return Quips.ceremony_busy()
	var cost := Balance.FEAST_BELIEF if k == Kind.FEAST else Balance.BLOOD_NIGHT_BELIEF
	if in_village.belief < cost:
		return Quips.no_belief(display_name(k), roundi(cost))
	var where := altar_for(k, in_village)
	if k == Kind.FEAST:
		if where == null:
			return Quips.no_altar_for_ceremony()
		if in_village.stock.get("food", 0) < Balance.FEAST_FOOD:
			return Quips.feast_no_food(Balance.FEAST_FOOD)
		if _guests(in_village, where).size() < Balance.FEAST_MIN:
			return Quips.feast_no_guests()
		return ""
	if DayNight.current and not DayNight.current.is_night():
		return Quips.blood_night_by_day()
	if in_village.blood_night:
		return Quips.blood_night_already()
	if where == null:
		return Quips.ritual_short(display_name(k), Balance.RITUAL_SIZE, 0)
	var have := where.celebrants().size()
	if have < Balance.RITUAL_SIZE:
		return Quips.ritual_short(display_name(k), Balance.RITUAL_SIZE, have)
	return ""


## The altar [param k] would be held at: for a feast, the one nearest the
## temple; for a Blood Night, the one with the fullest ring.
static func altar_for(k: Kind, in_village: Settlement) -> Altar:
	if k == Kind.BLOOD_NIGHT:
		return in_village.ritual_altar()
	var best: Altar = null
	var best_d := INF
	var temple: Node3D = in_village.temple()
	for a in in_village.altars():
		var d := a.global_position.distance_to(temple.global_position) if temple and is_instance_valid(temple) else 0.0
		if d < best_d:
			best_d = d
			best = a
	return best


## Who would come to a feast at [param at].
static func _guests(in_village: Settlement, at: Altar) -> Array[Villager]:
	var out: Array[Villager] = []
	for v in in_village.villagers:
		if v.can_attend() and v.job != Jobs.Job.CELEBRANT and v.global_position.distance_to(at.global_position) <= Balance.CEREMONY_REACH:
			out.append(v)
	return out


## Pays for [param k] and begins it. Returns the ceremony, or null (having
## said why) if it can't be held.
static func hold(k: Kind, in_village: Settlement) -> Ceremony:
	var reason := check(k, in_village)
	if reason != "":
		Events.say(reason)
		Sound.play(&"no_belief")
		return null
	if k == Kind.ANOINT:
		in_village.spend_belief(Balance.PROPHET_COST)
		Prophet.anoint(Prophet.candidate(in_village), false)
		return null  # Done at once: nothing to process.
	var c := Ceremony.new()
	c.kind = k
	c.village = in_village
	c.altar = altar_for(k, in_village)
	c._rng.seed = randi()
	if k == Kind.FEAST:
		in_village.spend_belief(Balance.FEAST_BELIEF)
		in_village.take_resource("food", Balance.FEAST_FOOD)
		c.attendees = _guests(in_village, c.altar)
	else:
		in_village.spend_belief(Balance.BLOOD_NIGHT_BELIEF)
		var ring := c.altar.celebrants()
		c.attendees = ring.slice(0, Balance.RITUAL_SIZE)
	in_village.get_parent().add_child(c)
	return c


func _ready() -> void:
	add_to_group("ceremonies")
	global_position = altar.global_position
	var n := attendees.size()
	for k: int in n:
		var v := attendees[k]
		var a := TAU * k / maxi(n, 1)
		_angle[v] = a
		if kind == Kind.BLOOD_NIGHT:
			_radius[v] = Altar.RING_RADIUS
		else:
			# Two loose files, an inner and an outer.
			_radius[v] = Balance.CEREMONY_RING_MIN if k % 2 == 0 else Balance.CEREMONY_RING_MAX
		v.attend(self)
	_drums = Sound.attach_loop(self, &"drum_loop")
	if kind == Kind.FEAST:
		_fire = Effects.flames(Vector3(1.6, 2.4, 1.6))
		add_child(_fire)
		_fire.position = Vector3(0.0, 0.0, Altar.RING_RADIUS * 0.6)
		var light := OmniLight3D.new()
		light.light_color = Effects.FLAME_COLOR
		light.omni_range = 16.0
		light.light_energy = 2.5
		light.position = Vector3(0.0, 2.0, Altar.RING_RADIUS * 0.6)
		add_child(light)
		village.say(Quips.feast_begins(n))
	else:
		village.say(Quips.blood_night_begins())
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT * 0.5)


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the ceremony on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	_time += dt
	attendees = attendees.filter(func(v: Villager) -> bool: return is_instance_valid(v) and v.is_alive() and v.is_attending(self))
	if not is_instance_valid(altar) or altar.is_queued_for_deletion():
		finish(false)
		return
	match phase:
		Phase.GATHER:
			var all_there := attendees.all(func(v: Villager) -> bool: return _arrived.has(v))
			if all_there or _time >= Balance.CEREMONY_GATHER_TIME:
				phase = Phase.PROCESSION
				_time = 0.0
		Phase.PROCESSION:
			var length := Balance.FEAST_TIME if kind == Kind.FEAST else Balance.BLOOD_RITE_TIME
			if _time >= length:
				_climax()
		Phase.CLIMAX:
			if kind == Kind.FEAST:
				if victim == null or not is_instance_valid(victim) or not victim.is_alive() or _time > 25.0:
					finish(true)
			else:
				_kill_timer -= dt
				while _kill_timer <= 0.0 and not _to_kill.is_empty():
					_kill_timer += Balance.BLOOD_KILL_EVERY
					var v: Villager = _to_kill.pop_front()
					# One the hand snatched out of the ring is spared.
					if is_instance_valid(v) and v.is_alive() and not v.is_held and attendees.has(v):
						Effects.sacrifice(get_parent(), v.global_position + Vector3.UP, 0.6)
						v.die("ritual")
				if _to_kill.is_empty() and _kill_timer <= 0.0:
					finish(true)
	if attendees.is_empty() and phase != Phase.CLIMAX:
		finish(false)


## Where [param v] should be now.
func place_for(v: Villager) -> Vector3:
	var a: float = _angle.get(v, 0.0)
	var r: float = _radius.get(v, Balance.CEREMONY_RING_MIN)
	var p := global_position + Vector3(cos(a), 0.0, sin(a)) * r
	if village and village.terrain:
		p.y = village.terrain.height_at(p.x, p.z)
	return p


## Whether its people are walking round now (otherwise they stand or kneel).
func is_walking() -> bool:
	return phase == Phase.PROCESSION


## Whether its people kneel now.
func is_kneeling() -> bool:
	return phase == Phase.CLIMAX


## [param v] has reached their place: in the procession, on to the next.
func arrived(v: Villager) -> void:
	_arrived[v] = true
	if phase == Phase.PROCESSION:
		_angle[v] = _angle.get(v, 0.0) + deg_to_rad(Balance.CEREMONY_STEP_DEGREES) * (1.0 if kind == Kind.FEAST else -1.0)


## Whether [param v] is still taking part.
func has(v: Villager) -> bool:
	return attendees.has(v) or _angle.has(v) and phase == Phase.GATHER


func _climax() -> void:
	phase = Phase.CLIMAX
	_time = 0.0
	if kind == Kind.FEAST:
		# The god takes the most despairing of them.
		var best: Villager = null
		for v in attendees:
			if v.is_child:
				continue
			if best == null or v.despair > best.despair:
				best = v
		victim = best
		if victim:
			attendees.erase(victim)
			victim.leave_ceremony()
			if not victim.climb_onto(altar):
				victim = null
			else:
				village.say(Quips.feast_chosen(victim.villager_name))
	else:
		if _is_day():
			finish(false)  # Dawn came while they walked: no red moon by day.
			return
		_to_kill = attendees.duplicate()
		_kill_timer = 0.5


static func _is_day() -> bool:
	return DayNight.current != null and not DayNight.current.is_night()


## Ends it: [param completed] if it ran its course (its effects follow),
## otherwise it was broken off.
func finish(completed: bool) -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	if completed and kind == Kind.FEAST:
		for v in attendees:
			v.despair = maxf(v.despair - Balance.FEAST_RELIEF, 0.0)
			v.add_fear(Balance.FEAST_FEAR)
			if v.broken and v.despair < Balance.BROKEN_DESPAIR * 0.8:
				v.set_broken(false)
		village.feast_time = Balance.FEAST_AFTER
		village.say(Quips.feast_ends(attendees.size()))
	elif completed:
		if is_instance_valid(altar):
			altar.discharge()
		if _is_day():
			village.say(Quips.blood_night_too_late())  # The sun rose as they died.
		else:
			village.begin_blood_night()
	elif village:
		village.say(Quips.ceremony_broken(display_name(kind)))
	for v in attendees:
		if is_instance_valid(v):
			v.leave_ceremony()
	attendees.clear()
	if _drums and is_instance_valid(_drums):
		_drums.queue_free()
	queue_free()
