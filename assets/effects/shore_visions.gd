## Mesh companions for the shoreline and miracle particle scenes. No game state.
extends Node3D

@export var kind: String
var _age := 0.0
var _collapse := 1.0
var _parts: Array[MeshInstance3D] = []


func _piece(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = colour
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override = material
	part.mesh = mesh
	add_child(part)
	_parts.append(part)
	return part


func _ready() -> void:
	match kind:
		"tidal_wave":
			var wall := PlaneMesh.new()
			wall.size = Vector2(10, 5)
			wall.subdivide_width = 52
			wall.subdivide_depth = 18
			var water := _piece(wall, Color.WHITE)
			var shader := ShaderMaterial.new()
			shader.shader = preload("res://assets/effects/breaker.gdshader")
			water.material_override = shader
			water.custom_aabb = AABB(Vector3(-5, -1, -3), Vector3(10, 8, 7))
		"fish_shoal":
			var fish := SphereMesh.new()
			fish.radial_segments = 6
			fish.rings = 3
			for i in 16:
				var dart := _piece(fish, Color("102a30ce"))
				dart.scale = Vector3(.14,.075,.49)
		"net_cast":
			var net := ImmediateMesh.new()
			net.surface_begin(Mesh.PRIMITIVE_LINES)
			for i in 24:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, i*TAU/24)
				var next := ray.rotated(Vector3.UP, TAU/24)
				net.surface_add_vertex(Vector3(0,0.25,0))
				net.surface_add_vertex(ray*1.5)
				for k in range(1,7):
					var offset := Vector3.UP*(6-k)/24
					net.surface_add_vertex(ray*k*.25+offset)
					net.surface_add_vertex(next*k*.25+offset)
			net.surface_end()
			_piece(net, Color("e4c595"))
		"night_terror", "call_of_the_wild":
			var ripple := TorusMesh.new()
			ripple.inner_radius = 0.976
			ripple.outer_radius = 1
			ripple.rings = 128
			ripple.ring_segments = 6
			for i in (1 if kind == "night_terror" else 3):
				_piece(ripple, Color("582b8a") if kind == "night_terror" else Color("f2334d"))
		"rats":
			for child in get_children():
				if child.name.begins_with("Clods"):
					var pit := _piece(SphereMesh.new(), Color("311f19"))
					pit.position = Vector3(child.position.x,.04,child.position.z)
	_update_visuals()


func _process(delta: float) -> void:
	_age += delta
	if kind == "tidal_wave":
		_collapse = move_toward(_collapse, 1.0 if $Crest.emitting else 0.0, delta*.5)
	_update_visuals()


func _update_visuals() -> void:
	for i in _parts.size():
		var part := _parts[i]
		match kind:
			"tidal_wave":
				part.scale.y = maxf(.001,_collapse)
				part.visible = _collapse > 0
			"fish_shoal":
				var a := i*2.4+_age*.72+.22*sin(_age*3+i)
				var r := 1.24+fmod(i*1.43,3.3)
				part.position = Vector3(r*cos(a),-.05+.094*sin(2*a+i),r*.73*sin(a))
				part.rotation.y = atan2(-sin(a),.73*cos(a))
				part.visible = $Flecks.emitting
			"net_cast":
				var t := clampf(_age/.83,0,1)
				part.position = Vector3(0,.07+2.0*sin(t*PI),1.4*(1-t))
				part.scale = Vector3.ONE*(.06+.94*smoothstep(0,.92,t))
				_fade(part, smoothstep(.94,1.5,_age))
				if _age >= .83 and not $Splash.has_meta("cast"):
					$Splash.set_meta("cast",true)
					$Splash.restart()
			"night_terror", "call_of_the_wild":
				var night := kind == "night_terror"
				var t := clampf((_age-i*.34)/(2.96 if night else 2.32),0,1)
				var radius := maxf(.015,(30 if night else 200)*t)
				part.scale = Vector3(radius, 14 if night else 9, radius)
				part.position.y = .13+sin(PI*t)*4 if night else .17
				_fade(part, 1-.87*sin(PI*t))
			"rats":
				var size := .04+smoothstep(0,.32,_age)
				part.scale = Vector3(1.6*size,.089,size)
				_fade(part, smoothstep(1.08,2,_age))



func _fade(part: MeshInstance3D, amount: float) -> void:
	var material := part.material_override as StandardMaterial3D
	material.albedo_color.a = 1.0 - amount
