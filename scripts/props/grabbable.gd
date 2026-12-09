class_name Grabbable
extends RigidBody3D
## Anything the hand can pick up. While held it is frozen and moved
## kinematically; on release physics takes over with the hand's velocity.
## Flying objects crush villagers they hit hard enough.

signal grabbed
signal released(velocity: Vector3)

const COLLISION_LAYER := 2
const VILLAGER_LAYER := 4
## At rest, props ignore villagers so walkers don't shove boulders around.
const RESTING_MASK := 1 | 2 | 8
const FALL_OUT_DEPTH := -60.0

## Scales the throw velocity: heavy things fly less far.
@export var throw_multiplier := 1.0
## How far below the hand's hold point this body's origin hangs.
@export var hold_offset := 0.0

var is_held := false

## Speed during the last physics tick, before any collision slowed it.
var _last_speed := 0.0


func _ready() -> void:
	add_to_group("grabbable")
	collision_layer = COLLISION_LAYER
	collision_mask = RESTING_MASK
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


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


## Thrown (or dropped, with zero velocity).
func release(velocity: Vector3) -> void:
	is_held = false
	freeze = false
	sleeping = false
	linear_velocity = velocity * throw_multiplier
	var spin := clampf(velocity.length() / 12.0, 0.0, 1.0) * 3.0
	angular_velocity = Vector3(randf_range(-spin, spin), randf_range(-spin, spin), randf_range(-spin, spin))
	# Anything let go may fall on someone.
	collision_mask = RESTING_MASK | VILLAGER_LAYER
	released.emit(velocity)


## The hand let go gently over [param _point] instead of throwing.
func drop_at(_point: Vector3) -> void:
	release(Vector3.ZERO)


func _physics_process(_delta: float) -> void:
	if is_held:
		return
	if global_position.y < FALL_OUT_DEPTH:
		queue_free()
		return
	_last_speed = linear_velocity.length()
	if (collision_mask & VILLAGER_LAYER) and _last_speed < 0.5 and not self is Villager:
		collision_mask = RESTING_MASK
	# Crude water drag so thrown things splash down and sink slowly.
	var underwater := global_position.y < Terrain.SEA_LEVEL
	linear_damp = 2.5 if underwater else 0.0
	angular_damp = 2.5 if underwater else 0.0


func _on_body_entered(body: Node) -> void:
	if body is Villager and _last_speed > Balance.CRUSH_SPEED:
		(body as Villager).die("crushed")
