class_name MusicDirector
extends Node
## Chooses the music's mood from the state of the island and tells the
## Music autoload. From most to least pressing:
##   war     anyone on the island raiding, or a Bloodlust frenzy on;
##   dread   a great miracle just cast, or the god turning the sky;
##   plague  a good share of the player's village visibly sick;
##   unease  the village burning, sickening, rioting or living in fear;
##   then a quiet mood: night after dark, the rival's own tune while the
##   camera looks over its village, otherwise calm.
## The game menu has its own music while it is open. A more pressing mood
## arrives at once; the music only relaxes once things have stayed quieter
## for a while, and one quiet mood gives way to another after a short
## pause. The verdict plays its sting, then the music picks up again.

var _check := 0.0
var _mood := &""
## Seconds the mood asked for has differed from the one playing (and not
## been more pressing).
var _calmer_for := 0.0
## Seconds left of silence after a sting.
var _sting_rest := 0.0
## Seconds of dread still owed (great miracles, the sky turning).
var _dread := 0.0
var _menu: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if GameState.current:
		GameState.current.ended.connect(_on_ended)
	Events.dread.connect(_on_dread)


func _exit_tree() -> void:
	if GameState.current and GameState.current.ended.is_connected(_on_ended):
		GameState.current.ended.disconnect(_on_ended)
	if Events.dread.is_connected(_on_dread):
		Events.dread.disconnect(_on_dread)


func _process(delta: float) -> void:
	if _sting_rest > 0.0:
		_sting_rest -= delta
		return
	if _menu_open():
		if _mood != &"menu":
			_choose(&"menu")
		return
	_check -= delta
	if _check > 0.0:
		return
	_check += Balance.MUSIC_CHECK
	if not get_tree().paused:
		_dread = maxf(_dread - Balance.MUSIC_CHECK, 0.0)
	step(Balance.MUSIC_CHECK)


## One look at the island, [param dt] seconds after the last.
func step(dt: float) -> void:
	var wanted := wanted_mood()
	if wanted == _mood:
		_calmer_for = 0.0
		return
	if _rank(wanted) > _rank(_mood) or _mood == &"menu":
		_calmer_for = 0.0
		_choose(wanted)
		return
	_calmer_for += dt
	var hold := Balance.MUSIC_SWAP if _rank(wanted) == _rank(_mood) else Balance.MUSIC_HOLD
	if _calmer_for >= hold:
		_calmer_for = 0.0
		_choose(wanted)


func mood() -> StringName:
	return _mood


## The mood the island is in right now.
func wanted_mood() -> StringName:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_alive() and (v.is_raiding() or v.is_frenzied()):
			return &"war"
	if _dread > 0.0:
		return &"dread"
	var home := Settlement.player
	if home and is_instance_valid(home):
		var people := home.living_count()
		var sick := home.sick_count()
		if people > 0 and sick >= maxf(1.0, people * Balance.MUSIC_PLAGUE_SHARE):
			return &"plague"
		if _uneasy(home, sick):
			return &"unease"
	if DayNight.current and DayNight.current.is_night():
		return &"night"
	if _looking_at_rival():
		return &"rival"
	return &"calm"


func _uneasy(home: Settlement, sick: int) -> bool:
	if home.average_fear() >= Balance.MUSIC_FEAR or home.average_despair() >= Balance.MUSIC_DESPAIR:
		return true
	if sick > 0:
		return true
	for villager in home.villagers:
		if villager.is_alive() and villager.state == Villager.State.RIOTING:
			return true
	if FireSystem.current:
		for burning in FireSystem.current.burning_nodes():
			if burning in home.buildings:
				return true
	return false


## Whether the camera is looking over a good village that is still good.
func _looking_at_rival() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var rig := cam.get_parent() as GodCamera if cam else null
	if rig == null:
		return false
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival and not rival.is_converted and rival.in_influence(rig.focus):
			return true
	return false


func _menu_open() -> bool:
	if _menu == null or not is_instance_valid(_menu):
		_menu = get_parent().get_node_or_null("GameMenu") if get_parent() else null
	return _menu != null and _menu.has_method("is_open") and _menu.is_open()


func _choose(new_mood: StringName) -> void:
	_mood = new_mood
	Music.set_mood(new_mood)


func _rank(m: StringName) -> int:
	return {&"calm": 1, &"night": 1, &"rival": 1, &"unease": 2, &"plague": 3, &"dread": 4, &"war": 5}.get(m, 0)


func _on_dread(seconds: float) -> void:
	_dread = maxf(_dread, seconds)


func _on_ended(won: bool) -> void:
	Music.sting(&"victory" if won else &"defeat")
	_mood = &""
	_calmer_for = 0.0
	_sting_rest = Balance.MUSIC_STING_REST
