extends TestCase
## The villager behaviour pass: nobody stuck at the well, the graveyard
## always manned so the dead are carried in, workers whose work is gone
## freed for other work, the sick kept out of the morning crowd, and
## interruptions that end what they were about cleanly.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 96
	terrain.cell_size = 2.0
	terrain.verts_per_side = 97
	terrain.half_extent = 96.0
	terrain.heights.resize(97 * 97)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	player.stock = {"wood": 200, "stone": 200, "food": 500}
	return {"terrain": terrain, "player": player}


func _person(s: Settlement, at: Vector3, who: String) -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, who)
	v.hunger = -1000.0
	v._sleep_offset = 0.0
	v.set_physics_process(false)
	return v


func _corpse(s: Settlement, at: Vector3, who := "Corpse") -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, who)
	v.set_physics_process(false)
	v.die("starved")
	v.freeze = true
	v.linear_velocity = Vector3.ZERO
	v.dead_for = Balance.BURY_DELAY + 1.0
	return v


func test_the_village_mans_its_graveyard_by_itself() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	var want := VillageLife.pick_work(s)
	check(want.get("job") == Jobs.Job.GRAVEDIGGER and want.get("site") == yard, "an unmanned graveyard is the first thing wanted")
	var digger := _person(s, Vector3(-18, 5, -14), "Digger")
	digger.set_job(want.job, want.center, want.site)
	check(yard.has_digger(), "manned")
	want = VillageLife.pick_work(s)
	check(want.get("job") != Jobs.Job.GRAVEDIGGER, "one is enough while nobody lies dead")
	_corpse(s, Vector3(-10, 5, -10))
	want = VillageLife.pick_work(s)
	check(want.get("job") == Jobs.Job.GRAVEDIGGER, "a second while bodies wait")


func test_a_gravedigger_at_the_well_keeps_the_post() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	var well := s.build_now(BuildingDefs.Kind.WELL, Vector3(0, 5, 20))
	await tree.process_frame
	var digger := _person(s, Vector3(-18, 5, -14), "Digger")
	digger.set_job(Jobs.Job.GRAVEDIGGER, yard.global_position, yard)
	check(digger.begin_routine(Villager.Routine.WELL, well, well.global_position + Vector3(3, 0, 0), 5.0, 1), "off to the well")
	check(digger.work_target == yard and yard.has_digger(), "still the graveyard's while away")
	var far := _corpse(s, Vector3(-60, 5, -20))
	var idle := _person(s, Vector3(-61, 5, -20), "Neighbour")
	s.bury_the_dead()
	check(idle.state != Villager.State.BURYING and is_instance_valid(far), "so the body waits for the graveyard, not a hole where it lies")


func test_a_routine_that_cannot_be_finished_is_given_up() -> void:
	var w := _world()
	var s: Settlement = w.player
	var well := s.build_now(BuildingDefs.Kind.WELL, Vector3(0, 5, 20))
	await tree.process_frame
	var v := _person(s, Vector3(10, 5, 20), "Olu")
	check(v.begin_routine(Villager.Routine.WELL, well, well.global_position, 5.0, 1), "off to the well")
	v._routine_spot = well.global_position + Vector3(0, 0, 400)  # Somewhere it can never be.
	v._dest = v._routine_spot
	var t := 0.0
	while t < 5.0 + Balance.ROUTINE_GRACE + 5.0 and v.state == Villager.State.ROUTINE:
		v.tick(0.1)
		t += 0.1
	check(v.state != Villager.State.ROUTINE and v.routine == Villager.Routine.NONE, "given up and on with the day (%.0f s)" % t)


func test_a_walker_who_gets_nowhere_stops_trying() -> void:
	var w := _world()
	var s: Settlement = w.player
	var v := _person(s, Vector3(0, 5, 0), "Jitter")
	v._dest = Vector3(20, 5, 0)
	v.state = Villager.State.MOVING
	var arrived := false
	var t := 0.0
	while t < Balance.WALK_NO_PROGRESS + 3.0 and not arrived:
		v.global_position = Vector3(0, 5, 0)  # Held back, whatever they do.
		arrived = v._walk(0.1, Balance.WALK_SPEED)
		t += 0.1
	check(arrived, "the walk ends after %.1f s of no progress" % t)


