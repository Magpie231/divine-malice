extends TestCase
## Pestilence (miasma, illness, spread) and Raise the Dead.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			terrain.heights[j * 65 + i] = clampf((60.0 - p.length()) * 0.5, -10.0, 5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-40, 5, -40))
	var weather := Weather.new()
	weather.natural = false
	weather.terrain = terrain
	weather.set_physics_process(false)
	add(weather)
	_set_wind(weather, Vector2.ZERO)
	var pestilence := Pestilence.new()
	pestilence.set_physics_process(false)
	add(pestilence)
	pestilence._rng.seed = 17
	return {"terrain": terrain, "settlement": settlement, "weather": weather, "pestilence": pestilence}


func _set_wind(weather: Weather, w: Vector2) -> void:
	weather._base_wind = w
	weather._wind_target = w
	weather._wind_timer = 1.0e9
	weather.wind = w


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)  # Stand still where put.
	return v


## Holds a body where it lies (the test island has no ground to land on).
func _pin(v: Villager) -> void:
	var p := v.global_position
	v.freeze = true
	v.global_position = Vector3(p.x, 5.0, p.z)


func _step(pestilence: Pestilence, seconds: float, dt := 0.5) -> void:
	var t := 0.0
	while t < seconds:
		pestilence.step(dt)
		t += dt


func test_miasma_infects_those_it_covers() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var near: Array[Villager] = []
	for k: int in 4:
		near.append(_person(w.settlement, Vector3(-3 + k * 2.0, 5, 0), "Near %d" % k))
	var far := _person(w.settlement, Vector3(30, 5, 30), "Far")
	await tree.process_frame
	pestilence.release_miasma(Vector3(0, 5, 0))
	_step(pestilence, 10.0)
	var caught := 0
	for v in near:
		if v.health == Villager.Health.INCUBATING:
			caught += 1
	check(caught >= 3, "the miasma infects those it covers (%d of 4)" % caught)
	check(far.health == Villager.Health.WELL, "but not those far off")
	check(not near[0].is_in_group("corpses") and near[0].health != Villager.Health.SICK, "at first nobody looks ill")
	_step(pestilence, Balance.MIASMA_TIME)
	check(pestilence.miasma_count() == 0, "the miasma thins away")


func test_the_sick_die_or_recover() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var people: Array[Villager] = []
	for k: int in 16:
		# Far enough apart that nobody passes it on.
		people.append(_person(w.settlement, Vector3(-45 + (k % 4) * 30.0, 5, -45 + (k / 4) * 30.0), "P%d" % k))
	await tree.process_frame
	for v in people:
		pestilence.infect(v)
	check(not pestilence.infect(people[0]), "nobody catches it twice at once")
	_step(pestilence, Balance.PLAGUE_INCUBATION * 1.35)
	var sick := 0
	for v in people:
		if v.health == Villager.Health.SICK:
			sick += 1
	check(sick == people.size(), "after incubating, they fall sick (%d)" % sick)
	check(people[0]._work_rate() < 0.6, "the sick work at half pace")
	_step(pestilence, Balance.PLAGUE_SICK_TIME * 1.25)
	var dead := 0
	var immune := 0
	for v in people:
		if not v.is_alive() and v.cause_of_death == "plague":
			dead += 1
		elif v.health == Villager.Health.IMMUNE:
			immune += 1
	check(dead + immune == people.size(), "every case ends (%d dead, %d recovered)" % [dead, immune])
	check(dead >= 3 and immune >= 3, "some die and some recover (%d dead, %d recovered)" % [dead, immune])
	for v in people:
		if v.health == Villager.Health.IMMUNE:
			check(not pestilence.infect(v), "the recovered can't catch it again")
			break


func test_it_spreads_further_downwind() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	_set_wind(w.weather, Vector2(6.0, 0.0))
	var sick := _person(w.settlement, Vector3(0, 5, 0), "Patient")
	await tree.process_frame
	pestilence.infect(sick)
	sick.health = Villager.Health.SICK
	sick.health_time = 1.0e9  # Stays sick for the test.
	var downwind := 0
	var upwind := 0
	for trial: int in 10:
		var east := _person(w.settlement, Vector3(4, 5, 0), "East")
		var west := _person(w.settlement, Vector3(-4, 5, 0), "West")
		await tree.process_frame
		_step(pestilence, 60.0)
		downwind += 1 if east.health != Villager.Health.WELL else 0
		upwind += 1 if west.health != Villager.Health.WELL else 0
		east.free()
		west.free()
	check(downwind >= 6, "the plague reaches someone 4 m downwind (%d of 10)" % downwind)
	check(upwind == 0, "but not 4 m upwind (%d of 10)" % upwind)


