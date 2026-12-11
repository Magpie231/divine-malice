extends TestCase
## Regression tests for fixes to the hand, the sky, the weather, the land
## moving, the woods and the beasts.


## Flat ground at 5 m, 120 m across; with [param sea], deep sea east of
## x = 20 instead.
func _world(sea := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			var land := absf(p.x) < 60.0 and absf(p.y) < 60.0 and not (sea and p.x > 20.0)
			terrain.heights[j * 65 + i] = 5.0 if land else -20.0
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	var shaper := LandShaper.new()
	shaper.terrain = terrain
	add(shaper)
	shaper.set_physics_process(false)
	return {"terrain": terrain, "player": player, "shaper": shaper}


func _messages() -> Array[String]:
	var said: Array[String] = []
	Events.message.connect(func(text: String) -> void: said.append(text))
	return said


# --- The hand -------------------------------------------------------------

func test_the_hand_lets_go_when_what_it_held_is_gone() -> void:
	var hand := GodHand.new()
	add(hand)
	var boulder := Boulder.new()
	boulder.position = Vector3(0, 20, 0)
	add(boulder)
	await physics_frames(1)
	hand.grab(boulder)
	check(hand.mode == GodHand.Mode.HOLDING, "the hand holds the rock")
	boulder.free()
	await physics_frames(2)
	check(hand.mode == GodHand.Mode.HOVER, "and opens once the rock is gone")


func test_a_release_lost_in_a_pause_still_lets_go() -> void:
	var terrain := Terrain.new()
	terrain.map_seed = 7
	add(terrain)
	var rig: GodCamera = GodCamera.new()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	rig.add_child(cam)
	rig.terrain = terrain
	add(rig)
	var hand := GodHand.new()
	hand.god_camera = rig
	add(hand)
	var boulder := Boulder.new()
	boulder.position = Vector3(0, 60, 0)
	add(boulder)
	await tree.process_frame
	rig.snap(Vector3.ZERO, 30.0, 50.0, 80.0)
	await tree.process_frame
	check(not Input.is_action_pressed("hand_primary"), "the button is up")
	hand.grab(boulder)
	await tree.process_frame
	await tree.process_frame
	check(hand.mode == GodHand.Mode.HOVER and hand.held == null, "with the button up the hand doesn't stay closed")
	check(not boulder.is_held, "and the rock is let go")
	var sky := DayNight.new()
	sky.clock = 0.5
	add(sky)
	sky.set_process(false)
	sky.begin_drag(sky.sun_direction())
	hand.mode = GodHand.Mode.HOLDING_SKY
	await tree.process_frame
	await tree.process_frame
	check(hand.mode == GodHand.Mode.HOVER and not sky.dragging, "nor keeps hold of the sky")


func test_lightning_stops_when_the_button_is_up() -> void:
	var caster := MiracleCaster.new()
	add(caster)
	await tree.process_frame
	caster._took_primary = true
	caster._striking = true
	caster._process(0.1)
	check(not caster._striking and not caster._took_primary, "a lost release stops the strikes")


# --- The sky and the weather ----------------------------------------------

func test_letting_go_of_the_sky_only_remarks_on_a_real_dusk() -> void:
	var sky := DayNight.new()
	sky.clock = 12.0 / 24.0
	add(sky)
	sky.set_process(false)
	await tree.process_frame
	var said := _messages()
	var nights: int = sky._nights
	_drag(sky, 2.0)  # Noon to two: still day.
	check(said.size() == _remarks(said), "no nightfall or daybreak for an afternoon (%s)" % ", ".join(said))
	check(sky._nights == nights, "and no night counted")
	_drag(sky, 9.0)  # On past sunset.
	check(sky.is_night(), "dragged into the night")
	check(sky._nights == nights + 1, "one night counted (%d)" % sky._nights)
	var before: int = sky._nights
	_drag(sky, 0.5)  # Still night.
	check(sky._nights == before, "a drag within the night counts no more")


## Sky-moved remarks aren't nightfalls; the rest are.
func _remarks(said: Array[String]) -> int:
	var n := 0
	for text in said:
		if text in Quips.NIGHTFALLS or text in Quips.DAYBREAKS:
			continue
		n += 1
	return n


func _drag(sky: DayNight, hours: float) -> void:
	sky.begin_drag(sky.sun_direction())
	var steps := ceili(absf(hours))
	var start := sky.hour()
	for k: int in steps:
		sky.drag_to(sky.sky_direction(DayNight.hour_angle(start + hours * (k + 1) / steps)), 0.1)
	sky.end_drag()


func test_the_seasons_cold_doesnt_cut_the_gods_short() -> void:
	var weather := Weather.new()
	weather.natural = false
	add(weather)
	weather.set_physics_process(false)
	await tree.process_frame
	weather.cold_snap(Balance.COLD_TIME, true)
	weather.cold_snap(Balance.COLD_TIME * 0.25)
	check_near(weather._cold_time, Balance.COLD_TIME, 0.01, "a shorter cold snap doesn't shorten the god's")
	weather._cold_time = 0.0
	weather.heatwave()
	weather.cold_snap(Balance.COLD_TIME * 0.25)
	check(weather.is_heatwave() and weather._cold_time <= 0.0, "nor does the season's cold drive out the god's heat")
	weather.cold_snap(Balance.COLD_TIME, true)
	check(not weather.is_heatwave(), "but the god's own cold does")


func test_the_gods_fog_holds_in_a_heatwave() -> void:
	var weather := Weather.new()
	weather.natural = false
	add(weather)
	weather.set_physics_process(false)
	await tree.process_frame
	weather.heatwave()
	weather.fog_bank(60.0)
	weather._update_fog_and_cold(1.0)
	check(weather._fog_time > 0.0, "the god's fog isn't burned off")
	weather._fog_time = 0.0
	weather.fog_bank(60.0, true)
	weather._update_fog_and_cold(1.0)
	check(weather._fog_time <= 0.0, "a natural one is")


# --- The land moving ------------------------------------------------------

func test_a_store_rides_the_ground_up() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var store := player.build_storehouse(Vector3(0, 5, 0))
	await tree.process_frame
	shaper.shape(Vector3(0, 0, 0), 30.0, 4.0)
	check(store.global_position.y > 8.5, "the storehouse rises with the land (%.2f)" % store.global_position.y)


func test_corruption_stains_the_store() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var store := player.build_storehouse(Vector3(0, 5, 0))
	var rot := Corruption.new()
	rot.terrain = terrain
	add(rot)
	rot.set_physics_process(false)
	await tree.process_frame
	terrain.add_corruption(Vector3.ZERO, 12.0, 1.0)
	rot._touch_village(player, 1.0)
	check(Structure.of(store).corruption > 0.1, "the rot reaches the storehouse walls (%.2f)" % Structure.of(store).corruption)


func test_fallen_trees_and_beasts_ride_the_ground() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var shaper: LandShaper = w.shaper
	var fallen := TreeProp.new()
	fallen.position = Vector3(4, 5.7, 0)
	add(fallen)
	var goat := Goat.new()
	goat.terrain = terrain
	goat.position = Vector3(-4, 5, 0)
	add(goat)
	goat.set_physics_process(false)
	await physics_frames(2)
	fallen.rooted = false
	fallen.freeze = false
	fallen.sleeping = true
	shaper.shape(Vector3(0, 0, 0), 20.0, 4.0)
	check(not fallen.sleeping, "a fallen tree is woken")
	check(fallen.global_position.y >= terrain.height_at(4, 0), "and not left buried (%.2f)" % fallen.global_position.y)
	check_near(goat.global_position.y, terrain.height_at(-4, 0), 0.05, "a goat stands on the new ground")


# --- The woods ------------------------------------------------------------

func test_a_snag_on_rotten_ground_leaves_no_sapling() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var props := Node3D.new()
	add(props)
	var woodland := Woodland.new()
	woodland.terrain = terrain
	woodland.props = props
	woodland.max_trees = 50
	add(woodland)
	woodland.set_physics_process(false)  # After it's ready, or it switches itself back on.
	var snag := TreeProp.new()
	snag.position = Vector3(10, 5, 10)
	props.add_child(snag)
	await tree.process_frame
	snag.burn_out()
	terrain.add_corruption(Vector3(10, 0, 10), 8.0, 1.0)
	for _k: int in ceili(Balance.SNAG_FALL_TIME) + 2:
		woodland.step(1.0)
	await tree.process_frame
	check(not is_instance_valid(snag), "the snag falls")
	check(tree.get_nodes_in_group("trees").is_empty(), "and nothing green comes up on the rot")


# --- The beasts -----------------------------------------------------------

func test_beasts_set_down_in_deep_water_drown() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	add(wildlife)
	wildlife.set_physics_process(false)
	var goat := Goat.new()
	goat.terrain = terrain
	goat.position = Vector3(0, 5, 0)
	add(goat)
	goat.set_physics_process(false)
	var cave := wildlife.add_cave(Vector3(-30, 5, 0), Vector3.BACK)
	var bear := wildlife.spawn_bear(cave)
	bear.set_physics_process(false)
	var monster := Abomination.new()
	monster.owner_village = w.player
	monster.terrain = terrain
	add(monster)
	monster.global_position = Vector3(-10, 5, 0)
	monster.set_physics_process(false)
	await tree.process_frame
	for beast: Grabbable in [goat, bear, monster]:
		beast.grab()
		beast.drop_at(Vector3(40, 0, 0))
	for _k: int in 8:
		goat.tick(0.1)
		bear.tick(0.1)
		monster.tick(0.1)
	check(not goat.is_alive() and goat.cause == "drowned", "a goat put in the sea drowns (%s)" % goat.cause)
	check(not bear.is_alive(), "so does a bear")
	check(not monster.is_alive(), "and an abomination")


func test_a_bear_leaves_off_the_indoors_and_the_unreachable() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	add(wildlife)
	wildlife.set_physics_process(false)
	var cave := wildlife.add_cave(Vector3(-20, 5, 0), Vector3.BACK)
	var bear := wildlife.spawn_bear(cave)
	bear.set_physics_process(false)
	var v := player.spawn_villager(Vector3(-10, 5, 0), Jobs.Job.NONE, "Ama")
	v.set_physics_process(false)
	await tree.process_frame
	check(Bear._prey_alive(v), "a villager out of doors is prey")
	v.indoors = true
	check(not Bear._prey_alive(v), "one gone inside is not")
	# Prey out on a rock in the sea: it can't be reached.
	bear.global_position = Vector3(20.6, 5, 0)
	bear.prey = v
	v.indoors = false
	v.global_position = Vector3(40, 5, 0)
	bear.state = Bear.State.HUNT
	bear._tick_hunt(0.1, false)
	check(bear.prey == null and bear.state == Bear.State.HOME, "barred by the sea, it gives up and goes home")
	bear._step_towards(Vector3(40, 5, 0), Balance.BEAR_WALK_SPEED, 0.1)
	check(bear._blocked, "a barred step is told apart from arriving")


func test_abominations_spare_the_gods_spies() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var rival := Settlement.new()
	rival.terrain = terrain
	rival.good = true
	add(rival)
	rival.set_physics_process(false)
	var monster := Abomination.new()
	monster.owner_village = w.player
	monster.terrain = terrain
	add(monster)
	monster.global_position = Vector3(0, 5, 0)
	monster.set_physics_process(false)
	var spy := rival.spawn_villager(Vector3(4, 5, 0), Jobs.Job.NONE, "Spy")
	spy.set_physics_process(false)
	spy.spy_for = w.player
	await tree.process_frame
	check(monster.find_prey() == null, "it leaves the god's spy alone")
	var saint := rival.spawn_villager(Vector3(6, 5, 0), Jobs.Job.NONE, "Saint")
	saint.set_physics_process(false)
	check(monster.find_prey() == saint, "but not their neighbours")


func test_the_hanged_stay_on_the_gibbet_when_the_land_moves() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var gibbet := player.build_now(BuildingDefs.Kind.GIBBET, Vector3(-20, 5, 0)) as Gibbet
	var v := player.spawn_villager(Vector3(-24, 5, 4), Jobs.Job.NONE, "Kofi")
	v.set_physics_process(false)
	await tree.process_frame
	check(gibbet.hang(v), "hanged")
	shaper.shape(Vector3(-20, 0, 0), 20.0, 2.0)
	check(gibbet.is_occupied() and gibbet.body == v, "the body still hangs after the land rises")
	check(v.global_position.distance_to(gibbet.feet_point()) < 0.1, "at the rope's end (%.2f m off)" % v.global_position.distance_to(gibbet.feet_point()))
