class_name Arrow
extends Node3D
## An arrow in flight from an archer to their foe (or a practice butt). It
## flies on a shallow arc at Balance.ARROW_SPEED, following the foe as it
## goes, and lands the blow on arrival ([method Villager.land_arrow]): it
## takes time, so a foe can be dead, grabbed or indoors before it arrives.
## A practice arrow just sticks in the straw for a while.

var shooter: Villager
var foe: Villager
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flight := 0.5
var _time := 0.0
var _arc := 1.0
var _stuck := -1.0


## Looses an arrow from [param from] at [param target_foe] (or, with no
## foe, at the point [param at]). Returns it, already in the tree under
## [param parent].
static func loose(parent: Node, archer: Villager, from: Vector3, target_foe: Villager, at := Vector3.ZERO) -> Arrow:
	var arrow := Arrow.new()
	arrow.shooter = archer
	arrow.foe = target_foe
	arrow._from = from
	arrow._to = target_foe.global_position + Vector3.UP * 1.1 if target_foe else at
	var length := from.distance_to(arrow._to)
	arrow._flight = maxf(length / Balance.ARROW_SPEED, 0.15)
	arrow._arc = length * 0.08
	parent.add_child(arrow)
	arrow.top_level = true
	arrow.global_position = from
	return arrow


func _ready() -> void:
	add_to_group("arrows")
	add_child(_make_visual())


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if _stuck >= 0.0:
		_stuck -= dt
		if _stuck <= 0.0:
			queue_free()
		return
	_time += dt
	if foe and is_instance_valid(foe) and foe.is_alive() and not foe.is_held and not foe.indoors:
		_to = foe.global_position + Vector3.UP * 1.1  # It follows them.
	var t := clampf(_time / _flight, 0.0, 1.0)
	var at := _from.lerp(_to, t) + Vector3.UP * sin(t * PI) * _arc
	var ahead := _from.lerp(_to, minf(t + 0.05, 1.0)) + Vector3.UP * sin(minf(t + 0.05, 1.0) * PI) * _arc
	global_position = at
	if ahead.distance_to(at) > 0.001:
		look_at(ahead, Vector3.UP if absf((ahead - at).normalized().y) < 0.99 else Vector3.RIGHT)
	if t >= 1.0:
		_arrive()


func _arrive() -> void:
	if foe:
		if shooter and is_instance_valid(shooter):
			shooter.land_arrow(foe)
		queue_free()
		return
	# Practice: it stands in the butt a while.
	Sound.play(&"deliver", global_position, -10.0)
	_stuck = 4.0


static var _shaft_mesh: CylinderMesh
static var _shaft_material: StandardMaterial3D
static var _fletch_mesh: BoxMesh
static var _fletch_material: StandardMaterial3D


## The placeholder, exaggerated so it reads from the high camera: a thick
## dark shaft and a pale flight of feathers at the back.
func _make_visual() -> Node3D:
	if _shaft_mesh == null:
		_shaft_mesh = CylinderMesh.new()
		_shaft_mesh.top_radius = 0.05
		_shaft_mesh.bottom_radius = 0.05
		_shaft_mesh.height = 1.3
		_shaft_mesh.radial_segments = 4
		_shaft_mesh.rings = 1
		_shaft_material = StandardMaterial3D.new()
		_shaft_material.albedo_color = Color(0.32, 0.22, 0.14)
		_fletch_mesh = BoxMesh.new()
		_fletch_mesh.size = Vector3(0.36, 0.36, 0.32)
		_fletch_material = StandardMaterial3D.new()
		_fletch_material.albedo_color = Color(0.93, 0.9, 0.8)
		_fletch_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var root := Node3D.new()
	var shaft := MeshInstance3D.new()
	shaft.mesh = _shaft_mesh
	shaft.material_override = _shaft_material
	shaft.rotation_degrees.x = 90.0  # Along -Z, the way look_at points.
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shaft)
	var fletch := MeshInstance3D.new()
	fletch.mesh = _fletch_mesh
	fletch.material_override = _fletch_material
	fletch.position = Vector3(0, 0, 0.5)
	fletch.rotation_degrees.z = 45.0
	fletch.scale = Vector3(1.0, 0.12, 1.0)  # A flat cross of feathers.
	fletch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fletch)
	var fletch2 := fletch.duplicate() as MeshInstance3D
	fletch2.rotation_degrees.z = -45.0
	root.add_child(fletch2)
	return root
