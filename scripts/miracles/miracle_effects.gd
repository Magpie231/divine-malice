class_name MiracleEffects
## What miracles do to the world when they land: kill, fling, burn and
## frighten. Shared by the fireball, lightning and (later) storms.


## A fiery explosion at [param point]: villagers at the centre die, the rest
## nearby are flung, loose props are thrown about, everything flammable in
## range catches fire, and everyone who sees it is frightened.
## [param radius] and [param kill_radius] default to the fireball's.
static func fireball_blast(parent: Node, point: Vector3, radius := Balance.FIREBALL_RADIUS, kill_radius := Balance.FIREBALL_KILL_RADIUS) -> void:
	var tree := parent.get_tree()
	# Boats first: whoever is aboard goes down with the boat rather than
	# being thrown off it.
	Boat.blast(tree, point, radius)
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held:
			continue
		var d := v.global_position.distance_to(point)
		if d <= kill_radius:
			v.die("burned")
		elif d <= radius:
			v.knock(_push(v.global_position, point, radius, Balance.FIREBALL_PUSH))
	for node in tree.get_nodes_in_group("grabbable"):
		var prop := node as Grabbable
		if prop == null or prop is Villager or prop.is_held or prop.freeze:
			continue
		var d := prop.global_position.distance_to(point)
		if d <= radius:
			prop.sleeping = false
			prop.apply_central_impulse(_push(prop.global_position, point, radius, Balance.FIREBALL_PUSH) * prop.mass * 0.5)
	Goat.blast(tree, point, kill_radius, radius, Balance.FIREBALL_PUSH, "burned")
	Bear.blast(tree, point, kill_radius, radius, Balance.FIREBALL_PUSH, "burned")
	Critter.blast(tree, point, kill_radius, radius, Balance.FIREBALL_PUSH, "burned")
	damage_buildings(tree, point, radius + 2.0, Balance.FIREBALL_STRUCTURE_DAMAGE)
	if FireSystem.current:
		FireSystem.current.ignite_area(point, radius)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	Events.shake_ground(point, radius * Balance.BLAST_SHAKE, 0.45)
	Effects.explosion(parent, point, radius)
	if point.y > Terrain.SEA_LEVEL + 0.15:
		Effects.blast_scorch(parent, point, radius * 1.3, Balance.SCORCH_TIME)


## Every building within [param radius] of [param point] takes a blast of
## [param strength] (less towards the edge).
static func damage_buildings(tree: SceneTree, point: Vector3, radius: float, strength: float) -> void:
	for settlement in tree.get_nodes_in_group("settlements"):
		var all: Array = (settlement as Settlement).buildings.duplicate()
		all.append_array((settlement as Settlement).stores)
		for building in all:
			if not is_instance_valid(building) or building.is_queued_for_deletion():
				continue
			var structure := Structure.of(building)
			if structure and structure.center().distance_to(point) < radius + structure.reach():
				structure.blast(point, radius, strength)


## A fireball that came down in the sea: a hiss of steam and nothing else.
static func fizzle(parent: Node, point: Vector3) -> void:
	Events.terrify(point, Balance.FEAR_OF_MIRACLE * 0.3, Balance.MIRACLE_FEAR_RADIUS * 0.5)
	Effects.steam(parent, point)


## A lightning strike at [param point].
static func lightning_strike(parent: Node, point: Vector3, rng: RandomNumberGenerator) -> void:
	var tree := parent.get_tree()
	Boat.blast(tree, point, Balance.LIGHTNING_KILL_RADIUS * 2.0)
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held:
			continue
		var d := v.global_position.distance_to(point)
		if d <= Balance.LIGHTNING_KILL_RADIUS:
			v.die("lightning")
		elif d <= Balance.LIGHTNING_KILL_RADIUS * 2.5:
			v.knock(_push(v.global_position, point, Balance.LIGHTNING_KILL_RADIUS * 2.5, 6.0))
	Goat.blast(tree, point, Balance.LIGHTNING_KILL_RADIUS, Balance.LIGHTNING_KILL_RADIUS * 2.5, 6.0, "lightning")
	Bear.blast(tree, point, Balance.LIGHTNING_KILL_RADIUS, Balance.LIGHTNING_KILL_RADIUS * 2.5, 6.0, "lightning")
	Critter.blast(tree, point, Balance.LIGHTNING_KILL_RADIUS, Balance.LIGHTNING_KILL_RADIUS * 2.5, 6.0, "lightning")
	damage_buildings(tree, point, Balance.LIGHTNING_IGNITE_RADIUS + 1.0, Balance.LIGHTNING_STRUCTURE_DAMAGE)
	if FireSystem.current:
		FireSystem.current.ignite_area(point, Balance.LIGHTNING_IGNITE_RADIUS)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	var sky := point + Vector3(rng.randf_range(-8.0, 8.0), 90.0, rng.randf_range(-8.0, 8.0))
	Effects.bolt(parent, sky, point, rng.randi())
	Events.shake_ground(point, Balance.LIGHTNING_SHAKE, 0.35)
	if point.y > Terrain.SEA_LEVEL + 0.15:
		Effects.blast_scorch(parent, point, Balance.LIGHTNING_IGNITE_RADIUS * 1.4, Balance.SCORCH_TIME)


## Away from the centre and upwards, weaker towards the edge.
static func _push(at: Vector3, centre: Vector3, radius: float, strength: float) -> Vector3:
	var away := at - centre
	away.y = 0.0
	var d := away.length()
	var dir := away / d if d > 0.01 else Vector3.RIGHT
	var k := 1.0 - clampf(d / radius, 0.0, 1.0)
	return (dir + Vector3.UP * 0.8) * strength * (0.4 + 0.6 * k)


