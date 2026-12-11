class_name CommandHand
extends Node
## The commanding (right mouse) hand. Right-click a follower to select them,
## right-drag to box-select (Shift adds), then right-click something to give
## the obvious order: a tree, a boulder, a field, the sea, the storehouse,
## or open ground to walk there. Escape clears the selection.
## Control groups (F1 to F8): Ctrl and the key stores the selection, the key
## recalls it, and a second press flies the camera to the group.
## The idle button (and .) picks out followers with nothing to do.

signal selection_changed

const DRAG_THRESHOLD := 8.0
## How close (in pixels) a click must be to a villager to select them.
const PICK_PIXELS := 18.0
const ORDER_MASK := 2 | 8  # props and buildings
const GROUP_COUNT := 8
## A second press within this many seconds flies the camera to the group.
const DOUBLE_PRESS := 0.4

@export var god_camera: GodCamera
@export var settlement: Settlement

var selection: Array[Villager] = []
## Stored control groups, by number (1 to GROUP_COUNT).
var groups := {}

var _last_group := 0
var _last_group_time := -10.0
## The last idle follower picked out, so the next press moves on.
var _idle_cursor := -1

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
	if _pressed and not Input.is_action_pressed("hand_command"):
		# The button came up unheard (while paused or in a menu): drop the
		# box rather than leave it drawn and waiting.
		_pressed = false
		_dragging = false
		_overlay.rect = Rect2()
		_overlay.queue_redraw()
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
	elif event.is_action_pressed("next_idle"):
		select_idle(Input.is_key_pressed(KEY_SHIFT))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("call_to_arms"):
		call_to_arms()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("unleash"):
		unleash()
		get_viewport().set_input_as_handled()
	else:
		for k: int in range(1, GROUP_COUNT + 1):
			if event.is_action_pressed("group_%d" % k):
				if Input.is_key_pressed(KEY_CTRL):
					store_group(k)
				else:
					recall_group(k)
				get_viewport().set_input_as_handled()
				return


## The god's followers with nothing to do: grown, alive, on their feet
## and out of doors, with no job.
func idle_followers() -> Array[Villager]:
	var out: Array[Villager] = []
	for villager in _own_villagers():
		if villager.is_idle_follower():
			out.append(villager)
	return out


## Selects the next idle follower in turn and flies the camera to them, or
## with [param all] every idle follower at once. Returns how many were
## selected (none: the feed says so).
func select_idle(all := false) -> int:
	var idle := idle_followers()
	if idle.is_empty():
		Events.say(Quips.nobody_idle())
		return 0
	if all:
		set_selection(idle)
		var middle := Vector3.ZERO
		for villager in idle:
			middle += villager.global_position
		_fly(middle / idle.size())
		return idle.size()
	_idle_cursor = (_idle_cursor + 1) % idle.size()
	var chosen := idle[_idle_cursor]
	set_selection([chosen])
	_fly(chosen.global_position)
	return 1


## The idle who could be called to arms: grown men, and the undead of
## either sex (Magpie's call). Elders last.
func recruitable() -> Array[Villager]:
	var out: Array[Villager] = []
	for villager in idle_followers():
		if Jobs.can_take(villager, Jobs.Job.SOLDIER):
			out.append(villager)
	return out


## Barracks of the god's village with a free place in the yard for
## [param villager].
func barracks_with_room(villager: Villager) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if settlement == null:
		return out
	for node in get_tree().get_nodes_in_group("barracks"):
		var b := node as Node3D
		if b and Settlement.owner_of(b) == settlement and Jobs.can_work(b, villager):
			out.append(b)
	return out


## The call to arms (the barracks button, or ,): sends the idle grown man
## nearest a barracks with room to it. He walks there and is handed a spear
## on arrival. Returns who went, or null (the feed says why).
func call_to_arms() -> Villager:
	var any_barracks := false
	if settlement:
		for node in get_tree().get_nodes_in_group("barracks"):
			if Settlement.owner_of(node) == settlement:
				any_barracks = true
				break
	if not any_barracks:
		Events.say(Quips.no_barracks())
		return null
	var best: Villager = null
	var best_site: Node3D = null
	var best_score := INF
	for villager in recruitable():
		for b in barracks_with_room(villager):
			var score := villager.global_position.distance_to(b.global_position)
			if villager.is_elder():
				score += 10000.0  # The old only when nobody younger is idle.
			if score < best_score:
				best_score = score
				best = villager
				best_site = b
	if best == null:
		Events.say(Quips.barracks_full() if recruitable().size() > 0 else Quips.nobody_to_call())
		return null
	best.set_job(Jobs.Job.SOLDIER, best_site.global_position, best_site)
	Events.say(Quips.called_up(best.villager_name))
	return best


## Unleashing (the Abominations button, or U): every Abomination lurking
## by the village's morgues lurches off to the nearest good village.
## Returns how many went.
func unleash() -> int:
	if settlement == null:
		return 0
	if Abomination.idle_of(get_tree(), settlement).is_empty():
		Events.say(Quips.no_abominations())
		return 0
	var sent := Abomination.unleash(get_tree(), settlement)
	Events.say(Quips.abominations_unleashed(sent) if sent > 0 else Quips.no_good_village())
	return sent


func _fly(point: Vector3) -> void:
	if god_camera:
		god_camera.fly_to(point)


## Stores the selection as control group [param number].
func store_group(number: int) -> void:
	_prune()
	groups[number] = selection.duplicate()
	if selection.is_empty():
		groups.erase(number)
		Events.say(Quips.group_cleared(number))
	else:
		Events.say(Quips.group_stored(number, selection.size()))


## Selects control group [param number] again (whoever of it is still
## alive and yours). Pressed twice quickly, the camera flies to them.
func recall_group(number: int) -> void:
	var members := group_members(number)
	var now := Time.get_ticks_msec() / 1000.0
	var twice := number == _last_group and now - _last_group_time < DOUBLE_PRESS
	_last_group = number
	_last_group_time = now
	if members.is_empty():
		return
	set_selection(members)
	if twice and god_camera:
		var centre := Vector3.ZERO
		for villager in members:
			centre += villager.global_position
		god_camera.fly_to(centre / members.size())


## The living members of control group [param number] who are still yours.
func group_members(number: int) -> Array[Villager]:
	var list: Array[Villager] = []
	for villager in groups.get(number, []):
		if is_instance_valid(villager) and villager.is_alive() and (settlement == null or villager.settlement == settlement):
			list.append(villager)
	groups[number] = list
	if list.is_empty():
		groups.erase(number)
	return list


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
