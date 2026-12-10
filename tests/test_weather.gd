extends TestCase
## Wind, clouds, rain, storms, drought, and the weather miracles.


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
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	fire._rng.seed = 11
	add(fire)
	var weather := Weather.new()
	weather.natural = false
	weather.terrain = terrain
	weather.fire = fire
	weather.set_physics_process(false)
	add(weather)
	weather._rng.seed = 5
	_set_wind(weather, Vector2.ZERO)
	return {"terrain": terrain, "settlement": settlement, "fire": fire, "weather": weather}


## Pins the natural wind (it would otherwise wander).
func _set_wind(weather: Weather, w: Vector2) -> void:
	weather._base_wind = w
	weather._wind_target = w
	weather._wind_timer = 1.0e9
	weather.wind = w


func _fed(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	return v


func _tree_at(p: Vector3) -> TreeProp:
	var tree_prop := TreeProp.new()
	tree_prop.position = p
	add(tree_prop)
	return tree_prop


func _run(weather: Weather, fire: FireSystem, seconds: float, dt := 0.25) -> void:
	var t := 0.0
	while t < seconds:
		weather.step(dt)
		fire.step(dt)
		t += dt


func test_clouds_drift_on_the_wind_and_blow_away() -> void:
	var w := _world()
	var weather: Weather = w.weather
	_set_wind(weather, Vector2(6.0, 0.0))
	var cloud := weather.spawn_cloud(Cloud.Kind.PLAIN, Vector3(-20, 0, 0))
	await tree.process_frame
	check_near(cloud.global_position.y, Cloud.ALTITUDE, 0.01, "clouds float at their altitude")
	# The awaited frame may already have let the weather drift it a little.
	var start_x := cloud.global_position.x
	weather.step(10.0)
	check_near(cloud.global_position.x - start_x, 60.0, 0.5, "and drift downwind")
	for _k: int in 20:
		weather.step(1.0)
	check(not is_instance_valid(cloud) or cloud.is_queued_for_deletion(), "until they leave the island behind")
	check(weather.clouds.is_empty(), "and are forgotten")


func test_weather_drives_the_fire() -> void:
	var w := _world()
	var weather: Weather = w.weather
	var fire: FireSystem = w.fire
	_set_wind(weather, Vector2(-4.0, 3.0))
	weather.step(0.1)
	check(fire.wind == weather.wind, "the fire feels the weather's wind")
	weather.heatwave()
	weather.step(0.1)
	check(weather.dryness >= 0.6 and fire.dryness == weather.dryness, "and its dryness in a heatwave")


func test_rain_puts_fires_out() -> void:
	var w := _world()
	var weather: Weather = w.weather
	var fire: FireSystem = w.fire
	var trees: Array[TreeProp] = []
	for k: int in 6:
		trees.append(_tree_at(Vector3(-10 + k * 4.0, 5, 20)))
	await tree.process_frame
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 20), 18.0)
	check(weather.rain_at(Vector3(0, 5, 20)) > 0.5, "it is raining under the cloud")
	check(weather.rain_at(Vector3(0, 5, -30)) == 0.0, "and not elsewhere")
	fire.ignite(trees[0])
	_run(weather, fire, 60.0)
	var charred := 0
	for t in trees:
		if t.charred:
			charred += 1
	check(fire.burning_count() == 0, "the fire is out")
	check(charred <= 1, "before it could spread (%d burned)" % charred)


func test_storm_clouds_throw_lightning() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var weather: Weather = w.weather
	var witness := _fed(settlement, Vector3(-30, 5, -10), "Peg")
	await tree.process_frame
	weather.spawn_cloud(Cloud.Kind.STORM, Vector3(-20, 0, -10), 14.0)
	check(weather.storm_at(Vector3(-20, 5, -10)), "there is a storm overhead")
	_run(weather, w.fire, 20.0)
	check(witness.fear > 0.1, "its lightning frightens the people below (%.2f)" % witness.fear)


func test_rain_clouds_run_dry() -> void:
	var w := _world()
	var weather: Weather = w.weather
	var cloud := weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0))
	await tree.process_frame
	check(cloud.is_raining(), "a rain cloud rains")
	var moisture := weather.moisture
	weather.step(30.0)
	check(weather.moisture > moisture, "and wets the island")
	for _k: int in 10:
		weather.step(10.0)
	check(not cloud.is_raining() and cloud.kind == Cloud.Kind.PLAIN, "until it runs dry")


func test_fields_need_water() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var weather: Weather = w.weather
	var wet := settlement.build_field(Vector3(-20, 5, 15))
	var dry := settlement.build_field(Vector3(20, 5, -15))
	await tree.process_frame
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(-20, 0, 15), 16.0)
	for _k: int in 30:
		weather.step(1.0)
	check(wet.moisture > 0.8, "a field in the rain is soaked (%.2f)" % wet.moisture)
	check_near(dry.moisture, Balance.MOISTURE_BASE, 0.05, "one out of it follows the climate")
	check(wet.yield_factor() > 1.0, "and a soaked field harvests more (%.2f)" % wet.yield_factor())
	var soaked := wet.moisture
	weather.heatwave(1000.0)
	for _k: int in 60:
		weather.step(1.0)
	check(dry.moisture < 0.25, "in a heatwave a field is parched (%.2f)" % dry.moisture)
	check(wet.moisture < soaked, "even the soaked one dries (%.2f)" % wet.moisture)
	check(dry.yield_factor() < 0.6, "and the harvest suffers (%.2f)" % dry.yield_factor())
	check(weather.target_cloud_count() <= 1, "a heatwave clears the sky")


