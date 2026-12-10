extends TestCase
## The good village plans its own growth: fields, houses, a well and a
## nursery, one at a time, with the idle sent for what the building lacks.


## Flat ground at 5 m, 120 m across, with the good village's store in the
## middle and its god looking after it.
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
			terrain.heights[j * 65 + i] = 5.0 if absf(p.x) < 60.0 and absf(p.y) < 60.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(0, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	add(god)
	god.set_physics_process(false)  # After it's ready, or it switches itself back on.
	return {"rival": rival, "god": god}


func _people(rival: Settlement, count: int, job := Jobs.Job.NONE) -> Array[Villager]:
	var made: Array[Villager] = []
	for k: int in count:
		var v := rival.spawn_villager(Vector3(-6 + k * 1.5, 5, 6), job, "Person%d" % k)
		v.hunger = -1000.0
		v.set_physics_process(false)
		made.append(v)
	return made


func _sites(rival: Settlement, kind: BuildingDefs.Kind) -> int:
	var n := 0
	for site in rival.sites:
		if is_instance_valid(site) and site.kind == kind:
			n += 1
	return n


func test_full_beds_mean_a_new_house() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("food", 1000)  # Fed, so food isn't the first worry.
	rival.build_well(Vector3(8, 5, -8))
	rival.build_house(Vector3(-14, 5, -14))
	_people(rival, 4)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() == BuildingDefs.Kind.HOUSE, "with every bed taken the village wants a house")
	var site := god.plan_growth()
	check(site != null and site.kind == BuildingDefs.Kind.HOUSE, "and starts one")
	check(rival.builder_count() > 0, "with someone to build it")
	check(god.plan_growth() == null, "one building at a time")


func test_spare_beds_mean_no_house() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("food", 1000)  # Fed, so food isn't the first worry.
	rival.build_well(Vector3(8, 5, -8))
	rival.build_house(Vector3(-14, 5, -14))
	rival.build_house(Vector3(14, 5, 14))
	_people(rival, 3)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() == -1, "a village with room to spare and a well wants nothing")
	check(god.plan_growth() == null, "and builds nothing")


func test_hungry_village_with_busy_fields_sows_another() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_well(Vector3(8, 5, -8))
	rival.build_house(Vector3(-14, 5, -14))
	rival.build_house(Vector3(14, 5, 14))
	rival.build_field(Vector3(25, 5, -25))
	_people(rival, 3, Jobs.Job.FARMER)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() == BuildingDefs.Kind.FIELD, "a field fully worked and an empty store mean another field")
	rival.add_resource("food", 100)
	check(god.next_project() != BuildingDefs.Kind.FIELD, "but not while the store is full")


func test_no_well_means_a_well_and_children_a_nursery() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("food", 1000)  # Fed, so food isn't the first worry.
	rival.build_house(Vector3(-14, 5, -14))
	rival.build_house(Vector3(14, 5, 14))
	_people(rival, 2)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() == BuildingDefs.Kind.WELL, "a village without a well digs one")
	rival.build_well(Vector3(8, 5, -8))
	for k: int in Balance.GOOD_NURSERY_CHILDREN:
		var child := rival.spawn_villager(Vector3(k, 5, 10), Jobs.Job.NONE, "Child%d" % k, true)
		child.set_physics_process(false)
	await tree.process_frame
	if rival.housing_capacity() - rival.housed_count() >= Balance.GOOD_SPARE_BEDS:
		check(god.next_project() == BuildingDefs.Kind.NURSERY, "and with children underfoot, a nursery")
	else:
		check(god.next_project() == BuildingDefs.Kind.HOUSE, "children fill the beds first")


func test_the_idle_fetch_what_a_building_lacks() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_field(Vector3(25, 5, -25))
	rival.build_house(Vector3(-14, 5, -14))
	var site := rival.place_site(BuildingDefs.Kind.HOUSE, Vector3(14, 5, 14))
	check(site != null, "a house is planned")
	var idle := _people(rival, 5)
	for v in idle:
		if v.job == Jobs.Job.BUILDER:
			v.set_job(Jobs.Job.NONE, v.global_position)
	await tree.process_frame
	god.put_idle_to_work()
	var jobs := idle.map(func(v: Villager) -> int: return v.job)
	check(jobs.count(Jobs.Job.WOODCUTTER) == Balance.GOOD_GATHERERS, "the idle go for wood the house needs (%s)" % [jobs])
	check(jobs.count(Jobs.Job.QUARRIER) == Balance.GOOD_GATHERERS, "and for its stone")
	check(jobs.count(Jobs.Job.BUILDER) == 1, "and one builds it")


func test_farmers_fill_the_fields_before_fishing() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_field(Vector3(25, 5, -25))
	var idle := _people(rival, Balance.FIELD_WORKERS + 1)
	await tree.process_frame
	god.put_idle_to_work()
	var jobs := idle.map(func(v: Villager) -> int: return v.job)
	check(jobs.count(Jobs.Job.FARMER) == Balance.FIELD_WORKERS, "a field takes as many farmers as it has room for")
	check(jobs.count(Jobs.Job.FISHER) == 1, "and the rest go fishing")


func test_houses_stop_at_the_cap() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_well(Vector3(8, 5, -8))
	var built := 0
	for ring: float in [14.0, 22.0, 30.0, 38.0]:
		for k: int in 8:
			if built >= Balance.GOOD_MAX_HOUSES:
				break
			var a := k * TAU / 8.0
			var p := Vector3(cos(a) * ring, 5, sin(a) * ring)
			if rival.can_place(BuildingDefs.Kind.HOUSE, p) == "":
				rival.build_house(p)
				built += 1
	check(built == Balance.GOOD_MAX_HOUSES, "the test village is full of houses")
	_people(rival, built * 4)
	rival.add_resource("food", 10000)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() != BuildingDefs.Kind.HOUSE, "past the cap no more houses go up, however full they are")


func test_a_site_without_a_builder_gets_one() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("wood", 500)
	rival.add_resource("stone", 500)
	var site := rival.place_site(BuildingDefs.Kind.HOUSE, Vector3(14, 5, 14))
	var idle := _people(rival, 2)
	for v in idle:
		v.set_job(Jobs.Job.NONE, v.global_position)
	await tree.process_frame
	check(rival.builder_count() == 0, "the builder has gone off to be a soldier")
	god.put_idle_to_work()
	check(rival.builder_count() == 1, "so someone idle takes up the house")
	check(site != null and is_instance_valid(site), "the site is still waiting")


func test_gatherers_with_a_full_store_are_sent_elsewhere() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_field(Vector3(25, 5, -25))
	rival.add_resource("stone", Balance.GOOD_STOCK_ENOUGH + 10)
	var quarrier: Villager = _people(rival, 1, Jobs.Job.QUARRIER)[0]
	await tree.process_frame
	god.put_idle_to_work()
	check(quarrier.job == Jobs.Job.FARMER, "a quarrier with the store full of stone goes to the fields (now %s)" % Jobs.job_name(quarrier.job))
