extends TestCase
## Buildings that break: thrown things knock holes in them and knock them
## flat, blasts batter them, fire eats them away, and builders mend them.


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
	return {"terrain": terrain, "settlement": settlement, "fire": fire}


func _gone(node: Node) -> bool:
	return not is_instance_valid(node) or node.is_queued_for_deletion()


func test_a_thrown_rock_knocks_a_hole_in_a_house() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	var structure := Structure.of(house)
	check(structure != null, "every house has a structure")
	var before := Structure.debris_count()
	# A middling boulder (250 kg) at 25 m/s, into the west wall.
	var done := structure.hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0)
	check(done > 0.25 and done < 0.6, "it does real damage (%.2f)" % done)
	check_near(structure.integrity, 1.0 - done, 0.001, "and costs the house integrity")
	check(structure.holes.size() == 1, "it leaves a hole")
	var hole := structure.holes[0]
	check(hole.x < -2.5, "in the wall it hit (local x %.1f)" % hole.x)
	check(Structure.debris_count() > before, "pieces fly off")
	check(not structure._shader_materials.is_empty(), "the house now shows the damage")
	check(not _gone(house), "the house still stands")
	check(structure.hit(Vector3(6.5, 7, 0), Vector3(4, 0, 0), 70.0) == 0.0, "a gentle knock leaves no mark")


func test_enough_hits_knock_a_house_flat() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var mother := s.spawn_villager(Vector3(10, 5, 5), Jobs.Job.NONE, "Inside", false, 1)
	mother.set_physics_process(false)
	await tree.process_frame
	house.move_in(mother)
	mother._go_inside()
	var structure := Structure.of(house)
	var hits := 0
	while not _gone(house) and hits < 10:
		structure.hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0)
		hits += 1
	check(_gone(house), "the house comes down")
	check(hits == 3, "after three good hits (%d)" % hits)
	check(not mother.is_alive(), "whoever was inside is crushed")
	await tree.process_frame
	check(s.houses().is_empty(), "the village has lost the house")


func test_a_big_boulder_flattens_a_house_in_one() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	Structure.of(house).hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0 * 1.6 * 1.6 * 1.6)
	check(_gone(house), "one throw does it")


func test_the_storehouse_and_temple_are_wrecked_but_stand() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	await tree.process_frame
	var store := Structure.of(s.storehouse)
	for _k: int in 10:
		store.hit(s.storehouse.global_position + Vector3(-4, 2, 0), Vector3(40, 0, 0), 1000.0)
	check(not _gone(s.storehouse), "the storehouse never falls")
	check_near(store.integrity, Balance.STRUCTURE_FLOOR, 0.001, "it is left wrecked")


func test_a_throw_through_the_air_hits_the_house() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var rock := Boulder.new()
	rock.radius = 1.0
	add(rock)
	rock.global_position = Vector3(-2, 7.5, 0)
	await tree.process_frame
	rock.release(Vector3(28, 1, 0) / rock.throw_multiplier)
	await physics_frames(40)
	var structure := Structure.of(house)
	check(_gone(house) or structure.integrity < 0.9, "a thrown boulder damages what it hits (%.2f)" % (structure.integrity if not _gone(house) else 0.0))


func test_a_fireball_batters_nearby_buildings() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var near := s.build_house(Vector3(10, 5, 0))
	var far := s.build_house(Vector3(10, 5, 30))
	await tree.process_frame
	MiracleEffects.damage_buildings(tree, Vector3(10, 5, -6), Balance.FIREBALL_RADIUS + 2.0, Balance.FIREBALL_STRUCTURE_DAMAGE)
	check(Structure.of(near).integrity < 0.8, "the near house is battered (%.2f)" % Structure.of(near).integrity)
	check(Structure.of(near).holes.size() > 0, "on the side facing the blast")
	check(Structure.of(far).integrity == 1.0, "the far one is untouched")


func test_fire_eats_a_house_away_bit_by_bit() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	var structure := Structure.of(house)
	fire.ignite(house)
	fire.step(house.burn_duration() * 0.5)
	check_near(structure.burnt, 0.5, 0.02, "half its time burning, half of it is gone")
	check(structure.integrity <= 0.51, "and it is that much weaker")
	check(structure.alight, "its burned edges glow")
	fire.extinguish(house)
	check(not structure.alight, "put out, the embers die")
	check_near(structure.burnt, 0.5, 0.02, "but the damage stays")
	fire.ignite(house)
	check_near(fire.progress(house), 0.5, 0.02, "caught again, it carries on from where it was")
	fire.step(house.burn_duration() * 0.5 + 0.5)
	check(_gone(house), "and burns away to nothing")


func test_builders_mend_a_damaged_house_with_wood() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var mender := s.spawn_villager(Vector3(0, 5, 4), Jobs.Job.NONE, "Mender")
	mender.hunger = -1000.0
	mender.set_physics_process(false)
	s.stock["wood"] = 100
	await tree.process_frame
	var structure := Structure.of(house)
	structure.hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0)
	var hurt := structure.integrity
	var radius := structure.holes[0].w
	s.repair_buildings()
	check(mender.is_repairing(), "an idle follower goes to mend it")
	var t := 0.0
	var shrank := false
	while t < 30.0 and structure.integrity < 1.0:
		mender.tick(0.1)
		t += 0.1
		if not structure.holes.is_empty() and structure.holes[0].w < radius * 0.8:
			shrank = true
	check(shrank, "the hole closes as they work")
	check(structure.integrity == 1.0 and structure.holes.is_empty(), "it is mended")
	var used: int = 100 - s.stock["wood"]
	var expected := ceili((1.0 - hurt) / Balance.REPAIR_STEP) * Balance.REPAIR_WOOD
	check(used == expected, "it cost wood (%d, expected %d)" % [used, expected])
	check(structure._originals.is_empty(), "and looks new again")


func test_no_wood_no_mending() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	var mender := s.spawn_villager(Vector3(0, 5, 4), Jobs.Job.NONE, "Idle")
	mender.set_physics_process(false)
	s.stock["wood"] = 0
	await tree.process_frame
	Structure.of(house).hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0)
	s.repair_buildings()
	check(not mender.is_repairing(), "with no wood in the store, nobody mends it")


func test_damage_survives_a_save() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	var structure := Structure.of(house)
	structure.hit(Vector3(6.5, 7, 0), Vector3(25, 0, 0), 250.0)
	structure.set_burn(0.2, false)
	var data := structure.capture()
	var copy := s.build_house(Vector3(10, 5, 20))
	await tree.process_frame
	var other := Structure.of(copy)
	other.restore(data)
	check_near(other.integrity, structure.integrity, 0.001, "integrity comes back")
	check(other.holes == structure.holes, "the holes come back")
	check_near(other.burnt, structure.burnt, 0.001, "and the burning")
