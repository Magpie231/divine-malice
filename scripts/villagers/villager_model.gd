class_name VillagerModel
extends Node3D
## How a villager looks: a placeholder figure in a tunic coloured by job,
## with whatever they carry held above their head so it reads from the sky.
## Animation is procedural until an artist's model fills the Assets.VILLAGER
## slot (see AGENTS.md for the animation names it must provide).

enum Pose { NORMAL, HELD, FLAIL, DEAD }

const JOB_COLORS := {
	Jobs.Job.NONE: Color(0.80, 0.72, 0.56),
	Jobs.Job.WOODCUTTER: Color(0.58, 0.34, 0.17),
	Jobs.Job.QUARRIER: Color(0.50, 0.52, 0.58),
	Jobs.Job.FARMER: Color(0.86, 0.70, 0.22),
	Jobs.Job.FISHER: Color(0.24, 0.46, 0.72),
	Jobs.Job.BUILDER: Color(0.78, 0.40, 0.18),
	Jobs.Job.WORSHIPPER: Color(0.37, 0.17, 0.45),
}
const SKIN := Color(0.88, 0.70, 0.56)
const DEAD_TINT := Color(0.45, 0.47, 0.42)

var walking := false
var working := false
var pose := Pose.NORMAL
var fear := 0.0
var despair := 0.0
var broken := false

var _rig: Node3D
var _body_material := StandardMaterial3D.new()
var _skin_material := StandardMaterial3D.new()
var _carry: Dictionary = {}  # kind -> Node3D
var _ring: MeshInstance3D
var _phase := 0.0
var _time := 0.0
var _custom: Node3D
var _anim: AnimationPlayer
var _job_color := Color.WHITE
var _flinch := 0.0

static var _ring_material: StandardMaterial3D
static var _carry_meshes: Dictionary = {}
static var _carry_materials: Dictionary = {}


func _ready() -> void:
	_phase = randf() * TAU
	_custom = Assets.instance_or_null(Assets.VILLAGER)
	if _custom:
		add_child(_custom)
		_rig = _custom
		_anim = _custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_build_placeholder()
	_build_carry_items()
	_build_ring()


func set_job(job: Jobs.Job) -> void:
	_job_color = JOB_COLORS.get(job, JOB_COLORS[Jobs.Job.NONE])
	_apply_tunic()


## Fear makes them tremble; despair drains the colour from their clothes
## and, once broken, they slump.
func set_mood(new_fear: float, new_despair: float, is_broken: bool) -> void:
	fear = new_fear
	broken = is_broken
	if absf(new_despair - despair) > 0.02:
		despair = new_despair
		_apply_tunic()


## A start of fright: a quick duck.
func flinch() -> void:
	_flinch = 0.5


func _apply_tunic() -> void:
	if pose == Pose.DEAD:
		return
	var grey := Color(_job_color.get_luminance(), _job_color.get_luminance(), _job_color.get_luminance())
	_body_material.albedo_color = _job_color.lerp(grey, despair * 0.7)


func set_carry(kind: String) -> void:
	for k: String in _carry:
		_carry[k].visible = (k == kind)


func set_selected(on: bool) -> void:
	if _ring:
		_ring.visible = on


## Burnt black (by fire or lightning). Call after set_dead.
func set_charred() -> void:
	var soot := Color(0.07, 0.06, 0.06)
	_body_material.albedo_color = soot
	_skin_material.albedo_color = soot


func set_dead() -> void:
	pose = Pose.DEAD
	_body_material.albedo_color = _body_material.albedo_color.lerp(DEAD_TINT, 0.7)
	_skin_material.albedo_color = SKIN.lerp(DEAD_TINT, 0.8)
	set_carry("")
	set_selected(false)


