class_name Water
extends MeshInstance3D
## The sea: a large plane at sea level using shaders/water.gdshader.

@export var terrain: Terrain
@export var size := 4000.0

## There is only one sea. Set when the node enters the tree.
static var current: Water

var _ice := 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Freezes the shallows: 0 is open water, 1 a hard frost.
func set_ice(amount: float) -> void:
	var shader := material_override as ShaderMaterial
	if shader and not is_equal_approx(_ice, amount):
		_ice = amount
		shader.set_shader_parameter("ice", amount)


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.subdivide_width = 200
	plane.subdivide_depth = 200
	mesh = plane
	position = Vector3(0.0, Terrain.SEA_LEVEL, 0.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	if terrain:
		material.set_shader_parameter("terrain_heights", terrain.make_height_texture())
		material.set_shader_parameter("terrain_origin", Vector2(-terrain.half_extent, -terrain.half_extent))
		material.set_shader_parameter("terrain_size", terrain.half_extent * 2.0)
		material.set_shader_parameter("sea_floor", terrain.sea_floor)
	material_override = material
