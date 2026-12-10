class_name GodCamera
extends Node3D
## God's-eye camera that orbits a focus point on the ground.
##
## Keys pan and rotate, the middle mouse button orbits, the wheel zooms
## towards the cursor. Land dragging is started and stopped by the hand
## (begin_land_drag / end_land_drag) because the left button belongs to it.

@export var terrain: Terrain
@export var min_distance := 14.0
@export var max_distance := 460.0
@export var min_pitch := 18.0
@export var max_pitch := 86.0
## Keyboard pan speed, as a fraction of the zoom distance per second.
@export var key_pan_speed := 0.9
@export var key_rotate_speed := 100.0
@export var orbit_degrees_per_pixel := 0.25
@export var zoom_step := 0.85
## How quickly the camera catches up with its goal (higher is snappier).
@export var follow := 12.0
@export var min_clearance := 4.0

var focus := Vector3.ZERO
var yaw := 35.0
var pitch := 50.0
var distance := 130.0
var home_focus := Vector3.ZERO

var _goal_focus := Vector3.ZERO
var _goal_yaw := 35.0
var _goal_pitch := 50.0
var _goal_distance := 130.0
var _land_dragging := false
var _drag_anchor := Vector3.ZERO
var _orbiting := false

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Look around while paused.
	camera.near = 0.3
	camera.far = 5000.0
	camera.fov = 55.0
	_apply_transform()


## Jumps straight to a view with no easing.
func snap(new_focus: Vector3, new_yaw: float, new_pitch: float, new_distance: float) -> void:
	focus = new_focus
	_goal_focus = new_focus
	yaw = new_yaw
	_goal_yaw = new_yaw
	pitch = clampf(new_pitch, min_pitch, max_pitch)
	_goal_pitch = pitch
	distance = clampf(new_distance, min_distance, max_distance)
	_goal_distance = distance
	focus.y = _ground_y(focus)
	_apply_transform()


func fly_to(point: Vector3) -> void:
	_goal_focus = _clamp_focus(point)


func begin_land_drag(anchor: Vector3) -> void:
	_land_dragging = true
	_drag_anchor = anchor
	# Stop any easing so the grabbed spot stays exactly under the cursor.
	_goal_focus = focus


func end_land_drag() -> void:
	_land_dragging = false
	_goal_focus = focus


func is_land_dragging() -> bool:
	return _land_dragging


## Moves the view so the drag anchor sits under [param screen_pos].
func drag_land_to(screen_pos: Vector2) -> void:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if dir.y > -0.02:
		return  # At or above the horizon: there is no ground to hold on to.
	var t := (_drag_anchor.y - origin.y) / dir.y
	if t <= 0.0:
		return
	t = minf(t, distance * 6.0)
	var under_cursor := origin + dir * t
	focus += Vector3(_drag_anchor.x - under_cursor.x, 0.0, _drag_anchor.z - under_cursor.z)
	focus = _clamp_focus(focus)
	_goal_focus = focus
	_apply_transform()


## The ground or sea surface under a screen position:
## {position, normal, water} or empty if the cursor is on the sky.
func pick_ground(screen_pos: Vector2) -> Dictionary:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var hit: Dictionary = terrain.raycast(origin, dir) if terrain else {}
	if dir.y < -0.0001:
		var t := (Terrain.SEA_LEVEL - origin.y) / dir.y
		if t > 0.0 and (hit.is_empty() or t < origin.distance_to(hit.position)):
			return {"position": origin + dir * t, "normal": Vector3.UP, "water": true}
	if not hit.is_empty():
		hit["water"] = false
	return hit


func _process(delta: float) -> void:
	# The camera keeps real time, whatever the game speed, and works
	# while the game is paused.
	if Engine.time_scale > 0.0:
		delta /= Engine.time_scale
	_handle_keys(delta)
	var k := 1.0 - exp(-follow * delta)
	yaw = lerpf(yaw, _goal_yaw, k)
	pitch = lerpf(pitch, _goal_pitch, k)
	distance = lerpf(distance, _goal_distance, k)
	if not _land_dragging:
		focus.x = lerpf(focus.x, _goal_focus.x, k)
		focus.z = lerpf(focus.z, _goal_focus.z, k)
		focus.y = lerpf(focus.y, _ground_y(focus), k)
	_apply_transform()
	if _land_dragging:
		drag_land_to(get_viewport().get_mouse_position())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cam_zoom_in"):
		_zoom(zoom_step, (event as InputEventMouse).position)
	elif event.is_action_pressed("cam_zoom_out"):
		_zoom(1.0 / zoom_step, (event as InputEventMouse).position)
	elif event.is_action_pressed("cam_orbit"):
		_orbiting = true
	elif event.is_action_released("cam_orbit"):
		_orbiting = false
	elif event is InputEventMouseMotion and _orbiting:
		var motion := event as InputEventMouseMotion
		_goal_yaw -= motion.relative.x * orbit_degrees_per_pixel
		_goal_pitch = clampf(_goal_pitch + motion.relative.y * orbit_degrees_per_pixel, min_pitch, max_pitch)
	elif event.is_action_pressed("cam_home"):
		fly_to(home_focus)


func _handle_keys(delta: float) -> void:
	var move := Input.get_vector("cam_left", "cam_right", "cam_forward", "cam_back")
	if move != Vector2.ZERO and not _land_dragging:
		var yr := deg_to_rad(_goal_yaw)
		var right := Vector3(cos(yr), 0.0, -sin(yr))
		var back := Vector3(sin(yr), 0.0, cos(yr))
		_goal_focus = _clamp_focus(_goal_focus + (right * move.x + back * move.y) * key_pan_speed * _goal_distance * delta)
	_goal_yaw += Input.get_axis("cam_rotate_left", "cam_rotate_right") * key_rotate_speed * delta


func _zoom(factor: float, screen_pos: Vector2) -> void:
	var new_distance := clampf(_goal_distance * factor, min_distance, max_distance)
	var ratio := new_distance / _goal_distance
	var hit := pick_ground(screen_pos)
	if not hit.is_empty() and not _land_dragging:
		var p: Vector3 = hit.position
		# Zoom towards (or away from) the spot under the cursor.
		_goal_focus = _clamp_focus(_goal_focus + (p - _goal_focus) * (1.0 - ratio))
	_goal_distance = new_distance


func _apply_transform() -> void:
	var yr := deg_to_rad(yaw)
	var pr := deg_to_rad(pitch)
	var offset := Vector3(sin(yr) * cos(pr), sin(pr), cos(yr) * cos(pr)) * distance
	var pos := focus + offset
	pos.y = maxf(pos.y, _ground_y(pos) + min_clearance)
	camera.global_position = pos
	camera.look_at(focus, Vector3.UP)


func _ground_y(p: Vector3) -> float:
	if terrain == null:
		return 0.0
	return maxf(terrain.height_at(p.x, p.z), Terrain.SEA_LEVEL)


func _clamp_focus(p: Vector3) -> Vector3:
	if terrain == null:
		return p
	var limit := terrain.half_extent * 1.05
	var flat := Vector2(p.x, p.z).limit_length(limit)
	return Vector3(flat.x, p.y, flat.y)
