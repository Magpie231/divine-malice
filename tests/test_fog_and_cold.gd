extends TestCase
## Fog that hides the god's work, and cold snaps that freeze the island.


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
			terrain.heights[j * 65 + i] = clampf((50.0 - p.length()) * 0.5, -10.0, 5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	add(settlement)
	settlement.set_physics_process(false)
	settlement.build_storehouse(Vector3(0, 5, 0))
	var fire := FireSystem.new()
	add(fire)
	fire.set_physics_process(false)
	fire._rng.seed = 11
	var weather := Weather.new()
	weather.natural = false
	weather.terrain = terrain
	weather.fire = fire
	add(weather)
	weather.set_physics_process(false)  # After it's ready, or it switches itself back on.
	weather._rng.seed = 5
	_set_wind(weather, Vector2.ZERO)
	return {"terrain": terrain, "settlement": settlement, "fire": fire, "weather": weather}


func _set_wind(weather: Weather, w: Vector2) -> void:
	weather._base_wind = w
	weather._wind_target = w
	weather._wind_timer = 1.0e9
	weather.wind = w


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(weather: Weather, seconds: float, dt := 0.25) -> void:
	var t := 0.0
	while t < seconds:
		weather.step(dt)
		t += dt


func test_fog_rolls_in_and_lifts() -> void:
	var w := _world()
	var weather: Weather = w.weather
	await tree.process_frame
	weather.fog_bank(30.0)
	_run(weather, Balance.FOG_ROLL_TIME + 1.0)
	check_near(weather.fog, 1.0, 0.01, "the fog thickens")
	check(weather.describe(Vector3.ZERO).contains("Fog"), "and the sky says so")
	_run(weather, 30.0 + Balance.FOG_ROLL_TIME)
	check_near(weather.fog, 0.0, 0.01, "and lifts when its time is up")


func test_wind_blows_natural_fog_away_but_not_the_gods() -> void:
	var w := _world()
	var weather: Weather = w.weather
	await tree.process_frame
	weather.fog_bank(100.0, true)
	_set_wind(weather, Vector2(Balance.FOG_CLEAR_WIND + 2.0, 0.0))
	_run(weather, Balance.FOG_ROLL_TIME + 1.0)
	check(weather.fog < 0.2, "a strong wind blows a natural fog away (%.2f)" % weather.fog)
	weather.fog_bank(100.0)
	_run(weather, Balance.FOG_ROLL_TIME + 1.0)
	check_near(weather.fog, 1.0, 0.01, "but the god's fog holds in any wind")


func test_fog_hides_a_terror_from_those_further_off() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var near := _person(s, Vector3(4, 5, 0), "Near")
	var far := _person(s, Vector3(20, 5, 0), "Far")
	await tree.process_frame
	weather.fog = 1.0
	s.terrify(Vector3(0, 5, 0), 0.5, 30.0)
	check(near.fear > 0.0, "someone close by still sees it")
	check_near(far.fear, 0.0, 0.001, "someone 20 m off in the fog doesn't")
	weather.fog = 0.0
	s.terrify(Vector3(0, 5, 0), 0.5, 30.0)
	check(far.fear > 0.0, "in clear weather they do")


func test_fog_dulls_awe() -> void:
	var w := _world()
	var player: Settlement = w.settlement
	var weather: Weather = w.weather
	Settlement.player = player
	var rival := Settlement.new()
	rival.good = true
	rival.terrain = w.terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(10, 5, 10))
	var a := _person(rival, Vector3(10, 5, 14), "A")
	a.hope = 0.0  # Hope blunts awe too; keep it out of this.
	await tree.process_frame
	rival.terrify(a.global_position, 0.5, 5.0, true)
	var clear := rival.awe
	a.fear = 0.0
	a.hope = 0.0
	rival.awe = 0.0
	weather.fog = 1.0
	rival.terrify(a.global_position, 0.5, 5.0, true)
	check(clear > 0.0, "a terror at their feet builds awe")
	check_near(rival.awe, clear * (1.0 - Balance.FOG_AWE_CUT), 0.0001, "less of it in fog (%.4f, clear %.4f)" % [rival.awe, clear])