func test_the_hand_drags_clouds() -> void:
	var w := _world()
	var weather: Weather = w.weather
	var cloud := weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0))
	await tree.process_frame
	check(cloud.can_grab(), "a cloud can be grabbed")
	cloud.grab()
	cloud.follow(Vector3(25, 12, -10))
	check_near(cloud.global_position.y, Cloud.ALTITUDE, 0.01, "dragged, it stays in the sky")
	check_near(cloud.global_position.x, 25.0, 0.01, "under the hand")
	_set_wind(weather, Vector2(10, 0))
	weather.step(5.0)
	check_near(cloud.global_position.x, 25.0, 0.01, "the wind can't take it from the hand")
	_set_wind(weather, Vector2.ZERO)
	cloud.release(Vector3(0, 0, 20))
	weather.step(1.0)
	check(cloud.global_position.z > -5.0, "flicked, it sails off the way it was thrown")


func test_a_gale_blows_people_over() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var weather: Weather = w.weather
	var people: Array[Villager] = []
	for k: int in 10:
		var v := _fed(settlement, Vector3(-20 + k * 4.0, 5, 10), "V%d" % k)
		v.set_physics_process(false)
		people.append(v)
	await tree.process_frame
	_set_wind(weather, Vector2(36.0, 0.0))
	check(weather.is_gale(), "this is a gale")
	weather.step(0.5)
	var knocked := 0
	for _k: int in 20:
		weather.step(0.5)
	for v in people:
		if v.state == Villager.State.AIRBORNE:
			knocked += 1
	check(knocked >= 1, "people are blown off their feet (%d of 10)" % knocked)


func test_the_wind_carries_thrown_things() -> void:
	var w := _world()
	var weather: Weather = w.weather
	weather.set_physics_process(false)
	_set_wind(weather, Vector2(30.0, 0.0))
	var rock := Boulder.new()
	rock.radius = 0.8
	rock.position = Vector3(-10, 40, -20)
	add(rock)
	await physics_frames(2)
	rock.grab()
	rock.release(Vector3.ZERO)
	await physics_frames(150)
	check(rock.global_position.x > -6.0, "a dropped rock is blown downwind (x %.1f)" % rock.global_position.x)


func test_weather_miracles() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var weather: Weather = w.weather
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 200.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.RAIN))
	var rain = caster.cast(Vector3(10, 5, 10))
	check(rain is Cloud and rain.kind == Cloud.Kind.RAIN, "Rain makes a rain cloud")
	check_near(settlement.belief, 200.0 - Balance.RAIN_COST, 0.01, "for its price")
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.STORM))
	var storm = caster.cast(Vector3(-15, 5, -15))
	check(storm is Cloud and storm.kind == Cloud.Kind.STORM, "Storm makes a storm cloud")
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.LIGHTNING))
	var before := settlement.belief
	caster.cast(Vector3(-15, 5, -15))
	check_near(settlement.belief, before, 0.01, "lightning under a storm is free")
	caster.cast(Vector3(25, 5, 25))
	check_near(settlement.belief, before - Balance.LIGHTNING_COST, 0.01, "but not under a clear sky")
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.WIND))
	check(caster.cast(Vector3.ZERO) == null, "wind needs a drag, not a click")
	check(not caster.cast_wind(Vector3(0, 5, 0), Vector3(1, 5, 0)), "a tiny drag does nothing")
	check(caster.cast_wind(Vector3(0, 5, 0), Vector3(0, 5, 40)), "a long drag summons a wind")
	weather.step(0.5)
	check(weather.wind.y > Balance.GUST_MIN and absf(weather.wind.x) < 1.0, "blowing the way it was dragged (%s)" % weather.wind)
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.HEATWAVE))
	caster.cast(Vector3(5, 5, 5))
	check(weather.is_heatwave(), "Heatwave brings the heat")


# --- Review regressions ---------------------------------------------------

func test_wind_does_not_roll_things_on_the_ground() -> void:
	var w := _world()
	var weather: Weather = w.weather
	_set_wind(weather, Vector2(8.0, 0.0))
	var boulder := Boulder.new()
	boulder.position = Vector3(-10, 6.5, -10)
	add(boulder)
	await tree.process_frame
	boulder.release(Vector3.ZERO)
	var start := Vector3(-10, 0, -10)
	await physics_frames(240)
	var moved := Vector2(boulder.global_position.x - start.x, boulder.global_position.z - start.z).length()
	check(moved < 3.0, "a boulder lying on the ground stays put in a stiff wind (moved %.1f m)" % moved)