func test_plague_corpses_are_catching_for_a_while() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var victim := _person(w.settlement, Vector3(0, 5, 0), "Victim")
	await tree.process_frame
	pestilence.infect(victim)
	victim.health = Villager.Health.SICK
	victim.health_time = 0.0
	pestilence._rng.seed = 1
	# Force the bad outcome.
	victim.is_child = true
	victim.age = 0.0
	victim.hunger = 5.0
	pestilence.step(0.1)
	check(not victim.is_alive() and victim.cause_of_death == "plague", "the plague kills")
	_pin(victim)
	var mourner := _person(w.settlement, Vector3(1.5, 5, 0), "Mourner")
	await tree.process_frame
	_step(pestilence, 60.0)
	check(mourner.health != Villager.Health.WELL, "standing over a plague corpse, you catch it")
	_step(pestilence, Balance.PLAGUE_CORPSE_TIME)
	var late := _person(w.settlement, Vector3(-1.5, 5, 0), "Latecomer")
	await tree.process_frame
	# The mourner has fallen sick by now; keep them out of it.
	mourner.global_position = Vector3(40, 5, 40)
	_step(pestilence, 30.0)
	check(late.health == Villager.Health.WELL, "after a minute the body is safe")


func test_rain_clears_miasma() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var weather: Weather = w.weather
	weather.spawn_cloud(Cloud.Kind.STORM, Vector3(0, 0, 0), 17.0)
	await tree.process_frame
	pestilence.release_miasma(Vector3(0, 5, 0))
	_step(pestilence, Balance.MIASMA_TIME * 0.5)
	check(pestilence.miasma_count() == 0, "a storm washes the miasma away early")


func test_raise_the_dead() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var bodies: Array[Villager] = []
	for k: int in 3:
		bodies.append(_person(settlement, Vector3(-4 + k * 3.0, 5, 6), "Body %d" % k))
	var ash := _person(settlement, Vector3(0, 5, 3), "Ash")
	var living := _person(settlement, Vector3(30, 5, 30), "Alive")
	await tree.process_frame
	for v in bodies:
		v.die("splat")
		_pin(v)
	ash.die("burned")
	_pin(ash)
	await physics_frames(2)
	check(MiracleEffects.raisable_corpses(tree, Vector3(0, 5, 5)).size() == 3, "three bodies can rise; the burned one can't")
	var raised := MiracleEffects.raise_dead(settlement, Vector3(0, 5, 5))
	check(raised == 3, "Raise the Dead lifts them (%d)" % raised)
	var z := bodies[0]
	check(z.is_alive() and z.undead and z.is_on_foot(), "the dead walk again")
	check(settlement.villagers.has(z) and settlement.undead_count() == 3, "and count as followers")
	check(not ash.is_alive(), "the ashes stay where they are")
	check(settlement.adult_count() == 1, "but not as living adults (no prayers, no breeding)")
	z.add_fear(0.8)
	check(z.fear == 0.0, "the undead fear nothing")
	z.hunger = 0.0
	settlement.stock.food = 0
	settlement.simulate_life(Balance.MEAL_INTERVAL * 5.0)
	check(z.is_alive(), "nor do they starve")
	check(z._work_rate() < 1.0, "they work slowly")
	Jobs.give_order(z, null, Vector3(5, 5, 5))
	z._on_corpse_expired(z._corpse_id)
	check(is_instance_valid(z) and not z.is_queued_for_deletion(), "the old corpse timer doesn't clear away a body that got up")
	check(not w.pestilence.infect(z), "the undead can't catch the plague")
	settlement.simulate_life(Balance.UNDEAD_LIFETIME)
	check(not z.is_alive() and z.cause_of_death == "decayed", "in the end they fall apart")
	check(not z.can_rise(), "and can't be raised again")
	check(living.is_alive(), "the living are unaffected")


