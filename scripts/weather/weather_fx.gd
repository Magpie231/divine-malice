class_name WeatherFx
extends Node3D
## The weather made visible round the camera (environment pass, roadmap 60;
## designed by Claude): in a strong wind, leaves and dust stream past over
## the land the god is looking at, thick in a gale; in a heatwave the air
## shimmers above the ground. The leaves are the artist's
## (assets/effects/gale_debris.tscn, WI-71) or drawn here; the shimmer uses
## the artist's haze map (assets/textures/fx/heat_haze.png) if there is one.

## Wind (m/s) at which the first leaves start to fly, and at which they
## stream thickest.
const BREEZE := 9.0
const GALE := 22.0
## The box round the camera's focus that debris is blown through.
const SPREAD := Vector3(80.0, 10.0, 80.0)

var weather: Weather
var _debris: Node3D
var _particles: Array[CPUParticles3D] = []
var _haze: ColorRect
var _haze_material: ShaderMaterial
var _heat := 0.0
## Each particle node's full amount, thinned in quarters with the wind.
var _full := {}


func _ready() -> void:
	_debris = Assets.instance_or_null(Assets.FX_GALE)
	if _debris == null:
		_debris = _make_debris()
	add_child(_debris)
	for node in _debris.find_children("*", "CPUParticles3D", true, false):
		_particles.append(node as CPUParticles3D)
	if _debris is CPUParticles3D:
		_particles.append(_debris as CPUParticles3D)
	for p in _particles:
		p.emitting = false
		_full[p] = p.amount
	var layer := CanvasLayer.new()
	layer.layer = -10  # Under the interface.
	add_child(layer)
	_haze = ColorRect.new()
	_haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haze_material = ShaderMaterial.new()
	_haze_material.shader = load("res://shaders/heat_haze.gdshader")
	var tex := Assets.texture_or_null(Assets.HEAT_HAZE_TEXTURE)
	if tex:
		_haze_material.set_shader_parameter("haze_map", tex)
		_haze_material.set_shader_parameter("has_map", true)
	_haze.material = _haze_material
	_haze.visible = false
	layer.add_child(_haze)


func _process(delta: float) -> void:
	if weather == null or not is_instance_valid(weather):
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		# The middle of what the camera sees, on the ground.
		var forward := -camera.global_basis.z
		var focus := camera.global_position
		if forward.y < -0.05:
			focus += forward * ((camera.global_position.y - 4.0) / -forward.y)
		_debris.global_position = Vector3(focus.x, focus.y + 3.0, focus.z)
	var speed := weather.wind.length()
	var strength := clampf((speed - BREEZE) / (GALE - BREEZE), 0.0, 1.0)
	var dir := Vector3(weather.wind.x, 0.0, weather.wind.y).normalized() if speed > 0.1 else Vector3.RIGHT
	for p in _particles:
		p.emitting = strength > 0.0
		var want := maxi(1, roundi(int(_full[p]) * ceilf(strength * 4.0) / 4.0))
		if strength > 0.0 and p.amount != want:
			p.amount = want
		p.direction = (dir + Vector3.UP * 0.15).normalized()
		p.initial_velocity_min = speed * 0.6
		p.initial_velocity_max = speed * 1.0
		p.gravity = dir * speed * 0.3 + Vector3.DOWN * 1.5
	var target := 1.0 if weather.is_heatwave() else 0.0
	_heat = move_toward(_heat, target, delta / 4.0)
	_haze.visible = _heat > 0.01
	if _haze.visible:
		_haze_material.set_shader_parameter("strength", _heat)


## Placeholder debris: tumbling leaves and low puffs of dust.
static func _make_debris() -> Node3D:
	var root := Node3D.new()
	root.name = "GaleDebris"
	var leaves := CPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.amount = 220
	leaves.lifetime = 4.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = SPREAD * 0.5
	leaves.spread = 25.0
	leaves.angular_velocity_min = -360.0
	leaves.angular_velocity_max = 360.0
	leaves.particle_flag_rotate_y = true
	leaves.scale_amount_min = 0.6
	leaves.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.42, 0.36, 0.16))
	ramp.set_color(1, Color(0.30, 0.34, 0.14))
	leaves.color_initial_ramp = ramp
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.35, 0.22)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_mat.roughness = 0.9
	leaf.material = leaf_mat
	leaves.mesh = leaf
	root.add_child(leaves)
	var dust := CPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 40
	dust.lifetime = 3.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(SPREAD.x * 0.5, 1.0, SPREAD.z * 0.5)
	dust.spread = 10.0
	dust.scale_amount_min = 3.0
	dust.scale_amount_max = 7.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.55, 0.45, 0.35, 0.0))
	fade.add_point(0.3, Color(0.55, 0.45, 0.35, 0.22))
	fade.set_color(fade.get_point_count() - 1, Color(0.55, 0.45, 0.35, 0.0))
	dust.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(1.0, 0.6)
	var puff_mat := StandardMaterial3D.new()
	puff_mat.vertex_color_use_as_albedo = true
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff_mat.albedo_texture = _soft_dot()
	puff.material = puff_mat
	dust.mesh = puff
	root.add_child(dust)
	return root


static func _soft_dot() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	return tex
