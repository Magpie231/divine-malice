class_name Spies
extends Node
## Spies and saboteurs (roadmap 63; Magpie's call, designed by Claude). A
## devoted follower set down by the hand inside a good village's land goes
## to live among its people in their bleached cloth. Unseen, they whisper
## the village's hope away, and now and then poison its well with the
## plague or start a quiet fire; when the god's soldiers come they leave
## the gate open (the watch keeps quiet and the defenders turn out late).
## Every day among them, and every deed, raises the village's suspicion;
## once it is sure, a hopeful village sends the spy home changed and a
## broken one puts up a gibbet and hangs them. A spy who comes to hope
## too much stops reporting. The hand can lift a spy out at any time.

static var current: Spies
## Feed lines are kept to one every this many seconds per spy.
const REPORT_GAP := 20.0

enum Deed { POISON, FIRE }

var _check := 0.0
var _clock := 0.0
## Spy -> the clock when they last did a deed.
var _rested := {}
## Village -> {"start", "last"}: when its gate was last left open.
var _gates := {}
var _marks := {}
var _rng := RandomNumberGenerator.new()
static var _last_report := {}


func _enter_tree() -> void:
	current = self
	_rng.randomize()


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	_clock += dt
	_check -= dt
	if _check > 0.0:
		return
	var seconds := Balance.SPY_CHECK - _check
	_check = Balance.SPY_CHECK
	for spy in all_spies(get_tree()):
		_tend(spy, seconds)
	for spy: Villager in _marks.keys():
		if not is_instance_valid(spy) or spy.spy_for == null or not spy.is_alive():
			_unmark(spy)


## Every living spy on the island.
static func all_spies(tree: SceneTree) -> Array[Villager]:
	var out: Array[Villager] = []
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.spy_for != null and v.is_alive():
			out.append(v)
	return out


## The god's spy living in [param village], if any (one who isn't held).
static func spy_in(village: Settlement) -> Villager:
	if village == null:
		return null
	for v in village.villagers:
		if v.spy_for != null and v.is_alive() and not v.is_held:
			return v
	return null


# --- Planting and recalling ------------------------------------------------

## Whether [param v] could be sent to live among the good: a devoted grown
## follower with nothing else to be.
static func can_spy(v: Villager) -> bool:
	if v == null or not v.is_alive() or v.is_child or v.undead or v.spectral or v.champion:
		return false
	if v.is_preacher() or v.missionary or v.is_armed_soldier() or not v.serves_the_god():
		return false
	return v.devotion >= Balance.SPY_DEVOTION


## The good village whose land [param point] is on, and not [param v]'s
## own, or null.
static func village_at(v: Villager, point: Vector3) -> Settlement:
	for node in v.get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or not village.good or village.is_converted or village == v.settlement:
			continue
		if village.in_influence(point) and not (v.settlement and v.settlement.in_influence(point) and not v.settlement.good):
			return village
	return null


## [param v] has just been set down at [param point]. A devoted follower
## set down on a good village's land becomes its spy; a spy set down off
## the land they live on is called home (or moved on to another village).
## Returns whether it dealt with them.
static func on_drop(v: Villager, point: Vector3) -> bool:
	if v.spy_for != null:
		if v.settlement and v.settlement.in_influence(point):
			return true  # Set back down among them: carry on.
		var other := village_at(v, point)
		if other:
			_plant(v, other, v.spy_for)
			return true
		recall(v)
		return true
	var village := village_at(v, point)
	if village == null:
		return false
	if not can_spy(v):
		if v.serves_the_god() and not v.is_child and not v.undead and not v.is_armed_soldier():
			_report(v, Quips.spy_refused(v.villager_name, village.village_name))
		return false
	_plant(v, village, v.settlement)
	return true


static func _plant(v: Villager, village: Settlement, master: Settlement) -> void:
	var first := v.spy_for == null
	village.adopt(v)
	v.spy_for = master
	if first:
		v.suspicion = 0.0
	v.add_fear(-1.0)
	if current:
		current._mark(v)
	Events.say(Quips.spy_planted(v.villager_name, village.village_name))


## Brings [param v] home to the village they spy for.
static func recall(v: Villager) -> void:
	var master := v.spy_for
	var was := v.settlement
	v.spy_for = null
	v.suspicion = 0.0
	if current:
		current._unmark(v)
	if master and is_instance_valid(master) and master != was:
		master.adopt(v)
		Events.say(Quips.spy_recalled(v.villager_name, was.village_name if was else ""))


# --- A spy's days -----------------------------------------------------------

