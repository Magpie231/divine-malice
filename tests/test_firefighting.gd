extends TestCase
## Followers fighting fires in their village's buildings: buckets from a
## well or the shore put a building out, beating only holds it back.


## Flat ground at 5 m, 96 m across (or [param half] metres each way; off
## the edge is sea). With [param sea], the sea comes in from the east
## beyond x = 30.
func _world(sea := false, half := 48) -> Dictionary:
	var terrain := Terrain.new()
	var n := half + 1
	terrain.cells = half
	terrain.cell_size = 2.0
	terrain.verts_per_side = n
	terrain.half_extent = float(half)
	terrain.heights.resize(n * n)
	for j: int in n:
		for i: int in n:
			terrain.heights[j * n + i] = -6.0 if sea and i * 2.0 - half > 30.0 else 5.0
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


func test_followers_put_out_a_house_fire_with_water_from_a_well() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	s.build_well(Vector3(0, 5, 14))
	var people: Array[Villager] = []
	for k: int in 6:
		people.append(_person(s, Vector3(0, 5, -6 + k * 3), "Helper%d" % k))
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
	check(people[0]._fire_phase == Villager.FirePhase.TO_WATER, "they run for water first")
	var carried := false
	var t := 0.0
	while t < 60.0 and fire.is_burning(house):
		_run(s, fire, 0.5)
		t += 0.5
		for v in people:
			if v._model and v._model._carry.has("water") and v._model._carry["water"].visible:
				carried = true
	check(carried, "they carry buckets of water to it")
	check(is_instance_valid(house) and not house.is_queued_for_deletion() and not fire.is_burning(house), "they put it out before it burns down")
	var structure := Structure.of(house)
	check(structure.burnt > 0.0 and structure.burnt < 0.6, "it is scarred but standing (%.2f burned)" % structure.burnt)
	_run(s, fire, 0.5)  # A moment for the others to see it's out.
	var still := 0
	for v in people:
		if v.is_alive() and v.is_fighting_fire():
			still += 1
	check(still == 0, "and go back to what they were doing")


func test_the_shore_will_do_if_there_is_no_well() -> void:
	var w := _world(true, 128)
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(18, 5, 0))
	var shore := s.water_for(house, Vector3(0, 5, 0))
	check(shore != Vector3.INF, "the sea is in reach")
	check(shore.x > 24.0 and shore.x <= 31.0, "they draw at the water's edge (x %.1f)" % shore.x)
	var inland := s.build_house(Vector3(-50, 5, 0))
	check(s.water_for(inland, Vector3(0, 5, 0)) == Vector3.INF, "far from the sea and any well, there is no water")
	var well := s.build_well(Vector3(-42, 5, 10))
	var drawn := s.water_for(inland, Vector3(-50, 5, 20))
	check(drawn.distance_to(well.global_position) < 3.0, "a well near the fire is used")


func test_beating_only_holds_a_house_fire_back() -> void:
	var w := _world(false, 128)
	var s: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(10, 5, 0))
	var people: Array[Villager] = []
	for k: int in 4:
		people.append(_person(s, Vector3(0, 5, -6 + k * 4), "Beater%d" % k))
	await tree.process_frame
	fire.ignite(house)
	s.fight_fires()
	check(people[0]._fire_phase == Villager.FirePhase.BEATING, "with no water near, they beat at it")
	_run(s, fire, house.burn_duration())
	check(fire.is_burning(house), "beating keeps it burning longer than its time")
	_run(s, fire, house.burn_duration() + 5.0)
	check(not fire.is_burning(house) and (not is_instance_valid(house) or house.is_queued_for_deletion()), "but it burns down in the end")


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
	check(not fire.fight(house, fire.effort_to_put_out(house) * 2.0), "no amount of beating puts out a house")
	check(fire.is_burning(house), "it is still burning")
	fire.ignite(field)
	check(fire.fight(field, fire.effort_to_put_out(field)), "a field can be beaten out")
	check(not fire.is_burning(field), "and it stays out")
	check(fire.douse(house, fire.water_to_put_out(house)), "enough water puts out a house")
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
