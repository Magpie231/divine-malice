class_name Souls
extends Node
## The souls of the dead, and the god's harvest of them.
##
## Whenever someone dies, their soul comes out. If the god has something
## near enough to catch it (the temple first, else the nearest altar or
## idol), it is dragged there through the air as a pale wisp, and the
## village banks it ([member Settlement.souls]): a currency of its own,
## apart from belief, for the miracles that are paid in souls. Otherwise it
## gets away: it rises and fades, gold if the good god has it.
##
## No soul comes out of the undead (they had theirs taken already), out of
## anyone a great miracle used up, or out of someone the good god's
## raiders "saved".
##
## The temple shows the hoard: a slow ring of captive souls circling over
## it, larger the more the god has banked.

## There is only one harvest. Set when the node enters the tree.
static var current: Souls
## Ground where every soul is the god's, however far from its temple: a
## Drowning under way, as (x, z, radius).
static var seized: Array[Vector3] = []

## Wisps in flight: {node, from, control, target (Node3D), offset, t,
## duration, village}.
var _flights: Array[Dictionary] = []
## Souls that got away, rising: {node, t}.
var _strays: Array[Dictionary] = []
var _hoard: Node3D
var _hoard_temple: Node3D
var _hoard_spin := 0.0
var _told_first := false
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


## Where a soul of someone who died at [param point] goes: the village
## that catches it and the building it flies into, or an empty
## dictionary if it gets away.
static func catcher_for(point: Vector3) -> Dictionary:
	var village := Settlement.player
	if village == null or not is_instance_valid(village) or village.is_queued_for_deletion():
		return {}
	var temple := village.temple()
	for area in seized:
		if Vector2(point.x - area.x, point.z - area.y).length() <= area.z:
			var keeper: Node3D = temple
			if keeper == null and not village.altars().is_empty():
				keeper = village.altars()[0]
			if keeper == null and not village.stores.is_empty():
				keeper = village.stores[0]
			if keeper:
				return {"village": village, "target": keeper}
	# On a Blood Night the temple drags in every soul on the island.
	if temple and (village.blood_night or _flat_distance(temple.global_position, point) <= Balance.SOUL_REACH_TEMPLE):
		return {"village": village, "target": temple}
	var best: Node3D = null
	var best_d := INF
	for altar in village.altars():
		var d := _flat_distance(altar.global_position, point)
		if d <= Balance.SOUL_REACH_ALTAR and d < best_d:
			best = altar
			best_d = d
	for idol in village.idols():
		var d := _flat_distance(idol.global_position, point)
		if d <= Balance.SOUL_REACH_IDOL and d < best_d:
			best = idol
			best_d = d
	if best:
		return {"village": village, "target": best}
	return {}


## Whether someone who died of [param cause] has a soul to give.
static func has_soul(villager: Villager, cause: String) -> bool:
	return not villager.undead and not cause in ["ritual", "decayed", "saved"]


## [param villager] has just died of [param cause]: their soul comes out.
## Returns true if the god will have it.
func release(villager: Villager, cause: String) -> bool:
	if not is_inside_tree():
		return false
	var from := villager.global_position + Vector3.UP * 1.2
	if Settlement.player and is_instance_valid(Settlement.player) and not cause in ["ritual", "decayed"]:
		Settlement.player.feed_on_death(villager.global_position)
	if cause == "saved" and not villager.undead:
		_stray(from, Effects.BLESSING_COLOR)  # The good god's raiders saw to it.
		return false
	if not has_soul(villager, cause):
		return false  # Nothing left in them to come out.
	var catch := catcher_for(villager.global_position)
	if catch.is_empty():
		var good := villager.settlement != null and villager.settlement.good and not villager.settlement.is_converted
		_stray(from, Effects.BLESSING_COLOR if good else Effects.LOST_SOUL_COLOR)
		return false
	_fly(from, catch.target, catch.village, villager.villager_name)
	return true


## Moves the wisps along and turns the hoard. Public so tests can drive it.
func step(dt: float) -> void:
	for k in range(_flights.size() - 1, -1, -1):
		var flight: Dictionary = _flights[k]
		flight.t += dt / flight.duration
		var target: Node3D = flight.target if is_instance_valid(flight.target) else null
		var village: Settlement = flight.village if is_instance_valid(flight.village) else null
		if target == null or target.is_queued_for_deletion():
			# What it was flying to has gone: it goes to the temple, or is lost.
			var temple: Node3D = village.temple() if village else null
			if temple == null:
				_free(flight.node)
				_flights.remove_at(k)
				continue
			_retarget(flight, temple)
			target = temple
		var to: Vector3 = target.global_position + flight.offset
		var node: Node3D = flight.node
		if flight.t >= 1.0:
			_arrive(flight, to)
			_flights.remove_at(k)
			continue
		var t: float = flight.t
		var eased := t * t * (3.0 - 2.0 * t)
		var a: Vector3 = flight.from.lerp(flight.control, eased)
		var b: Vector3 = flight.control.lerp(to, eased)
		if is_instance_valid(node):
			node.global_position = a.lerp(b, eased) + Vector3(0.0, sin(t * TAU * 1.5) * 0.4, 0.0)
	for k in range(_strays.size() - 1, -1, -1):
		var stray: Dictionary = _strays[k]
		stray.t += dt / Balance.SOUL_STRAY_TIME
		var node: Node3D = stray.node
		if stray.t >= 1.0 or not is_instance_valid(node):
			_free(node)
			_strays.remove_at(k)
			continue
		node.global_position += Vector3.UP * Balance.SOUL_STRAY_RISE / Balance.SOUL_STRAY_TIME * dt
		node.scale = Vector3.ONE * maxf(1.0 - stray.t, 0.05)
	_update_hoard(dt)


