extends TestCase
## Day and night: the sun's arc, the light, the god's hand dragging the sky,
## and villagers going to bed and getting up again.


func _sky(hour := 12.0) -> DayNight:
	var sky := DayNight.new()
	sky.clock = hour / 24.0
	add(sky)
	sky.set_process(false)
	return sky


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
	settlement.build_storehouse(Vector3(-30, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.set_physics_process(false)
	v._sleep_offset = 0.0
	return v


func _live(settlement: Settlement, seconds: float, step := 0.5) -> void:
	var t := 0.0
	while t < seconds:
		settlement.simulate_life(step)
		for villager in settlement.villagers.duplicate():
			if is_instance_valid(villager) and villager.is_alive() and not villager.is_held:
				villager.tick(step)
		t += step


func test_night_is_a_quarter_of_the_day_around_midnight() -> void:
	var sky := _sky()
	var nights := 0
	var samples := 960
	for k: int in samples:
		sky.clock = float(k) / samples
		if sky.is_night():
			nights += 1
	check_near(float(nights) / samples, Balance.NIGHT_SHARE, 0.02, "night is a quarter of the day")
	sky.clock = 0.0
	check(sky.is_night(), "midnight is night")
	sky.clock = 0.5
	check(not sky.is_night(), "noon is day")
	check(sky.sun_direction().y > 0.8, "the noon sun is high (%.2f)" % sky.sun_direction().y)
	check(sky.sun_direction().z > 0.0, "the noon sun is in the south (+z)")
	sky.clock = 6.0 / 24.0
	check(sky.sun_direction().x > 0.3, "the morning sun is in the east")
	sky.clock = 0.0
	check(sky.moon_direction().y > 0.8, "the moon rides high at midnight")
	check_near(sky.daylight(), 0.0, 0.01, "midnight is dark")


func test_the_sun_lights_the_day_and_the_moon_the_night() -> void:
	var sky := _sky(12.0)
	var noon := sky.light_now()
	check(float(noon[0]) > 0.9, "the noon sun is bright")
	check(float(noon[2]) < 0.01, "no moonlight at noon")
	sky.clock = 0.0
	var midnight := sky.light_now()
	check(float(midnight[0]) == 0.0, "no sun at midnight")
	check(float(midnight[2]) > 0.2, "the moon lights the night")
	check(sky.light_direction().is_equal_approx(sky.moon_direction()), "the moon casts the night's shadows")
	sky.clock = 20.5 / 24.0
	check(sky.dusk() > 0.3, "the sky is warm at sunset")
	check(sky.describe() == "Day 1, evening", "the HUD names the time (%s)" % sky.describe())


func test_the_hand_drags_the_sky_round() -> void:
	var sky := _sky(12.0)
	sky.begin_drag(sky.sun_direction())
	# Move the hand to where the sun will be at three in the afternoon.
	for h: float in [13.0, 14.0, 15.0]:
		sky.drag_to(sky.sky_direction(DayNight.hour_angle(h)), 0.1)
	check_near(sky.hour(), 15.0, 0.05, "the sun follows the hand to the afternoon")
	check(sky.dragging, "the sky stays held")
	var before := sky.clock
	sky.step(60.0)
	check(sky.clock == before, "the clock waits while the god holds the sky")
	# Drag it on round past sunset into the night, in steps.
	for h: float in [16.5, 18.0, 19.5, 21.0, 22.5, 23.0]:
		sky.drag_to(sky.sky_direction(DayNight.hour_angle(h)), 0.1)
	check_near(sky.hour(), 23.0, 0.05, "the hand drags the day into night")
	check(sky.is_night(), "it's night now")
	sky.end_drag()
	check(not sky.dragging, "let go")
	sky.step(Balance.DAY_LENGTH / 48.0)
	check_near(sky.hour(), 23.5, 0.05, "time runs on from where the god left it")
	# And backwards, which never runs the clock below the start.
	sky.clock = 0.01
	sky.begin_drag(sky.sun_direction())
	sky.drag_to(sky.sky_direction(DayNight.hour_angle(sky.hour() - 1.5)), 0.1)
	check(sky.clock >= 0.0, "the clock never runs back past the start")
	sky.end_drag()


func test_villagers_sleep_at_home_or_by_the_store_and_get_up() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(10, 5, 10))
	house.capacity = 2  # No room for anyone else.
	var sleeper := _person(settlement, Vector3(0, 5, 0), "Ayo", 1)
	var partner := _person(settlement, Vector3(2, 5, 0), "Kwame")
	settlement.assign_homes()
	check(sleeper.home == house and partner.home == house, "the couple has a home")
	var rough := _person(settlement, Vector3(-10, 5, 5), "Nobody Home")
	rough.home = null
	house.residents.erase(rough)
	var soldier := _person(settlement, Vector3(5, 5, -5), "Watch")
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(5, 5, -5))
	var sky := _sky(21.5)
	_live(settlement, 40.0)
	check(sleeper.is_asleep() and sleeper.indoors, "a villager with a home sleeps inside it")
	check(not sleeper.visible, "and can't be seen")
	check(rough.is_asleep() and not rough.indoors, "a homeless villager sleeps outside")
	check(rough.global_position.distance_to(Vector3(-30, 5, 0)) < 10.0, "curled up by the store")
	check(not soldier.is_asleep(), "soldiers keep watch")
	var hunger := sleeper.hunger
	_live(settlement, 20.0)
	check(sleeper.hunger == hunger, "nobody gets hungry asleep")
	check(house.occupied(), "the house has someone in it")
	sky.light_lamps()
	check(house.lamp > 0.5, "the lamp is lit with someone asleep inside after dark")
	check(house._lamp_light.visible, "light shows from inside")
	sky.clock = 4.5 / 24.0  # Morning.
	_live(settlement, 2.0)
	check(not sleeper.is_asleep() and sleeper.visible and not sleeper.indoors, "morning gets them up")
	check(not rough.is_asleep(), "the homeless get up too")
	sky.light_lamps()
	check(house.lamp == 0.0, "the lamp goes out by day")


