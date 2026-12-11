class_name MusicDirector
extends Node
## Chooses the music's mood from the state of the player's village and
## tells the Music autoload. War while anyone on the island is raiding or a
## Bloodlust frenzy is on; unease while the player's village burns, sickens,
## riots or lives in fear; otherwise calm. A tenser mood arrives at once;
## the music only relaxes once things have stayed quieter for a while. The
## verdict plays its sting, then the music picks up again.

var _check := 0.0
var _mood := &""
## Seconds the mood asked for has been calmer than the one playing.
var _calmer_for := 0.0
## Seconds left of silence after a sting.
var _sting_rest := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if GameState.current:
		GameState.current.ended.connect(_on_ended)


func _exit_tree() -> void:
	if GameState.current and GameState.current.ended.is_connected(_on_ended):
		GameState.current.ended.disconnect(_on_ended)


func _process(delta: float) -> void:
	if _sting_rest > 0.0:
		_sting_rest -= delta
		return
	_check -= delta
	if _check > 0.0:
		return
	_check += Balance.MUSIC_CHECK
	step(Balance.MUSIC_CHECK)


## One look at the island, [param dt] seconds after the last.
func step(dt: float) -> void:
	var wanted := wanted_mood()
	if _rank(wanted) >= _rank(_mood):
		_calmer_for = 0.0
		_choose(wanted)
		return
	_calmer_for += dt
	if _calmer_for >= Balance.MUSIC_HOLD:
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
	var home := Settlement.player
	if home == null or not is_instance_valid(home):
		return &"calm"
	if home.average_fear() >= Balance.MUSIC_FEAR or home.average_despair() >= Balance.MUSIC_DESPAIR:
		return &"unease"
	if home.sick_count() > 0:
		return &"unease"
	for villager in home.villagers:
		if villager.is_alive() and villager.state == Villager.State.RIOTING:
			return &"unease"
	if FireSystem.current:
		for burning in FireSystem.current.burning_nodes():
			if burning in home.buildings:
				return &"unease"
	return &"calm"


func _choose(new_mood: StringName) -> void:
	_mood = new_mood
	Music.set_mood(new_mood)


func _rank(m: StringName) -> int:
	return {&"calm": 1, &"unease": 2, &"war": 3}.get(m, 0)


func _on_ended(won: bool) -> void:
	Music.sting(&"victory" if won else &"defeat")
	_mood = &""
	_calmer_for = 0.0
	_sting_rest = Balance.MUSIC_STING_REST
