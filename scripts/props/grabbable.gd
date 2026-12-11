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
## Skip per-tick script work while frozen or asleep. There are thousands
## of props, and almost all of them are standing still.
var idle_when_still := true

var is_held := false
## Set once the hand has let go of this, so intakes (storehouse, building
## sites) only swallow what the god delivered, not rocks lying nearby.
var released_by_hand := false

## Speed during the last physics tick, before any collision slowed it.
var _last_speed := 0.0
var _last_velocity := Vector3.ZERO
## When this last hurt a building (msec), so one crash counts once.
var _last_structure_hit := -100000
## Whether this throw's crash has frightened anyone yet.
var _impact_reported := false
## Seconds since release; a dropped prop starts at rest but is still falling.
var _since_release := 0.0


func _ready() -> void:
	add_to_group("grabbable")
	collision_layer = COLLISION_LAYER
	collision_mask = RESTING_MASK
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	sleeping_state_changed.connect(_update_processing)
	_update_processing.call_deferred()


func can_grab() -> bool:
	return not is_held


func grab() -> void:
	is_held = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	_update_processing()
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
	released_by_hand = true
	_since_release = 0.0
	_impact_reported = false
	_update_processing()
	released.emit(velocity)


## The hand let go gently over [param _point] instead of throwing.
func drop_at(_point: Vector3) -> void:
	release(Vector3.ZERO)


func _physics_process(delta: float) -> void:
	if is_held:
		return
	_since_release += delta
	if global_position.y < FALL_OUT_DEPTH:
		queue_free()
		return
	_last_speed = linear_velocity.length()
	_last_velocity = linear_velocity
	if (collision_mask & VILLAGER_LAYER) and _last_speed < 0.5 and _since_release > 0.5 and not self is Villager:
		collision_mask = RESTING_MASK
	# Crude water drag so thrown things splash down and sink slowly.
	var underwater := global_position.y < Terrain.SEA_LEVEL
	# The wind carries things flying through the air, but not things lying
	# on the ground (they would roll for ever and never fall asleep).
	var grounded := get_contact_count() > 0
	if not freeze and not sleeping and not underwater and not grounded and Weather.current:
		var w := Weather.current.wind
		apply_central_force(Vector3(w.x, 0.0, w.y) * mass * Balance.WIND_DRAG)
	linear_damp = 2.5 if underwater else 0.0
	# A little rolling resistance on the ground, so things come to rest.
	angular_damp = 2.5 if underwater else (1.0 if grounded else 0.0)


func _update_processing() -> void:
	if idle_when_still and is_inside_tree():
		set_physics_process(is_held or not (freeze or sleeping))


func _on_body_entered(body: Node) -> void:
	if body is StaticBody3D and _last_speed > Balance.CRUSH_SPEED and not is_held:
		var structure := Structure.of(body)
		var now := Time.get_ticks_msec()
		if structure and now - _last_structure_hit > 300:
			_last_structure_hit = now
			structure.hit(global_position, _last_velocity, mass)
	if body is Villager and _last_speed > Balance.CRUSH_SPEED:
		(body as Villager).die("crushed")
	elif body is Goat and _last_speed > Balance.CRUSH_SPEED and not self is Goat:
		(body as Goat).die("crushed")
	if not _impact_reported and _last_speed > Balance.CRUSH_SPEED and not self is Villager:
		# Thrown things crashing down are frightening to be near.
		_impact_reported = true
		Events.terrify(global_position, Balance.FEAR_OF_IMPACT, Balance.IMPACT_RADIUS)
