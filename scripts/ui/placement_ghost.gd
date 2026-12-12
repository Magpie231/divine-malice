class_name PlacementGhost
extends Node3D
## The building shown while one is being placed (roadmap 67): the finished
## building itself (the artist's model or the placeholder, as the build
## menu's portrait shows it), drawn see-through in a pale wash of the
## interface's colour with a soft rim, sitting at the height and turn it
## will be built at, with its footprint and door side marked on the ground.
## Red where it can't go. It swings round to a new turn rather than
## snapping.
##
## BuildPlacer owns it and calls [method show_at] as the pointer moves.

const LOOK := preload("res://shaders/placement_ghost.gdshader")
const DEPTH := preload("res://shaders/placement_ghost_depth.gdshader")
const FOOTPRINT := preload("res://shaders/placement_footprint.gdshader")
## The interface's own pale, and its red.
const OK_TINT := Color(0.96, 0.92, 0.84)
const BAD_TINT := Color(0.97, 0.24, 0.26)
const OK_BEAT := 2.4
const BAD_BEAT := 6.0
## How fast it swings round to a new turn.
const TURN_RATE := 14.0
## How finely the footprint follows the ground, in metres.
const DRAPE_STEP := 1.0
const DRAPE_LIFT := 0.08

## The kind shown, or -1.
var kind := -1
## Whether it can go where it stands.
var fits := true
## The yaw it is turning to.
var target_yaw := 0.0
## The model shown for each kind, built the first time it is placed.
var models := {}
var footprint: MeshInstance3D

var _passes := {}  # Source material (or null) -> its depth pass, whose next pass is the look.
var _footprint_material := ShaderMaterial.new()
var _drape_key := ""
var _shown := false


func _ready() -> void:
	top_level = true
	visible = false
	footprint = MeshInstance3D.new()
	footprint.name = "Footprint"
	footprint.top_level = true
	footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_footprint_material.shader = FOOTPRINT
	_footprint_material.render_priority = -1
	footprint.material_override = _footprint_material
	add_child(footprint)
	_tint()


## Shows [param building] standing at [param at] (its ground height
## included) turned [param quarter] quarters, pale if [param ok] and red if
## not. The footprint is draped over [param terrain] where there is one.
func show_at(building: BuildingDefs.Kind, at: Vector3, quarter: int, ok: bool, terrain: Terrain = null) -> void:
	if building != kind:
		kind = building
		for k: int in models:
			(models[k] as Node3D).visible = k == kind
		if not models.has(kind):
			models[kind] = _make_model(kind)
	if ok != fits:
		fits = ok
		_tint()
	target_yaw = quarter * PI * 0.5
	if not at.is_equal_approx(global_position):
		# The hut that will be built here, of its three looks.
		House.pick_variant(model(), at)
	global_position = at
	if not _shown:
		rotation.y = target_yaw
		_shown = true
	_drape(at, quarter, terrain)
	visible = true


func hide_ghost() -> void:
	visible = false
	_shown = false


## The model in use for the kind shown.
func model() -> Node3D:
	return models.get(kind)


func _process(delta: float) -> void:
	if visible:
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-TURN_RATE * delta))


func _make_model(building: BuildingDefs.Kind) -> Node3D:
	var size := BuildingDefs.size(building)
	var made := BuildPortraits.model_for(building, size)
	if made == null:
		# A plain block of the building's size, if it has no look at all.
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		var tall := maxf(BuildingDefs.height(building), 0.4)
		box.size = Vector3(size.x, tall, size.y)
		block.mesh = box
		block.position.y = tall * 0.5
		made = Node3D.new()
		made.add_child(block)
	made.name = "Model_%s" % BuildPortraits.FILES.get(building, building)
	# Nothing in it runs: no clips, no scripts, no flames, no lamps.
	made.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(made)
	_ghostify(made)
	return made


## Turns every part of [param root] see-through and quiet.
func _ghostify(root: Node) -> void:
	for node: Node in root.find_children("*", "", true, false) + [root]:
		if node is Light3D or node is GPUParticles3D or node is CPUParticles3D or node is Label3D or node is SpriteBase3D:
			(node as Node3D).visible = false
			continue
		if node is CollisionObject3D:
			(node as CollisionObject3D).collision_layer = 0
			(node as CollisionObject3D).collision_mask = 0
		if node is MeshInstance3D:
			var instance := node as MeshInstance3D
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.material_override = null
			if instance.mesh:
				for surface: int in instance.mesh.get_surface_count():
					var source := instance.get_active_material(surface)
					instance.set_surface_override_material(surface, _ghost_material(source))
		elif node is GeometryInstance3D:
			var geometry := node as GeometryInstance3D
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			geometry.material_override = _ghost_material(null)


## The ghost's two passes standing in for [param source]: a depth pass and
## the see-through look after it. Cut-out materials keep their cut.
func _ghost_material(source: Material) -> ShaderMaterial:
	var base := source as BaseMaterial3D
	var cut: Texture2D = null
	if base and base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and base.albedo_texture:
		cut = base.albedo_texture
	var key: Variant = source if cut else null
	if _passes.has(key):
		return _passes[key]
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.render_priority = 1
	var depth := ShaderMaterial.new()
	depth.shader = DEPTH
	depth.render_priority = 0
	depth.next_pass = look
	for pass_material: ShaderMaterial in [look, depth]:
		pass_material.set_shader_parameter("use_cut", cut != null)
		if cut:
			pass_material.set_shader_parameter("cut", cut)
			pass_material.set_shader_parameter("uv_scale", base.uv1_scale)
			pass_material.set_shader_parameter("uv_offset", base.uv1_offset)
	_passes[key] = depth
	_tint_look(look)
	return depth


func _tint() -> void:
	for depth: ShaderMaterial in _passes.values():
		_tint_look(depth.next_pass as ShaderMaterial)
	_footprint_material.set_shader_parameter("tint", tint())
	_footprint_material.set_shader_parameter("beat", OK_BEAT if fits else BAD_BEAT)


func _tint_look(look: ShaderMaterial) -> void:
	look.set_shader_parameter("tint", tint())
	look.set_shader_parameter("beat", OK_BEAT if fits else BAD_BEAT)


## The colour it is drawn in.
func tint() -> Color:
	return OK_TINT if fits else BAD_TINT


## Lays the footprint over the ground, rebuilt only when it moves or turns.
func _drape(at: Vector3, quarter: int, terrain: Terrain) -> void:
	var size := BuildingDefs.size(kind)
	var key := "%d %s %d" % [kind, at, quarter]
	if key == _drape_key:
		return
	_drape_key = key
	_footprint_material.set_shader_parameter("size", size)
	var turn := Basis(Vector3.UP, quarter * PI * 0.5)
	var nx := maxi(2, ceili(size.x / DRAPE_STEP))
	var nz := maxi(2, ceili(size.y / DRAPE_STEP))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in nz + 1:
		for i: int in nx + 1:
			var uv := Vector2(float(i) / nx, float(j) / nz)
			var local := Vector3((uv.x - 0.5) * size.x, 0.0, (uv.y - 0.5) * size.y)
			var p := Vector3(at.x, 0.0, at.z) + turn * local
			p.y = (terrain.height_at(p.x, p.z) if terrain else at.y) + DRAPE_LIFT
			st.set_uv(uv)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	for j: int in nz:
		for i: int in nx:
			var a := j * (nx + 1) + i
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			st.add_index(a)
			st.add_index(c)
			st.add_index(b)
			st.add_index(b)
			st.add_index(c)
			st.add_index(d)
	footprint.mesh = st.commit()
	footprint.global_transform = Transform3D.IDENTITY
