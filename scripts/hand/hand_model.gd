class_name HandModel
extends Node3D
## Placeholder god hand built from primitives: a gaunt, clawed left hand.
## Palm faces down, fingers point along -Z, thumb on +X, forearm rising
## back towards the camera along +Z. curl 0 = flat, 1 = closed fist.
##
## If an artist's model exists in the Assets.HAND slot it is shown instead,
## and this script only drives its animation (see AGENTS.md for the rig spec).

const SKIN := Color(0.46, 0.37, 0.50)
const CLAW := Color(0.22, 0.04, 0.07)

var curl := 0.2

var _target_curl := 0.2
var _joints: Array[Node3D] = []
var _joint_max_degrees := PackedFloat32Array()
var _custom: Node3D = null
var _anim: AnimationPlayer = null


func _ready() -> void:
	_custom = Assets.instance_or_null(Assets.HAND)
	if _custom:
		add_child(_custom)
		_anim = _custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_build_placeholder()
	rotation_degrees.x = -10.0


func set_curl(value: float) -> void:
	_target_curl = clampf(value, 0.0, 1.0)


func _process(delta: float) -> void:
	curl = lerpf(curl, _target_curl, 1.0 - exp(-14.0 * delta))
	if _anim:
		_drive_custom()
		return
	for k: int in _joints.size():
		_joints[k].rotation.x = -deg_to_rad(_joint_max_degrees[k]) * curl


func _drive_custom() -> void:
	# A custom hand provides a "curl" animation from flat (0 s) to fist (1 s);
	# we scrub it rather than play it.
	if _anim.has_animation("curl"):
		if _anim.current_animation != "curl":
			_anim.play("curl")
			_anim.pause()
		_anim.seek(curl, true)


func _build_placeholder() -> void:
	var skin := _material(SKIN, 0.75)
	var claw := _material(CLAW, 0.35)

	var palm := MeshInstance3D.new()
	var palm_mesh := BoxMesh.new()
	palm_mesh.size = Vector3(1.7, 0.5, 1.9)
	palm.mesh = palm_mesh
	palm.material_override = skin
	add_child(palm)

	var arm := MeshInstance3D.new()
	var arm_mesh := CylinderMesh.new()
	arm_mesh.top_radius = 0.5
	arm_mesh.bottom_radius = 0.62
	arm_mesh.height = 3.2
	arm.mesh = arm_mesh
	arm.material_override = skin
	# Tilt the cylinder's Y axis towards (0, sin 25°, cos 25°): up and back.
	arm.rotation_degrees.x = 65.0
	arm.position = Vector3(0.0, 0.0, 0.9) + Vector3(0.0, sin(deg_to_rad(25.0)), cos(deg_to_rad(25.0))) * 1.6
	add_child(arm)

	# Fingers, from the thumb side (+X) outwards: index, middle, ring, little.
	var fingers := [
		[0.6, 1.15, 0.17],
		[0.2, 1.3, 0.18],
		[-0.2, 1.2, 0.17],
		[-0.6, 0.9, 0.15],
	]
	for f: Array in fingers:
		var root := Node3D.new()
		root.position = Vector3(f[0], 0.0, -0.95)
		add_child(root)
		_add_finger(root, f[1], f[2], skin, claw)

	var thumb_root := Node3D.new()
	thumb_root.position = Vector3(0.85, -0.05, -0.15)
	thumb_root.rotation_degrees.y = -50.0
	add_child(thumb_root)
	_add_finger(thumb_root, 0.9, 0.19, skin, claw)


func _add_finger(root: Node3D, length: float, radius: float, skin: Material, claw: Material) -> void:
	var knuckle := _segment(root, length * 0.55, radius, skin)
	_register_joint(knuckle, 65.0)
	var middle := Node3D.new()
	middle.position = Vector3(0.0, 0.0, -length * 0.55)
	knuckle.add_child(middle)
	var tip := _segment(middle, length * 0.45, radius * 0.85, skin)
	_register_joint(middle, 80.0)
	# The claw: a cone continuing the last segment.
	var claw_mesh := CylinderMesh.new()
	claw_mesh.top_radius = 0.0
	claw_mesh.bottom_radius = radius * 0.8
	claw_mesh.height = 0.45
	var claw_instance := MeshInstance3D.new()
	claw_instance.mesh = claw_mesh
	claw_instance.material_override = claw
	claw_instance.rotation_degrees.x = -100.0
	claw_instance.position = Vector3(0.0, -0.04, -length * 0.45 - 0.18)
	tip.add_child(claw_instance)


## A capsule pointing along -Z from its pivot. Returns the pivot.
func _segment(parent: Node3D, length: float, radius: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = length + radius * 2.0
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.rotation_degrees.x = -90.0
	mesh.position = Vector3(0.0, 0.0, -length * 0.5)
	pivot.add_child(mesh)
	return pivot


func _register_joint(joint: Node3D, max_degrees: float) -> void:
	_joints.append(joint)
	_joint_max_degrees.append(max_degrees)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m