func test_a_fire_wakes_the_house_and_the_undead_never_sleep() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(10, 5, 10))
	var sleeper := _person(settlement, Vector3(8, 5, 14), "Ayo", 1)
	settlement.assign_homes()
	var dead := _person(settlement, Vector3(0, 5, -8), "Still Working")
	dead.undead = true
	dead.undead_time = 999.0
	var _sky_now := _sky(23.0)
	var fire := FireSystem.new()
	add(fire)
	fire.set_physics_process(false)
	_live(settlement, 20.0)
	check(sleeper.indoors, "asleep at home")
	check(not dead.is_asleep(), "the undead don't sleep")
	fire.ignite(house)
	_live(settlement, 2.0)
	check(not sleeper.indoors, "a burning house wakes its sleepers")
	check(sleeper.is_alive(), "and they get out alive")


func test_couples_make_children_at_night_without_leaving_bed() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(10, 5, 10))
	var woman := _person(settlement, Vector3(8, 5, 14), "Ayo", 1)
	var man := _person(settlement, Vector3(9, 5, 14), "Kwame")
	settlement.assign_homes()
	settlement.stock["food"] = 200
	var sky := _sky(23.0)
	_live(settlement, 20.0)
	check(woman.indoors and man.indoors, "both in bed")
	check(woman.can_tryst() and man.can_tryst(), "a couple in bed can make a child")
	var day_rate := 0.0
	var night_rate := settlement.birth_rate(house)
	sky.clock = 0.5
	day_rate = settlement.birth_rate(house)
	check_near(night_rate, day_rate * Balance.NIGHT_BIRTHS, 0.001, "children come more often at night")
	sky.clock = 23.0 / 24.0
	check(settlement.start_tryst(house), "the couple starts on a child from bed")
	_live(settlement, Balance.TRYST_TIME + 2.0)
	check(house.tryst.is_empty(), "and finishes")
	check(settlement.child_count() == 1, "a child arrives")
	_live(settlement, 10.0)
	check(woman.indoors and man.indoors, "and back to sleep they go")


func test_the_clock_survives_a_save() -> void:
	var sky := _sky(19.25)
	sky.clock += 3.0
	var data := sky.capture()
	var other := _sky(8.0)
	other.restore(data)
	check_near(other.hour(), 19.25, 0.001, "the hour is restored")
	check(other.day() == 4, "and the day")


func test_a_house_model_shows_one_variant_where_it_stands() -> void:
	var looks: Array[Node3D] = []
	for _n: int in 2:
		var visual := Node3D.new()
		for k: int in 3:
			var v := Node3D.new()
			v.name = "variant_%d" % k
			visual.add_child(v)
		add(visual)
		House.pick_variant(visual, Vector3(12.0, 5.0, -30.0))
		looks.append(visual)
	var shown: Array[int] = []
	for visual in looks:
		var count := 0
		for k: int in 3:
			if (visual.get_child(k) as Node3D).visible:
				count += 1
				shown.append(k)
		check(count == 1, "exactly one look shows")
	check(shown.size() == 2 and shown[0] == shown[1], "the same spot always gets the same look")


func _drag(sky: DayNight, hours: float) -> void:
	sky.begin_drag(sky.sun_direction())
	var steps := ceili(absf(hours))
	var start := sky.hour()
	for k: int in steps:
		sky.drag_to(sky.sky_direction(DayNight.hour_angle(start + hours * (k + 1) / steps)), 0.1)
	sky.end_drag()


func test_moving_the_sky_costs_belief_and_terrifies_and_awes() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	Settlement.player = settlement
	settlement.belief = 10.0
	var awake := _person(settlement, Vector3(0, 5, 0), "Ayo", 1)
	var rival := Settlement.new()
	rival.terrain = w.terrain
	rival.good = true
	rival.set_physics_process(false)
	add(rival)
	var saint := rival.spawn_villager(Vector3(40, 5, 40), Jobs.Job.NONE, "Saint")
	saint.set_physics_process(false)
	var sky := _sky(12.0)
	_drag(sky, 3.0)
	check_near(settlement.belief, 10.0 - 3.0 * Balance.SKY_BELIEF_PER_HOUR, 0.01, "each hour of sky costs belief")
	check_near(sky.hour(), 15.0, 0.05, "the sky moved three hours")
	var first := awake.fear
	check(first > 0.1, "the god's own people are terrified (%.2f)" % first)
	check(rival.awe > 0.0, "the good village is awed")
	check(saint.fear > 0.0, "and frightened")
	_drag(sky, 3.0)
	check_near(sky.hour(), 17.0, 0.05, "the sky slips once the belief runs out")
	check(settlement.belief < Balance.SKY_BELIEF_PER_HOUR, "belief spent")
	check(awake.fear - first < first, "the second time frightens them less")
	sky.jaded = 0.0
	settlement.belief = 100.0
	awake.fear = 0.0
	awake.indoors = true
	_drag(sky, 2.0)
	check(awake.fear == 0.0, "those indoors don't see it")
	awake.indoors = false
