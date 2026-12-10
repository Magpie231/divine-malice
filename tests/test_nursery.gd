extends TestCase
## The nursery: faster breeding nearby, cots for the children, and the
## newborns running out into the yard.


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
	settlement.build_storehouse(Vector3(-20, 5, 0))
	settlement.add_resource("food", 500)
	return {"terrain": terrain, "settlement": settlement}


func _couple(s: Settlement, house: House) -> void:
	for k: int in 2:
		var v := s.spawn_villager(house.door_point(), Jobs.Job.NONE, "Parent%d" % k, false, k)
		v.hunger = -1000.0
		v.set_physics_process(false)
		house.move_in(v)


## Brings the couple of [param house] home and lets them get on with it.
func _conceive(s: Settlement, house: House) -> void:
	house.birth_timer = 0.0
	s._breed(house, 0.1)
	check(not house.tryst.is_empty(), "the couple are called home")
	for key: String in ["woman", "man"]:
		(house.tryst[key] as Villager).tick(0.1)  # They stand at the door already.
	s._breed(house, Balance.TRYST_TIME + 0.1)


func test_a_nursery_doubles_births_nearby() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var near := s.build_house(Vector3(10, 5, 0))
	var far := s.build_house(Vector3(-50, 5, 40))
	await tree.process_frame
	var plain := s.birth_rate(near)
	s.build_nursery(Vector3(20, 5, 15))
	check(is_equal_approx(s.birth_rate(near), plain * Balance.NURSERY_BIRTH_BOOST), "a house near the nursery breeds faster")
	check(is_equal_approx(s.birth_rate(far), plain), "one out of its reach doesn't")


func test_newborns_run_out_of_the_nursery_into_the_yard() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var nursery := s.build_nursery(Vector3(20, 5, 15))
	_couple(s, house)
	# Fill the house so only the nursery has room.
	for k: int in 2:
		var v := s.spawn_villager(house.door_point(), Jobs.Job.NONE, "Lodger%d" % k)
		v.hunger = -1000.0
		v.set_physics_process(false)
		house.move_in(v)
	await tree.process_frame
	check(not house.has_room(), "the house is full")
	_conceive(s, house)
	check(nursery.residents.size() == 1, "a full house still has a child, with a cot in the nursery")
	var child: Villager = nursery.residents[0]
	check(child.home == nursery and child.is_child, "the child sleeps in the nursery")
	check(child.global_position.distance_to(nursery.door_point()) < 1.0, "born at the nursery's front door")
	check(child.state == Villager.State.MOVING and child._dest.z > nursery.door_point().z + 1.5, "and runs out into the yard")


func test_no_cot_and_no_bed_means_no_child() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var nursery := s.build_nursery(Vector3(20, 5, 15))
	nursery.capacity = 0
	_couple(s, house)
	for k: int in 2:
		var v := s.spawn_villager(house.door_point(), Jobs.Job.NONE, "Lodger%d" % k)
		v.set_physics_process(false)
		house.move_in(v)
	await tree.process_frame
	house.birth_timer = 0.0
	var before := s.villagers.size()
	s._breed(house, 0.1)
	check(s.villagers.size() == before and house.tryst.is_empty(), "nowhere to sleep, no child, and nobody is called home")


func test_adults_never_live_in_the_nursery_and_grown_children_move_out() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var nursery := s.build_nursery(Vector3(20, 5, 15))
	var house := s.build_house(Vector3(-10, 5, 0))
	var adult := s.spawn_villager(Vector3(20, 5, 22), Jobs.Job.NONE, "Grown")
	var child := s.spawn_villager(Vector3(-10, 5, 4), Jobs.Job.NONE, "Small", true)
	await tree.process_frame
	s.assign_homes()
	check(adult.home == house, "an adult takes a house bed, even far from it")
	check(child.home == nursery, "a homeless child takes a cot")
	child.grow_up()
	s.assign_homes()
	check(child.home == house, "grown up, they move out to a house")
	check(not nursery.residents.has(child), "and leave the cot free")
	check(not s.houses().has(nursery) and BuildingDefs.MENU.has(BuildingDefs.Kind.NURSERY), "the nursery is no family home, and it's in the build menu")


func test_someone_spawned_between_physics_steps_stays_where_they_were_put() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	await tree.process_frame
	var v := s.spawn_villager(Vector3(30, 5, -20), Jobs.Job.NONE, "Placed")
	await physics_frames(2)
	check(v.global_position.distance_to(Vector3(30, 5, -20)) < 0.5, "not snapped back to the origin (%s)" % v.global_position)


func test_a_homeless_adult_does_not_keep_a_child_from_a_cot() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var nursery := s.build_nursery(Vector3(20, 5, 15))
	await tree.process_frame
	for k: int in house.capacity:
		var v := s.spawn_villager(house.door_point(), Jobs.Job.NONE, "Tenant%d" % k)
		v.set_physics_process(false)
		house.move_in(v)
	var adult := s.spawn_villager(Vector3(0, 5, 10), Jobs.Job.NONE, "Outside")
	var child := s.spawn_villager(Vector3(0, 5, 12), Jobs.Job.NONE, "Small", true)
	for v in [adult, child]:
		v.set_physics_process(false)
	s.assign_homes()
	check(not adult.has_home(), "the houses are full, so the adult stays out")
	check(child.home == nursery, "but the child still gets a cot")