func test_a_cold_snap_frosts_fields_and_damps_fire() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var fire: FireSystem = w.fire
	var field := s.build_field(Vector3(15, 5, 15))
	await tree.process_frame
	weather.cold_snap(60.0)
	_run(weather, Balance.COLD_SET_TIME + 1.0)
	check(weather.is_freezing(), "the cold bites")
	check(weather.describe(Vector3.ZERO).contains("Frost"), "and the sky says so")
	check(field.frosted and is_equal_approx(field.yield_factor(), Balance.COLD_FIELD_YIELD), "the field is frosted, and its harvest poor")
	check_near(fire.chill, 1.0, 0.01, "fire is damped")
	weather.heatwave()
	_run(weather, Balance.COLD_SET_TIME + 1.0)
	check(not weather.is_freezing() and weather.is_heatwave(), "a heatwave drives the cold out")
	check(not field.frosted, "and the frost off the field")


func test_snow_waters_nothing() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var field := s.build_field(Vector3(15, 5, 15))
	await tree.process_frame
	field.moisture = 0.3
	weather.moisture = 0.3  # So the field only drifts towards where it is.
	weather._climate = 0.3
	weather.cold = 1.0
	weather._cold_time = 1000.0
	var cloud := weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(15, 0, 15), 14.0)
	_run(weather, 5.0)
	check(cloud._snowing, "the rain cloud snows")
	check(field.moisture <= 0.301, "and the snow waters nothing (%.2f)" % field.moisture)


func test_the_frail_die_of_cold_unless_kept_warm() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var fire: FireSystem = w.fire
	var house := s.build_house(Vector3(-20, 5, 10))
	var elder := _person(s, Vector3(-10, 5, -10), "Elder")
	elder.age = Balance.ELDER_AGE + 10.0
	var warm := _person(s, Vector3(20, 5, -10), "Warm")
	warm.age = Balance.ELDER_AGE + 10.0
	var young := _person(s, Vector3(-12, 5, -12), "Young")
	young.age = Balance.CHILD_GROWTH_TIME + 100.0
	young.home = house
	house.residents.append(young)
	var stray := _person(s, Vector3(-14, 5, -12), "Stray")
	stray.age = Balance.CHILD_GROWTH_TIME + 100.0
	stray.home = null
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(24, 5, -10)
	add(tree_prop)
	await tree.process_frame
	fire.ignite(tree_prop)
	weather.cold = 1.0
	weather._cold_time = 1000.0
	check(s.freeze(0.0) == 0, "nobody dies in no time")
	s.freeze(10000.0)  # Long enough to be certain.
	check(not elder.is_alive(), "an elder out in the frost dies of cold")
	check(not stray.is_alive(), "and so does someone with no roof")
	check(warm.is_alive(), "an elder by a fire keeps warm")
	check(young.is_alive(), "the young with a roof get by")


func test_frozen_shallows_and_hungry_cold() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var house := s.build_house(Vector3(-20, 5, 10))
	var fisher := _person(s, Vector3(0, 5, -40), "Fisher", Jobs.Job.FISHER)
	var idle := _person(s, Vector3(5, 5, 5), "Idle")
	idle.home = house
	house.residents.append(idle)
	await tree.process_frame
	weather.cold = 1.0
	weather._cold_time = 1000.0
	fisher._finish_work()
	check(fisher.carrying == "", "a fisher brings back nothing from the frozen shallows")
	check(idle._caught_in_rain(), "the idle huddle at home in the frost")
	idle.hunger = 0.0
	s._feed(idle, 1.0)
	check_near(idle.hunger, Balance.COLD_HUNGER / Balance.MEAL_INTERVAL, 0.0001, "and the cold makes everyone hungrier")


func test_fog_and_cold_snap_miracles() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var weather: Weather = w.weather
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 200.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.FOG))
	caster.cast(Vector3(5, 5, 5))
	check(weather._fog_time > 0.0 and not weather._fog_natural, "Fog brings the god's fog")
	check_near(settlement.belief, 200.0 - Balance.FOG_COST, 0.01, "for its price")
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.COLD_SNAP))
	caster.cast(Vector3(5, 5, 5))
	check(weather._cold_time > 0.0, "Cold Snap brings the frost")
	check(MiracleCaster.key_label(MiracleDefs.BAR.find(MiracleDefs.Kind.FOG)) == "[", "Fog is on the [ key")
	check(MiracleCaster.key_label(MiracleDefs.BAR.find(MiracleDefs.Kind.COLD_SNAP)) == "]", "Cold Snap on ]")
