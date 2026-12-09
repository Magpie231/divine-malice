extends TestCase
## The temple, worship, belief and influence.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 96
	terrain.cell_size = 2.0
	terrain.verts_per_side = 97
	terrain.half_extent = 96.0
	terrain.heights.resize(97 * 97)
	for j: int in 97:
		for i: int in 97:
			var p := Vector2(i * 2.0 - 96.0, j * 2.0 - 96.0)
			terrain.heights[j * 97 + i] = 5.0 if p.length() < 85.0 else -10.0
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _simulate(villagers: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in villagers:
			if is_instance_valid(v) and v.is_alive():
				v.tick(step)
		t += step


func _temple(settlement: Settlement, at: Vector3) -> Temple:
	var site := settlement.place_site(BuildingDefs.Kind.TEMPLE, at)
	site.delivered = site.cost.duplicate()
	site.add_work(site.work_needed + 1.0)
	return settlement.temple()


func test_worshippers_make_belief() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var temple := _temple(settlement, Vector3(20, 5, 0))
	check(temple != null, "the temple stands")
	var a := settlement.spawn_villager(Vector3(6, 5, 6), Jobs.Job.NONE, "Agnes")
	var b := settlement.spawn_villager(Vector3(6, 5, 8), Jobs.Job.NONE, "Bram")
	await tree.process_frame
	check(Jobs.give_order(a, temple, temple.global_position) == Jobs.Job.WORSHIPPER, "ordering at the temple makes a worshipper")
	Jobs.give_order(b, temple, temple.global_position)
	_simulate([a, b], 15.0)
	var before := settlement.belief
	_simulate([a, b], 10.0)
	var gained := settlement.belief - before
	check_near(gained, 2.0 * 10.0 * Balance.BELIEF_PER_WORSHIPPER, 0.5, "two worshippers pray for ten seconds")
	check(a.state == Villager.State.WORKING, "and stay at it")


func test_everyone_prays_a_little() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	for k: int in 5:
		settlement.spawn_villager(Vector3(5, 5, k), Jobs.Job.NONE, "V%d" % k).hunger = -100.0
	await tree.process_frame
	settlement.simulate_life(100.0)
	check_near(settlement.belief, 5.0 * 100.0 * Balance.BELIEF_PASSIVE, 0.01, "passive belief from five adults")
	check(settlement.spend_belief(2.0), "belief can be spent")
	check(not settlement.spend_belief(1000.0), "but not more than there is")


func test_influence_grows_with_the_temple() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var far := Vector3(0, 5, 70)
	check(settlement.in_influence(Vector3(0, 5, 30)), "near the storehouse is inside")
	check(not settlement.in_influence(far), "far away is outside")
	check(settlement.can_place(BuildingDefs.Kind.HOUSE, far) == "Outside your influence.", "and can't be built on")
	_temple(settlement, Vector3(0, 5, 25))
	check(settlement.in_influence(far), "the temple's reach brings it inside")
	check(settlement.can_place(BuildingDefs.Kind.TEMPLE, Vector3(-30, 5, 0)).contains("already have"), "only one temple")
	var view := InfluenceView.new()
	view.settlement = settlement
	add(view)
	view.show_influence(true)
	check(view.mesh != null and view.mesh.get_surface_count() == 1, "the influence edge is drawn")
