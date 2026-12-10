extends TestCase
## Followers beating out fires in their village's buildings.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 48
	terrain.cell_size = 2.0
	terrain.verts_per_side = 49
	terrain.half_extent = 48.0
	terrain.heights.resize(49 * 49)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	fire._rng.seed = 11
	add(fire)
	return {"terrain": terrain, "settlement": settlement, "fire": fire}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## Ticks the village's firefighting, its people and the fire together.
func _run(settlement: Settlement, fire: FireSystem, seconds: float, step := 0.1) -> void:
	var t := 0.0
	var since_fire := 0.0
	while t < seconds:
		settlement.fight_fires()
		for v in settlement.villagers.duplicate():
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		since_fire += step
		if since_fire >= FireSystem.TICK:
			fire.step(since_fire)
			since_fire = 0.0
		t += step


func test_followers_beat_out_a_house_fire() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	var people: Array[Villager] = []
	for k: int in 4:
		people.append(_person(s, Vector3(0, 5, -6 + k * 4), "Helper%d" % k))
	var praying := _person(s, Vector3(2, 5, 8), "Pious")
	praying.job = Jobs.Job.WORSHIPPER
	await tree.process_frame
	check(fire.ignite(house), "the house catches")
	s.fight_fires()
	var fighting := 0
	for v in people:
		if v.is_fighting_fire() and v.fire_target == house:
			fighting += 1
	check(fighting == Balance.FIREFIGHTERS_PER_FIRE, "the nearest followers run to it (%d)" % fighting)
	check(not praying.is_fighting_fire(), "worshippers keep praying")
	_run(s, fire, 20.0)
	check(is_instance_valid(house) and not house.is_queued_for_deletion() and not fire.is_burning(house), "they put it out before it burns down")
	var still := 0
	for v in people:
		if v.is_alive() and v.is_fighting_fire():
			still += 1
	check(still == 0, "and go back to what they were doing")


func test_an_unattended_house_burns_down() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	await tree.process_frame
	fire.ignite(house)
	_run(s, fire, house.burn_duration() + 2.0)
	check(not fire.is_burning(house), "with nobody to fight it, it burns out")
	check(s.houses().find(house) == -1 or house.is_queued_for_deletion(), "and the house is lost")


func test_fighting_slows_the_fire_and_bigger_fires_take_longer() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	var field := s.build_field(Vector3(10, 5, 25))
	await tree.process_frame
	check(fire.effort_to_put_out(field) > fire.effort_to_put_out(house), "a field takes more beating than a house")
	fire.ignite(house)
	var left: float = fire._burning[house].time
	fire.fight(house, 0.1)
	fire.step(1.0)
	check_near(left - fire._burning[house].time, 0.5, 0.01, "while fought, it burns at half speed")
	fire.step(2.0)
	check(fire.fight(house, fire.effort_to_put_out(house)), "enough effort puts it out")
	check(not fire.is_burning(house), "and it stays out")


func test_nobody_fights_another_village_s_fire() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var other := Settlement.new()
	other.terrain = w.terrain
	other.set_physics_process(false)
	add(other)
	other.build_storehouse(Vector3(30, 5, 30))
	var theirs := other.build_house(Vector3(10, 5, 0))
	var mine := _person(s, Vector3(0, 5, 0), "Onlooker")
	await tree.process_frame
	fire.ignite(theirs)
	s.fight_fires()
	check(not mine.is_fighting_fire(), "the neighbours' house is the neighbours' problem")


func test_followers_sent_somewhere_are_not_drafted() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	var sent := _person(s, Vector3(0, 5, 0), "Sent")
	await tree.process_frame
	sent.order_move(Vector3(-30, 5, 20))
	var ordered := sent._dest
	fire.ignite(house)
	s.fight_fires()
	check(not sent.is_fighting_fire() and sent._dest == ordered, "the god's orders come first")