## Corpses near [param point] that Raise the Dead can lift: adults, not
## burned to a crisp, not already fallen apart, not in the hand.
static func raisable_corpses(tree: SceneTree, point: Vector3, radius := Balance.RAISE_RADIUS) -> Array[Villager]:
	var out: Array[Villager] = []
	for node in tree.get_nodes_in_group("corpses"):
		var v := node as Villager
		if v and v.can_rise() and Vector2(v.global_position.x - point.x, v.global_position.z - point.z).length() <= radius:
			out.append(v)
	return out


## Fresh graves near [param point] whose occupant could still get up.
static func raisable_graves(tree: SceneTree, point: Vector3) -> Array[Grave]:
	var out: Array[Grave] = []
	for node in tree.get_nodes_in_group("graves"):
		var g := node as Grave
		if g and g.can_rise() and Vector2(g.global_position.x - point.x, g.global_position.z - point.z).length() <= Balance.RAISE_RADIUS:
			out.append(g)
	return out


## Graves within Open the Graves' reach of [param point] that still hold
## someone who could get up, however old.
static func openable_graves(tree: SceneTree, point: Vector3) -> Array[Grave]:
	var out: Array[Grave] = []
	for node in tree.get_nodes_in_group("graves"):
		var g := node as Grave
		if g and g.can_be_opened() and Vector2(g.global_position.x - point.x, g.global_position.z - point.z).length() <= Balance.OPEN_GRAVES_RADIUS:
			out.append(g)
	return out


## Open the Graves: every grave near [param point] gives up its dead, and
## every body lying there gets up, all for the evil god. Returns how many.
static func open_graves(parent: Node, point: Vector3) -> int:
	if Settlement.player == null:
		return 0
	var raised := 0
	for v in raisable_corpses(parent.get_tree(), point, Balance.OPEN_GRAVES_RADIUS):
		Effects.raise(parent, v.global_position)
		v.rise()
		raised += 1
	for g in openable_graves(parent.get_tree(), point):
		var at := g.global_position
		if g.rise_for(Settlement.player, true):
			Effects.raise(parent, at)
			Effects.dust(parent, at, 1.2)
			if Corruption.current:
				Corruption.current.blot(at, Balance.CORRUPT_GRAVE_RADIUS, Balance.CORRUPT_GRAVE)
			raised += 1
	if raised > 0:
		Events.terrify(point, Balance.FEAR_OF_MIRACLE * 1.5, Balance.MIRACLE_FEAR_RADIUS * 1.5)
		Events.say(Quips.graves_opened(raised))
	return raised


## The god's soldiers within Bloodlust's reach of [param point].
static func bloodlust_soldiers(settlement: Settlement, point: Vector3) -> Array[Villager]:
	var out: Array[Villager] = []
	if settlement == null:
		return out
	for v in settlement.villagers:
		if v.job == Jobs.Job.SOLDIER and v.is_alive() and not v.undead \
				and Vector2(v.global_position.x - point.x, v.global_position.z - point.z).length() <= Balance.BLOODLUST_RADIUS:
			out.append(v)
	return out


## Bloodlust: the soldiers near [param point] go into a frenzy. Returns how many.
static func bloodlust(parent: Node, settlement: Settlement, point: Vector3) -> int:
	var frenzied := bloodlust_soldiers(settlement, point)
	for v in frenzied:
		v.frenzy(Balance.BLOODLUST_TIME)
		Effects.sacrifice(parent, v.global_position + Vector3.UP, 0.5)
	if not frenzied.is_empty():
		Sound.play(&"war_drum")
		Events.say(Quips.bloodlust(frenzied.size()))
	return frenzied.size()


## The Soul Host: spends the village's banked souls, HOST_SOULS a shade,
## on up to HOST_MAX shades standing round [param point], each named for
## the soul it was. Returns how many came.
static func soul_host(parent: Node, settlement: Settlement, point: Vector3) -> int:
	var count := mini(settlement.souls / Balance.HOST_SOULS, Balance.HOST_MAX)
	if count <= 0:
		return 0
	var spent := settlement.spend_souls(count * Balance.HOST_SOULS)
	Effects.summon(parent, point)
	var rng := RandomNumberGenerator.new()
	for k: int in count:
		var angle := TAU * k / count + rng.randf_range(-0.3, 0.3)
		var at := point + Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(1.5, Balance.HOST_SPREAD)
		var whose := spent[k] if k < spent.size() else ""
		var shade_name := Quips.shade_name(whose)
		var shade := settlement.spawn_villager(at, Jobs.Job.NONE, shade_name, false, 0)
		shade.become_spectre(Balance.SPECTRE_LIFETIME)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)
	Events.say(Quips.soul_host(count))
	return count


## Whether Raise the Dead has anything to work on near [param point].
static func anyone_to_raise(tree: SceneTree, point: Vector3) -> bool:
	return not raisable_corpses(tree, point).is_empty() \
		or (Settlement.player != null and not raisable_graves(tree, point).is_empty())


## Raises every corpse that can rise near [param point], and the occupants
## of fresh graves there, for the evil god. Returns how many.
static func raise_dead(parent: Node, point: Vector3) -> int:
	var raised := 0
	for v in raisable_corpses(parent.get_tree(), point):
		Effects.raise(parent, v.global_position)
		v.rise()
		raised += 1
	if Settlement.player:
		for g in raisable_graves(parent.get_tree(), point):
			var at := g.global_position
			if g.rise_for(Settlement.player):
				Effects.raise(parent, at)
				raised += 1
	if raised > 0:
		Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
		Events.say(Quips.raised(raised))
	return raised
