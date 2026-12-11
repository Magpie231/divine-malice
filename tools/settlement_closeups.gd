extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 4:
		await process_frame
	var rig = main.get_node("GodCamera")
	rig.set_process(false)
	rig.set_physics_process(false)
	for layer in main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var sun = load("res://scripts/weather/day_night.gd").get("current")
	sun.clock = 0.44
	Input.warp_mouse(Vector2(30, 50))
	for view in ["village", "houses", "house-room", "fields", "shrine", "shrine-room"]:
		var group: String = "houses" if view.begins_with("house") or view == "village" else ("temples" if view.begins_with("shrine") else "fields")
		var subjects := get_nodes_in_group(group)
		if group == "temples":
			subjects = subjects.filter(func(node): return node.good)
		if subjects.is_empty():
			push_error("No subject for "+view)
			quit(1)
			return
		var subject: Node3D = subjects[0]
		var target := subject.global_position + Vector3.UP * 1.75
		var offset := Vector3(4.6, 2.65, 7.8)
		if view == "village":
			target = rig.home_focus
			offset = Vector3(22.0, 29.0, 31.0)
		elif group == "fields":
			subject.show_season(1)
			target.y -= 1.35
			offset = Vector3(3.2, 1.6, 3.5)
		elif group == "temples":
			offset = Vector3(2.3, 2.1, 8.3)
		if view.ends_with("-room"):
			subject.get_node("Structure").call("drop_roof", false)
			offset = Vector3(1.2, 2.6, 6.0) if group == "houses" else Vector3(1.6, 3.0, 7.8)
		rig.camera.global_position = target + offset
		rig.camera.look_at(target)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("screenshots/"+view+".png") != OK:
			quit(1)
			return
	quit()