func _tend(spy: Villager, seconds: float) -> void:
	var village := spy.settlement
	var master := spy.spy_for
	if village == null or not village.good or village.is_converted or village == master or not is_instance_valid(master):
		spy.spy_for = null  # The village came over to the god: home already.
		spy.suspicion = 0.0
		_unmark(spy)
		return
	_mark(spy)
	if spy.is_held:
		return
	if spy.hope >= Balance.SPY_TURN_HOPE:
		spy.spy_for = null
		spy.suspicion = 0.0
		_unmark(spy)
		Events.say(Quips.spy_turned(spy.villager_name, village.village_name))
		return
	whisper(spy, seconds)
	spy.suspicion += Balance.SPY_SUSPICION_RATE * seconds
	if _clock - float(_rested.get(spy, -INF)) >= Balance.SPY_REST and _rng.randf() < Balance.SPY_DEED_CHANCE:
		if sabotage(spy):
			_rested[spy] = _clock
	if spy.suspicion >= 1.0:
		catch(spy)


## [param spy] spends [param seconds] whispering: the hope of the good
## god's people within earshot drains away.
func whisper(spy: Villager, seconds: float) -> int:
	var heard := 0
	for v in spy.settlement.villagers:
		if v == spy or v.spy_for != null or not v.is_alive() or v.undead:
			continue
		if _flat(v.global_position, spy.global_position) > Balance.SPY_WHISPER_RADIUS:
			continue
		v.add_hope(-Balance.SPY_WHISPER_HOPE * seconds)
		heard += 1
	return heard


## [param spy] does one of the god's deeds, if there is one to hand: a well
## poisoned or a building set alight. Returns whether they did.
func sabotage(spy: Villager, only := -1) -> bool:
	var choices: Array = []
	var well := _well_near(spy)
	if well and Pestilence.current and (only < 0 or only == Deed.POISON):
		choices.append([Deed.POISON, well])
	var building := _building_near(spy)
	if building and FireSystem.current and (only < 0 or only == Deed.FIRE):
		choices.append([Deed.FIRE, building])
	if choices.is_empty():
		return false
	var pick: Array = choices[_rng.randi() % choices.size()]
	var village := spy.settlement
	var target := pick[1] as Node3D
	if pick[0] == Deed.POISON:
		var sick := poison(target, village)
		_report(spy, Quips.spy_poisoned(spy.villager_name, village.village_name, sick))
	else:
		FireSystem.current.ignite(target)
		_report(spy, Quips.spy_fire(spy.villager_name, village.village_name, Settlement.building_word(target)))
	spy.suspicion += Balance.SPY_DEED_SUSPICION + Balance.SPY_WITNESS_SUSPICION * mini(witnesses(spy), Balance.SPY_WITNESSES_MAX)
	return true


## Poisons [param well]: the plague takes the people of [param village]
## nearest it. Returns how many caught it.
func poison(well: Node3D, village: Settlement) -> int:
	Effects.poison_well(well.get_parent(), well.global_position + Vector3.UP * 0.9)
	var near: Array = []
	for v in village.villagers:
		if v.spy_for != null or not v.is_alive() or v.undead or v.health != Villager.Health.WELL:
			continue
		near.append([_flat(v.global_position, well.global_position), v])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var sick := 0
	for entry: Array in near:
		if sick >= Balance.SPY_POISON_VICTIMS:
			break
		if Pestilence.current.infect(entry[1]):
			sick += 1
	return sick


## How many of the good god's people are near enough to [param spy] to
## see what they do.
func witnesses(spy: Villager) -> int:
	var n := 0
	for v in spy.settlement.villagers:
		if v == spy or not v.is_alive() or v.undead or v.indoors or v.is_child or v.spy_for != null:
			continue
		if _flat(v.global_position, spy.global_position) <= Balance.SPY_WITNESS_RADIUS:
			n += 1
	return n


func _well_near(spy: Villager) -> Well:
	var best: Well
	var best_d := Balance.SPY_DEED_REACH
	for well in spy.settlement.wells():
		var d := _flat(well.global_position, spy.global_position)
		if d < best_d:
			best_d = d
			best = well
	return best


func _building_near(spy: Villager) -> Node3D:
	var options: Array[Node3D] = []
	for building: Node3D in spy.settlement.buildings:
		if not is_instance_valid(building) or not building.is_in_group("flammable"):
			continue
		if FireSystem.current and FireSystem.current.is_burning(building):
			continue
		if _flat(building.global_position, spy.global_position) <= Balance.SPY_DEED_REACH:
			options.append(building)
	return options[_rng.randi() % options.size()] if not options.is_empty() else null


# --- The gate ---------------------------------------------------------------

