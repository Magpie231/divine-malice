class_name Gestures
extends RefCounted
## The god's gestures (roadmap 61; Magpie's call, designed by Claude): what
## the hand does besides grabbing. A slap knocks someone over and puts the
## fear in everyone who sees it (the god's own then work harder for a while,
## and an idle one goes off to find work); a flick sends someone (or a goat,
## or a rock) tumbling across the ground and landing alive; a point sends a
## zealot or soldiers where the finger points, or singles out one of the
## god's own for a fright. GodHand plays them; this does what they mean.

enum Kind { SLAP, FLICK, POINT }

## What a point came to, for the feed and the tests.
const POINT_RAID := "raid"
const POINT_DEED := "deed"
const POINT_SINGLED := "singled"
const POINT_NOBODY := "nobody"

## Feed lines are kept to one every this many seconds per gesture.
const REPORT_GAP := 6.0
static var _last_report := {}


## The living villager nearest [param point] within [param reach] metres
## that the hand could hit (on their feet, not held, not shut away).
static func villager_near(tree: SceneTree, point: Vector3, reach: float) -> Villager:
	var best: Villager
	var best_d := reach
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.indoors or v.confined() or v.aboard != null:
			continue
		var d := _flat(v.global_position, point)
		if d < best_d:
			best_d = d
			best = v
	return best


