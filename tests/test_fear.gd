extends TestCase
## Fear, despair and their effects.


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
			terrain.heights[j * 65 + i] = 5.0 if p.length() < 50.0 else -10.0
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _fed(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	return v


func test_a_death_frightens_onlookers() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var victim := _fed(settlement, Vector3(10, 5, 0), "Wat")
	var near := _fed(settlement, Vector3(14, 5, 0), "Agnes")
	var far := _fed(settlement, Vector3(-40, 5, 0), "Bram")
	await tree.process_frame
	victim.die("splat")
	check(near.fear > 0.25, "a close witness is frightened (%.2f)" % near.fear)
	check(far.fear == 0.0, "someone out of sight is not")


func test_being_grabbed_is_frightening() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := _fed(settlement, Vector3(10, 5, 0), "Kit")
	var onlooker := _fed(settlement, Vector3(12, 5, 0), "Peg")
	await tree.process_frame
	v.grab()
	check(v.fear >= Balance.FEAR_OF_GRAB - 0.01, "the grabbed villager is scared")
	check(onlooker.fear > 0.0 and onlooker.fear < v.fear, "onlookers less so")


func test_fear_fades_and_lasting_terror_breaks_people() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := _fed(settlement, Vector3(10, 5, 0), "Ned")
	await tree.process_frame
	v.add_fear(0.4)
	settlement.simulate_life(50.0)
	check(v.fear < 0.4, "fear fades")
	check(v.despair == 0.0, "mild fear causes no despair")
	var t := 0.0
	while t < 400.0 and not v.broken:
		v.fear = 1.0
		settlement.simulate_life(1.0)
		t += 1.0
	check(v.broken, "constant terror breaks him (despair %.2f after %d s)" % [v.despair, t])
	v.set_job(Jobs.Job.WOODCUTTER, Vector3(10, 5, 0))
	v.tick(0.1)
	check(v.state == Villager.State.IDLE, "a broken villager won't work")
	v.fear = 0.0
	t = 0.0
	while t < 400.0 and v.broken:
		settlement.simulate_life(1.0)
		t += 1.0
	check(not v.broken, "left alone, he recovers")


func test_fear_speeds_work_and_worship() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := _fed(settlement, Vector3(10, 5, 0), "Hilda")
	await tree.process_frame
	var calm := settlement.work_multiplier(v)
	v.fear = 1.0
	check(settlement.work_multiplier(v) > calm, "terrified villagers work faster")
	check_near(settlement.worship_multiplier(v), 1.0 + Balance.FEAR_WORSHIP_BONUS, 0.001, "and pray harder")


func test_despair_lowers_births() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(15, 5, 0))
	var a := _fed(settlement, Vector3(5, 5, 5), "Agnes")
	var b := _fed(settlement, Vector3(5, 5, 6), "Bram")
	await tree.process_frame
	settlement.assign_homes()
	check_near(settlement.birth_rate(house), 1.0, 0.001, "a content couple breeds at the full rate")
	a.despair = 1.0
	b.despair = 1.0
	check(settlement.birth_rate(house) < 0.2, "a despairing one barely does")
