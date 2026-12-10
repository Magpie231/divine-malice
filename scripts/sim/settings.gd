class_name Settings
extends RefCounted
## The player's options, kept between games in user://settings.cfg: the
## volume of everything, of the sound effects and of the music, whether
## the sound is muted, and whether the game fills the screen.

const PATH := "user://settings.cfg"
const BUSES := {"master": &"Master", "sfx": &"SFX", "music": &"Music"}

static var values := {"master": 0.8, "sfx": 1.0, "music": 0.7, "muted": false, "fullscreen": false}
static var _loaded := false


## Reads the saved options (once) and applies them.
static func load_and_apply() -> void:
	if not _loaded:
		_loaded = true
		var cfg := ConfigFile.new()
		if cfg.load(PATH) == OK:
			for key: String in values:
				values[key] = cfg.get_value("options", key, values[key])
	apply()


static func save() -> void:
	var cfg := ConfigFile.new()
	for key: String in values:
		cfg.set_value("options", key, values[key])
	cfg.save(PATH)


## Changes [param key] to [param value], applies it and remembers it.
static func set_value(key: String, value: Variant) -> void:
	values[key] = value
	apply()
	save()


static func get_value(key: String) -> Variant:
	return values.get(key)


static func apply() -> void:
	ensure_buses()
	for key: String in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		var level := clampf(float(values[key]), 0.0, 1.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(level, 0.0001)))
		if key != "master":
			AudioServer.set_bus_mute(bus, level <= 0.001)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), bool(values.muted))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


## Makes sure the sound effects and music have buses of their own, feeding
## the master bus.
static func ensure_buses() -> void:
	for bus_name: StringName in [&"SFX", &"Music"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, &"Master")
