extends TestCase
## Wildlife (roadmap 51): bears in caves hunt goats and the unwary, can be
## roused against a village and speared by soldiers; an empty cave takes in
## a new bear; whales and dolphins keep to deep water and flee the hand;
## birds come down, take fright and fly off.


## A flat island at 5 m; with [param sea], everything east of x = 0 is
## deep sea instead.
func _world(sea := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			terrain.heights[j * 81 + i] = -20.0 if sea and i > 40 else 5.0
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-70, 5, -70))
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	add(wildlife)
	wildlife.set_physics_process(false)
	return {"terrain": terrain, "player": player, "wildlife": wildlife}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _bear(w: Dictionary, at := Vector3(0, 5, 0)) -> Bear:
	var wildlife: Wildlife = w.wildlife
	var cave := wildlife.add_cave(at, Vector3.BACK)
	var bear := wildlife.spawn_bear(cave)
	bear.set_physics_process(false)
	return bear


func _run(bear: Bear, seconds: float, until: Callable = Callable()) -> void:
	var t := 0.0
	while t < seconds:
		bear.tick(0.1)
		t += 0.1
		if until.is_valid() and until.call():
			return


func test_a_hungry_bear_hunts_the_unwary_then_eats_and_goes_home() -> void:
	var w := _world()
	var bear := _bear(w)
	await tree.process_frame
	check(bear.state == Bear.State.DEN and bear.global_position.distance_to(bear.cave.mouth_point()) < 0.5, "a bear sleeps at its cave's mouth")
	var lone := _person(w.player, Vector3(22, 5, 18), "Ama")
	var a := _person(w.player, Vector3(-10, 5, 10), "Kofi")
	var b := _person(w.player, Vector3(-11, 5, 11), "Kwame")
	check(bear.find_prey(bear.den_point(), Balance.BEAR_HUNT_RANGE) == lone, "it singles out the one walking alone, not the pair nearer by")
	bear.hunger = 0.0
	_run(bear, 90.0, func() -> bool: return not lone.is_alive())
	check(not lone.is_alive() and lone.cause_of_death == "bear", "and runs her down (%s)" % lone.cause_of_death)
	check(bear.state == Bear.State.FEED and bear.kills == 1, "then eats")
	check(a.is_alive() and b.is_alive(), "the pair are left alone")
	_run(bear, 60.0, func() -> bool: return bear.state == Bear.State.DEN)
	check(bear.state == Bear.State.DEN, "and it goes home to sleep it off")
	check(bear.hunger > 60.0, "fed for a while")


func test_a_bear_takes_goats_too() -> void:
	var w := _world()
	var bear := _bear(w)
	var goat := Goat.new()
	goat.terrain = w.terrain
	goat.position = Vector3(12, 5, 14)
	add(goat)
	goat.set_physics_process(false)
	await tree.process_frame
	bear.hunger = 0.0
	_run(bear, 30.0, func() -> bool: return not goat.is_alive())
	check(not goat.is_alive() and goat.cause == "mauled", "a goat is mauled")


func test_set_down_in_a_village_a_bear_rages_then_goes_home() -> void:
	var w := _world()
	var bear := _bear(w, Vector3(-40, 5, -40))
	var people: Array[Villager] = []
	for k: int in 4:
		people.append(_person(w.player, Vector3(30 + k, 5, 30), "P%d" % k))
	await tree.process_frame
	bear.grab()
	check(bear.state == Bear.State.HELD, "picked up")
	bear.drop_at(Vector3(28, 5, 28))
	_run(bear, 0.6)
	check(bear.is_roused(), "set down, it wakes in a rage")
	check(bear.find_prey(bear.global_position, Balance.BEAR_RAGE_RANGE, true) != null, "and goes for anyone, crowd or not")
	_run(bear, 20.0, func() -> bool: return people.any(func(v: Villager) -> bool: return not v.is_alive()))
	check(people.any(func(v: Villager) -> bool: return not v.is_alive()), "someone is mauled")
	_run(bear, Balance.BEAR_RAGE_TIME + 1.0, func() -> bool: return not bear.is_roused())
	check(bear.state == Bear.State.HOME, "the rage wears off and it heads home")


func test_a_big_fright_rouses_a_bear() -> void:
	var w := _world()
	var bear := _bear(w)
	await tree.process_frame
	Events.terrify(bear.global_position + Vector3(5, 0, 0), 0.1, 20.0)
	check(not bear.is_roused(), "a small fright doesn't wake it")
	Events.terrify(bear.global_position + Vector3(5, 0, 0), 0.4, 20.0, true)
	check(bear.is_roused(), "a miracle beside it does")


func test_soldiers_spear_a_bear() -> void:
	var w := _world()
	var bear := _bear(w)
	await tree.process_frame
	var soldier := _person(w.player, bear.global_position + Vector3(1.0, 0, 0), "Spear")
	soldier.set_job(Jobs.Job.SOLDIER, soldier.global_position)
	soldier.arm_with(Jobs.Arms.SPEAR)
	check(soldier.is_armed_soldier(), "an armed soldier")
	bear.state = Bear.State.HOME
	bear.hunger = 999.0
	for k: int in 100:
		soldier.global_position = bear.global_position + Vector3(1.0, 0, 0)
		bear.tick(0.1)
		if bear.hits < Balance.BEAR_HITS:
			break
	check(bear.hits < Balance.BEAR_HITS, "spears it")
	check(bear.state == Bear.State.HUNT and bear.prey == soldier, "and it turns on him")
	for k: int in Balance.BEAR_HITS:
		bear.take_hit("speared", soldier)
	check(not bear.is_alive(), "enough blows kill it")


