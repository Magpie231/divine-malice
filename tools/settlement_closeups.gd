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
	for group in ["houses", "fields"]:
		var subjects := get_nodes_in_group(group)
		if subjects.is_empty():
			quit(1)
			return
		var subject: Node3D = subjects[0]
		var is_hut: bool = group == "houses"
		var target := subject.global_position + Vector3.UP * (1.8 if is_hut else 0.4)
		var offset := Vector3(5.3, 3.3, 7.8) if is_hut else Vector3(3.8, 2.4, 3.7)
		if not is_hut:
			subject.show_season(1)
		rig.camera.global_position = target + offset
		rig.camera.look_at(target)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png("screenshots/"+group+".png")
		if err != OK:
			quit(1)
			return
	quit()
