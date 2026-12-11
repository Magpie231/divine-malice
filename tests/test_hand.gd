extends TestCase


func test_estimate_velocity() -> void:
	var samples: Array[Vector4] = []
	for k: int in 7:
		samples.append(Vector4(k * 0.5, 2.0, -k * 0.25, k / 60.0))
	var v := GodHand.estimate_velocity(samples)
	check_near(v.x, 30.0, 0.01, "x velocity")
	check_near(v.y, 0.0, 0.01, "y velocity")
	check_near(v.z, -15.0, 0.01, "z velocity")
	var one: Array[Vector4] = [Vector4(1, 1, 1, 0)]
	check(GodHand.estimate_velocity(one) == Vector3.ZERO, "one sample gives no velocity")


func test_throw_velocity_shaping() -> void:
	var hand := GodHand.new()
	check(hand.throw_velocity(Vector3(1, 0, 0)) == Vector3.ZERO, "a slow release is a drop")
	var v := hand.throw_velocity(Vector3(20, 0, 0))
	check(v.x > 20.0, "a flick is amplified")
	check(v.y > 0.0, "a throw arcs upwards")
	check(hand.throw_velocity(Vector3(1000, 0, 0)).length() <= hand.max_throw_speed + 0.001, "throws are capped")
	hand.free()


func test_boulder_grab_and_throw() -> void:
	var ground := _flat_ground()
	add(ground)
	var boulder := Boulder.new()
	boulder.position = Vector3(0, 1.5, 0)
	add(boulder)
	await physics_frames(2)
	boulder.grab()
	check(boulder.freeze, "held boulder is frozen")
	for k: int in 5:
		boulder.follow(Vector3(0, 10.0 + k, 0))
		await physics_frames(1)
	check_near(boulder.global_position.y, 14.0 - boulder.hold_offset, 0.01, "held boulder follows the hand")
	boulder.release(Vector3(20, 5, 0))
	check(not boulder.freeze, "released boulder is back under physics")
	await physics_frames(20)
	check(boulder.global_position.x > 3.0, "thrown boulder flies the way it was thrown (x = %.2f)" % boulder.global_position.x)


func test_tree_is_rooted_until_grabbed() -> void:
	var tree_prop := TreeProp.new()
	add(tree_prop)
	await physics_frames(1)
	check(tree_prop.rooted and tree_prop.freeze, "a new tree is rooted")
	tree_prop.grab()
	check(not tree_prop.rooted, "grabbing uproots the tree")
	tree_prop.release(Vector3.ZERO)
	check(not tree_prop.freeze, "an uprooted tree is a physics object")


func test_land_drag_keeps_anchor_under_cursor() -> void:
	var terrain := Terrain.new()
	terrain.map_seed = 7
	add(terrain)
	var rig: GodCamera = GodCamera.new()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	rig.add_child(cam)
	rig.terrain = terrain
	add(rig)
	await tree.process_frame
	rig.snap(Vector3.ZERO, 30.0, 50.0, 120.0)
	var size := rig.get_viewport().get_visible_rect().size
	var start := size * 0.5
	var hit := rig.pick_ground(start)
	check(not hit.is_empty(), "the centre of the screen should show ground")
	if hit.is_empty():
		return
	rig.begin_land_drag(hit.position)
	var target := start + Vector2(-200, 120)
	rig.drag_land_to(target)
	var now_at := cam.unproject_position(hit.position)
	check(now_at.distance_to(target) < 2.0, "anchor should follow the cursor (off by %.2f px)" % now_at.distance_to(target))
	rig.end_land_drag()


func test_the_pointer_sparkles_under_the_hand() -> void:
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
	await tree.process_frame
	rig.snap(Vector3.ZERO, 30.0, 50.0, 80.0)
	await tree.process_frame
	await tree.process_frame
	var fx: Node3D = hand.get("_pointer_fx")
	check(fx != null and fx.visible, "a pointer is drawn on the ground")
	if fx == null:
		return
	check(fx.global_position.distance_to(hand.pointer) < 0.5, "it sits where the hand points")
	check(fx.get_node_or_null("Ring") != null and fx.get_node_or_null("Sparks") != null, "a ring and sparks")


func test_holding_gathers_more_of_the_same_kind() -> void:
	var ground := _flat_ground()
	add(ground)
	var boulders: Array[Boulder] = []
	for k: int in 4:
		var b := Boulder.new()
		b.position = Vector3(k * 2.0 - 1.0, 1.5, 0.0) if k < 3 else Vector3(30, 1.5, 0)
		add(b)
		boulders.append(b)
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(0, 0, 2.0)
	add(tree_prop)
	var hand := GodHand.new()
	add(hand)
	await physics_frames(2)
	hand.pointer = Vector3(0, 0, 0)
	hand.grab(boulders[0])
	check(hand.gather(0.2) == 0 and hand.gathered.is_empty(), "a quick grab takes one")
	for k: int in 10:
		hand.gather(0.1)
	check(hand.gather_radius > GodHand.GATHER_START, "held, the reach grows (%.1f m)" % hand.gather_radius)
	check(hand.gathered.has(boulders[1]) and hand.gathered.has(boulders[2]), "and sweeps up the rocks near the pointer")
	check(not hand.gathered.has(boulders[3]), "but not one far off")
	check(not tree_prop.is_held, "nor a tree: only the same kind")
	for k: int in 60:
		hand.gather(0.1)
	check(hand.gather_radius <= GodHand.GATHER_MAX, "the reach has a limit")
	hand.global_position = Vector3(0, 12, 0)
	await physics_frames(2)
	check(boulders[1].global_position.y > 2.0, "the gathered hang with the hand")
	hand.release()
	check(hand.gathered.is_empty() and hand.gather_radius == 0.0, "letting go empties the hand")
	for b in boulders:
		check(not b.is_held, "and lets everything go")


func _flat_ground() -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(400, 2, 400)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, -1, 0)
	body.add_child(collision)
	return body
