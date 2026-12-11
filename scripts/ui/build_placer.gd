class_name BuildPlacer
extends Node3D
## The build menu and the placement ghost. B opens the menu; pick a
## building with a button or its number key, then left-click to plan it.
## The ghost turns red with the reason when it can't go there. R rotates,
## Shift keeps placing, and right-click or Esc cancels.
##
## The menu is a grid of portraits (BuildPortraits, roadmap 66), each with
## its key and name; hovering one shows it larger with its cost and a line
## on what it does.
##
## This node sits last in the main scene so it sees input before the hands
## do, and swallows the clicks it uses.

const GHOST_OK := Color(0.35, 0.85, 0.35, 0.5)
const GHOST_BAD := Color(0.95, 0.20, 0.15, 0.55)
const SNAP := 0.5
const TEXT_COLOR := Color(0.96, 0.92, 0.86)
const COLUMNS := 6
const THUMB := Vector2(64, 48)
const DETAIL := Vector2(128, 96)
## The menus that open over the miracle bar (build, ceremonies, curses):
## only one is open at a time, so opening one puts the others away.
const BAR_MENUS := &"bar_menus"

@export var god_camera: GodCamera
@export var settlement: Settlement

var menu_open := false
var placing := false
var kind := BuildingDefs.Kind.HOUSE
var quarter := 0

var _menu: PanelContainer
var _buttons: Array[Button] = []
var _portraits: BuildPortraits
var _detail_picture: TextureRect
var _detail_name: Label
var _detail_cost: Label
var _detail_text: Label
## The kind the detail pane shows.
var detail_kind := -1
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


## Puts away every menu over the miracle bar, before another opens.
static func close_bar_menus(tree: SceneTree) -> void:
	tree.call_group(BAR_MENUS, "close_menu")


func _ready() -> void:
	add_to_group(BAR_MENUS)
	var layer := CanvasLayer.new()
	layer.layer = 5  # Over the HUD.
	add_child(layer)
	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.position.y -= 104  # Above the miracle bar
	_menu.visible = false
	layer.add_child(_menu)
	_portraits = BuildPortraits.new()
	_portraits.name = "Portraits"
	add_child(_portraits)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_menu.add_child(box)
	box.add_child(UiTheme.heading("Build", 20))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for k: int in BuildingDefs.MENU.size():
		var choice: BuildingDefs.Kind = BuildingDefs.MENU[k]
		var button := Button.new()
		button.name = "Build_%s" % BuildPortraits.FILES[choice]
		button.text = "%s  %s" % [BuildingDefs.MENU_KEYS[k], BuildingDefs.display_name(choice)]
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = true
		button.custom_minimum_size = Vector2(136, THUMB.y + 40)  # Wide enough for "0  Woodcutter's camp"
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 12)
		button.add_theme_constant_override("icon_max_width", int(THUMB.x))
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "%s (%s): %s" % [BuildingDefs.display_name(choice), cost_text(choice), Quips.building_summary(choice)]
		button.pressed.connect(start_placing.bind(choice))
		button.mouse_entered.connect(show_detail.bind(choice))
		grid.add_child(button)
		_buttons.append(button)
	box.add_child(UiTheme.divider())
	var detail := HBoxContainer.new()
	detail.add_theme_constant_override("separation", 14)
	box.add_child(detail)
	_detail_picture = TextureRect.new()
	_detail_picture.custom_minimum_size = DETAIL
	_detail_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail.add_child(_detail_picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.custom_minimum_size = Vector2(420, 0)
	detail.add_child(words)
	_detail_name = UiTheme.heading("", 20)
	words.add_child(_detail_name)
	_detail_cost = _label("", 15)
	_detail_cost.add_theme_color_override("font_color", UiTheme.DIM.lightened(0.25))
	words.add_child(_detail_cost)
	_detail_text = _label("", 15)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_detail_text)
	_hint = _label("Left click: plan it   ·   R: rotate   ·   Shift: plan several   ·   Right click / Esc: stop", 15)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 104  # Above the miracle bar
	_hint.theme_type_variation = &"FeedLabel"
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
	BuildPlacer.close_bar_menus(get_tree())
	menu_open = true
	_fill_portraits()
	show_detail(BuildingDefs.MENU[0] if detail_kind < 0 else detail_kind)
	_menu.visible = true
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	_menu.visible = false
	Input.mouse_mode = _mouse_mode_before


## Shows [param choice] in the menu's detail pane.
func show_detail(choice: int) -> void:
	detail_kind = choice
	_detail_picture.texture = _portraits.portrait(choice)
	_detail_name.text = BuildingDefs.display_name(choice)
	var k := BuildingDefs.MENU.find(choice)
	_detail_cost.text = "%s   ·   key %s" % [cost_text(choice), BuildingDefs.MENU_KEYS[k] if k >= 0 else "?"]
	_detail_text.text = Quips.building_summary(choice)


## Puts the thumbnails on the buttons, rendering them the first time the
## menu opens rather than at the start of the game.
## What [param choice] costs, leaving out what it costs none of (the
## fishing hut takes no stone).
static func cost_text(choice: BuildingDefs.Kind) -> String:
	return BuildingDefs.cost_text(choice)


func _fill_portraits() -> void:
	for k: int in _buttons.size():
		if _buttons[k].icon == null:
			_buttons[k].icon = _portraits.portrait(BuildingDefs.MENU[k])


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
