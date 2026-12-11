class_name TargetRing
extends MeshInstance3D
## The ring drawn on the ground under the hand while a miracle is in hand,
## showing how far it reaches. It hugs the land (or lies on the sea), is
## drawn over everything, shimmers round slowly in the miracle's colour,
## and turns grey and dim where the miracle can't be cast.

const SEGMENTS := 72
## How far above the ground the ring floats, so it doesn't sink into it.
const LIFT := 0.3
## How many times a painted band (Assets.TARGET_RING_TEXTURE) repeats
## round the ring, more on a wider one.
const TILE_METRES := 6.0
## The ash grey the ring turns where the miracle can't be cast: dark, so
## it still reads on grass and sand.
const REFUSED := Color(0.20, 0.16, 0.18)

var radius := 0.0
var color := Color.WHITE
## Whether the miracle can be cast where the ring is.
var ok := true

var _mesh := ImmediateMesh.new()
var _time := 0.0
var _band := _material()
var _wash := _material()


func _init() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _ready() -> void:
	_band.albedo_texture = Assets.texture_or_null(Assets.TARGET_RING_TEXTURE)


static func _material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.disable_fog = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 1
	return material


## Draws the ring [param reach] metres round [param point], following the
## height of [param terrain] (flat at the point's height without one).
func show_at(point: Vector3, reach: float, tint: Color, can_cast: bool, terrain: Terrain, delta := 0.0) -> void:
	radius = reach
	color = tint
	ok = can_cast
	_time += delta
	visible = reach > 0.0
	global_transform = Transform3D.IDENTITY
	_mesh.clear_surfaces()
	if not visible:
		return
	var base := tint if can_cast else REFUSED
	var width := clampf(reach * 0.05, 0.35, 1.4)
	var strength := 1.0 if can_cast else 0.8
	# The band: brighter in a few places that chase slowly round it. U runs
	# round it, V from the outer edge (0) to the inner (1).
	var tiles := maxf(roundf(TAU * reach / TILE_METRES), 4.0)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _band)
	for k: int in SEGMENTS + 1:
		var a := TAU * k / SEGMENTS
		var shimmer := 0.62 + 0.38 * sin(a * 6.0 - _time * 2.2)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var c := base
		c.a = 0.85 * shimmer * strength
		var u := tiles * k / SEGMENTS
		_mesh.surface_set_color(c)
		_mesh.surface_set_uv(Vector2(u, 0.0))
		_mesh.surface_add_vertex(_on_ground(point + dir * (reach + width * 0.5), terrain, point.y))
		c.a *= 0.35
		_mesh.surface_set_color(c)
		_mesh.surface_set_uv(Vector2(u, 1.0))
		_mesh.surface_add_vertex(_on_ground(point + dir * maxf(reach - width * 1.5, 0.0), terrain, point.y))
	_mesh.surface_end()
	# A faint wash inside, so the reach reads as an area.
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _wash)
	var centre := _on_ground(point, terrain, point.y)
	var inner := maxf(reach - width * 1.5, 0.0)
	var wash := base
	wash.a = 0.10 * strength
	for k: int in SEGMENTS:
		var a0 := TAU * k / SEGMENTS
		var a1 := TAU * (k + 1) / SEGMENTS
		_mesh.surface_set_color(wash)
		_mesh.surface_add_vertex(centre)
		_mesh.surface_add_vertex(_on_ground(point + Vector3(cos(a0), 0.0, sin(a0)) * inner, terrain, point.y))
		_mesh.surface_add_vertex(_on_ground(point + Vector3(cos(a1), 0.0, sin(a1)) * inner, terrain, point.y))
	_mesh.surface_end()


func hide_ring() -> void:
	visible = false
	radius = 0.0


static func _on_ground(p: Vector3, terrain: Terrain, fallback: float) -> Vector3:
	var y := maxf(terrain.height_at(p.x, p.z), 0.0) if terrain else fallback
	return Vector3(p.x, y + LIFT, p.z)
