extends TestCase
## The good village plans its own growth: fields, houses, a well and a
## nursery, more of them at once as it grows, with the idle sent for what
## the building lacks and its god dropping wood when the woods are far.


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
	check(god.plan_growth() == null, "a small village builds one thing at a time")


func test_a_bigger_village_builds_several_things_at_once() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_house(Vector3(-14, 5, -14))
	rival.build_field(Vector3(25, 5, -25))
	var people := Balance.GOOD_PEOPLE_PER_SITE * 2
	_people(rival, people, Jobs.Job.FARMER)
	rival.assign_homes()
	await tree.process_frame
	var limit := god.site_limit()
	check(limit == mini(1 + people / Balance.GOOD_PEOPLE_PER_SITE, Balance.GOOD_MAX_SITES), "the limit grows with the village (%d)" % limit)
	check(limit > 1, "so more than one site may be open")
	var kinds := {}
	while true:
		var site := god.plan_growth()
		if site == null:
			break
		check(not kinds.has(site.kind), "never two of a kind at once (%s)" % site.display_name())
		kinds[site.kind] = true
	check(kinds.size() == limit, "it opens as many as the limit allows (%s)" % [kinds.keys()])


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
	check(jobs.count(Jobs.Job.WOODCUTTER) == 2, "the idle go for wood the house needs (%s)" % [jobs])
	check(jobs.count(Jobs.Job.QUARRIER) == 2, "and as many for its stone")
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
			if built >= Balance.GOOD_HOUSE_CAP:
				break
			var a := k * TAU / 8.0
			var p := Vector3(cos(a) * ring, 5, sin(a) * ring)
			if rival.can_place(BuildingDefs.Kind.HOUSE, p) == "":
				rival.build_house(p)
				built += 1
	check(built == Balance.GOOD_HOUSE_CAP, "the test village is full of houses")
	_people(rival, built * 4)
	rival.add_resource("food", 10000)
	rival.assign_homes()
	await tree.process_frame
	check(god.next_project() != BuildingDefs.Kind.HOUSE, "past the cap no more houses go up, however full they are")


func test_the_house_cap_grows_with_the_village() -> void:
	var w := _world()
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	check(god.house_limit() == Balance.GOOD_MAX_HOUSES, "a small village keeps to the first cap")
	_people(rival, Balance.GOOD_PEOPLE_PER_HOUSE * 3)
	await tree.process_frame
	check(god.house_limit() == Balance.GOOD_MAX_HOUSES + 3, "every few more people allow another house (%d)" % god.house_limit())
	_people(rival, Balance.GOOD_PEOPLE_PER_HOUSE * 20)
	await tree.process_frame
	check(god.house_limit() == Balance.GOOD_HOUSE_CAP, "up to the hard cap")


func test_providence_drops_wood_a_site_waits_on() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.belief = 100.0
	check(god.provide() == 0, "with nothing being built, no wood falls")
	rival.place_site(BuildingDefs.Kind.HOUSE, Vector3(14, 5, 14))
	await tree.process_frame
	check(god.provide() == Balance.GOOD_PROVIDENCE_WOOD, "a site short of wood gets some from the sky")
	check(rival.stock.get("wood", 0) == Balance.GOOD_PROVIDENCE_WOOD, "left at the store")
	check(is_equal_approx(rival.belief, 100.0 - Balance.GOOD_PROVIDENCE_COST), "for belief")
	rival.belief = 0.0
	check(god.provide() == 0, "and none without belief to pay")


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


