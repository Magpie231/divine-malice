class_name VillagerModel
extends Node3D
## How a villager looks: a lean, long-limbed placeholder figure with deep
## brown skin, an undyed fibre skirt, and a wrap and headband in the job's
## colour (the accents that read from the sky). Whatever they carry is held
## above their head.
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
	Jobs.Job.CELEBRANT: Color(0.62, 0.08, 0.12),
	Jobs.Job.SOLDIER: Color(0.14, 0.12, 0.13),
}
const SKIN := Color(0.22, 0.13, 0.09)
## Undyed barkcloth and plant fibre.
const CLOTH := Color(0.58, 0.48, 0.32)
const DEAD_TINT := Color(0.45, 0.47, 0.42)
## The plague's sallow cast, and the grey-green of the risen dead.
const SICK_TINT := Color(0.42, 0.40, 0.18)
const UNDEAD_SKIN := Color(0.27, 0.32, 0.24)
## A good god's people: cloth bleached almost white, accents washed out.
const BLEACHED := Color(0.90, 0.87, 0.78)

var walking := false
var working := false
var pose := Pose.NORMAL
var fear := 0.0
var despair := 0.0
var broken := false

var _rig: Node3D
## The job-coloured wrap and headband.
var _body_material := StandardMaterial3D.new()
var _cloth_material := StandardMaterial3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _skin_material := StandardMaterial3D.new()
var _carry: Dictionary = {}  # kind -> Node3D
var _ring: MeshInstance3D
var _phase := 0.0
var _time := 0.0
var _custom: Node3D
var _anim: AnimationPlayer
var _job_color := Color.WHITE
var _flinch := 0.0
var _sick := false
var _undead := false
var _cough := 0.0
var _bleached := false
var _spear: MeshInstance3D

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
	_show_spear(job == Jobs.Job.SOLDIER)


## Soldiers carry a tall spear upright at their side (placeholder only).
func _show_spear(on: bool) -> void:
	if _custom:
		return
	if on and _spear == null:
		_spear = MeshInstance3D.new()
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.025
		shaft.bottom_radius = 0.03
		shaft.height = 2.4
		_spear.mesh = shaft
		_spear.position = Vector3(0.38, 1.15, -0.05)
		_spear.material_override = _flat(Color(0.30, 0.22, 0.15))
		var tip := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.06
		cone.height = 0.3
		tip.mesh = cone
		tip.position.y = 1.35
		tip.material_override = _flat(Color(0.75, 0.74, 0.70))
		_spear.add_child(tip)
		_rig.add_child(_spear)
	if _spear:
		_spear.visible = on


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
	if _bleached:
		_body_material.albedo_color = _body_material.albedo_color.lerp(BLEACHED, 0.6)
	if _undead:
		_body_material.albedo_color = _job_color.darkened(0.45)


## A good god's follower: bleached cloth. Off again once converted.
func set_bleached(on: bool) -> void:
	if on == _bleached or pose == Pose.DEAD:
		return
	_bleached = on
	if not _undead:
		_cloth_material.albedo_color = BLEACHED if on else CLOTH
	_apply_tunic()


## Sick with the plague: a sallow cast to the skin, and a cough now and then.
func set_sick(on: bool) -> void:
	_sick = on
	if not _undead and pose != Pose.DEAD:
		_skin_material.albedo_color = SKIN.lerp(SICK_TINT, 0.5) if on else SKIN


## Risen from the dead: grey-green skin, mouldering cloth, arms out in
## front, a stiff shamble.
func set_undead() -> void:
	_undead = true
	_sick = false
	pose = Pose.NORMAL
	_skin_material.albedo_color = UNDEAD_SKIN
	_cloth_material.albedo_color = CLOTH.darkened(0.45)
	_apply_tunic()
	set_carry("")


func set_carry(kind: String) -> void:
	for k: String in _carry:
		_carry[k].visible = (k == kind)
	# Arms up to hold the load overhead, or down at their sides (out in
	# front, for the undead).
	for k: int in _arms.size():
		_arms[k].rotation.z = (PI * 0.9 if kind != "" else 0.12) * (1.0 if k == 0 else -1.0)
		_arms[k].rotation.x = -1.3 if _undead and kind == "" else 0.0


