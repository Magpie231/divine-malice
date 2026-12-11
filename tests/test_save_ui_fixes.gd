extends TestCase
## Fixes to saving and the interface: the hanged stay hanged and the
## frenzied frenzied through a load, a load doesn't overwrite the autosave
## at once, the game menu keeps the game's keys (pause, speed, the camera)
## to itself, only one menu opens over the miracle bar, thought bubbles
## follow the view while paused and don't trip over a burned site, Enter
## starts again only on the verdict, and a new island is a new island.

# Loaded at runtime: SaveGame and Terrain use autoloads, which -s scripts
# compile without.
var SaveGameScript: GDScript = load("res://scripts/sim/save_game.gd")
var TerrainScript: GDScript = load("res://scripts/world/terrain.gd")


func _start_game() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	return main


func _action(action: String, pressed := true) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	return e


func _small_world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	settlement.stock = {"wood": 200, "stone": 200, "food": 500}
	return {"terrain": terrain, "settlement": settlement}


func test_a_load_keeps_the_hanged_the_frenzied_and_the_autosave() -> void:
	var main := _start_game()
	await physics_frames(30)
	check(main.terrain.map_seed == 1337, "the first island is the one it always was")
	var home: Settlement = main.settlement
	var gibbet: Gibbet = home.build_now(BuildingDefs.Kind.GIBBET, home.storehouse.global_position + Vector3(-25, 0, 20))
	var victim: Villager = null
	var wild: Villager = null
	for v in home.villagers:
		if v.is_alive() and not v.is_child:
			if victim == null:
				victim = v
			elif wild == null:
				wild = v
	check(gibbet.hang(victim), "someone is hanged")
	wild.frenzy(60.0)
	var game: GameState = main.get_node("GameState")
	game.won_by = "monument"
	await physics_frames(5)
	var hanged_name := victim.villager_name
	var wild_name := wild.villager_name
	var frenzy_left := wild.frenzy_time
	var data: Dictionary = SaveGameScript.capture(main)
	data.game.elapsed = 100000.0  # Long past the menu's first autosave.
	var auto: String = SaveGameScript.path_for(SaveGameScript.AUTO_SLOT)
	var auto_was := FileAccess.get_modified_time(auto) if FileAccess.file_exists(auto) else -1
	var autosaved := [false]
	var listen := func(text: String) -> void:
		if text.contains("automatically"):
			autosaved[0] = true
	Events.message.connect(listen)

	main.queue_free()
	await tree.process_frame
	SaveGameScript.pending = data
	TerrainScript.pending_load = data.terrain
	var loaded := _start_game()
	await physics_frames(10)
	Events.message.disconnect(listen)
	var lgame: GameState = loaded.get_node("GameState")
	check(lgame.elapsed >= 100000.0, "the clock is where it was saved")
	check(not autosaved[0], "loading doesn't autosave at once")
	check((FileAccess.get_modified_time(auto) if FileAccess.file_exists(auto) else -1) == auto_was, "and the autosave file is left alone")
	check(float(loaded.get_node("GameMenu").get("_autosave_at")) > lgame.elapsed, "the next autosave is counted from the load")
	check(lgame.won_by == "monument", "how the game was won is kept")

	var lgibbet: Gibbet = null
	for b in loaded.settlement.buildings:
		if b is Gibbet:
			lgibbet = b
	check(lgibbet != null and lgibbet.is_occupied(), "the gibbet still holds its body")
	if lgibbet and lgibbet.is_occupied():
		var body := lgibbet.body
		check(body.villager_name == hanged_name and not body.is_alive(), "the same one, still dead")
		check(body.global_position.distance_to(lgibbet.feet_point()) < 0.1, "hanging where they hung")
		check(not body.can_be_buried(), "not to be buried")
	var frenzied: Array = loaded.settlement.villagers.filter(func(v: Villager) -> bool: return v.is_frenzied())
	check(frenzied.size() == 1 and frenzied[0].villager_name == wild_name and frenzied[0].frenzy_time > frenzy_left - 5.0, "the Bloodlust frenzy carries on")

	# The verdict: Enter starts again only while it is up.
	check(not lgame.verdict_showing(), "no verdict while the game is on")
	lgame.outcome = GameState.Outcome.WON
	lgame.ended.emit(true)
	check(lgame.verdict_showing(), "the verdict shows when it's over")
	loaded.get_node("HUD")._input(_action("clear_selection"))
	check(not lgame.verdict_showing(), "once put away, Enter no longer starts again")