func _process(delta: float) -> void:
	_time += delta
	if _anim:
		_play_custom()
		return
	if _rig == null:
		return
	_rig.position = Vector3.ZERO
	_rig.rotation = Vector3.ZERO
	_flinch = maxf(_flinch - delta, 0.0)
	match pose:
		Pose.HELD:
			_rig.rotation.z = sin(_time * 12.0) * 0.35
			_rig.rotation.x = sin(_time * 9.0) * 0.2
		Pose.FLAIL:
			_rig.rotation.z = sin(_time * 22.0) * 0.6
		Pose.DEAD:
			pass
		_:
			if _flinch > 0.0:
				_rig.position.y = -sin(_flinch / 0.5 * PI) * 0.35
			if fear > 0.5:
				_rig.position.x += sin(_time * 40.0) * 0.03 * (fear - 0.5) * 2.0
			if broken and not walking:
				_rig.rotation.x = -0.45  # Head hung.
			elif working:
				# A rhythmic bow: chopping, digging, hauling in a line.
				_rig.rotation.x = -absf(sin(_time * 4.0)) * 0.55
			elif walking:
				_phase += delta * 9.0
				_rig.position.y = absf(sin(_phase)) * 0.12
				_rig.rotation.z = sin(_phase) * 0.06


func _play_custom() -> void:
	var anim_name := "idle"
	match pose:
		Pose.HELD:
			anim_name = "held"
		Pose.FLAIL:
			anim_name = "flail"
		Pose.DEAD:
			anim_name = "dead"
		_:
			if working:
				anim_name = "work"
			elif walking:
				anim_name = "carry" if _any_carry_visible() else "walk"
	if _anim.has_animation(anim_name) and _anim.current_animation != anim_name:
		_anim.play(anim_name)


func _any_carry_visible() -> bool:
	for k: String in _carry:
		if _carry[k].visible:
			return true
	return false


func _build_placeholder() -> void:
	_body_material.roughness = 0.9
	_skin_material.albedo_color = SKIN
	_skin_material.roughness = 0.8
	_rig = Node3D.new()
	add_child(_rig)
	var body := MeshInstance3D.new()
	var tunic := CylinderMesh.new()
	tunic.top_radius = 0.2
	tunic.bottom_radius = 0.36
	tunic.height = 1.15
	tunic.radial_segments = 8
	body.mesh = tunic
	body.material_override = _body_material
	body.position.y = 0.62
	_rig.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	sphere.radial_segments = 10
	sphere.rings = 6
	head.mesh = sphere
	head.material_override = _skin_material
	head.position.y = 1.45
	_rig.add_child(head)
	# A nose, so you can tell which way they're facing (-Z).
	var nose := MeshInstance3D.new()
	var nose_box := BoxMesh.new()
	nose_box.size = Vector3(0.08, 0.08, 0.14)
	nose.mesh = nose_box
	nose.material_override = _skin_material
	nose.position = Vector3(0.0, 1.43, -0.25)
	_rig.add_child(nose)


func _build_carry_items() -> void:
	if _carry_meshes.is_empty():
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.16
		log_mesh.bottom_radius = 0.16
		log_mesh.height = 1.3
		log_mesh.radial_segments = 6
		var stone := BoxMesh.new()
		stone.size = Vector3(0.55, 0.45, 0.5)
		var sack := SphereMesh.new()
		sack.radius = 0.33
		sack.height = 0.6
		sack.radial_segments = 8
		sack.rings = 5
		_carry_meshes = {"wood": log_mesh, "stone": stone, "food": sack}
		_carry_materials = {
			"wood": _flat(Color(0.50, 0.32, 0.16)),
			"stone": _flat(Color(0.62, 0.60, 0.57)),
			"food": _flat(Color(0.88, 0.80, 0.50)),
		}
	for kind: String in _carry_meshes:
		var item := MeshInstance3D.new()
		item.mesh = _carry_meshes[kind]
		item.material_override = _carry_materials[kind]
		item.position.y = 1.95
		if kind == "wood":
			item.rotation_degrees.z = 90.0
		item.visible = false
		_rig.add_child(item)
		_carry[kind] = item


func _build_ring() -> void:
	if _ring_material == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.72, 0.85, 1.0])
		gradient.colors = PackedColorArray([
			Color(0.9, 0.15, 0.25, 0.0), Color(0.9, 0.15, 0.25, 0.0), Color(0.95, 0.2, 0.3, 0.95),
			Color(0.95, 0.2, 0.3, 0.6), Color(0.9, 0.15, 0.25, 0.0),
		])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		_ring_material = StandardMaterial3D.new()
		_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	quad.orientation = PlaneMesh.FACE_Y
	_ring = MeshInstance3D.new()
	_ring.mesh = quad
	_ring.material_override = _ring_material
	_ring.position.y = 0.08
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
