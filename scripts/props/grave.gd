class_name Grave
extends Node3D
## Where someone was buried: a low mound with a stake at its head. It sinks
## back into the ground after a while.

const SIZE := Vector3(0.9, 0.35, 2.0)

## Who lies here.
var buried_name := ""
## Whether the body could have been raised when it went in (not a child,
## not burned). Raise the Dead reaches it while the grave is fresh.
var risable := false
var _age := 0.0


## Whether Raise the Dead can still pull someone out of this grave.
func can_rise() -> bool:
	return risable and _age < Balance.GRAVE_FRESH_TIME and not is_queued_for_deletion()


## Breaks the grave open and returns its occupant, undead, working for
## [param settlement]. Returns null if it can't rise.
func rise_for(settlement: Settlement) -> Villager:
	if not can_rise() or settlement == null:
		return null
	var v := settlement.spawn_villager(global_position, Jobs.Job.NONE, buried_name)
	v.rotation.y = rotation.y
	v.rise_from_grave()
	risable = false
	queue_free()
	return v


func _ready() -> void:
	add_to_group("graves")
	var custom := Assets.instance_or_null(Assets.GRAVE)
	add_child(custom if custom else _make_placeholder())


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= Balance.GRAVE_LIFETIME:
		queue_free()


func _make_placeholder() -> Node3D:
	var root := Node3D.new()
	var mound := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mound.mesh = mesh
	mound.scale = SIZE
	mound.position.y = -0.05
	mound.material_override = VillageStyle.material(Color(0.30, 0.20, 0.13))
	root.add_child(mound)
	var stake := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.9, 0.08)
	stake.mesh = box
	stake.position = Vector3(0.0, 0.4, -SIZE.z * 0.5)
	stake.rotation.z = 0.12  # Put in in a hurry.
	stake.material_override = VillageStyle.material(VillageStyle.POLE)
	root.add_child(stake)
	return root
