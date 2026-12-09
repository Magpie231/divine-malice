extends CanvasLayer
## Minimal on-screen help until the real interface exists.

const HELP := """DIVINE MALICE (prototype)
Left mouse: grab / throw · drag the land · double-click to fly
Middle mouse: rotate and tilt · Wheel: zoom
WASD / arrows: pan · Q / E: rotate · Home: return home
F1: hide this help"""

var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.text = HELP
	_label.position = Vector2(16, 12)
	_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.85))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_label.visible = not _label.visible
