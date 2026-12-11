extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("screenshots/"+label+".png")

func run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var rig = main.get_node("GodCamera")
	rig.set_process(false)
	rig.set_physics_process(false)
	for layer in main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	Input.warp_mouse(Vector2(20, 65))
	var sun = load("res://scripts/weather/day_night.gd").get("current")
	sun.clock = 0.43
	var house: Node3D = get_nodes_in_group("houses")[0]
	var origin := house.global_position
	var nearest: Node3D
	var closest := INF
	for tree in get_nodes_in_group("trees"):
		var dist: float = tree.global_position.distance_to(origin)
		if tree.kind == 1 and tree.growth >= 0.9 and dist < closest:
			nearest = tree
			closest = dist
	if nearest:
		var crown := nearest.global_position + Vector3.UP * 4.5 * float(nearest.size)
		rig.camera.global_position = crown + Vector3(7.5, 3.5, 8)
		rig.camera.look_at(crown)
		await process_frame
		await shot("woodland")
	var target := origin+Vector3.UP*2.7
	rig.camera.global_position = target+Vector3(8,4,10)
	rig.camera.look_at(target)
	var fire = main.get_node("FireSystem")
	fire.ignite(house)
	for frame in 24:
		await process_frame
		if frame % 2 == 0:
			await shot("fire%02d"%frame)
	var impact := origin + Vector3(3,0.9,3)
	var fx = load("res://scripts/effects/effects.gd")
	fx.explosion(main,impact,3.6)
	for frame in 18:
		await process_frame
		if frame % 2 == 0:
			await shot("burst%02d"%frame)
	quit()