func test_a_site_with_nobody_idle_takes_a_fisher() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("wood", 500)
	rival.add_resource("stone", 500)
	var fisher: Villager = _people(rival, 1, Jobs.Job.FISHER)[0]
	var farmer: Villager = _people(rival, 1, Jobs.Job.FARMER)[0]
	rival.place_site(BuildingDefs.Kind.HOUSE, Vector3(14, 5, 14))
	for v in rival.villagers:
		if v.job == Jobs.Job.BUILDER:
			v.set_job(Jobs.Job.NONE, v.global_position)
	fisher.set_job(Jobs.Job.FISHER, fisher.global_position)
	farmer.set_job(Jobs.Job.FARMER, farmer.global_position)
	await tree.process_frame
	god.put_idle_to_work()
	check(fisher.job == Jobs.Job.BUILDER, "the fisher puts down the net to build (now %s)" % Jobs.job_name(fisher.job))
	check(farmer.job == Jobs.Job.FARMER, "and the only farmer stays in the field")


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


## Grown trees round [param centre].
func _woods(centre: Vector3, count: int) -> void:
	for k: int in count:
		var t := TreeProp.new()
		var a := k * TAU / count
		t.position = centre + Vector3(cos(a), 0.0, sin(a)) * (3.0 + k % 3)
		add(t)


func test_a_growing_village_builds_a_camp_by_the_woods_and_a_quarry() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("food", 1000)
	rival.build_well(Vector3(8, 5, -8))
	for k: int in 3:
		rival.build_house(Vector3(-16 + k * 9, 5, -16))
	_people(rival, Balance.GOOD_QUARRY_PEOPLE)
	rival.assign_homes()
	_woods(Vector3(-34, 5, 20), 8)
	await tree.process_frame
	var wants := god.projects()
	check(wants.has(BuildingDefs.Kind.CAMP) and wants.has(BuildingDefs.Kind.QUARRY), "a village this size wants a camp and a quarry")
	check(not wants.has(BuildingDefs.Kind.WATCHTOWER), "and no tower while the evil village is harmless")
	var spot := god._spot_for(BuildingDefs.Kind.CAMP, rival.storehouse.global_position)
	check(spot != Vector3.INF and Vector2(spot.x + 34, spot.z - 20).length() < 26.0, "the camp goes by the woods")
	var site := god.plan_growth()
	check(site != null and site.kind == wants[0], "and the first want is begun (%s)" % (site.display_name() if site else "nothing"))
	for s in rival.sites.duplicate():
		s.queue_free()
	rival.sites.clear()
	await tree.process_frame
	var bare := god._spot_for(BuildingDefs.Kind.CAMP, Vector3(200, 5, 200))
	check(bare == Vector3.INF, "with no woods in reach, no camp")


func test_a_threatened_village_builds_a_watchtower_and_mans_it() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var player: Settlement = Settlement.player
	player.build_storehouse(Vector3(-50, 5, 0))
	for k: int in 60:
		var v := player.spawn_villager(Vector3(-50 + k % 6, 5, 8 + k / 6), Jobs.Job.NONE, "P%d" % k)
		v.set_physics_process(false)
	await tree.process_frame
	check(god.threat_level() >= Balance.GOOD_TOWER_THREAT, "the evil village has grown dangerous (%.1f)" % god.threat_level())
	check(god.projects().has(BuildingDefs.Kind.WATCHTOWER), "so the good village wants a watchtower")
	var spot := god._spot_for(BuildingDefs.Kind.WATCHTOWER, rival.storehouse.global_position)
	check(spot != Vector3.INF and spot.x < 0.0, "on the side facing the evil village")
	var tower := rival.build_now(BuildingDefs.Kind.WATCHTOWER, spot) as Watchtower
	var guards := _people(rival, 2)
	for g in guards:
		g.set_job(Jobs.Job.SOLDIER, rival.storehouse.global_position)
		g.arm_with(Jobs.Arms.SPEAR)
	await tree.process_frame
	check(god.man_towers() == 1, "a defender is posted up it")
	check(guards.any(func(g: Villager) -> bool: return g.work_target == tower and g.arms == Jobs.Arms.BOW), "with a bow")
	check(god.man_towers() == 0, "once is enough")
	var posted: Villager = guards[0] if guards[0].work_target == tower else guards[1]
	check(not god.defenders_at_home().has(posted), "and he isn't sent off raiding")
