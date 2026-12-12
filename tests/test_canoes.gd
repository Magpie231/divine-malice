extends TestCase
## Roadmap 79, the second part: a fishing hut's canoe, crewed by two of its
## fishers, paddling to a shoal and home with three times a shore catch;
## capsizing in a storm; sinking and being made again.


## Land at 5 m west of x = 0, a beach, and sea from x = 15 out (6 m deep
## to x = 60, 30 m deep beyond).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			var x := i * 2.0 - 80.0
			var h := 5.0
			if x > 0.0:
				h = maxf(5.0 - x * 11.0 / 30.0, -6.0)
			if x > 60.0:
				h = -30.0
			terrain.heights[j * 81 + i] = h
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	wildlife.props = add(Node3D.new())
	add(wildlife)
	wildlife.set_physics_process(false)
	return {"terrain": terrain, "player": player, "wildlife": wildlife}


func _fisher(w: Dictionary, at: Vector3) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.FISHER, "Ama")
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.job = Jobs.Job.FISHER
	return v


func _hut(w: Dictionary) -> FishingHut:
	var hut := (w.player as Settlement).build_now(BuildingDefs.Kind.FISHING_HUT, Vector3(8, 2, 0)) as FishingHut
	hut.set_physics_process(false)
	return hut


func _crewed(w: Dictionary) -> Dictionary:
	var hut := _hut(w)
	var shoal := (w.wildlife as Wildlife).add_shoal(Vector3(44, 0, 0), 100)
	shoal.set_physics_process(false)
	await tree.process_frame
	var canoe := hut.make_canoe()
	canoe.set_physics_process(false)
	var crew: Array[Villager] = []
	for k: int in 2:
		var v := _fisher(w, Vector3(10, 1, k * 2.0))
		v.work_center = hut.global_position
		crew.append(v)
	return {"hut": hut, "shoal": shoal, "canoe": canoe, "crew": crew}


func _run(canoe: FishingCanoe, seconds: float, until := -1) -> void:
	var t := 0.0
	while t < seconds:
		canoe.tick(0.1)
		t += 0.1
		if until >= 0 and canoe.trip == until:
			return


func test_a_fishing_hut_keeps_a_canoe_on_the_water() -> void:
	var w := _world()
	var hut := _hut(w)
	await tree.process_frame
	var canoe := hut.make_canoe()
	check(canoe != null, "a canoe")
	var terrain: Terrain = w.terrain
	check(terrain.height_at(canoe.global_position.x, canoe.global_position.z) < -1.0, "on open water")
	check(canoe.global_position.distance_to(hut.global_position) < Balance.CANOE_CREW_REACH, "by the hut")
	check(terrain.height_at(canoe.board_point().x, canoe.board_point().z) > 0.0, "boarded from the beach")


func test_two_fishers_paddle_out_and_bring_home_three_times_the_catch() -> void:
	var w := _world()
	var c: Dictionary = await _crewed(w)
	var canoe: FishingCanoe = c.canoe
	var crew: Array[Villager] = c.crew
	for v: Villager in crew:
		check(v._find_work(), "%s finds work" % v.villager_name)
		check(v.canoe == canoe and v._dest.distance_to(canoe.board_point()) < 0.01, "crewing the canoe, from the beach")
	var third := _fisher(w, Vector3(10, 1, 6))
	third.work_center = canoe.hut.global_position
	third._find_work()
	check(third.canoe == null, "two seats: the third fishes from the beach")
	check(canoe.board(crew[0]), "one gets in")
	_run(canoe, 3.0)
	check(canoe.trip == FishingCanoe.Trip.BEACHED, "and waits for the other")
	check(canoe.board(crew[1]), "the other gets in")
	_run(canoe, 0.2)
	check(canoe.trip == FishingCanoe.Trip.OUT, "out they go")
	check(canoe.clip_for(crew[0]) == &"paddle", "paddling")
	_run(canoe, 60.0, FishingCanoe.Trip.CASTING)
	check(canoe.trip == FishingCanoe.Trip.CASTING, "casting at the shoal")
	check(canoe.global_position.distance_to((c.shoal as FishShoal).global_position) < 8.0, "out by the shoal")
	_run(canoe, Balance.CANOE_CAST_TIME + 0.2, FishingCanoe.Trip.HOME)
	var want := Balance.FISH_LOAD * Balance.CANOE_CATCH * 2
	check(is_equal_approx((c.shoal as FishShoal).fish, 100.0 - want), "a big haul out of the shoal (%.0f left)" % (c.shoal as FishShoal).fish)
	_run(canoe, 60.0, FishingCanoe.Trip.BEACHED)
	check(canoe.trip == FishingCanoe.Trip.BEACHED, "home again")
	for v: Villager in crew:
		check(v.aboard == null and v.canoe == null, "ashore")
		check(v.carry_amount == Balance.FISH_LOAD * Balance.CANOE_CATCH and v.state == Villager.State.TO_STORE, "carrying three loads up to the hut (%d)" % v.carry_amount)


func test_a_lone_fisher_gives_up_waiting() -> void:
	var w := _world()
	var c: Dictionary = await _crewed(w)
	var canoe: FishingCanoe = c.canoe
	var v: Villager = c.crew[0]
	v._find_work()
	canoe.board(v)
	_run(canoe, Balance.CANOE_CREW_WAIT + 1.0)
	check(canoe.passengers.is_empty() and v.aboard == null and v.canoe == null, "back on the beach")
	check(canoe.trip == FishingCanoe.Trip.BEACHED, "the canoe stays put")


func test_a_capsized_crew_drowns_unless_plucked_out() -> void:
	var w := _world()
	var c: Dictionary = await _crewed(w)
	var canoe: FishingCanoe = c.canoe
	var crew: Array[Villager] = c.crew
	for v: Villager in crew:
		v._find_work()
		canoe.board(v)
	_run(canoe, 3.0, FishingCanoe.Trip.OUT)
	_run(canoe, 2.0)
	canoe.capsize()
	check(canoe.trip == FishingCanoe.Trip.CAPSIZED, "over she goes")
	check(crew[0].is_alive() and crew[1].is_alive(), "in the water, not drowned yet")
	crew[0].is_held = true  # The hand plucks one out.
	_run(canoe, Balance.CANOE_SWIM_TIME + 0.5)
	check(crew[0].is_alive() and crew[0].aboard == null, "the one plucked out lives")
	check(not crew[1].is_alive(), "the other drowns")
	check(canoe.trip == FishingCanoe.Trip.BEACHED and canoe.passengers.is_empty(), "the canoe washes up by the hut")


func test_a_sunk_canoe_is_made_again() -> void:
	var w := _world()
	var c: Dictionary = await _crewed(w)
	var canoe: FishingCanoe = c.canoe
	var hut: FishingHut = c.hut
	Boat.blast(tree, canoe.global_position, 3.0)
	check(canoe.state == Boat.State.SUNK, "a fireball sinks it")
	hut._keep_canoe(1.0)
	check(hut.canoe == null, "no canoe for a while")
	hut._keep_canoe(Balance.CANOE_REBUILD)
	check(hut.canoe != null and hut.canoe != canoe, "then a new one")