func test_the_sick_stay_out_of_the_morning_crowd() -> void:
	var w := _world()
	var s: Settlement = w.player
	var well := s.build_now(BuildingDefs.Kind.WELL, Vector3(0, 5, 20))
	s.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, 20))
	await tree.process_frame
	var v := _person(s, Vector3(5, 5, 20), "Sick")
	s.assign_homes()
	v.health = Villager.Health.SICK
	check(v.is_bedridden(), "lying sick")
	check(not v.begin_routine(Villager.Routine.WELL, well, well.global_position + Vector3(3, 0, 0), 5.0, 1), "not sent to the well")


func test_a_worker_whose_work_is_gone_lays_the_trade_down() -> void:
	var w := _world()
	var s: Settlement = w.player
	var v := _person(s, Vector3(0, 5, 0), "Mason")
	v.set_job(Jobs.Job.QUARRIER, Vector3(0, 5, 0))  # Not a rock on the island.
	var t := 0.0
	while t < Balance.WORK_RETRY_DELAY * (Balance.WORK_GIVE_UP_TRIES + 3) and v.job != Jobs.Job.NONE:
		v.tick(0.25)
		t += 0.25
	check(v.job == Jobs.Job.NONE, "free for other work after %.0f s" % t)
	var soldier := _person(s, Vector3(2, 5, 0), "Spear")
	soldier.set_job(Jobs.Job.FORAGER, Vector3(2, 5, 0))
	for k in Balance.WORK_GIVE_UP_TRIES + 2:
		soldier._next_task()
	check(soldier.job == Jobs.Job.FORAGER, "a forager keeps foraging")


func test_a_gravedigger_lifted_with_a_body_keeps_it() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	_corpse(s, Vector3(-8, 5, -12), "Adaeze")
	var digger := _person(s, Vector3(-18, 5, -14), "Digger")
	digger.set_job(Jobs.Job.GRAVEDIGGER, yard.global_position, yard)
	var t := 0.0
	while t < 60.0 and digger.carrying != "body":
		digger.tick(0.1)
		t += 0.1
	check(digger.carrying == "body", "the body is lifted")
	digger.grab()
	check(digger.work_target == yard, "lifted by the god, still the graveyard's")
	digger.release(Vector3.ZERO)
	digger.global_position = Vector3(-12, 5, -12)
	digger.state = Villager.State.IDLE
	digger.freeze = true
	digger._next_task()
	while t < 200.0 and yard.grave_count() == 0:
		digger.tick(0.1)
		t += 0.1
	check(yard.grave_count() == 1 and yard.graves()[0].buried_name == "Adaeze", "set down, they carry it on and bury it")


func test_grief_waits_for_the_grave() -> void:
	var w := _world()
	var s: Settlement = w.player
	var body := _corpse(s, Vector3(80, 5, 80), "Ama")
	var v := _person(s, Vector3(-60, 5, -60), "Kwasi")
	v.bereaved.append("Ama")
	v.bereaved.append("Long Gone")
	s._forget_the_gone(v)
	check(v.bereaved.has("Ama"), "still mourned while the body lies unburied, far off")
	check(not v.bereaved.has("Long Gone"), "one who lies nowhere is let go")
	body.remove_from_group("corpses")
	s._forget_the_gone(v)
	check(v.bereaved.is_empty(), "and in time all of them")


func test_a_routine_is_ended_by_the_hand() -> void:
	var w := _world()
	var s: Settlement = w.player
	var well := s.build_now(BuildingDefs.Kind.WELL, Vector3(0, 5, 20))
	await tree.process_frame
	var v := _person(s, Vector3(10, 5, 20), "Olu")
	check(v.begin_routine(Villager.Routine.WELL, well, well.global_position + Vector3(3, 0, 0), 5.0, 1), "off to the well")
	v.grab()
	check(v.routine == Villager.Routine.NONE, "lifted out of it")
