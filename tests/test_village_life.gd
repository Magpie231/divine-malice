extends TestCase
## Village life you can see: paths worn by feet, villagers growing old and
## dying of it, and the living mourning their dead.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-30, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _live(settlement: Settlement, seconds: float, step := 0.5) -> void:
	var t := 0.0
	while t < seconds:
		settlement.simulate_life(step)
		for villager in settlement.villagers.duplicate():
			if is_instance_valid(villager) and villager.is_alive() and not villager.is_held:
				villager.tick(step)
		t += step


func test_footsteps_wear_a_path_and_grass_grows_back() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	check(terrain.path_at(10, 10) == 0.0, "fresh ground is untrodden")
	for _k: int in 20:
		terrain.tread(Vector3(10, 5, 10))
	var worn := terrain.path_at(10, 10)
	check_near(worn, 20 * Balance.PATH_TREAD, 0.001, "each footstep treads the ground")
	check(terrain.path_at(12, 10) > 0.0, "the ground beside a footstep is trodden a little")
	check(terrain.path_at(30, 30) == 0.0, "ground far away is untouched")
	for index: int in terrain._chunks_per_side * terrain._chunks_per_side:
		terrain.regrow_chunk(index)
	check(terrain.path_at(10, 10) < worn, "grass grows back over an unused path")
	for _k: int in 200:
		for index: int in terrain._chunks_per_side * terrain._chunks_per_side:
			terrain.regrow_chunk(index)
	check(terrain.path_at(10, 10) == 0.0, "a long-abandoned path is gone")


func test_walking_treads_a_path_and_paths_are_quicker() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var terrain: Terrain = w.terrain
	var v := _person(s, Vector3(0, 5, 0), "Walker")
	v.state = Villager.State.IDLE
	v._dest = Vector3(20, 5, 0)
	var steps := 0
	while not v._walk(0.1, Balance.WALK_SPEED) and steps < 400:
		steps += 1
	check(terrain.path_at(10, 0) > 0.0, "walking treads the ground along the way")
	# The same walk on a well-worn path takes less time.
	for x: int in range(0, 22, 2):
		for _k: int in 30:
			terrain.tread(Vector3(x, 5, 20))
	var fresh := _person(s, Vector3(0, 5, -20), "Grass")
	var trodden := _person(s, Vector3(0, 5, 20), "Path")
	fresh._dest = Vector3(20, 5, -20)
	trodden._dest = Vector3(20, 5, 20)
	for _k: int in 20:
		fresh._walk(0.1, Balance.WALK_SPEED)
		trodden._walk(0.1, Balance.WALK_SPEED)
	check(trodden.global_position.x > fresh.global_position.x + 0.5, "walking a worn path is quicker")


func test_villagers_grow_old_and_die_of_it() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var v := _person(s, Vector3(0, 5, 0), "Ancient")
	check(v.age >= Balance.CHILD_GROWTH_TIME and v.age <= Balance.YOUNG_ADULT_AGE_MAX, "a new adult is a young adult")
	check(v.lifespan >= Balance.ELDER_AGE + Balance.OLD_AGE_MIN and v.lifespan <= Balance.ELDER_AGE + Balance.OLD_AGE_MAX, "a lifespan is set")
	check(not v.is_elder(), "a new adult is not old")
	var rate := v._work_rate()
	v.age = Balance.ELDER_AGE - 0.25
	_live(s, 0.5)
	check(v.is_elder(), "past ELDER_AGE they are an elder")
	check(v.is_alive(), "elders are still alive")
	check_near(v._work_rate(), rate * Balance.ELDER_WORK_RATE, 0.001, "elders work more slowly")
	check(not v.can_tryst(), "elders have no more children")
	v.age = v.lifespan - 0.25
	_live(s, 0.5)
	check(not v.is_alive(), "they die when their lifespan runs out")


func test_elders_are_not_parents() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 10))
	var woman := _person(s, Vector3(10, 5, 14), "Mother", 1)
	var man := _person(s, Vector3(10, 5, 14), "Father", 0)
	house.move_in(woman)
	house.move_in(man)
	check(Settlement.has_parents(house), "a young couple can have children")
	man.age = Balance.ELDER_AGE + 1.0
	check(not Settlement.has_parents(house), "an old man is no father")


func test_housemates_mourn_their_dead() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 10))
	var dead := _person(s, Vector3(0, 5, 0), "Gone")
	var kin := _person(s, Vector3(20, 5, 0), "Kin")
	var stranger := _person(s, Vector3(-10, 5, 0), "Stranger")
	house.move_in(dead)
	house.move_in(kin)
	kin.despair = 0.1
	dead.die("lightning")
	check(kin.is_mourning(), "a housemate goes to mourn")
	check(not stranger.is_mourning(), "a stranger does not")
	check_near(kin.despair, 0.1 + Balance.MOURN_DESPAIR, 0.001, "grief deepens despair")
	check(kin.bereaved.has("Gone"), "they remember who they lost")
	for _k: int in 120:
		kin.tick(0.1)
	# They kneel 1.2 to 2 m from the body, and stop within a metre of that.
	check(kin.global_position.distance_to(Vector3(0, 5, 0)) < 3.1, "they kneel by the body (%.1f m)" % kin.global_position.distance_to(Vector3(0, 5, 0)))
	for _k: int in int(Balance.MOURN_TIME * 10.0) + 10:
		kin.tick(0.1)
	check(not kin.is_mourning(), "mourning ends")


