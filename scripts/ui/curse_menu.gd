class_name CurseMenu
extends Node
## The curse menu (V): lists the curses the god can lay (see Curse), with
## their price and what they do. 1, 2, 3 takes one up in the hand, to be
## laid with a left click like a miracle; V, Esc or a right click puts the
## menu away. Each line has the curse's icon (UiIcons, WI-70).

const TEXT_COLOR := Color(0.92, 0.88, 0.84)
const DIM_COLOR := Color(0.55, 0.52, 0.50)
const SUMMARIES := {
	MiracleDefs.Kind.CURSE_BARREN: "houses and fields round the hand: no children, poor harvests, for six minutes",
	MiracleDefs.Kind.CURSE_ILL_LUCK: "up to four people by the hand: slow, clumsy, and now and then fatally so, for four minutes",
	MiracleDefs.Kind.CURSE_MADNESS: "the one by the hand runs raving, frightening and falling on their neighbours, for a minute and more",
}

var settlement: Settlement
var caster: MiracleCaster
var menu_open := false

var _menu: PanelContainer
var _buttons: Array[Button] = []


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
	box.add_child(UiTheme.heading("Curses", 20))
	for k: int in MiracleDefs.CURSES.size():
		var kind: MiracleDefs.Kind = MiracleDefs.CURSES[k]
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.icon = UiIcons.curse(k)
		button.expand_icon = false  # icon_max_width scales it; expanding lets a long line squeeze it out
		button.custom_minimum_size = Vector2(0, 48)
		button.add_theme_constant_override("icon_max_width", 36)
		var tint := UiIcons.tint("curse/%d" % k, MiracleDefs.color(kind).lightened(0.25))
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, tint)
		button.add_theme_color_override("icon_disabled_color", Color(tint, 0.4))
		button.pressed.connect(choose.bind(kind))
		box.add_child(button)
		_buttons.append(button)
	_label_buttons()
	Controls.bindings_changed.connect(_label_buttons)


## Each line with the key that takes it up (roadmap 68: keys can be rebound).
func _label_buttons() -> void:
	for k: int in _buttons.size():
		var kind: MiracleDefs.Kind = MiracleDefs.CURSES[k]
		_buttons[k].text = "%s   %s   (%d belief): %s" % [Controls.short_label("build_choice_%d" % (k + 1)), MiracleDefs.display_name(kind), roundi(MiracleDefs.cost(kind)), SUMMARIES[kind]]


func open_menu() -> void:
	BuildPlacer.close_bar_menus(get_tree())
	menu_open = true
	_menu.visible = true
	_refresh()


func close_menu() -> void:
	menu_open = false
	_menu.visible = false


## Takes up the curse [param kind] in the hand.
func choose(kind: MiracleDefs.Kind) -> void:
	close_menu()
	if caster:
		caster.take_up(kind)


func _process(_delta: float) -> void:
	if menu_open:
		_refresh()


func _refresh() -> void:
	var belief := settlement.belief if settlement else 0.0
	for k: int in _buttons.size():
		var affordable := belief >= MiracleDefs.cost(MiracleDefs.CURSES[k])
		_buttons[k].add_theme_color_override("font_color", TEXT_COLOR if affordable else DIM_COLOR)
		_buttons[k].self_modulate = Color.WHITE if affordable else Color(1, 1, 1, 0.75)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("curse_menu"):
		if menu_open:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
		return
	if not menu_open:
		return
	for k: int in MiracleDefs.CURSES.size():
		if event.is_action_pressed("build_choice_%d" % (k + 1)):
			choose(MiracleDefs.CURSES[k])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("clear_selection") or event.is_action_pressed("hand_command"):
		close_menu()
		get_viewport().set_input_as_handled()