func set_selected(on: bool) -> void:
	if _ring:
		_ring.visible = on


## Burnt black (by fire or lightning). Call after set_dead.
func set_charred() -> void:
	var soot := Color(0.07, 0.06, 0.06)
	_body_material.albedo_color = soot
	_cloth_material.albedo_color = soot
	_skin_material.albedo_color = soot


func set_dead() -> void:
	pose = Pose.DEAD
	_body_material.albedo_color = _body_material.albedo_color.lerp(DEAD_TINT, 0.7)
	_cloth_material.albedo_color = CLOTH.lerp(DEAD_TINT, 0.5)
	_skin_material.albedo_color = SKIN.lerp(DEAD_TINT, 0.35)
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
			if _sick:
				_cough -= delta
				if _cough <= 0.0:
					_cough = randf_range(2.0, 5.0)
					_flinch = 0.3  # A doubled-up cough.
			if _flinch > 0.0:
				_rig.position.y = -sin(_flinch / 0.5 * PI) * 0.35
			if fear > 0.5:
				_rig.position.x += sin(_time * 40.0) * 0.03 * (fear - 0.5) * 2.0
			if broken and not walking:
				_rig.rotation.x = -0.45  # Head hung.
			elif working:
				# A rhythmic bow: chopping, digging, hauling in a line.
				_rig.rotation.x = -absf(sin(_time * 4.0)) * 0.55
			elif walking and _undead:
				# A stiff, lurching shamble.
				_phase += delta * 5.0
				_rig.position.y = absf(sin(_phase)) * 0.05
				_rig.rotation.z = sin(_phase) * 0.18
			elif walking:
				_phase += delta * 9.0
				_rig.position.y = absf(sin(_phase)) * 0.12
				_rig.rotation.z = sin(_phase) * 0.06
		# Legs stride while walking and stand still otherwise.
	var stride := sin(_phase) * 0.6 if walking and pose == Pose.NORMAL else 0.0
	for k: int in _legs.size():
		_legs[k].rotation.x = stride * (1.0 if k == 0 else -1.0)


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
	_cloth_material.albedo_color = CLOTH
	_cloth_material.roughness = 1.0
	_skin_material.albedo_color = SKIN
	_skin_material.roughness = 0.7
	_rig = Node3D.new()
	add_child(_rig)
	# Long thin legs, pivoting at the hip.
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.1 * side, 0.62, 0.0)
		_rig.add_child(hip)
		_limb(hip, 0.075, 0.62, _skin_material)
		_legs.append(hip)
	_part(_cylinder(0.19, 0.30, 0.48), Vector3(0.0, 0.78, 0.0), _cloth_material)  # Skirt.
	_part(_cylinder(0.23, 0.17, 0.5), Vector3(0.0, 1.24, 0.0), _body_material)  # Wrap, in the job's colour.
	# Arms, pivoting at the shoulder.
	for side: float in [1.0, -1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.27 * side, 1.44, 0.0)
		shoulder.rotation.z = 0.12 * side
		_rig.add_child(shoulder)
		_limb(shoulder, 0.055, 0.62, _skin_material)
		_arms.append(shoulder)
	_part(_cylinder(0.07, 0.08, 0.12), Vector3(0.0, 1.53, 0.0), _skin_material)  # Neck.
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.38
	head.radial_segments = 8
	head.rings = 5
	_part(head, Vector3(0.0, 1.7, 0.0), _skin_material)
	_part(_cylinder(0.175, 0.175, 0.07), Vector3(0.0, 1.76, 0.0), _body_material)  # Headband.
	# A nose, so you can tell which way they're facing (-Z).
	var nose := BoxMesh.new()
	nose.size = Vector3(0.07, 0.08, 0.1)
	_part(nose, Vector3(0.0, 1.68, -0.17), _skin_material)


func _part(mesh: Mesh, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	(parent if parent else _rig).add_child(instance)
	return instance


## A limb hanging down from [param joint].
func _limb(joint: Node3D, radius: float, length: float, material: Material) -> void:
	_part(_cylinder(radius, radius * 0.8, length), Vector3(0.0, -length * 0.5, 0.0), material, joint)


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 7
	return mesh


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
