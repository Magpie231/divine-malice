extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=1.0
	var cam:=Camera3D.new()
	cam.environment=env
	world.add_child(cam)
	cam.position.z=4
	var mat:=ShaderMaterial.new()
	mat.shader=load("res://grass.gdshader")
	mat.set_shader_parameter("fade_near",4.0)
	mat.set_shader_parameter("fade_far",10.0)
	mat.set_shader_parameter("sway",0.0)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	mm.set_instance_color(0,Color.WHITE)
	mm.set_instance_custom_data(0,Color(0,0.1,0,0))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=mat
	world.add_child(node)
	var counts: Array[int] = []
	for pair in [[0,1.0],[6,1.0],[8,1.0],[11,1.0],[8,1.0],[6,1.0],[0,1.0],[0,0.0],[0,0.275],[0,0.55]]:
		mat.set_shader_parameter("centre",Vector2(pair[0],0))
		mat.set_shader_parameter("draw_time",pair[1])
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		var count:=0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x,y).g>0.05:count+=1
		counts.append(count)
	print("Grass-covered pixels on departure, return and arrival: ",counts)
	var valid:=counts[0]>counts[1] and counts[1]>counts[2] and counts[2]>counts[3] and counts[3]==0 and counts[4]==counts[2] and counts[5]==counts[1] and counts[6]==counts[0] and counts[7]==0 and counts[8]>0 and counts[8]<counts[9] and counts[9]==counts[0]
	quit(0 if valid else 1)
