extends TestCase
## Shelter: a downpour sends workers home and inside until it has passed,
## so rain costs a village its labour.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-30, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var weather := Weather.new()
	weather.natural = false
	weather.terrain = terrain
	weather.fire = fire
	weather.set_physics_process(false)
	add(weather)
	weather._base_wind = Vector2.ZERO
	weather._wind_target = Vector2.ZERO
	weather._wind_timer = 1.0e9
	weather.wind = Vector2.ZERO
	return {"settlement": settlement, "weather": weather}


func _worker(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.WOODCUTTER) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _soak(v: Villager) -> void:
	v.downpour_frame = Engine.get_physics_frames()


func test_a_downpour_marks_those_under_its_heart() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var under := _worker(s, Vector3(0, 5, 0), "Under")
	var edge := _worker(s, Vector3(13, 5, 0), "Edge")
	await tree.process_frame
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0), 15.0)
	weather.step(1.0)
	check(under.in_downpour(), "under the middle of a rain cloud is a downpour")
	check(not edge.in_downpour() and Engine.get_physics_frames() - edge.rained_on_frame <= Weather.RAIN_MEMORY_FRAMES, "its edge is only wet")


func test_workers_go_in_out_of_a_downpour_and_back_out_after() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(0, 5, 10))
	var worker := _worker(s, Vector3(0, 5, 20), "Worker")
	var soldier := _worker(s, Vector3(2, 5, 20), "Guard", Jobs.Job.SOLDIER)
	var pious := _worker(s, Vector3(4, 5, 20), "Pious", Jobs.Job.WORSHIPPER)
	await tree.process_frame
	for v: Villager in [worker, soldier, pious]:
		house.move_in(v)
	check(worker.can_shelter(), "a worker with a roof would go in")
	check(not soldier.can_shelter() and not pious.can_shelter(), "soldiers and worshippers stay at their posts")
	_soak(worker)
	worker.tick(0.1)
	check(worker.state == Villager.State.SHELTERING, "a downpour sends them home")
	var t := 0.0
	while not worker.indoors and t < 20.0:
		_soak(worker)
		worker.tick(0.1)
		t += 0.1
	check(worker.indoors, "and inside (%.1f s)" % t)
	check(worker.describe().contains("out of the rain"), "where they are said to be")
	for _k: int in 50:
		_soak(worker)
		worker.tick(0.1)
	check(worker.indoors, "they stay in while it pours")
	worker.downpour_frame = -1000  # The rain has passed.
	worker.tick(0.1)
	check(worker.indoors, "they don't rush out the moment it stops")
	for _k: int in int(Balance.SHELTER_DRY_TIME * 10.0) + 5:
		worker.tick(0.1)
	check(not worker.indoors and worker.state != Villager.State.SHELTERING, "and come out once it has stopped")


func test_no_shelter_under_a_fallen_roof() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(0, 5, 10))
	var worker := _worker(s, Vector3(0, 5, 20), "Worker")
	await tree.process_frame
	house.move_in(worker)
	Structure.of(house).drop_roof(false)
	_soak(worker)
	check(not worker.can_shelter(), "a house without a roof is no shelter")


func test_a_couple_sheltering_can_make_a_child() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(0, 5, 10))
	var her := s.spawn_villager(Vector3(0, 5, 14), Jobs.Job.NONE, "Her", false, 1)
	var him := s.spawn_villager(Vector3(1, 5, 14), Jobs.Job.NONE, "Him", false, 0)
	await tree.process_frame
	for v: Villager in [her, him]:
		v.set_physics_process(false)
		house.move_in(v)
		v.go_shelter()
		v._go_inside()
	check(her.can_tryst() and him.can_tryst(), "kept in by the rain, a couple has time on their hands")
