class_name Zealotry
extends Node
## The zealots' deeds (roadmap 56; designed by Claude). Every few seconds
## it looks over the god's zealots who have nothing pressing to do, and now
## and then sends one out to do the god's kind of work unasked: cuff a
## child of their own village, kill a goat, or sneak to the nearest good
## village to set one of its buildings alight or drag one of its people
## home (the god's boats carry them over the sea if they must cross). Each
## then rests a while before the next.

static var current: Zealotry
## Feed lines are kept to one every this many seconds per village.
const REPORT_GAP := 20.0
static var _last_report := {}

var _check := 0.0
var _clock := 0.0
var _rested := {}
var _rng := RandomNumberGenerator.new()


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
	_check = Balance.ZEALOT_CHECK
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or (village.good and not village.is_converted):
			continue
		for v: Villager in village.villagers:
			if not ready_for_deed(v):
				continue
			if _rng.randf() >= Balance.ZEALOT_DEED_CHANCE:
				continue
			send(v)


## Whether [param v] is a zealot free to go out, rested or not (the god's
## pointing finger doesn't wait for them to rest).
static func can_go(v: Villager) -> bool:
	if not v.zealot or not v.is_alive() or v.is_child or v.undead or v.broken or v.burning or v.is_held:
		return false
	if v.state not in [Villager.State.IDLE, Villager.State.TO_WORK, Villager.State.WORKING]:
		return false
	return not (v.is_preacher() or v.missionary or v.aboard != null or v.is_armed_soldier())


## Whether [param v] is a zealot free to go out, and rested since the last.
func ready_for_deed(v: Villager) -> bool:
	return can_go(v) and _clock - float(_rested.get(v, -INF)) >= Balance.ZEALOT_REST


## Picks a deed for [param v] and sends them. Returns whether one was found.
func send(v: Villager) -> bool:
	var choices: Array = []
	var child := _nearest_child(v)
	if child:
		choices.append([Villager.Deed.CUFF, child])
	var goat := _nearest_goat(v)
	if goat:
		choices.append([Villager.Deed.BUTCHER, goat])
	var rival := _nearest_rival(v)
	if rival:
		var building := _target_building(v, rival)
		if building:
			choices.append([Villager.Deed.ARSON, building])
		var victim := _target_person(v, rival)
		if victim:
			choices.append([Villager.Deed.KIDNAP, victim])
	if choices.is_empty():
		return false
	var pick: Array = choices[_rng.randi() % choices.size()]
	v.begin_deed(pick[0], pick[1])
	_rested[v] = _clock
	return true


func _nearest_child(v: Villager) -> Villager:
	var best: Villager
	var best_d := Balance.ZEALOT_CUFF_REACH
	for other in v.settlement.villagers:
		if other == v or not other.is_child or not other.is_alive() or other.is_held or other.undead:
			continue
		var d := _flat(other.global_position, v.global_position)
		if d < best_d:
			best_d = d
			best = other
	return best


func _nearest_goat(v: Villager) -> Goat:
	var best: Goat
	var best_d := Balance.ZEALOT_BUTCHER_REACH
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or not goat.is_alive() or goat.is_held:
			continue
		var d := _flat(goat.global_position, v.global_position)
		if d < best_d:
			best_d = d
			best = goat
	return best


func _nearest_rival(v: Villager) -> Settlement:
	var best: Settlement
	var best_d := Balance.ZEALOT_RAID_REACH
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or not village.good or village.is_converted or village.storehouse == null:
			continue
		var d := _flat(village.storehouse.global_position, v.global_position)
		if d < best_d:
			best_d = d
			best = village
	return best


## Something of [param rival]'s that burns and isn't burning, nearest first.
func _target_building(v: Villager, rival: Settlement) -> Node3D:
	var best: Node3D
	var best_d := INF
	for building: Node3D in rival.buildings:
		if not is_instance_valid(building) or not building.is_in_group("flammable"):
			continue
		if FireSystem.current and FireSystem.current.is_burning(building):
			continue
		var d := _flat(building.global_position, v.global_position)
		if d < best_d:
			best_d = d
			best = building
	return best


## One of [param rival]'s people who can be dragged off: not a defender,
## a missionary, a prophet or a spy, and not held.
func _target_person(v: Villager, rival: Settlement) -> Villager:
	var best: Villager
	var best_d := INF
	for other in rival.villagers:
		if not other.is_alive() or other.is_held or other.undead or other.is_armed_soldier() or other.missionary or other.is_preacher() or other.confined():
			continue  # A captive in your pit or ring is already yours to deal with.
		if other.spy_for != null:
			continue  # One of the god's spies, living among them: not to be given away.
		var d := _flat(other.global_position, v.global_position)
		if d < best_d:
			best_d = d
			best = other
	return best


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Tells the feed what [param v] did, if their village hasn't heard of a
## deed in the last REPORT_GAP seconds.
static func report(v: Villager, text: String) -> void:
	if v.settlement == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_report.get(v.settlement, -INF)) < REPORT_GAP:
		return
	_last_report[v.settlement] = now
	v.settlement.say(text)