func test_the_game_menu_keeps_the_pause_and_speed_keys() -> void:
	var game := GameState.new()
	add(game)
	var menu := GameMenu.new()
	add(menu)
	await tree.process_frame
	menu.open()
	check(tree.paused and GameMenu.showing(), "the menu pauses the game")
	game._unhandled_input(_action("pause"))
	check(tree.paused and menu.is_open(), "P leaves the menu's pause alone")
	game._unhandled_input(_action("speed_up"))
	check(game.speed_index == 0, "and the speed keys do nothing")
	menu.close()
	check(not tree.paused, "closing the menu lets the game go")
	game._unhandled_input(_action("speed_up"))
	check(game.speed_index == 1, "the speed keys work again")
	game.set_speed(0)


func test_the_view_does_not_pan_behind_the_menu() -> void:
	var cam := GodCamera.new()
	var lens := Camera3D.new()
	lens.name = "Camera3D"
	cam.add_child(lens)
	add(cam)
	var menu := GameMenu.new()
	add(menu)
	await tree.process_frame
	cam.snap(Vector3.ZERO, 35.0, 50.0, 80.0)
	menu.open()
	Input.action_press("cam_forward")
	cam._handle_keys(0.5)
	check(cam.get("_goal_focus") == Vector3.ZERO, "the arrows don't move the view behind the menu")
	menu.close()
	cam._handle_keys(0.5)
	Input.action_release("cam_forward")
	check(cam.get("_goal_focus") != Vector3.ZERO, "they do once it's closed")


func test_one_menu_over_the_bar_at_a_time() -> void:
	var w := _small_world()
	var placer := BuildPlacer.new()
	placer.settlement = w.settlement
	add(placer)
	var ceremonies := CeremonyMenu.new()
	ceremonies.settlement = w.settlement
	add(ceremonies)
	var curses := CurseMenu.new()
	curses.settlement = w.settlement
	add(curses)
	await tree.process_frame
	ceremonies.open_menu()
	curses.open_menu()
	check(curses.menu_open and not ceremonies.menu_open, "the curses put the ceremonies away")
	placer.open_menu()
	check(placer.menu_open and not curses.menu_open and not ceremonies.menu_open, "the build menu puts the curses away")
	ceremonies.open_menu()
	check(ceremonies.menu_open and not placer.menu_open, "and the ceremonies the build menu")
	ceremonies.close_menu()


func test_thought_bubbles_follow_the_view_while_paused() -> void:
	var bubbles := ThoughtBubbles.new()
	add(bubbles)
	bubbles.enabled = true
	await tree.process_frame
	var b := ThoughtBubbles.Bubble.new()
	b.life = 10.0
	bubbles.bubbles.append(b)
	tree.paused = true
	await tree.process_frame
	await tree.process_frame
	check(bubbles.can_process(), "they're still drawn while paused")
	check(bubbles.bubbles.size() == 1 and b.age == 0.0, "but don't age or go meanwhile")
	tree.paused = false
	await tree.process_frame
	check(bubbles.bubbles.is_empty(), "and carry on once the game does")


func test_a_builder_whose_site_burned_thinks_without_error() -> void:
	var w := _small_world()
	var s: Settlement = w.settlement
	var v := s.spawn_villager(Vector3(0, 5, 0), Jobs.Job.NONE, "Ama")
	v.set_physics_process(false)
	var site := s.place_site(BuildingDefs.Kind.HOUSE, Vector3(10, 5, 10))
	v.set_job(Jobs.Job.BUILDER, site.global_position, site)
	v.carrying = "wood"
	v.carry_amount = 1
	await tree.process_frame
	site.free()
	check(ThoughtBubbles.site_of(v) == null, "a burned site is no site")
	var key: String = ThoughtBubbles.thought_of(v).key
	check(key == "carrying", "they think of their load (%s)" % key)


func test_a_new_island_has_a_new_seed() -> void:
	TerrainScript.new_island()
	var chosen: int = TerrainScript.next_seed
	check(chosen >= 0, "a seed is chosen for the next island")
	var terrain: Node = TerrainScript.new()
	terrain.set("cells", 48)
	add(terrain)
	check(terrain.get("map_seed") == chosen, "the next island is made from it")
	check(TerrainScript.next_seed == -1, "once")
	var again: Node = TerrainScript.new()
	again.set("cells", 48)
	add(again)
	check(again.get("map_seed") == 1337, "after that the seed is as set")
