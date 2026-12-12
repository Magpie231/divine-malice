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


# --- Roadmap 81's effects (WI-84) -------------------------------------------
# Each is the artist's scene when there is one (Assets), or a placeholder
# made of particles. Looping ones are stopped with Effects.stop_looping.

## A placeholder particle system: [param amount] soft cards of
## [param size] in [param colors] (a fade from first to last).
static func _puffs(amount: int, lifetime: float, size: float, colors: Array, additive := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.mesh = Effects._quad(size, additive)
	p.color_ramp = Effects._gradient(colors)
	p.emitting = true
	return p


## The wall of water a tidal wave pushes up the shore, looping (built for a
## wave 10 m wide and 5 m high, running towards −Z).
static func tidal_wave() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_TIDAL_WAVE)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	var wall := MeshInstance3D.new()
	wall.name = "Wall"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(10.0, 5.0, 1.6)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.20, 0.42, 0.42, 0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.15
	mesh.material = water
	wall.mesh = mesh
	wall.position = Vector3(0.0, 2.5, 0.0)
	wall.rotation.x = -0.35  # Leaning forward as it curls.
	root.add_child(wall)
	var crest := _puffs(90, 1.2, 1.4, [Color(1, 1, 1, 0.9), Color(0.85, 0.95, 0.95, 0.5), Color(0.8, 0.9, 0.9, 0.0)])
	crest.name = "Crest"
	crest.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	crest.emission_box_extents = Vector3(5.0, 0.3, 0.4)
	crest.position = Vector3(0.0, 5.0, -0.6)
	crest.direction = Vector3(0.0, 0.6, 1.0)
	crest.spread = 25.0
	crest.initial_velocity_min = 2.0
	crest.initial_velocity_max = 5.0
	crest.gravity = Vector3(0.0, -6.0, 0.0)
	crest.local_coords = true
	root.add_child(crest)
	var foam := _puffs(70, 1.6, 2.2, [Color(0.9, 0.95, 0.92, 0.8), Color(0.75, 0.82, 0.8, 0.0)])
	foam.name = "Foam"
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents = Vector3(5.0, 0.2, 0.8)
	foam.position = Vector3(0.0, 0.3, -0.8)
	foam.direction = Vector3(0.0, 1.0, -0.5)
	foam.initial_velocity_min = 1.0
	foam.initial_velocity_max = 3.0
	foam.gravity = Vector3(0.0, -3.0, 0.0)
	root.add_child(foam)
	return root


## A swarm of locusts, looping, built for a swarm 20 m across. Its
## particles stay in the world as it drifts.
static func locusts() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_LOCUSTS)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	var haze := _puffs(40, 3.0, 4.0, [Color(0.65, 0.54, 0.25, 0.0), Color(0.65, 0.54, 0.25, 0.3), Color(0.55, 0.45, 0.2, 0.0)])
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	haze.emission_box_extents = Vector3(9.0, 2.5, 9.0)
	haze.position.y = 4.5
	haze.local_coords = false
	haze.gravity = Vector3.ZERO
	haze.initial_velocity_max = 1.0
	root.add_child(haze)
	var swarm := locust_core(220, 9.0)
	swarm.position.y = 4.0
	root.add_child(swarm)
	return root


## The thick of a locust swarm: a churn of dark specks round a sphere of
## [param radius], dense enough to read as a cloud from the god's height.
## The placeholder's swarm; laid under the artist's too, whose cards are too
## fine to show from the game's camera.
static func locust_core(amount: int, radius: float) -> CPUParticles3D:
	var swarm := _puffs(amount, 2.0, 1.1, [Color(0.3, 0.24, 0.1, 0.0), Color(0.3, 0.24, 0.1, 0.9), Color(0.22, 0.17, 0.07, 0.9), Color(0.22, 0.17, 0.07, 0.0)])
	swarm.name = "Core"
	swarm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	swarm.emission_sphere_radius = radius
	swarm.local_coords = false
	swarm.direction = Vector3(1.0, 0.2, 0.0)
	swarm.spread = 180.0
	swarm.gravity = Vector3.ZERO
	swarm.initial_velocity_min = 2.0
	swarm.initial_velocity_max = 5.0
	swarm.orbit_velocity_min = 0.1
	swarm.orbit_velocity_max = 0.3
	return swarm


## The earth breaking open where rats come up: a one-shot spray of dirt.
static func rats_burst(parent: Node, point: Vector3) -> Node3D:
	var root := _one_shot(parent, point, Assets.FX_RATS, 2.4)
	if root.get_child_count() == 0:
		var clods := _puffs(24, 1.2, 0.5, [Color(0.42, 0.24, 0.14, 1.0), Color(0.4, 0.3, 0.22, 0.0)])
		clods.one_shot = true
		clods.explosiveness = 0.8
		clods.direction = Vector3.UP
		clods.spread = 40.0
		clods.initial_velocity_min = 2.0
		clods.initial_velocity_max = 5.0
		clods.gravity = Vector3(0.0, -9.8, 0.0)
		root.add_child(clods)
	return root


