class_name GameState
extends Node
## The game as a whole: whether it is won or lost, the pause and the game
## speed, and a tally of what the god spent on the way. The island is won
## when every good village is the player's (converted by awe, or emptied)
## and no more good gods are coming ([Succession]), or when the player's
## monument to the god is finished (roadmap 62);
## it is lost when the player's village has nobody left, living or undead.
## Either way the game carries on behind the verdict; Enter starts again
## on a new island while the verdict is up, the menu once it is put away.

signal ended(won: bool)
signal speed_changed

enum Outcome { PLAYING, WON, LOST }

## Game speeds the speed keys step through.
const SPEEDS := [1.0, 2.0, 3.0]
const CHECK_INTERVAL := 1.0

static var current: GameState

@export var settlement: Settlement

var outcome := Outcome.PLAYING
## How it was won: "" (the good villages all yours) or "monument".
var won_by := ""
var speed_index := 0
## Game seconds played.
var elapsed := 0.0
## How the player's people died, by cause, and how many of the good
## villages' people the player's soldiers killed.
var deaths := {}
var enemies_slain := 0

var _check_timer := 0.0
var _mouse_mode_before := Input.MOUSE_MODE_VISIBLE


func _enter_tree() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if current == self:
		current = null
	Engine.time_scale = 1.0


func _ready() -> void:
	if settlement:
		settlement.villager_died.connect(_on_died)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	elapsed += delta
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_INTERVAL
		check()


func _unhandled_input(event: InputEvent) -> void:
	if GameMenu.showing():
		return  # The menu has the game paused; it lets go of it itself.
	if event.is_action_pressed("pause"):
		set_paused(not get_tree().paused)
	elif event.is_action_pressed("speed_up"):
		set_speed(speed_index + 1)
	elif event.is_action_pressed("speed_down"):
		set_speed(speed_index - 1)
	elif event.is_action_pressed("restart") and verdict_showing():
		restart()
	else:
		return
	get_viewport().set_input_as_handled()


## Decides whether the game has been won or lost. Returns the outcome.
func check() -> Outcome:
	if outcome != Outcome.PLAYING or settlement == null:
		return outcome
	if settlement.villagers.is_empty():
		outcome = Outcome.LOST
		ended.emit(false)
		return outcome
	var monument := settlement.monument()
	if monument and monument.is_finished():
		won_by = "monument"  # A slow way to win, beside war and awe.
		outcome = Outcome.WON
		ended.emit(true)
		return outcome
	var rivals := get_tree().get_nodes_in_group("rivals")
	if rivals.is_empty():
		return outcome  # Nobody to beat.
	if Succession.current and Succession.current.remaining() > 0:
		return outcome  # More good gods are coming.
	for node in rivals:
		if not (node as Settlement).is_converted:
			return outcome
	outcome = Outcome.WON
	ended.emit(true)
	return outcome


func set_paused(on: bool) -> void:
	if on == get_tree().paused:
		return
	get_tree().paused = on
	# The hand stops with the game, so show the pointer meanwhile.
	if on:
		_mouse_mode_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _mouse_mode_before
	speed_changed.emit()


func set_speed(index: int) -> void:
	speed_index = clampi(index, 0, SPEEDS.size() - 1)
	Engine.time_scale = SPEEDS[speed_index]
	speed_changed.emit()


func speed() -> float:
	return SPEEDS[speed_index]


## Whether the verdict is on screen: the game is over and the HUD's verdict
## hasn't been put away with Esc. Without a HUD (tests, tools), whether
## the game is over.
func verdict_showing() -> bool:
	if outcome == Outcome.PLAYING:
		return false
	var hud := get_parent().get_node_or_null("HUD") if get_parent() else null
	if hud == null:
		return true
	return hud.verdict_showing() if hud.has_method("verdict_showing") else true


## Starts again on a new island, with the same choices (IslandRules).
func restart() -> void:
	Terrain.new_island()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


## The tally for the end screen.
func summary() -> String:
	var minutes := floori(elapsed / 60.0)
	var lines: Array[String] = []
	if minutes < 1:
		lines.append("Less than a minute of divine rule.")
	elif minutes == 1:
		lines.append("One minute of divine rule.")
	else:
		lines.append("%d minutes of divine rule." % minutes)
	var spent := 0
	for cause: String in ["sacrificed", "ritual"]:
		spent += deaths.get(cause, 0)
	if spent > 0:
		lines.append("%d followers given to you on the altar." % spent)
	var other := 0
	for cause: String in deaths:
		if not cause in ["sacrificed", "ritual"]:
			other += deaths[cause]
	if other > 0:
		lines.append("%d more lost along the way." % other)
	var immured := int(deaths.get("immured", 0))
	if immured > 0:
		lines.append("%d walled into your monument." % immured)
	if enemies_slain > 0:
		lines.append("%d of the good god's people put to the spear." % enemies_slain)
	return "\n".join(lines)


func _on_died(_villager: Villager, cause: String) -> void:
	deaths[cause] = deaths.get(cause, 0) + 1