## The god's soldiers are on [param village]'s land: if a spy lives there,
## they leave the gate open, and the watch and the defenders stay quiet a
## while. Returns whether the gate is still open.
func hold_gate(village: Settlement) -> bool:
	var spy := spy_in(village)
	if spy == null:
		return false
	var gate: Dictionary = _gates.get(village, {"start": -INF, "last": -INF})
	if _clock - float(gate.last) > Balance.SPY_GATE_RESET:
		gate.start = _clock  # A new raid: the gate swings open.
		spy.suspicion += Balance.SPY_GATE_SUSPICION
		Events.say(Quips.spy_gate(spy.villager_name, village.village_name))
	gate.last = _clock
	_gates[village] = gate
	return _clock - float(gate.start) < Balance.SPY_GATE_TIME


## Whether [param village]'s gate is being held open now.
func gate_open(village: Settlement) -> bool:
	if not _gates.has(village) or spy_in(village) == null:
		return false
	var gate: Dictionary = _gates[village]
	return _clock - float(gate.last) <= Balance.SPY_GATE_RESET and _clock - float(gate.start) < Balance.SPY_GATE_TIME


# --- Found out --------------------------------------------------------------

## [param spy] is found out. A village with hope left sends them home to
## their god, changed; one that has lost it hangs them. Returns true if
## they were hanged.
func catch(spy: Villager) -> bool:
	var village := spy.settlement
	var master := spy.spy_for
	spy.spy_for = null
	spy.suspicion = 0.0
	_unmark(spy)
	Sound.play(&"spy_caught", spy.global_position)
	if village_hope(village) >= Balance.SPY_MERCY_HOPE or village.storehouse == null:
		# Forgiven, and sent home full of it.
		spy.devotion = 0.0
		spy.zealot = false
		spy.awe = 0.0
		if master and is_instance_valid(master):
			master.adopt(spy)
			if master.storehouse:
				spy.order_move(master.storehouse.deposit_point(spy.global_position))
		spy.hope = Balance.SPY_CHANGED_HOPE
		Events.say(Quips.spy_sent_home(spy.villager_name, village.village_name))
		Chronicle.note(Quips.chronicle_spy_home(Chronicle.full_name(spy), village.village_name), 2.0)
		return false
	var gibbet := _gibbet_for(village)
	Events.say(Quips.spy_hanged(spy.villager_name, village.village_name, gibbet != null and gibbet.body == null))
	if gibbet and gibbet.hang(spy):
		return true
	spy.die("caught")
	return true


## How hopeful [param village]'s own people are, on average (its spies
## don't count).
static func village_hope(village: Settlement) -> float:
	var total := 0.0
	var n := 0
	for v in village.villagers:
		if v.spy_for != null or not v.is_alive() or v.undead or v.is_child:
			continue
		total += v.hope
		n += 1
	return total / n if n > 0 else 0.0


## A gibbet of [param village]'s with nobody on it, put up for the
## occasion if it has none.
func _gibbet_for(village: Settlement) -> Gibbet:
	for building: Node3D in village.buildings:
		var gibbet := building as Gibbet
		if gibbet and is_instance_valid(gibbet) and not gibbet.is_occupied():
			return gibbet
	var store := village.storehouse
	for ring: float in [12.0, 15.0, 18.0, 22.0, 26.0]:
		for k: int in 12:
			var a := k * TAU / 12.0 + ring * 0.37
			var p := store.global_position + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = village.terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.GIBBET, p) == "":
				return village.build_now(BuildingDefs.Kind.GIBBET, p) as Gibbet
	return null


# --- The mark ---------------------------------------------------------------

## A small eye of the god's red over each spy, for the player alone.
func _mark(spy: Villager) -> void:
	if _marks.has(spy) and is_instance_valid(_marks[spy]):
		var mark := _marks[spy] as Sprite3D
		mark.modulate.a = 0.55 + 0.35 * sin(_clock * 1.7)
		return
	var icon := Sprite3D.new()
	icon.name = "SpyMark"
	icon.texture = Effects.spy_mark()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.shaded = false
	icon.modulate = Color(0.95, 0.2, 0.3, 0.85)
	icon.pixel_size = 1.0 / 128.0
	icon.position.y = 2.6
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spy.add_child(icon)
	_marks[spy] = icon


func _unmark(spy: Villager) -> void:
	if _marks.has(spy):
		var mark: Variant = _marks[spy]
		if is_instance_valid(mark):
			(mark as Node).queue_free()
		_marks.erase(spy)


static func has_mark(spy: Villager) -> bool:
	return spy.get_node_or_null("SpyMark") != null


static func _report(spy: Villager, text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_report.get(spy, -INF)) < REPORT_GAP:
		return
	_last_report[spy] = now
	Events.say(text)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
