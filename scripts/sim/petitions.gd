class_name Petitions
extends Node
## Petitions (roadmap 72; designed by Claude). Now and then each of the
## god's villages asks it for something it needs: rain on a fire, vengeance
## after a raid, food in a famine, room when the houses are full, or a
## sacrifice when its zealots are restless. One of them walks to the
## temple's door and asks; the village waits two minutes. Granted in time,
## it grows devoted and the god gains a little belief; ignored, it sinks
## into despair; punish the one who asked (pick them up, slap, flick or
## kill them) and the whole village is frightened into working harder.
## Not saved.

enum Kind { RAIN, VENGEANCE, FOOD, ROOM, SACRIFICE }

## An open petition.
class Petition:
	extends RefCounted
	var kind := Kind.ROOM
	var village: Settlement
	var asker: Villager
	var left := 0.0
	## Where the fire is (RAIN).
	var point := Vector3.ZERO
	## Good villagers dead since it was asked (VENGEANCE).
	var slain := 0
	var smarting := 0.0
	var watched: Array[Settlement] = []
	var on_death: Callable

static var current: Petitions

## Open petitions, one per village at most.
var open: Array[Petition] = []
var _check := 0.0
var _clock := 0.0
## Village -> when it may next ask (the clock).
var _next := {}
## Village -> when a raider last killed one of its people.
var _raided := {}
## Village -> when somebody was last laid on one of its altars.
var _sacrificed := {}
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self
	_rng.randomize()


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


## Somebody was laid on one of [param village]'s altars.
static func note_sacrifice(village: Settlement) -> void:
	if current == null or village == null:
		return
	current._sacrificed[village] = current._clock
	for p in current.open:
		if p.village == village and p.kind == Kind.SACRIFICE:
			current._grant(p)
			return


## A raider killed one of [param village]'s people.
static func note_raid_death(village: Settlement) -> void:
	if current and village:
		current._raided[village] = current._clock


func step(dt: float) -> void:
	_clock += dt
	for k: int in range(open.size() - 1, -1, -1):
		_tend(open[k], dt)
	_check -= dt
	if _check > 0.0:
		return
	_check = Balance.PETITION_CHECK
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or (village.good and not village.is_converted):
			continue
		if petition_of(village) or _clock < float(_next.get(village, Balance.PETITION_FIRST)):
			continue
		var need := need_of(village)
		if need.is_empty():
			continue
		ask(village, need.kind, need.get("point", Vector3.ZERO))


## The village's open petition, or null.
func petition_of(village: Settlement) -> Petition:
	for p in open:
		if p.village == village:
			return p
	return null


## What [param village] needs most now: {kind, point} or {} for nothing.
func need_of(village: Settlement) -> Dictionary:
	var fire := burning_building(village)
	if fire:
		return {"kind": Kind.RAIN, "point": fire.global_position}
	if _clock - float(_raided.get(village, -INF)) <= Balance.PETITION_VENGEANCE_WINDOW and village.armed_intruders().is_empty():
		return {"kind": Kind.VENGEANCE}
	var people := _people(village)
	if people > 0 and (Seasons.famine() > 0.0 or village.hungry_count() >= people * Balance.PETITION_HUNGRY_SHARE) \
			and not _fed(village):
		return {"kind": Kind.FOOD}
	if homeless(village) >= Balance.PETITION_HOMELESS:
		return {"kind": Kind.ROOM}
	var zealots := village.villagers.filter(func(v: Villager) -> bool: return v.is_alive() and v.zealot).size()
	if zealots >= Balance.PETITION_ZEALOTS and not village.altars().is_empty() \
			and _clock - float(_sacrificed.get(village, 0.0)) >= Balance.PETITION_SACRIFICE_GAP:
		return {"kind": Kind.SACRIFICE}
	return {}


## Asks the god for [param kind] on behalf of [param village]. Returns the
## petition, or null if nobody could ask.
func ask(village: Settlement, kind: Kind, point := Vector3.ZERO) -> Petition:
	var asker := pick_asker(village)
	if asker == null:
		_next[village] = _clock + Balance.PETITION_CHECK * 4.0
		return null
	var p := Petition.new()
	p.kind = kind
	p.village = village
	p.asker = asker
	p.point = point
	p.left = Balance.PETITION_TIME
	p.smarting = asker.smarting
	if kind == Kind.VENGEANCE:
		p.on_death = _on_good_death.bind(p)
		for node in get_tree().get_nodes_in_group("settlements"):
			var good := node as Settlement
			if good and good.good and not good.is_converted:
				good.villager_died.connect(p.on_death)
				p.watched.append(good)
	open.append(p)
	var at := _door(village)
	if at:
		var spot := at.global_position + at.global_basis.z * Balance.PETITION_DOOR + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, 0.0)
		asker.begin_routine(Villager.Routine.PETITION, at, spot, Balance.PETITION_ASK_TIME, -1)
	var line := Quips.petition_thought(KEYS[kind], _rng)
	if ThoughtBubbles.current:
		ThoughtBubbles.current.show_text(asker, line, Balance.PETITION_ASK_TIME)
	Settlement.tell(village, Quips.petition_asked(asker.villager_name, KEYS[kind]))
	return p


const KEYS := ["rain", "vengeance", "food", "room", "sacrifice"]