func test_a_gale_does_not_bowl_people_over() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var a := _fed(settlement, Vector3(-5, 5, 0), "Blown")
	var b := _fed(settlement, Vector3(-3, 5, 0), "Standing")
	await tree.process_frame
	a.knock(Vector3(5, 3, 0), true)
	a._last_speed = Balance.CRUSH_SPEED + 4.0
	a._on_body_entered(b)
	check(b.is_alive(), "someone blown over by the wind doesn't kill whoever they tumble into")
	a.grab()
	a.release(Vector3(20, 3, 0))
	a._last_speed = Balance.CRUSH_SPEED + 4.0
	a._on_body_entered(b)
	check(not b.is_alive(), "but thrown by the god, they do")


func test_new_clouds_at_the_edge_are_not_blown_away() -> void:
	var w := _world()
	var weather: Weather = w.weather
	_set_wind(weather, Vector2(6.0, 0.0))
	var edge := weather.terrain.half_extent + 100.0
	var incoming := weather.spawn_cloud(Cloud.Kind.PLAIN, Vector3(-edge, 0, 0))
	var outgoing := weather.spawn_cloud(Cloud.Kind.PLAIN, Vector3(edge, 0, 0))
	check(not weather._blown_away(incoming), "a cloud coming in from upwind is kept")
	check(weather._blown_away(outgoing), "a cloud leaving downwind is removed")


func test_ordinary_weather_gives_an_ordinary_harvest() -> void:
	var field := Field.new()
	field.moisture = Balance.MOISTURE_BASE
	check_near(field.yield_factor(), 1.0, 0.001, "at the usual moisture a field yields in full")
	field.moisture = 0.0
	check_near(field.yield_factor(), Balance.FIELD_YIELD_DRY, 0.001, "parched, a quarter")
	field.moisture = 1.0
	check_near(field.yield_factor(), Balance.FIELD_YIELD_WET, 0.001, "soaked, a little more")
	field.free()


func test_a_storm_overhead_is_frightening() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var under := s.spawn_villager(Vector3(-10, 5, 0), Jobs.Job.NONE, "Under")
	var away := s.spawn_villager(Vector3(25, 5, 20), Jobs.Job.NONE, "Away")
	for v in [under, away]:
		v.hunger = -1000.0
		v.set_physics_process(false)
	await tree.process_frame
	weather.set_physics_process(false)
	weather.spawn_cloud(Cloud.Kind.STORM, Vector3(-10, 0, 0), 12.0)
	for _k: int in 40:
		weather._storm_dread(0.5)
	check(under.fear > 0.15, "twenty seconds under a storm is frightening (%.2f)" % under.fear)
	check(away.fear == 0.0, "out from under it, nobody minds")


func test_the_idle_shelter_from_the_rain() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var weather: Weather = w.weather
	var house := s.build_house(Vector3(20, 5, -15))
	var wet := s.spawn_villager(Vector3(-12, 5, 2), Jobs.Job.NONE, "Wet")
	var dry := s.spawn_villager(Vector3(-12, 5, 30), Jobs.Job.NONE, "Dry")
	await tree.process_frame
	for v in [wet, dry]:
		v.hunger = -1000.0
		v.set_physics_process(false)
		v.home = house
		house.residents.append(v)
	weather.set_physics_process(false)
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(-12, 0, 0), 14.0)
	check(weather.rain_at(wet.global_position) >= Balance.SHELTER_RAIN, "it is pouring on one of them")
	var start := wet._flat(wet.global_position, house.door_point())
	weather._soak()
	for v in [wet, dry]:
		v._wandering = false  # A physics frame may have started a stroll.
		v._timer = 0.0
		v._tick_idle(0.1)
	check(wet._sheltering and wet._wandering, "with nothing to do, they head home")
	check(not dry._sheltering, "someone in the dry carries on idling")
	for _k: int in 200:
		wet._tick_idle(0.1)
	var now := wet._flat(wet.global_position, house.door_point())
	check(now < start - 10.0, "and hurry towards the door (%.1f m to %.1f m)" % [start, now])


func test_missionaries_and_soldiers_stay_out_in_the_rain() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var house := s.build_house(Vector3(20, 5, -15))
	var preacher := s.spawn_villager(Vector3(-12, 5, 2), Jobs.Job.NONE, "Preacher")
	var guard := s.spawn_villager(Vector3(-10, 5, 2), Jobs.Job.NONE, "Guard")
	var idler := s.spawn_villager(Vector3(-14, 5, 2), Jobs.Job.NONE, "Idler")
	await tree.process_frame
	for v in [preacher, guard, idler]:
		v.set_physics_process(false)
		v.home = house
		house.residents.append(v)
		v.rained_on_frame = Engine.get_physics_frames()
	preacher.missionary = true
	guard.job = Jobs.Job.SOLDIER
	check(idler._caught_in_rain(), "the idle run for home")
	check(not preacher._caught_in_rain(), "a missionary keeps preaching in the wet")
	check(not guard._caught_in_rain(), "and a soldier keeps their post")