func test_an_empty_cave_takes_in_a_new_bear() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var bear := _bear(w)
	await tree.process_frame
	var cave := bear.cave
	bear.die("lightning")
	check(not cave.has_bear(), "its bear is dead")
	wildlife.step(Balance.BEAR_RETURN_TIME - 1.0)
	check(not cave.has_bear(), "the cave stands empty a while")
	wildlife.step(2.0)
	check(cave.has_bear() and cave.bear != bear, "then another bear moves in")


func test_bears_and_caves_are_saved() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var bear := _bear(w)
	await tree.process_frame
	bear.kills = 3
	bear.hits = 4
	var data := wildlife.capture()
	wildlife.restore(data)
	await tree.process_frame
	check(wildlife.caves.size() == 1 and wildlife.caves[0].has_bear(), "the cave and its bear come back")
	var back := wildlife.caves[0].bear
	check(back.kills == 3 and back.hits == 4, "the bear as it was")


func test_sea_creatures_keep_to_deep_water_and_flee_the_hand() -> void:
	var w := _world(true)
	var wildlife: Wildlife = w.wildlife
	var terrain: Terrain = w.terrain
	var whale := wildlife.add_sea_creature(SeaCreature.Kind.WHALE, Vector3(40, 0, 0))
	var lead := wildlife.add_sea_creature(SeaCreature.Kind.DOLPHIN, Vector3(40, 0, 30))
	var mate := wildlife.add_sea_creature(SeaCreature.Kind.DOLPHIN, Vector3(42, 0, 34))
	mate.leader = lead
	mate.pod_offset = Vector3(2, 0, 4)
	whale.heading = PI * 0.5  # Straight at the island.
	lead.heading = PI * 0.5
	whale.set_process(false)
	lead.set_process(false)
	mate.set_process(false)
	await tree.process_frame
	var dry := false
	for k: int in 600:
		whale.step(0.1)
		lead.step(0.1)
		mate.step(0.1)
		for c: SeaCreature in [whale, lead]:
			if terrain.height_at(c.global_position.x, c.global_position.z) > -3.0:
				dry = true
	check(not dry, "a minute on, neither has come into the shallows")
	check(mate.global_position.distance_to(lead.global_position) < 12.0, "the pod keeps together (%.1f m)" % mate.global_position.distance_to(lead.global_position))
	whale.phase = SeaCreature.Phase.SURFACE
	whale.flee_from(whale.global_position + Vector3(5, 0, 0))
	check(whale.fleeing > 0.0 and whale.phase == SeaCreature.Phase.DIVE, "a frightened whale dives")
	var before := whale.global_position.x
	for k: int in 20:
		whale.step(0.1)
	check(whale.global_position.x < before, "and swims away from the fright")


func test_birds_come_down_and_take_fright() -> void:
	var w := _world()
	var flock := BirdFlock.new()
	flock.terrain = w.terrain
	flock.count = 12
	w.wildlife.add_child(flock)
	flock.set_process(false)
	flock.setup(Vector3(0, 5, 0))
	await tree.process_frame
	check(flock.middle().y > 15.0, "a flock wheels high over the land")
	flock.land_at(Vector3(10, 5, 10))
	for k: int in 300:
		flock.step(0.1)
		if flock.is_grounded():
			break
	check(flock.is_grounded() and flock.middle().y < 5.5, "it comes down to peck about")
	Events.terrify(Vector3(15, 5, 10), 0.2, 6.0)
	check(flock.mode == BirdFlock.Mode.SCATTER, "a fright scatters it")
	for k: int in 40:
		flock.step(0.1)
	check(flock.mode == BirdFlock.Mode.WHEEL and flock.middle().y > 12.0, "into the air, wheeling off")
	flock.land_at(Vector3(-20, 5, 0))
	for k: int in 300:
		flock.step(0.1)
		if flock.is_grounded():
			break
	# Birds land anywhere within 6 m of the spot: walk right through one.
	_person(w.player, flock._pos[0], "Walker")
	for k: int in 6:
		flock.step(0.1)
	check(flock.mode == BirdFlock.Mode.SCATTER, "someone walking through flushes it")


func test_populate_puts_caves_in_the_hills() -> void:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	for j: int in 101:
		for i: int in 101:
			# A ridge running north to south, rising steadily from the west.
			var x := i * 2.0 - 100.0
			terrain.heights[j * 101 + i] = clampf(5.0 + (x + 100.0) * 0.4, 5.0, 40.0)
	add(terrain)
	terrain.build()
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	add(wildlife)
	wildlife.set_physics_process(false)
	var made := wildlife.populate([Vector3(-90, 5, 0)])
	check(made >= 1, "caves on the hillside (%d)" % made)
	for cave in wildlife.caves:
		check(cave.has_bear(), "each with a bear")
		var h := terrain.height_at(cave.global_position.x, cave.global_position.z)
		check(h >= 9.0, "up in the hills (%.0f m)" % h)
		var down := cave.mouth_point() - cave.global_position
		check(down.x < 0.0, "its mouth facing downhill")
	check(not tree.get_nodes_in_group("bird_flocks").is_empty(), "and birds over the land")