## Slaps [param villager], the blow coming along [param along] (flat).
## Returns whether it landed.
static func slap(villager: Villager, along: Vector3) -> bool:
	if villager == null or not villager.is_alive() or villager.is_held:
		return false
	var dir := Vector3(along.x, 0.0, along.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var at := villager.global_position
	var own := villager.serves_the_god()
	var put_to_work := false
	if own and villager.state == Villager.State.WORKING and not villager.is_child:
		Friendship.slapped_at_work(villager)  # Why me and not them? (roadmap 80)
	if own:
		villager.smarting = Balance.SLAP_SMART_TIME
		if villager.is_idle_follower() and not villager.undead:
			put_to_work = _find_work(villager)
	else:
		villager.add_hope(-Balance.SLAP_HOPE)
	villager.add_fear(Balance.SLAP_FEAR)
	villager.knock(dir * Balance.SLAP_KNOCK + Vector3.UP * Balance.SLAP_KNOCK_LIFT, true)
	Sound.play(&"smack", at)
	villager.say(&"yelp")
	_witnesses(villager, at, Balance.SLAP_WITNESS_FEAR, Balance.SLAP_WITNESS_RADIUS)
	if own:
		_report(Kind.SLAP, Quips.slapped(villager.villager_name, put_to_work))
	elif villager.settlement:
		_report(Kind.SLAP, Quips.slapped_rival(villager.villager_name, villager.settlement.village_name))
	return true


## Flicks [param thing] along [param along] (flat): it tumbles off across
## the ground and, being a villager, lands alive. Returns whether it went.
static func flick(thing: Grabbable, along: Vector3) -> bool:
	if thing == null or not thing.can_grab() or thing.is_held:
		return false
	var dir := Vector3(along.x, 0.0, along.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var velocity := dir * Balance.FLICK_SPEED + Vector3.UP * Balance.FLICK_LIFT
	var at := thing.global_position
	Sound.play(&"flick", at)
	var villager := thing as Villager
	if villager:
		if not villager.is_alive():
			thing.release(velocity)  # A body goes like anything else.
			return true
		villager.add_fear(Balance.FLICK_FEAR)
		villager.knock(velocity, true)
		_witnesses(villager, at, Balance.FLICK_WITNESS_FEAR, Balance.SLAP_WITNESS_RADIUS)
		_report(Kind.FLICK, Quips.flicked(villager.villager_name))
		return true
	thing.release(velocity / maxf(thing.throw_multiplier, 0.01))
	if thing is Goat:
		_report(Kind.FLICK, Quips.flicked("a goat"))
	return true


## Points the god's finger at [param point] for [param village] (the
## god's own). Returns what came of it (POINT_RAID, POINT_DEED,
## POINT_SINGLED or POINT_NOBODY).
static func point(tree: SceneTree, point_at: Vector3, village: Settlement) -> String:
	Sound.play(&"point", point_at)
	if village == null:
		return POINT_NOBODY
	var reach := Balance.POINT_REACH
	# A good villager or a good village's building: a zealot goes to see to it.
	var victim := _rival_person_near(tree, point_at, reach)
	var building: Node3D = null if victim else _rival_building_near(tree, point_at, reach)
	var goat: Goat = null if victim or building else _goat_near(tree, point_at, reach)
	var target: Node3D = victim if victim else (building if building else goat)
	if target:
		var zealot := _nearest_zealot(village, target.global_position)
		if zealot:
			var kind := Villager.Deed.KIDNAP if victim else (Villager.Deed.ARSON if building else Villager.Deed.BUTCHER)
			zealot.begin_deed(kind, target)
			var what := "goat" if goat else ("stranger" if victim else Settlement.building_word(building))
			_report(Kind.POINT, Quips.pointed_deed(zealot.villager_name, what))
			return POINT_DEED
	# A good village's land: the nearest soldiers march on it.
	var enemy := Settlement.hostile_at(tree, point_at)
	if enemy:
		var sent := 0
		for soldier in _free_soldiers(village, point_at):
			if sent >= Balance.POINT_SOLDIERS:
				break
			if soldier.raid(point_at, enemy):
				sent += 1
		if sent > 0:
			_report(Kind.POINT, Quips.pointed_raid(sent, enemy.village_name))
			return POINT_RAID
	# One of the god's own, singled out.
	var own := villager_near(tree, point_at, reach * 0.6)
	if own and own.serves_the_god():
		own.add_fear(Balance.POINT_FEAR)
		_witnesses(own, point_at, Balance.POINT_WITNESS_FEAR, Balance.POINT_WITNESS_RADIUS)
		_report(Kind.POINT, Quips.pointed_at(own.villager_name))
		return POINT_SINGLED
	_report(Kind.POINT, Quips.pointed_nobody())
	return POINT_NOBODY


## An idle follower slapped goes off to the nearest work of their village.
static func _find_work(villager: Villager) -> bool:
	if villager.settlement == null or villager.is_child:
		return false
	var site := Jobs.nearest_site(villager.get_tree(), villager.global_position, Balance.SLAP_WORK_SEARCH, villager.settlement)
	if site == null:
		return false
	var job := Jobs.job_for(site, site.global_position, false, villager.terrain)
	if job == Jobs.Job.NONE or not Jobs.can_take(villager, job):
		return false
	villager.set_job(job, site.global_position, site)
	return villager.job == job


static func _witnesses(who: Villager, at: Vector3, amount: float, radius: float) -> void:
	for node in who.get_tree().get_nodes_in_group("villagers"):
		var other := node as Villager
		if other == null or other == who or not other.is_alive() or other.indoors:
			continue
		if _flat(other.global_position, at) <= radius:
			other.add_fear(amount)


static func _rival_person_near(tree: SceneTree, at: Vector3, reach: float) -> Villager:
	var best: Villager
	var best_d := reach
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.undead or v.confined() or v.settlement == null:
			continue
		if not v.settlement.good or v.settlement.is_converted:
			continue
		var d := _flat(v.global_position, at)
		if d < best_d:
			best_d = d
			best = v
	return best


static func _rival_building_near(tree: SceneTree, at: Vector3, reach: float) -> Node3D:
	var best: Node3D
	var best_d := reach
	for node in tree.get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or not village.good or village.is_converted:
			continue
		for building: Node3D in village.buildings:
			if not is_instance_valid(building) or not building.is_in_group("flammable"):
				continue
			if FireSystem.current and FireSystem.current.is_burning(building):
				continue
			var d := _flat(building.global_position, at)
			if building.has_method("footprint_radius"):
				d -= building.call("footprint_radius")
			if d < best_d:
				best_d = d
				best = building
	return best


static func _goat_near(tree: SceneTree, at: Vector3, reach: float) -> Goat:
	var best: Goat
	var best_d := reach
	for node in tree.get_nodes_in_group("goats"):
		var g := node as Goat
		if g == null or not g.is_alive() or g.is_held:
			continue
		var d := _flat(g.global_position, at)
		if d < best_d:
			best_d = d
			best = g
	return best


## The zealot of [param village] nearest [param at] free to go (the god's
## finger outranks their rest between deeds).
static func _nearest_zealot(village: Settlement, at: Vector3) -> Villager:
	var best: Villager
	var best_d := INF
	for v: Villager in village.villagers:
		if not Zealotry.can_go(v):
			continue
		var d := _flat(v.global_position, at)
		if d < best_d:
			best_d = d
			best = v
	return best


## The armed soldiers of [param village] not already fighting, nearest
## [param at] first.
static func _free_soldiers(village: Settlement, at: Vector3) -> Array[Villager]:
	var out: Array[Villager] = []
	for v: Villager in village.villagers:
		if not v.is_alive() or v.is_held or not v.is_armed_soldier() or v.confined() or v.aboard != null:
			continue
		if v.state == Villager.State.RAIDING:
			continue
		out.append(v)
	out.sort_custom(func(a: Villager, b: Villager) -> bool: return _flat(a.global_position, at) < _flat(b.global_position, at))
	return out


static func _report(kind: Kind, line: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_report.get(kind, -INF)) < REPORT_GAP:
		return
	_last_report[kind] = now
	Events.say(line)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
