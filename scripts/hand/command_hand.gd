class_name CommandHand
extends Node
## The commanding (right mouse) hand. Right-click a follower to select them,
## right-drag to box-select (Shift adds), then right-click something to give
## the obvious order: a tree, a boulder, a field, the sea, the storehouse,
## or open ground to walk there. Escape clears the selection.

signal selection_changed

const DRAG_THRESHOLD := 8.0
## How close (in pixels) a click must be to a villager to select them.
const PICK_PIXELS := 18.0
const ORDER_MASK := 2 | 8  # props and buildings

@export var god_camera: GodCamera
@export var settlement: Settlement

var selection: Array[Villager] = []

var _pressed := false
var _press_pos := Vector2.ZERO
var _dragging := false
var _overlay: BoxOverlay


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay = BoxOverlay.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)


func _process(_delta: float) -> void:
	var before := selection.size()
	_prune()
	if selection.size() != before:
		selection_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hand_command"):
		_pressed = true
		_dragging = false
		_press_pos = (event as InputEventMouse).position
	elif event is InputEventMouseMotion and _pressed:
		var pos := (event as InputEventMouseMotion).position
		if not _dragging and pos.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = true
		if _dragging:
			_overlay.rect = Rect2(_press_pos, pos - _press_pos).abs()
			_overlay.queue_redraw()
	elif event.is_action_released("hand_command") and _pressed:
		_pressed = false
		var pos := (event as InputEventMouse).position
		var additive := Input.is_key_pressed(KEY_SHIFT)
		if _dragging:
			_dragging = false
			select_in_rect(Rect2(_press_pos, pos - _press_pos).abs(), additive)
			_overlay.rect = Rect2()
			_overlay.queue_redraw()
		else:
			click(pos, additive)
	elif event.is_action_pressed("clear_selection"):
		set_selection([])


## A right-click: select a follower, or order the selection.
func click(screen_pos: Vector2, additive := false) -> void:
	var villager := pick_villager(screen_pos)
	if villager:
		if additive:
			var list := selection.duplicate()
			if list.has(villager):
				list.erase(villager)
			else:
				list.append(villager)
			set_selection(list)
		else:
			set_selection([villager])
		return
	if selection.is_empty():
		return
	var target := _pick_target(screen_pos)
	var ground := god_camera.pick_ground(screen_pos)
	if ground.is_empty() and target == null:
		return
	var point: Vector3 = ground.position if not ground.is_empty() else (target as Node3D).global_position
	give_orders(target, point, ground.get("water", false))


func give_orders(target: Node, point: Vector3, on_water := false) -> void:
	_prune()
	if selection.is_empty():
		return
	var enemy := Settlement.hostile_at(get_tree(), point)
	var raiders := 0
	var job := Jobs.Job.NONE
	var others := 0
	for villager in selection:
		if enemy and villager.job == Jobs.Job.SOLDIER and villager.raid(point):
			raiders += 1
		else:
			job = Jobs.give_order(villager, target, point, on_water)
			others += 1
	if raiders > 0:
		Events.say(Quips.raid(raiders, enemy.village_name))
	if others > 0:
		Events.say(Quips.order(others, Jobs.job_name(job)))


func set_selection(list: Array) -> void:
	for villager in selection:
		if is_instance_valid(villager):
			villager.set_selected(false)
	selection.clear()
	for villager: Villager in list:
		if is_instance_valid(villager) and villager.is_alive():
			villager.set_selected(true)
			selection.append(villager)
	selection_changed.emit()


func select_in_rect(rect: Rect2, additive := false) -> void:
	var list: Array = selection.duplicate() if additive else []
	var camera := god_camera.camera
	for villager in _own_villagers():
		var head := villager.global_position + Vector3.UP
		if camera.is_position_behind(head):
			continue
		if rect.has_point(camera.unproject_position(head)) and not list.has(villager):
			list.append(villager)
	set_selection(list)


## The follower under (or very near) [param screen_pos], or null.
func pick_villager(screen_pos: Vector2) -> Villager:
	var camera := god_camera.camera
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 5000.0
	var query := PhysicsRayQueryParameters3D.create(from, to, Grabbable.VILLAGER_LAYER)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider is Villager and _own_villagers().has(hit.collider):
		return hit.collider
	var best: Villager = null
	var best_d := PICK_PIXELS
	for villager in _own_villagers():
		var head := villager.global_position + Vector3.UP
		if camera.is_position_behind(head):
			continue
		var d := camera.unproject_position(head).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = villager
	return best


func _pick_target(screen_pos: Vector2) -> Node:
	var camera := god_camera.camera
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 5000.0
	var query := PhysicsRayQueryParameters3D.create(from, to, ORDER_MASK)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit.collider


func _own_villagers() -> Array[Villager]:
	if settlement:
		return settlement.villagers
	var list: Array[Villager] = []
	return list


func _prune() -> void:
	for k: int in range(selection.size() - 1, -1, -1):
		var villager := selection[k]
		if not is_instance_valid(villager) or not villager.is_alive():
			selection.remove_at(k)
		elif settlement and villager.settlement != settlement:
			# Defected, or kidnapped back.
			villager.set_selected(false)
			selection.remove_at(k)


## Draws the box while right-dragging.
class BoxOverlay:
	extends Control

	var rect := Rect2()

	func _draw() -> void:
		if rect.size == Vector2.ZERO:
			return
		draw_rect(rect, Color(0.85, 0.12, 0.25, 0.12), true)
		draw_rect(rect, Color(0.95, 0.25, 0.35, 0.9), false, 1.5)
