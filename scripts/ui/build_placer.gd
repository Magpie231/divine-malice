class_name BuildPlacer
extends Node3D
## The build menu and the placement ghost. B opens the menu; pick a
## building with a button or its number key, then left-click to plan it.
## The ghost turns red with the reason when it can't go there. R rotates,
## Shift keeps placing, and right-click or Esc cancels.
##
## This node sits last in the main scene so it sees input before the hands
## do, and swallows the clicks it uses.

const GHOST_OK := Color(0.35, 0.85, 0.35, 0.5)
const GHOST_BAD := Color(0.95, 0.20, 0.15, 0.55)
const SNAP := 0.5
const TEXT_COLOR := Color(0.96, 0.92, 0.86)

@export var god_camera: GodCamera
@export var settlement: Settlement

var menu_open := false
var placing := false
var kind := BuildingDefs.Kind.HOUSE
var quarter := 0

var _menu: PanelContainer
var _hint: Label
var _reason: Label
var _ghost: MeshInstance3D
var _ghost_mesh := BoxMesh.new()
var _ghost_material := StandardMaterial3D.new()
var _ghost_at := Vector3.INF
var _ghost_reason := ""
var _mouse_mode_before := Input.MOUSE_MODE_VISIBLE
var _influence: InfluenceView
## Releases to swallow: only those whose press this node took.
var _took_primary := false
var _took_command := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.position.y -= 104  # Above the miracle bar
	_menu.visible = false
	layer.add_child(_menu)
	var box := VBoxContainer.new()
	_menu.add_child(box)
	box.add_child(_label("Build", 18))
	for k: int in BuildingDefs.MENU.size():
		var choice: BuildingDefs.Kind = BuildingDefs.MENU[k]
		var button := Button.new()
		button.text = "%s   %s   (%s)" % [BuildingDefs.MENU_KEYS[k], BuildingDefs.display_name(choice), BuildingDefs.cost_text(choice)]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(start_placing.bind(choice))
		box.add_child(button)
	_hint = _label("Left click: plan it   ·   R: rotate   ·   Shift: plan several   ·   Right click / Esc: stop", 15)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 104  # Above the miracle bar
	_hint.visible = false
	layer.add_child(_hint)
	_reason = _label("", 16)
	_reason.visible = false
	layer.add_child(_reason)

	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.no_depth_test = false
	_ghost = MeshInstance3D.new()
	_ghost.mesh = _ghost_mesh
	_ghost.material_override = _ghost_material
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)
	_influence = InfluenceView.new()
	_influence.settlement = settlement
	add_child(_influence)


func open_menu() -> void:
	if menu_open:
		return
	stop_placing()
	menu_open = true
	_menu.visible = true
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	_menu.visible = false
	Input.mouse_mode = _mouse_mode_before


func start_placing(choice: BuildingDefs.Kind) -> void:
	Sound.play(&"click")
	close_menu()
	kind = choice
	placing = true
	_hint.visible = true
	_ghost_at = Vector3.INF
	_influence.show_influence(true)


func stop_placing() -> void:
	placing = false
	_hint.visible = false
	_influence.show_influence(false)
	_ghost.visible = false
	_reason.visible = false
	_ghost_at = Vector3.INF


## Moves the ghost to [param point] and checks the spot. Returns the reason
## it can't be built there, or "".
func preview(point: Vector3) -> String:
	var at := Vector3(snappedf(point.x, SNAP), 0.0, snappedf(point.z, SNAP))
	var terrain := settlement.terrain
	at.y = terrain.height_at(at.x, at.z) if terrain else point.y
	_ghost_at = at
	_ghost_reason = settlement.can_place(kind, at, quarter)
	var footprint := BuildingDefs.size(kind)
	var tall := maxf(BuildingDefs.height(kind), 0.4)
	_ghost_mesh.size = Vector3(footprint.x, tall, footprint.y)
	_ghost.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), at + Vector3.UP * tall * 0.5)
	_ghost_material.albedo_color = GHOST_OK if _ghost_reason == "" else GHOST_BAD
	_ghost.visible = true
	return _ghost_reason


## Something worth knowing about a good spot: how rich the stone is under
## a quarry.
func note() -> String:
	if kind != BuildingDefs.Kind.QUARRY or _ghost_at == Vector3.INF:
		return ""
	var r := Quarry.richness_at(get_tree(), settlement.terrain, _ghost_at)
	var word := "good" if r >= 0.8 else ("fair" if r >= 0.5 else "poor")
	return "Stone here: %s (%d%%)" % [word, roundi(r * 100.0)]


## Plans the building where the ghost is. Returns the new site, or null.
func place() -> ConstructionSite:
	if _ghost_at == Vector3.INF:
		return null
	if _ghost_reason != "":
		Events.say(_ghost_reason)
		return null
	var site := settlement.place_site(kind, _ghost_at, quarter)
	if site and not Input.is_key_pressed(KEY_SHIFT):
		stop_placing()
	return site


func _process(_delta: float) -> void:
	if not placing or god_camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var hit := god_camera.pick_ground(mouse)
	if hit.is_empty():
		_ghost.visible = false
		_reason.visible = false
		_ghost_at = Vector3.INF
		return
	var reason := preview(hit.position)
	_reason.text = reason if reason != "" else note()
	_reason.visible = _reason.text != ""
	_reason.position = mouse + Vector2(24, 20)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("build_menu"):
		if menu_open:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
		return
	if menu_open or placing:
		for k: int in BuildingDefs.MENU.size():
			if event.is_action_pressed("build_choice_%d" % (k + 1)):
				start_placing(BuildingDefs.MENU[k])
				get_viewport().set_input_as_handled()
				return
	if menu_open and event.is_action_pressed("clear_selection"):
		close_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("hand_primary") and _took_primary:
		_took_primary = false
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("hand_command") and _took_command:
		_took_command = false
		get_viewport().set_input_as_handled()
		return
	if not placing:
		return
	if event.is_action_pressed("hand_primary"):
		_took_primary = true
		place()
	elif event.is_action_pressed("hand_command"):
		_took_command = true
		stop_placing()
	elif event.is_action_pressed("clear_selection"):
		stop_placing()
	elif event.is_action_pressed("build_rotate"):
		quarter = (quarter + 1) % 4
	else:
		return
	get_viewport().set_input_as_handled()


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