## How many souls are on their way to [param village] and not banked yet.
func in_flight(village: Settlement = null) -> int:
	var n := 0
	for flight in _flights:
		if village == null or flight.village == village:
			n += 1
	return n


## Banks every soul still in the air at once (for saving).
func land_all() -> void:
	for flight in _flights:
		if is_instance_valid(flight.village):
			(flight.village as Settlement).bank_soul(flight.get("name", ""))
		_free(flight.node)
	_flights.clear()


func _fly(from: Vector3, target: Node3D, village: Settlement, soul_name := "") -> void:
	var wisp := Effects.soul_wisp(Effects.SOUL_COLOR)
	add_child(wisp)
	wisp.global_position = from
	var flight := {"node": wisp, "from": from, "t": 0.0, "village": village, "name": soul_name}
	_retarget(flight, target)
	_flights.append(flight)


## Points [param flight] at [param target], from where it was set off.
func _retarget(flight: Dictionary, target: Node3D) -> void:
	var offset := Vector3.UP * _catch_height(target)
	var from: Vector3 = flight.from
	var to := target.global_position + offset
	var distance := from.distance_to(to)
	var mid := from.lerp(to, 0.5)
	var side := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)) * distance * 0.15
	flight.target = target
	flight.offset = offset
	flight.control = mid + Vector3.UP * (distance * Balance.SOUL_ARC + 3.0) + side
	flight.duration = clampf(distance / Balance.SOUL_SPEED, Balance.SOUL_MIN_FLIGHT, Balance.SOUL_MAX_FLIGHT)


func _arrive(flight: Dictionary, at: Vector3) -> void:
	_free(flight.node)
	if not is_instance_valid(flight.village):
		return
	var village: Settlement = flight.village
	village.bank_soul(flight.get("name", ""))
	Sound.play(&"soul", at)
	Effects.soul_gulp(self, at)
	if not _told_first:
		_told_first = true
		Events.say(Quips.first_soul())


func _stray(from: Vector3, color: Color) -> void:
	var wisp := Effects.soul_wisp(color)
	add_child(wisp)
	wisp.global_position = from
	_strays.append({"node": wisp, "t": 0.0})


func _free(node: Variant) -> void:
	if is_instance_valid(node):
		(node as Node).queue_free()


## How high above a building's origin its souls go in.
static func _catch_height(target: Node3D) -> float:
	if target is Temple:
		return Balance.SOUL_TEMPLE_HEIGHT
	if target is Altar:
		return 1.6
	return 2.3


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The ring of captive souls over the temple, sized by the hoard.
func _update_hoard(dt: float) -> void:
	var village := Settlement.player
	var temple: Node3D = null
	if village and is_instance_valid(village):
		temple = village.temple()
	var souls: int = village.souls if temple else 0
	if souls <= 0 or temple == null:
		if _hoard and is_instance_valid(_hoard):
			_hoard.queue_free()
		_hoard = null
		_hoard_temple = null
		return
	if _hoard == null or not is_instance_valid(_hoard) or _hoard_temple != temple:
		if _hoard and is_instance_valid(_hoard):
			_hoard.queue_free()
		_hoard = Effects.soul_hoard()
		add_child(_hoard)
		_hoard_temple = temple
	var fill := clampf(float(souls) / Balance.SOUL_HOARD_FULL, 0.0, 1.0)
	_hoard.global_position = temple.global_position + Vector3.UP * Balance.SOUL_TEMPLE_HEIGHT
	_hoard_spin = fmod(_hoard_spin + dt * Balance.SOUL_HOARD_SPIN, TAU)
	_hoard.rotation.y = _hoard_spin
	_hoard.scale = Vector3.ONE * lerpf(0.6, 1.4, fill)
	if _hoard.has_meta(&"motes"):
		var motes: Array = _hoard.get_meta(&"motes")
		var shown := clampi(souls, 1, motes.size())
		for k in motes.size():
			(motes[k] as Node3D).visible = k < shown


## The hoard's node, if it is showing (for tests and screenshots).
func hoard() -> Node3D:
	return _hoard if _hoard and is_instance_valid(_hoard) else null
