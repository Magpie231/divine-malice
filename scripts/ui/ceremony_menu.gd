class_name CeremonyMenu
extends Node
## The ceremony menu (C): lists the ceremonies the god can order (see
## Ceremony), with their price and what they do, dimmed with the reason
## when one can't be held now. 1, 2 … holds one; C, Esc or a right click
## puts the menu away. Each line has the ceremony's icon (UiIcons, WI-70).

const TEXT_COLOR := Color(0.92, 0.88, 0.84)
const DIM_COLOR := Color(0.55, 0.52, 0.50)

var settlement: Settlement
var menu_open := false

var _menu: PanelContainer
var _buttons: Array[Button] = []
var _reasons: Array[Label] = []


func _ready() -> void:
	add_to_group(BuildPlacer.BAR_MENUS)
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
	var box := VBoxContainer.new()
	_menu.add_child(box)
	box.add_child(UiTheme.heading("Ceremonies", 20))
	for k: int in Ceremony.MENU.size():
		var kind: Ceremony.Kind = Ceremony.MENU[k]
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.icon = UiIcons.ceremony(kind)
		button.expand_icon = false  # icon_max_width scales it; expanding lets a long line squeeze it out
		button.custom_minimum_size = Vector2(0, 48)
		button.add_theme_constant_override("icon_max_width", 36)
		var tint := UiIcons.tint("ceremony/%d" % kind, UiIcons.CEREMONY_COLORS[kind])
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, tint)
		button.pressed.connect(choose.bind(kind))
		box.add_child(button)
		_buttons.append(button)
		var reason := Label.new()
		reason.add_theme_font_size_override("font_size", 13)
		reason.add_theme_color_override("font_color", DIM_COLOR)
		box.add_child(reason)
		_reasons.append(reason)
	_label_buttons()
	Controls.bindings_changed.connect(_label_buttons)


func open_menu() -> void:
	BuildPlacer.close_bar_menus(get_tree())
	menu_open = true
	_menu.visible = true
	_refresh()


func close_menu() -> void:
	menu_open = false
	_menu.visible = false


## Holds [param kind] now, if it can be. Returns the ceremony, or null.
func choose(kind: Ceremony.Kind) -> Ceremony:
	Sound.play(&"click")
	close_menu()
	return Ceremony.hold(kind, settlement)


func _process(_delta: float) -> void:
	if menu_open:
		_refresh()


func _refresh() -> void:
	for k: int in _buttons.size():
		var reason := Ceremony.check(Ceremony.MENU[k], settlement)
		_buttons[k].add_theme_color_override("font_color", TEXT_COLOR if reason == "" else DIM_COLOR)
		_reasons[k].text = reason
		_reasons[k].visible = reason != ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ceremony_menu"):
		if menu_open:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
		return
	if not menu_open:
		return
	for k: int in Ceremony.MENU.size():
		if event.is_action_pressed("build_choice_%d" % (k + 1)):
			choose(Ceremony.MENU[k])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("clear_selection") or event.is_action_pressed("hand_command"):
		close_menu()
		get_viewport().set_input_as_handled()


## Each line with the key that holds it (roadmap 68: keys can be rebound).
func _label_buttons() -> void:
	for k: int in _buttons.size():
		var kind: Ceremony.Kind = Ceremony.MENU[k]
		_buttons[k].text = "%s   %s   (%s): %s" % [Controls.short_label("build_choice_%d" % (k + 1)), Ceremony.display_name(kind), Ceremony.cost_text(kind), Ceremony.summary(kind)]