## One rat: the artist's model, or a placeholder of a body and a tail.
static func rat() -> Node3D:
	var custom := Assets.instance_or_null(Assets.RAT)
	if custom:
		return custom
	var root := Node3D.new()
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.30, 0.25, 0.22)
	fur.roughness = 0.9
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.06
	capsule.height = 0.26
	capsule.radial_segments = 8
	capsule.rings = 2
	capsule.material = fur
	body.mesh = capsule
	body.rotation.x = PI * 0.5
	body.position.y = 0.06
	root.add_child(body)
	var tail := MeshInstance3D.new()
	var thin := CylinderMesh.new()
	thin.top_radius = 0.004
	thin.bottom_radius = 0.012
	thin.height = 0.24
	thin.radial_segments = 4
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(0.72, 0.52, 0.5)
	thin.material = pink
	tail.mesh = thin
	tail.rotation.x = PI * 0.5 - 0.2
	tail.position = Vector3(0.0, 0.04, 0.24)
	root.add_child(tail)
	return root


## Night Terrors over a village: a dark ripple out over the roofs and
## shadowy faces rising off them, with a flicker of violet light.
static func night_terror(parent: Node, point: Vector3) -> Node3D:
	var root := _one_shot(parent, point, Assets.FX_NIGHT_TERROR, 3.4)
	if root.get_child_count() == 0:
		var faces := _puffs(90, 2.5, 1.6, [Color(0.3, 0.12, 0.45, 0.0), Color(0.25, 0.1, 0.4, 0.7), Color(0.1, 0.05, 0.15, 0.0)])
		faces.one_shot = true
		faces.explosiveness = 0.5
		faces.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		faces.emission_ring_axis = Vector3.UP
		faces.emission_ring_radius = Balance.TERROR_RADIUS * 0.6
		faces.emission_ring_inner_radius = 3.0
		faces.emission_ring_height = 1.0
		faces.position.y = 4.0
		faces.direction = Vector3.UP
		faces.spread = 15.0
		faces.initial_velocity_min = 1.5
		faces.initial_velocity_max = 3.5
		faces.gravity = Vector3.ZERO
		root.add_child(faces)
	var light := OmniLight3D.new()
	light.light_color = Color(0.56, 0.34, 0.86)
	light.omni_range = Balance.TERROR_RADIUS * 1.2
	light.position.y = 8.0
	light.light_energy = 0.0
	root.add_child(light)
	var flicker := light.create_tween()
	for k: int in 8:
		flicker.tween_property(light, "light_energy", randf_range(1.5, 3.5), 0.12)
		flicker.tween_property(light, "light_energy", randf_range(0.0, 0.6), 0.18)
	flicker.tween_property(light, "light_energy", 0.0, 0.5)
	return root


## The Call of the Wild going out: rings of the god's red racing out along
## the ground and a column of torn mist.
static func wild_call(parent: Node, point: Vector3) -> Node3D:
	var root := _one_shot(parent, point, Assets.FX_CALL_OF_THE_WILD, 3.4)
	if root.get_child_count() == 0:
		for k: int in 3:
			var ring := _puffs(40, 2.0, 2.5, [Color(0.95, 0.2, 0.3, 0.8), Color(0.6, 0.1, 0.15, 0.0)], true)
			ring.one_shot = true
			ring.explosiveness = 1.0
			ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			ring.emission_ring_axis = Vector3.UP
			ring.emission_ring_radius = 2.0
			ring.emission_ring_inner_radius = 1.8
			ring.emission_ring_height = 0.0
			ring.direction = Vector3(1.0, 0.0, 0.0)
			ring.spread = 180.0
			ring.flatness = 1.0
			ring.initial_velocity_min = 30.0 + k * 20.0
			ring.initial_velocity_max = 34.0 + k * 20.0
			ring.gravity = Vector3.ZERO
			ring.position.y = 0.4
			root.add_child(ring)
		var mist := _puffs(30, 3.0, 3.0, [Color(0.5, 0.42, 0.45, 0.0), Color(0.45, 0.35, 0.38, 0.5), Color(0.3, 0.25, 0.28, 0.0)])
		mist.one_shot = true
		mist.explosiveness = 0.4
		mist.direction = Vector3.UP
		mist.spread = 10.0
		mist.initial_velocity_min = 4.0
		mist.initial_velocity_max = 8.0
		mist.gravity = Vector3.ZERO
		root.add_child(mist)
	return root


## A one-shot effect root at [param point]: the artist's scene inside it if
## there is one (else empty, for the caller's placeholder), freed after
## [param seconds].
static func _one_shot(parent: Node, point: Vector3, path: String, seconds: float) -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(path)
	if custom:
		root.add_child(custom)
	var tween := root.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(root.queue_free)
	return root
