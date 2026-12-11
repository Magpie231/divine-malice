extends TestCase
## The environment pass (roadmap 60): woods with undergrowth, rain curtains
## under showers, a daylight fill in the shadows, the sky's haze and high
## cloud, and the weather made visible round the camera.


func _grass_world(map_seed: int) -> Dictionary:
	var terrain := Terrain.new()
	terrain.map_seed = map_seed
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var grass := Grass.new()
	grass.terrain = terrain
	add(grass)
	grass.set_process(false)
	return {"terrain": terrain, "grass": grass}


func test_the_woods_are_a_pattern_over_the_island() -> void:
	var lo := 1.0
	var hi := 0.0
	for k: int in 400:
		var f := Woodland.forest_at(1337, k * 7.3 - 1400.0, k * 3.1 - 600.0)
		check(f >= 0.0 and f <= 1.0, "between open ground and deep wood")
		lo = minf(lo, f)
		hi = maxf(hi, f)
	check(lo == 0.0 and hi >= 0.99, "with open ground and the hearts of woods (%.2f to %.2f)" % [lo, hi])
	check(Woodland.forest_at(1337, 10.0, 20.0) == Woodland.forest_at(1337, 10.0, 20.0), "the same every time for a map")


func test_undergrowth_grows_thick_in_the_woods() -> void:
	# Find a map whose small test island has both wood and open ground.
	var map_seed := 1337
	var best_wood := Vector2.ZERO
	var best_open := Vector2.ZERO
	for s: int in 30:
		var wood := -1.0
		var open := 2.0
		for j: int in 6:
			for i: int in 6:
				var c := Vector2(-40.0 + i * 16.0, -40.0 + j * 16.0)
				var f := Woodland.forest_at(1337 + s, c.x, c.y)
				if f > wood:
					wood = f
					best_wood = c
				if f < open:
					open = f
					best_open = c
		if wood > 0.9 and open < 0.05:
			map_seed = 1337 + s
			break
	var w := _grass_world(map_seed)
	var grass: Grass = w.grass
	await tree.process_frame
	grass.build_all()
	var in_wood: int = grass.clutter_in(Rect2(best_wood - Vector2(8, 8), Vector2(16, 16))).shrubs
	var in_open: int = grass.clutter_in(Rect2(best_open - Vector2(8, 8), Vector2(16, 16))).shrubs
	check(in_wood >= 8, "bushes under the trees (%d)" % in_wood)
	check(in_wood > in_open * 3, "far more than out in the open (%d against %d)" % [in_wood, in_open])
	var mesh := Grass.shrub_mesh()
	check(mesh != null and mesh.get_aabb().size.y > 0.6, "a bush is a good metre tall")


func test_a_shower_hangs_a_curtain_of_rain() -> void:
	var weather := Weather.new()
	weather.natural = false
	weather.set_physics_process(false)
	add(weather)
	var rain := weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0))
	var plain := weather.spawn_cloud(Cloud.Kind.PLAIN, Vector3(60, 0, 0))
	await tree.process_frame
	var curtain := rain.get_node_or_null("RainCurtain") as MeshInstance3D
	check(curtain != null, "a rain cloud trails a curtain of rain")
	check(curtain != null and (curtain.mesh as CylinderMesh).height >= 30.0, "down to the ground")
	check(plain.get_node_or_null("RainCurtain") == null, "a fair-weather cloud doesn't")
	rain.water = 0.0
	rain.advance(1.0, Vector2.ZERO, 1.0)
	rain._update_rain()
	await tree.process_frame
	check(rain.get_node_or_null("RainCurtain") == null, "and it goes when the cloud runs dry")


func test_shadows_get_a_cool_fill_by_day() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	add(env)
	var sun := DirectionalLight3D.new()
	add(sun)
	var sky := DayNight.new()
	sky.world_environment = env
	sky.sun = sun
	sky.clock = 12.0 / 24.0
	add(sky)
	sky.set_process(false)
	await tree.process_frame
	sky.apply_light(1.0, 0.0)
	var noon_energy := env.environment.ambient_light_energy
	var noon := env.environment.ambient_light_color
	check(env.environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR, "the fill is set by the hour, not the dark sky")
	check(noon.b > noon.r and noon.get_luminance() > 0.45, "a cool blue-grey at noon")
	sky.clock = 0.0
	sky.apply_light(1.0, 0.0)
	check(env.environment.ambient_light_energy < noon_energy, "dimmer at night")


func test_the_sky_hazes_at_dawn_and_clouds_over_with_the_weather() -> void:
	var sky := DayNight.new()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	add(env)
	sky.world_environment = env
	sky.clock = 12.0 / 24.0
	add(sky)
	sky.set_process(false)
	await tree.process_frame
	sky._apply()
	var noon_haze: float = sky._sky.get_shader_parameter("haze")
	# The hour of the morning when the sun sits on the horizon.
	var best := 0.0
	var best_hour := 0.0
	for k: int in 240:
		sky.clock = k / 480.0
		if sky.dusk() > best:
			best = sky.dusk()
			best_hour = sky.clock
	sky.clock = best_hour
	sky._apply()
	check(float(sky._sky.get_shader_parameter("haze")) > noon_haze + 0.4, "the low sun spreads its haze")
	sky.sky_cover = 0.9
	sky._apply()
	check(is_equal_approx(float(sky._sky.get_shader_parameter("cloud_cover")), 0.9), "the high cloud thickens as it clouds over")


func test_a_gale_has_leaves_and_dust_to_blow() -> void:
	var debris := WeatherFx._make_debris()
	var particles := debris.find_children("*", "CPUParticles3D", true, false)
	check(particles.size() >= 2, "leaves and dust")
	for p: CPUParticles3D in particles:
		check(not p.local_coords, "%s streams past in the world, not with the camera" % p.name)
	debris.free()
