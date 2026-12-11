class_name Water
extends MeshInstance3D
## The sea: a large plane at sea level using shaders/water.gdshader. Its
## swell follows the wind and its roughness the weather; the ripple and foam
## textures are the artist's (WI-62) or noise made here.

@export var terrain: Terrain
@export var size := 4000.0

## There is only one sea. Set when the node enters the tree.
static var current: Water

var _ice := 0.0
var _rough := 0.0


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
	material.set_shader_parameter("ripples", _texture(Assets.WATER_RIPPLES, true))
	material.set_shader_parameter("foam_pattern", _texture(Assets.WATER_FOAM, false))
	material_override = material


func _process(delta: float) -> void:
	var shader := material_override as ShaderMaterial
	var weather := Weather.current
	if shader == null or weather == null:
		return
	# Storm clouds and a gale make a rough, grey sea; it calms slowly.
	var want := clampf(weather.overcast * 0.6 + (0.5 if weather.is_gale() else 0.0), 0.0, 1.0)
	_rough = move_toward(_rough, want, delta * 0.05)
	shader.set_shader_parameter("wind", weather.wind)
	shader.set_shader_parameter("rough_sea", _rough)


## The artist's texture at [param path], or tiling noise: ripples as a
## normal map, or a foam pattern of cells.
static func _texture(path: String, normal: bool) -> Texture2D:
	var custom := Assets.texture_or_null(path)
	if custom:
		return custom
	var noise := FastNoiseLite.new()
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	if normal:
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.035
		noise.fractal_octaves = 3
		tex.as_normal_map = true
		tex.bump_strength = 6.0
	else:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.frequency = 0.03
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.fractal_octaves = 2
	tex.noise = noise
	return tex
