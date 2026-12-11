extends SceneTree
## Renders the main scene to a PNG. Needs a display, so in a headless
## environment run it under a virtual X server with the Compatibility
## renderer (see AGENTS.md):
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility --rendering-driver opengl3 \
##     -s tools/screenshot.gd -- out.png [yaw pitch distance [focus_x focus_z]]
## Optional environment: SHOT_HOUR (0 to 24) sets the time of day;
## SHOT_WEATHER=rain|storm|fog|cold brings that weather over the focus.
## SHOT_SEASON=0|1|2|3 (the rains, harvest, the dry, the hungry months) sets the season.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "screenshot.png"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	root.add_child(main)
	await process_frame
	var rig = main.get_node("GodCamera")
	var focus: Vector3 = rig.home_focus
	if args.size() >= 6:
		focus = Vector3(float(args[4]), 0.0, float(args[5]))
	if args.size() >= 4:
		rig.snap(focus, float(args[1]), float(args[2]), float(args[3]))
	var hour := OS.get_environment("SHOT_HOUR")
	var day_night = load("res://scripts/weather/day_night.gd").get("current")
	if hour != "" and day_night:
		day_night.clock = float(hour) / 24.0
	# SHOT_SEASON=0..3 (rains, harvest, dry, hungry months), well into it.
	var season := OS.get_environment("SHOT_SEASON")
	var seasons = load("res://scripts/sim/seasons.gd").get("current")
	if season != "" and seasons:
		seasons.set_season(int(season))
		seasons.time += 0.6 * 720.0
		seasons.step(0.0)
		for field in main.get_tree().get_nodes_in_group("fields"):
			field.show_season(int(season))
	var weather := OS.get_environment("SHOT_WEATHER")
	var w = load("res://scripts/weather/weather.gd").get("current")
	if weather != "" and w:
		match weather:
			"rain":
				for k: int in 3:
					w.spawn_cloud(1, focus + Vector3(k * 14.0 - 14.0, 0, k * 6.0 - 6.0))
			"storm":
				for k: int in 3:
					w.spawn_cloud(2, focus + Vector3(k * 16.0 - 16.0, 0, k * 6.0 - 6.0))
			"fog":
				w.fog_bank()
			"cold":
				w.cold_snap()
			"gale":
				w.gust(Vector2(1.0, 0.3).normalized(), 26.0, 60.0)
			"heat":
				w.heatwave()
	if OS.get_environment("SHOT_HIDE_CLOUDS") != "" and w:
		for cloud in w.clouds:
			cloud.visible = false
	if OS.get_environment("SHOT_NO_CLOUD_SHADOWS") != "" and w:
		w.set_physics_process(false)
		w.terrain.set_cloud_shadows(PackedVector4Array(), Vector3.UP)
	# Debugging: SHOT_TERRAIN="param=value,param=value" sets terrain shader parameters.
	for pair: String in OS.get_environment("SHOT_TERRAIN").split(",", false):
		var kv := pair.split("=")
		var mat = main.get_node("Terrain").get("_material")
		mat.set_shader_parameter(kv[0], float(kv[1]) if not kv[1].is_valid_int() else int(kv[1]))
	if OS.get_environment("SHOT_HIDE_WATER") != "":
		main.get_node("Water").visible = false
	main.get_node("HUD").hide()
	Input.warp_mouse(root.get_visible_rect().size * Vector2(0.55, 0.6))
	for _k: int in int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 40:
		await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out)
	print("saved ", out, " ", image.get_size())
	quit()
