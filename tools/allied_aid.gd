## Roadmap 75 lighting and spacing study. Two independent hands share a destination.
extends SceneTree

var hands: Array[Node3D] = []
var rings: Array[MeshInstance3D] = []
var clock := 0.0
var frame := 0
var capture := false

func _initialize() -> void:
	_setup.call_deferred()

func _setup() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 17, 19)
	camera.look_at(Vector3(0, 3.2, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 15
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-46, -38, 0)
	sun.light_color = Color("ffdc9a")
	sun.light_energy = 0.64
	sun.shadow_enabled = true
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b6c1f4")
	env.ambient_light_energy = 0.55
	camera.environment = env
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 70)
	var clay := StandardMaterial3D.new()
	clay.albedo_texture = load("res://assets/models/materials/tilled_laterite_albedo.png")
	clay.uv1_scale = Vector3.ONE * 12
	clay.albedo_color = Color("947876")
	plane.material = clay
	floor_mesh.mesh = plane
	root.add_child(floor_mesh)
	for i in [-1, 1]:
		var hut: Node3D = root.get_node("Assets").instance_or_null(root.get_node("Assets").HOUSE)
		root.add_child(hut)
		hut.position = Vector3(i*8,0,-5)
		var hand: Node3D = load("res://scripts/hand/good_hand.gd").new()
		root.add_child(hand)
		hand.set_process(false)
		hands.append(hand)
		var ring := MeshInstance3D.new()
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.965
		hoop.outer_radius = 1.0
		var light := StandardMaterial3D.new()
		light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hoop.material = light
		ring.mesh = hoop
		root.add_child(ring)
		ring.position = Vector3(i*3.4,0.09,0)
		rings.append(ring)
	for i in 5:
		var villager: Node3D = load("res://scripts/villagers/villager_model.gd").new()
		root.add_child(villager)
		villager.position = Vector3(i*1.4-2.8,0,1.6+(i%2)*1.4)
		var anim := villager.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if anim and anim.has_animation("pray"): anim.play("pray")

func _process(delta: float) -> bool:
	if hands.size() < 2: return false
	var dt := 1.0/30 if capture else minf(delta,0.1)
	for i in 2:
		var t := clock-i*0.15
		var hand := hands[i]
		if t >= 0 and t < dt:
			hand.touch(Vector3((2*i-1)*3.4,0,0))
			hand.rotation.y = (2*i-1)*2.1
		hand.step(dt)
		var f := clampf((t-0.56)/1.38,0,1)
		rings[i].scale = Vector3.ONE*(0.1+4.85*f)
		var material := rings[i].mesh.surface_get_material(0) as StandardMaterial3D
		material.albedo_color = Color(Color("ffd161"),sin(f*PI))
	clock += dt
	if clock >= 3.2: clock = 0
	frame += 1
	if capture and frame == 38:
		root.get_texture().get_image().save_png("user://aid.png")
		return true
	return false
