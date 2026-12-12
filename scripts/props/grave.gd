class_name Grave
extends Node3D
## Where someone was buried: a low mound with a stake at its head. It sinks
## back into the ground after a while.

const SIZE := Vector3(0.9, 0.35, 2.0)
const SINK_TIME := 4.0
const SINK_DEPTH := 0.95

## Who lies here.
var buried_name := ""
## Whether the body could have been raised when it went in (not a child,
## not burned). Raise the Dead reaches it while the grave is fresh.
var risable := false
var female := false
## The plot it fills in a graveyard (roadmap 77), or -1 for a grave dug
## where the body lay. A graveyard's graves don't sink away.
var plot := -1
var _age := 0.0
var _visual: Node3D


## Whether Raise the Dead can still pull someone out of this grave.
func can_rise() -> bool:
	return risable and _age < Balance.GRAVE_FRESH_TIME and not is_queued_for_deletion()


## Whether Open the Graves can pull someone out of this grave, however old.
func can_be_opened() -> bool:
	return risable and not is_queued_for_deletion()


## Breaks the grave open and returns its occupant, undead, working for
## [param settlement]. Returns null if it can't rise. With [param any_age]
## (Open the Graves), old graves give up their dead too.
func rise_for(settlement: Settlement, any_age := false) -> Villager:
	if settlement == null or not (can_be_opened() if any_age else can_rise()):
		return null
	var v := settlement.spawn_villager(global_position, Jobs.Job.NONE, buried_name, false, 1 if female else 0)
	v.rotation.y = rotation.y
	v.rise_from_grave()
	risable = false
	queue_free()
	return v


func _ready() -> void:
	add_to_group("graves")
	var custom := Assets.instance_or_null(Assets.GRAVE)
	_visual = custom if custom else _make_placeholder()
	add_child(_visual)


func _physics_process(delta: float) -> void:
	_age += delta
	if plot >= 0:
		return  # Kept in a graveyard until it is dug over.
	if _age >= Balance.GRAVE_LIFETIME:
		queue_free()
		return
	var remaining := Balance.GRAVE_LIFETIME - _age
	if remaining < SINK_TIME:
		_visual.position.y = -SINK_DEPTH * (1.0 - remaining / SINK_TIME)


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