func test_no_mourning_for_the_undead_or_the_far_away() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 10))
	var dead := _person(s, Vector3(-50, 5, -50), "Gone")
	var kin := _person(s, Vector3(50, 5, 50), "Far")
	house.move_in(dead)
	house.move_in(kin)
	dead.die("lightning")
	check(not kin.is_mourning(), "nobody mourns beyond MOURN_RADIUS")
	var zombie := _person(s, Vector3(40, 5, 40), "Zombie")
	house.move_in(zombie)
	zombie.undead = true
	zombie.die("decayed")
	check(not kin.is_mourning(), "nobody mourns the undead")


func test_the_bereaved_visit_graves() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var v := _person(s, Vector3(0, 5, 0), "Widow")
	v.state = Villager.State.IDLE
	var grave := Grave.new()
	grave.buried_name = "Gone"
	grave.position = Vector3(8, 5, 8)
	add(grave)
	v.bereaved.append("Gone")
	s._rng.seed = 3
	for _k: int in 2000:
		s.visit_graves()
		if v.is_mourning():
			break
	check(v.is_mourning(), "the bereaved visit the grave in time")
	check(v._mourn_focus.distance_to(grave.global_position) < 0.01, "they kneel at the grave")
	grave.queue_free()
	await tree.process_frame
	v.state = Villager.State.IDLE
	for _k: int in 2000:
		s.visit_graves()
		if v.bereaved.is_empty():
			break
	check(v.bereaved.is_empty(), "once the grave has gone, grief fades")


func test_founders_span_the_generations() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var founders: Array[Villager] = []
	for k: int in 12:
		founders.append(_person(s, Vector3(k * 2 - 12, 5, 0), "Founder%d" % k))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Settlement.mix_generations(founders, rng)
	var elders := 0
	var young := 0
	for v in founders:
		check(v.age < v.lifespan, "nobody starts dead")
		if v.is_elder():
			elders += 1
		elif v.age < Balance.ELDER_AGE * 0.5:
			young += 1
	check(elders >= 1, "a founding village has an elder or two (%d)" % elders)
	check(young >= 4, "and plenty of young people (%d)" % young)


func test_a_dead_workers_trade_passes_to_a_housemate() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 10))
	var farmer := _person(s, Vector3(0, 5, 0), "Farmer", 0)
	farmer.set_job(Jobs.Job.WOODCUTTER, Vector3(20, 5, -20))
	var stranger := _person(s, Vector3(19, 5, -19), "Stranger", 0)
	var son := _person(s, Vector3(-20, 5, 20), "Son", 0)
	house.move_in(farmer)
	house.move_in(son)
	farmer.die("old age")
	check(son.job == Jobs.Job.WOODCUTTER, "the housemate takes up the dead worker's trade")
	check(son.work_center.distance_to(Vector3(20, 5, -20)) < 0.01, "and works where they worked")
	check(stranger.job == Jobs.Job.NONE, "a nearer stranger is passed over for family")


func test_a_trade_waits_for_a_child_to_grow_up() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fisher := _person(s, Vector3(0, 5, 0), "Fisher", 0)
	fisher.set_job(Jobs.Job.QUARRIER, Vector3(5, 5, 5))
	var child := s.spawn_villager(Vector3(2, 5, 0), Jobs.Job.NONE, "Kid", true)
	child.hunger = -1000.0
	child.set_physics_process(false)
	fisher.die("old age")
	check(child.job == Jobs.Job.NONE, "a child is too small for the trade")
	child.age = Balance.CHILD_GROWTH_TIME - 0.5
	_live(s, 2.0)
	check(child.job == Jobs.Job.QUARRIER, "once grown, they take it up")


func test_the_good_god_puts_idle_hands_to_work() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	s.good = true
	var field := s.build_field(Vector3(20, 5, 20))
	var idle := _person(s, Vector3(0, 5, 0), "Idle", 1)
	var worker := _person(s, Vector3(2, 5, 0), "Worker", 0)
	worker.set_job(Jobs.Job.QUARRIER, Vector3(5, 5, 5))
	var god := GoodGod.new()
	god.settlement = s
	god.set_physics_process(false)
	add(god)
	check(god.put_idle_to_work() == 1, "one idle adult is sent to work")
	check(idle.job == Jobs.Job.FARMER and idle.work_center.distance_to(field.global_position) < 0.01, "to the field")
	check(worker.job == Jobs.Job.QUARRIER, "a worker keeps their trade")
