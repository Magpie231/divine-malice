class_name Corruption
extends Node
## The god's corruption of the land. Provisional: the bible lists how
## corruption should work as an open question for Magpie, so this is a
## first version to play with, not a decision.
##
## Every sacrifice blots the ground around its altar, Hellfire leaves
## corrupted craters, opened graves leave corrupted earth, and the temple
## seeps it into the ground around itself, further the more souls the god
## has been fed. Where it is thick it creeps a little way into the ground
## next to it, but only inside the god's influence; outside, it fades.
##
## Corrupted ground withers trees, blights fields, stains buildings, keeps
## everyone on it uneasy and slowly despairing, makes the god's
## worshippers pray harder and a good god's pray less, keeps the undead
## together longer, and drains the faith of a good village built on it.
## The terrain holds and draws it (Terrain.corruption).

## There is only one land. Set when the node enters the tree.
static var current: Corruption

@export var terrain: Terrain
## Souls fed to the god on its altars: each widens the temple's seep.
var souls := 0
var _timer := 0.0
var _announced := false
var _reached := {}  # good village -> true, once told the rot has reached it


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


## How corrupted the ground is at [param point] (0 to 1).
func at(point: Vector3) -> float:
	return terrain.corruption_at(point.x, point.z) if terrain else 0.0


## How far around the temple the ground is seeping, in metres.
func temple_radius() -> float:
	return minf(Balance.CORRUPT_TEMPLE_RADIUS + souls * Balance.CORRUPT_RADIUS_PER_SOUL, Balance.CORRUPT_TEMPLE_MAX)


## A soul given on the altar at [param point]: the ground there is
## blotted, and the temple's seep reaches a little further.
func feed(point: Vector3) -> void:
	souls += 1
	blot(point, Balance.CORRUPT_ALTAR_RADIUS, Balance.CORRUPT_PER_SACRIFICE)


## Corrupts the ground within [param radius] of [param point], by up to
## [param amount] at the centre.
func blot(point: Vector3, radius: float, amount: float) -> void:
	if terrain:
		terrain.add_corruption(point, radius, amount)


func step(dt: float) -> void:
	_timer -= dt
	if _timer > 0.0:
		return
	_timer += Balance.CORRUPT_TICK
	tick(Balance.CORRUPT_TICK)


## One round of corruption, [param dt] seconds long: the temple seeps, the
## corruption creeps or fades, and everything standing on it is touched.
func tick(dt: float) -> void:
	if terrain == null or not is_inside_tree():
		return
	var circles: Array[Vector3] = []
	var boosts: Array[Vector3] = []
	var player := Settlement.player
	if player and is_instance_valid(player):
		circles = player.influence_circles()
		var temple := player.temple()
		if temple:
			terrain.add_corruption(temple.global_position, temple_radius(), Balance.CORRUPT_SEEP * dt)
		for idol in player.idols():
			terrain.add_corruption(idol.global_position, Balance.IDOL_RADIUS, Balance.IDOL_SEEP * dt)
			boosts.append(idol.reach_circle())
	terrain.spread_corruption(dt, circles, Balance.CORRUPT_SPREAD_MIN, Balance.CORRUPT_FALLOFF, Balance.CORRUPT_SPREAD_RATE, Balance.CORRUPT_FADE,
		boosts, Vector3(Balance.IDOL_SPREAD_MIN, Balance.IDOL_FALLOFF, Balance.IDOL_SPREAD_RATE))
	if not _announced and terrain.corrupted_vertex_count() >= Balance.CORRUPT_NOTICED:
		_announced = true
		Events.say(Quips.corruption_spreads())
	_wither_trees()
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village and not village.is_queued_for_deletion():
			_touch_village(village, dt)


## Trees standing on thick corruption wither: their leaves drop and they
## stand dead, purple-black.
func _wither_trees() -> int:
	var withered := 0
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		if tree_prop and tree_prop.rooted and not tree_prop.charred and at(tree_prop.global_position) >= Balance.CORRUPT_WITHER:
			tree_prop.wither()
			withered += 1
	return withered


## A village's buildings take the stain of the ground under them, its
## people grow uneasy on it, and a good village's faith drains away.
func _touch_village(village: Settlement, dt: float) -> void:
	var under := 0.0
	var counted := 0
	var standing: Array = village.buildings.duplicate()
	standing.append_array(village.stores)  # The stores take the stain too.
	for building in standing:
		if not is_instance_valid(building):
			continue
		var c := at(building.global_position)
		var structure := building.get_node_or_null("Structure") as Structure
		if structure:
			structure.set_corruption(c)
		under += c
		counted += 1
	if village.good and not village.is_converted and counted > 0:
		if under / counted > 0.1 and not _reached.has(village):
			_reached[village] = true
			Settlement.tell(village, Quips.corruption_reaches())
		village.devotion = maxf(village.devotion - under / counted * Balance.CORRUPT_DEVOTION_DRAIN * dt, 0.0)
	for villager in village.villagers:
		if not villager.is_alive() or villager.undead:
			continue
		var c := at(villager.global_position)
		if c < 0.05:
			continue
		villager.fear = maxf(villager.fear, c * Balance.CORRUPT_UNEASE)
		villager.despair = minf(villager.despair + c * Balance.CORRUPT_DESPAIR * dt, 1.0)
