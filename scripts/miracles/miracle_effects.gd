class_name MiracleEffects
## What miracles do to the world when they land: kill, fling, burn and
## frighten. Shared by the fireball, lightning and (later) storms.


## A fiery explosion at [param point]: villagers at the centre die, the rest
## nearby are flung, loose props are thrown about, everything flammable in
## range catches fire, and everyone who sees it is frightened.
static func fireball_blast(parent: Node, point: Vector3) -> void:
	var tree := parent.get_tree()
	var radius := Balance.FIREBALL_RADIUS
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held:
			continue
		var d := v.global_position.distance_to(point)
		if d <= Balance.FIREBALL_KILL_RADIUS:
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
	if FireSystem.current:
		FireSystem.current.ignite_area(point, radius)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	Effects.explosion(parent, point, radius)


## A fireball that came down in the sea: a hiss of steam and nothing else.
static func fizzle(parent: Node, point: Vector3) -> void:
	Events.terrify(point, Balance.FEAR_OF_MIRACLE * 0.3, Balance.MIRACLE_FEAR_RADIUS * 0.5)
	var steam := Effects.flames(Vector3(3.0, 1.0, 3.0))
	parent.add_child(steam)
	steam.global_position = point
	steam.get_tree().create_timer(1.2).timeout.connect(steam.queue_free)


## A lightning strike at [param point].
static func lightning_strike(parent: Node, point: Vector3, rng: RandomNumberGenerator) -> void:
	var tree := parent.get_tree()
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held:
			continue
		var d := v.global_position.distance_to(point)
		if d <= Balance.LIGHTNING_KILL_RADIUS:
			v.die("lightning")
		elif d <= Balance.LIGHTNING_KILL_RADIUS * 2.5:
			v.knock(_push(v.global_position, point, Balance.LIGHTNING_KILL_RADIUS * 2.5, 6.0))
	if FireSystem.current:
		FireSystem.current.ignite_area(point, Balance.LIGHTNING_IGNITE_RADIUS)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	var sky := point + Vector3(rng.randf_range(-8.0, 8.0), 90.0, rng.randf_range(-8.0, 8.0))
	Effects.bolt(parent, sky, point, rng.randi())


## Away from the centre and upwards, weaker towards the edge.
static func _push(at: Vector3, centre: Vector3, radius: float, strength: float) -> Vector3:
	var away := at - centre
	away.y = 0.0
	var d := away.length()
	var dir := away / d if d > 0.01 else Vector3.RIGHT
	var k := 1.0 - clampf(d / radius, 0.0, 1.0)
	return (dir + Vector3.UP * 0.8) * strength * (0.4 + 0.6 * k)