## Who goes to ask: a free zealot if there is one, else any free grown-up.
func pick_asker(village: Settlement) -> Villager:
	var free: Array[Villager] = []
	for v: Villager in village.villagers:
		if not is_instance_valid(v) or not v.is_alive() or v.is_child or v.undead or v.broken or v.is_held:
			continue
		if v.is_preacher() or v.job == Jobs.Job.SOLDIER or v.recruit or v.aboard or v.indoors or v.burning:
			continue
		if v.state not in [Villager.State.IDLE, Villager.State.TO_WORK, Villager.State.WORKING]:
			continue
		free.append(v)
	if free.is_empty():
		return null
	var zealots := free.filter(func(v: Villager) -> bool: return v.zealot)
	return zealots.pick_random() if not zealots.is_empty() else free.pick_random()


func _tend(p: Petition, dt: float) -> void:
	if not is_instance_valid(p.village):
		_close(p)
		return
	if _punished(p):
		_punish(p)
		return
	if is_instance_valid(p.asker):
		p.smarting = p.asker.smarting
	if granted(p):
		_grant(p)
		return
	if p.kind == Kind.RAIN and not _still_burning(p):
		_close(p)  # It burned out by itself: nothing to thank anyone for.
		return
	p.left -= dt
	if p.left <= 0.0:
		_ignore(p)


## Whether the asker has been picked up, slapped, flicked or killed.
func _punished(p: Petition) -> bool:
	var v := p.asker
	if v == null or not is_instance_valid(v):
		return true
	if not v.is_alive() or v.is_held or v.state == Villager.State.AIRBORNE:
		return true
	return v.smarting > p.smarting + 0.01


## Whether what [param p] asks for has been given.
func granted(p: Petition) -> bool:
	match p.kind:
		Kind.RAIN:
			return Weather.current != null and Weather.current.rain_at(p.point) > 0.0
		Kind.VENGEANCE:
			return p.slain >= Balance.PETITION_VENGEANCE_KILLS
		Kind.FOOD:
			return _fed(p.village)
		Kind.ROOM:
			return homeless(p.village) == 0
	return false  # A sacrifice is granted when it happens (note_sacrifice).


func _grant(p: Petition) -> void:
	for v: Villager in p.village.villagers:
		if is_instance_valid(v) and v.is_alive():
			v.devotion = minf(v.devotion + Balance.PETITION_DEVOTION, 1.0)
	p.village.add_belief(Balance.PETITION_BELIEF)
	Settlement.tell(p.village, Quips.petition_granted(_name(p), KEYS[p.kind]))
	_close(p, Balance.PETITION_GAP)


func _ignore(p: Petition) -> void:
	for v: Villager in p.village.villagers:
		if is_instance_valid(v) and v.is_alive() and not v.undead:
			v.despair = minf(v.despair + Balance.PETITION_DESPAIR, 1.0)
	Settlement.tell(p.village, Quips.petition_ignored(_name(p), KEYS[p.kind]))
	_close(p, Balance.PETITION_GAP)


func _punish(p: Petition) -> void:
	for v: Villager in p.village.villagers:
		if is_instance_valid(v) and v.is_alive() and v != p.asker:
			v.add_fear(Balance.PETITION_PUNISH_FEAR)
	p.village.cowed_time = Balance.PETITION_COWED_TIME
	Settlement.tell(p.village, Quips.petition_punished(_name(p), KEYS[p.kind]))
	_close(p, Balance.PETITION_PUNISH_GAP)


func _close(p: Petition, gap := Balance.PETITION_GAP) -> void:
	open.erase(p)
	for good in p.watched:
		if is_instance_valid(good) and good.villager_died.is_connected(p.on_death):
			good.villager_died.disconnect(p.on_death)
	p.watched.clear()
	if is_instance_valid(p.asker) and p.asker.state == Villager.State.ROUTINE and p.asker.routine == Villager.Routine.PETITION:
		p.asker.end_routine()
	if is_instance_valid(p.village):
		_next[p.village] = _clock + gap


func _on_good_death(_v: Villager, _cause: String, p: Petition) -> void:
	p.slain += 1


func _name(p: Petition) -> String:
	return p.asker.villager_name if is_instance_valid(p.asker) else "someone"


func _people(village: Settlement) -> int:
	return village.villagers.filter(func(v: Villager) -> bool: return is_instance_valid(v) and v.is_alive() and not v.undead).size()


func _fed(village: Settlement) -> bool:
	return int(village.stock.get("food", 0)) >= _people(village) * Balance.PETITION_FOOD_PER_HEAD


func _still_burning(p: Petition) -> bool:
	return FireSystem.current != null and not FireSystem.current.burning_near(p.point, 6.0).is_empty()


## One of [param village]'s buildings that is on fire, or null.
static func burning_building(village: Settlement) -> Node3D:
	if FireSystem.current == null:
		return null
	for b in village.buildings:
		if is_instance_valid(b) and FireSystem.current.is_burning(b):
			return b
	return null


## Grown-ups of [param village] with no home.
static func homeless(village: Settlement) -> int:
	var n := 0
	for v: Villager in village.villagers:
		if is_instance_valid(v) and v.is_alive() and not v.is_child and not v.undead and not v.has_home():
			n += 1
	return n


## Where the asker stands: the temple's door, or the store's.
static func _door(village: Settlement) -> Node3D:
	var temple := village.temple()
	if temple:
		return temple
	return village.storehouse if is_instance_valid(village.storehouse) else null
