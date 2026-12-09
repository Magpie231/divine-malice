class_name Grabbable
extends RigidBody3D
## Anything the hand can pick up. While held it is frozen and moved
## kinematically; on release physics takes over with the hand's velocity.

signal grabbed
signal released(velocity: Vector3)

const COLLISION_LAYER := 2
const FALL_OUT_DEPTH := -60.0

## Scales the throw velocity: heavy things fly less far.
@export var throw_multiplier := 1.0
## How far below the hand's hold point this body's origin hangs.
@export var hold_offset := 0.0

var is_held := false


func _ready() -> void:
	add_to_group("grabbable")
	collision_layer = COLLISION_LAYER
	collision_mask = 1 | 2 | 4 | 8
	continuous_cd = true


func can_grab() -> bool:
	return not is_held


func grab() -> void:
	is_held = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	grabbed.emit()


## Called by the hand every physics tick while held.
func follow(point: Vector3) -> void:
	global_position = point + Vector3.DOWN * hold_offset


func release(velocity: Vector3) -> void:
	is_held = false
	freeze = false
	sleeping = false
	linear_velocity = velocity * throw_multiplier
	var spin := clampf(velocity.length() / 12.0, 0.0, 1.0) * 3.0
	angular_velocity = Vector3(randf_range(-spin, spin), randf_range(-spin, spin), randf_range(-spin, spin))
	released.emit(velocity)


func _physics_process(_delta: float) -> void:
	if is_held:
		return
	if global_position.y < FALL_OUT_DEPTH:
		queue_free()
		return
	# Crude water drag so thrown things splash down and sink slowly.
	var underwater := global_position.y < Terrain.SEA_LEVEL
	linear_damp = 2.5 if underwater else 0.0
	angular_damp = 2.5 if underwater else 0.0