func test_raise_the_dead_reaches_fresh_graves() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var buried := _person(settlement, Vector3(0, 5, 6), "Ndali")
	var child := _person(settlement, Vector3(4, 5, 6), "Small")
	child.is_child = true
	child.age = 0.0
	var digger := _person(settlement, Vector3(30, 5, 30), "Digger")
	await tree.process_frame
	buried.die("splat")
	child.die("splat")
	_pin(buried)
	_pin(child)
	buried.lay_to_rest(digger)
	child.lay_to_rest(digger)
	await tree.process_frame
	var graves := MiracleEffects.raisable_graves(tree, Vector3(0, 5, 5))
	check(graves.size() == 1, "a fresh adult grave can be raised; a child's can't (%d)" % graves.size())
	check(MiracleEffects.anyone_to_raise(tree, Vector3(0, 5, 5)), "so the miracle has something to work on")
	var before := settlement.undead_count()
	check(MiracleEffects.raise_dead(settlement, Vector3(0, 5, 5)) == 1, "the grave gives up its occupant")
	check(settlement.undead_count() == before + 1, "who works for the god")
	var risen: Villager = null
	for v in settlement.villagers:
		if v.undead:
			risen = v
	check(risen != null and risen.villager_name == "Ndali", "under the same name")
	check(risen != null and risen.undead_time <= Balance.UNDEAD_LIFETIME * Balance.GRAVE_RISEN_LIFETIME + 0.01, "with less time left than a body raised where it fell")
	await tree.process_frame
	check(MiracleEffects.raisable_graves(tree, Vector3(0, 5, 5)).is_empty(), "the grave is empty now")
	var old := _person(settlement, Vector3(-6, 5, 6), "Old")
	await tree.process_frame
	old.die("splat")
	_pin(old)
	old.lay_to_rest(digger)
	await tree.process_frame
	for g in tree.get_nodes_in_group("graves"):
		g._age = Balance.GRAVE_FRESH_TIME + 1.0
	check(not MiracleEffects.anyone_to_raise(tree, Vector3(0, 5, 5)), "an old grave stays shut")


func test_the_undead_neither_pray_nor_please() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar := settlement.build_altar(Vector3(10, 5, -10))
	var v := _person(settlement, Vector3(0, 5, 6), "Grim")
	await tree.process_frame
	v.die("splat")
	_pin(v)
	v.rise()
	check(Jobs.give_order(v, altar, altar.global_position) == Jobs.Job.NONE, "the undead can't be celebrants")
	check(altar.offering_value(v) == 0.0, "nor are they worth sacrificing")


func test_casting_pestilence_and_raise_dead() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 200.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.RAISE_DEAD))
	check(caster.cast(Vector3(-30, 5, -30)) == null, "with no bodies nearby, Raise the Dead fails")
	check_near(settlement.belief, 200.0, 0.01, "and costs nothing")
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.PESTILENCE))
	check(caster.cast(Vector3(-30, 5, -30)) != null, "Pestilence releases a miasma")
	check(w.pestilence.miasma_count() == 1, "there it is")
	check_near(settlement.belief, 200.0 - Balance.PESTILENCE_COST, 0.01, "for its cost")


func test_a_cleared_plague_corpse_is_forgotten() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var victim := _person(w.settlement, Vector3(0, 5, 0), "Gone")
	var other := _person(w.settlement, Vector3(30, 5, 30), "Other")
	await tree.process_frame
	pestilence.infect(victim)
	victim.health = Villager.Health.SICK
	victim.health_time = 0.0
	victim.is_child = true
	victim.age = 0.0
	victim.hunger = 5.0
	pestilence.step(0.1)
	_pin(victim)
	check(pestilence._corpses.has(victim), "the plague corpse is remembered")
	victim.free()  # Cleared away early, as a decayed or expired body is.
	_step(pestilence, 2.0)
	check(pestilence._corpses.is_empty(), "and forgotten once it is gone, without errors")
	check(other.health == Villager.Health.WELL, "nobody far off caught anything")


func test_the_risen_cannot_rise_twice() -> void:
	var w := _world()
	var v := _person(w.settlement, Vector3(0, 5, 0), "Twice")
	await tree.process_frame
	v.die("plague")
	_pin(v)
	v.rise()
	check(v.undead and v.is_alive(), "raised once")
	v.die("splat")
	_pin(v)
	check(not v.can_rise(), "but a fallen undead stays down")


func test_the_sick_who_die_otherwise_are_catching() -> void:
	var w := _world()
	var pestilence: Pestilence = w.pestilence
	var v := _person(w.settlement, Vector3(0, 5, 0), "Starved")
	var burned := _person(w.settlement, Vector3(10, 5, 0), "Burned")
	await tree.process_frame
	v.health = Villager.Health.SICK
	burned.health = Villager.Health.SICK
	v.die("starved")
	burned.die("burned")
	check(pestilence._corpses.has(v), "a sick body is catching however they died")
	check(not pestilence._corpses.has(burned), "unless the fire got to it")
