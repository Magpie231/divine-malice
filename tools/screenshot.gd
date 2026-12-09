extends SceneTree
## Renders the main scene to a PNG. Needs a display, so in a headless
## environment run it under a virtual X server with the Compatibility
## renderer (see AGENTS.md):
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility --rendering-driver opengl3 \
##     -s tools/screenshot.gd -- out.png [yaw pitch distance [focus_x focus_z]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "screenshot.png"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	root.add_child(main)
	await process_frame
	var rig: GodCamera = main.get_node("GodCamera")
	var focus := rig.home_focus
	if args.size() >= 6:
		focus = Vector3(float(args[4]), 0.0, float(args[5]))
	if args.size() >= 4:
		rig.snap(focus, float(args[1]), float(args[2]), float(args[3]))
	Input.warp_mouse(root.get_visible_rect().size * Vector2(0.55, 0.6))
	for _k: int in 40:
		await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out)
	print("saved ", out, " ", image.get_size())
	quit()
