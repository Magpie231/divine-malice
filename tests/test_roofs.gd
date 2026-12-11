extends TestCase
## Roofs that fall in: a house battered or burned far enough loses its
## roof, nobody sleeps or makes children under the open sky, and mending it
## whole brings the roof back.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 48
	terrain.cell_size = 2.0
	terrain.verts_per_side = 49
	terrain.half_extent = 48.0
	terrain.heights.resize(49 * 49)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	return {"settlement": settlement}


func _visible_roof(structure: Structure) -> bool:
	for part in structure.roof_parts():
		if part.is_visible_in_tree():
			return true
	return false


func test_a_battered_house_loses_its_roof_and_its_sleepers() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var sleeper := s.spawn_villager(Vector3(10, 5, 5), Jobs.Job.NONE, "Sleeper", false, 1)
	sleeper.set_physics_process(false)
	await tree.process_frame
	var structure := Structure.of(house)
	check(not structure.roof_parts().is_empty(), "a house has a roof that can fall")
	check(_visible_roof(structure), "and it is up")
	house.move_in(sleeper)
	check(sleeper._home_to_sleep_in(), "a house with a roof is somewhere to sleep")
	structure.batter(Vector3(0, 7, 0), 0.5)
	check(structure.has_roof(), "half a house keeps its roof")
	structure.batter(Vector3(0, 7, 0), 0.3)
	check(not structure.has_roof() and not house.has_roof(), "battered further, the roof falls in")
	check(not sleeper._home_to_sleep_in(), "nobody sleeps under the open sky")
	await tree.create_timer(Balance.ROOF_FALL_TIME + 0.3).timeout
	check(not _visible_roof(structure), "the roof is gone once it has fallen")
	check(not house.is_queued_for_deletion(), "but the walls still stand")


func test_fire_brings_the_roof_down_and_mending_puts_it_back() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	var structure := Structure.of(house)
	var rest: Transform3D = structure.roof_parts()[0].transform
	for k: int in 2:
		var adult := s.spawn_villager(Vector3(10, 5, 5 + k), Jobs.Job.NONE, "Parent%d" % k, false, k)
		adult.set_physics_process(false)
		house.move_in(adult)
	s.stock.food = 100
	house.birth_timer = 0.0
	s._breed(house, 1.0)
	check(not house.tryst.is_empty(), "under a roof, a couple is called home")
	s.end_tryst(house, false)
	structure.set_burn(0.2, true)
	check(structure.has_roof(), "a little fire leaves the roof")
	structure.set_burn(Balance.ROOF_FALLS_BURNT + 0.05, true)
	check(not structure.has_roof(), "a house a third burned loses its roof")
	s.stock.food = 100
	house.birth_timer = 0.0
	s._breed(house, 1.0)
	check(house.tryst.is_empty(), "no children are made under the sky")
	structure.alight = false
	structure.repair(0.3)
	check(not structure.has_roof(), "half mended, it is still open to the sky")
	structure.repair(1.0)
	check(structure.has_roof() and _visible_roof(structure), "mended whole, the roof is back")
	check(structure.roof_parts()[0].transform.is_equal_approx(rest), "where it was")


func test_a_fallen_roof_survives_a_save() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var other := s.build_house(Vector3(-5, 5, 15))
	await tree.process_frame
	Structure.of(house).drop_roof(false)
	var data := Structure.of(house).capture()
	check(data.roof_fallen, "the save remembers the fallen roof")
	Structure.of(other).restore(data)
	await tree.process_frame
	check(not Structure.of(other).has_roof() and not _visible_roof(Structure.of(other)), "and takes it away on loading")
