extends SceneTree
## Performance bench for large settlements (the LOD pass). Loads the main
## scene, grows the player's village to a big one (houses, wells,
## granaries, fields and a few hundred villagers round the home focus),
## then measures the frame at several camera distances: frame time, the
## process and physics time, and what the renderer drew (objects, draw
## calls, primitives). Needs a display, like tools/screenshot.gd:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
##     --rendering-method gl_compatibility --rendering-driver opengl3 \
##     -s tools/bench_settlement.gd -- [houses] [villagers] [out.png|-] [nolod]
## Under a software renderer the frame times are only good for comparing
## one run with another; the counts are exact.

const DISTANCES := [40.0, 120.0, 250.0, 460.0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var houses := int(args[0]) if args.size() > 0 else 160
	var people := int(args[1]) if args.size() > 1 else 400
	var shot := args[2] if args.size() > 2 and args[2] != "-" else ""
	if args.has("nolod"):
		load("res://scripts/world/lod.gd").set("enabled", false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	root.add_child(main)
	for k in 5:
		await process_frame
	var village = main.get("settlement")
	var rig = main.get_node("GodCamera")
	var focus: Vector3 = rig.home_focus
	var terrain = main.get_node("Terrain")
	var defs = load("res://scripts/buildings/building_defs.gd")
	# A grid of houses round the focus, with a well, a granary or a field
	# now and then, on dry ground only.
	var built := 0
	var ring := 1
	var mix := [defs.Kind.WELL, defs.Kind.GRANARY, defs.Kind.FIELD, defs.Kind.NURSERY]
	while built < houses and ring < 40:
		for gx in range(-ring, ring + 1):
			for gz in range(-ring, ring + 1):
				if maxi(absi(gx), absi(gz)) != ring or built >= houses:
					continue
				var at := focus + Vector3(gx * 11.0, 0.0, gz * 10.0)
				if terrain.height_at(at.x, at.z) < 1.5:
					continue
				var kind = mix[built % mix.size()] if built % 6 == 5 else defs.Kind.HOUSE
				village.build_now(kind, at)
				built += 1
		ring += 1
	for k in people:
		var a := randf() * TAU
		var r := randf_range(6.0, 11.0 * ring * 0.8)
		var at := focus + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if terrain.height_at(at.x, at.z) < 1.0:
			continue
		at.y = terrain.height_at(at.x, at.z) + 0.5
		village.spawn_villager(at, 0, "Bench%d" % k)
	village.assign_homes()
	print("lod %s" % ("off" if args.has("nolod") else "on"))
	print("built %d buildings, %d villagers (%d nodes)" % [built, village.villagers.size(), get_node_count()])
	for k in 30:
		await process_frame
	print("dist   frame_ms  process_ms  physics_ms  objects  draws  prims")
	for d: float in DISTANCES:
		rig.snap(focus, 35.0, 50.0, d)
		for k in 30:
			await process_frame
		var frames := 60
		var t0 := Time.get_ticks_usec()
		var proc := 0.0
		var phys := 0.0
		var objects := 0.0
		var draws := 0.0
		var prims := 0.0
		for k in frames:
			await process_frame
			proc += Performance.get_monitor(Performance.TIME_PROCESS)
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
		print("%4.0f  %8.1f  %10.2f  %10.2f  %7.0f  %5.0f  %6.0f" % [d, ms, proc / frames * 1000.0, phys / frames * 1000.0, objects / frames, draws / frames, prims / frames])
		if shot != "":
			root.get_texture().get_image().save_png(shot.replace(".png", "_%d.png" % int(d)))
	quit()
