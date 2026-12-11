class_name Prophet
extends Node3D
## A prophet (design, "Prophets"): a villager raised up by a god to preach.
## A child of the villager it raises: it walks them from pulpit to pulpit,
## and at each they preach to everyone in earshot for a while.
##
## The evil god's prophet preaches terror: at home its people fear a little
## more (and so work and pray harder), hope less, and the idle are sent to
## pray; among a good village inside the god's influence it frightens them
## (building awe) and drains their hope. The good god's prophet, raised to
## answer it, preaches hope and calm at home and by the player's store.

enum Phase { WALK, PREACH }

const PULPIT_REACH := 3.5

var good := false
var villager: Villager
var phase := Phase.WALK
var _pulpit := Vector3.ZERO
var _away := false  # Whether the next pulpit is abroad.
var _timer := 0.0
var _walk_time := 0.0
var _recruit_timer := Balance.PROPHET_RECRUIT_EVERY
var _dread_timer := Balance.PROPHET_DREAD_EVERY
var _regalia: Node3D
var _aura: Node3D
var _voice: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()
var _ended := false


## The prophet [param v] is, or null.
static func of(v: Villager) -> Prophet:
	if v == null or not is_instance_valid(v):
		return null
	for child in v.get_children():
		if child is Prophet and not child.is_queued_for_deletion():
			return child
	return null


## The prophet preaching for [param settlement], or null.
static func of_village(settlement: Settlement) -> Prophet:
	if settlement == null or not settlement.is_inside_tree():
		return null
	for node in settlement.get_tree().get_nodes_in_group("prophets"):
		var p := node as Prophet
		if p and not p._ended and is_instance_valid(p.villager) and p.villager.settlement == settlement:
			return p
	return null


## Who [param settlement]'s god would raise up: for the evil god, the adult
## who fears it most (worshippers first); for the good god, the most
## hopeful.
static func candidate(settlement: Settlement) -> Villager:
	var best: Villager = null
	var best_score := -INF
	for v in settlement.villagers:
		if not v.is_alive() or v.is_child or v.undead or v.spectral or v.is_held or v.broken or v.is_preacher():
			continue
		if v.job in [Jobs.Job.SOLDIER, Jobs.Job.CELEBRANT] or v.is_offered() or not v.is_on_foot():
			continue
		if v.spy_for != null:
			continue  # The god's spy won't preach for the other side.
		var score := (v.hope if settlement.good and not settlement.is_converted else v.fear)
		if v.job == Jobs.Job.WORSHIPPER:
			score += 0.2
		if score > best_score:
			best_score = score
			best = v
	return best


## Why the player can't anoint a prophet in [param settlement] now, or "".
static func check_anoint(settlement: Settlement) -> String:
	if settlement == null:
		return Quips.no_prophet_candidate()
	var current := of_village(settlement)
	if current:
		return Quips.prophet_already(current.villager.villager_name)
	if settlement.belief < Balance.PROPHET_COST:
		return Quips.no_belief("a prophet", roundi(Balance.PROPHET_COST))
	if candidate(settlement) == null:
		return Quips.no_prophet_candidate()
	return ""


## Raises [param v] up as a prophet, the good god's with [param is_good].
## With [param quiet] (loading a save) there is no ceremony about it.
static func anoint(v: Villager, is_good: bool, quiet := false) -> Prophet:
	if v == null or not is_instance_valid(v) or not v.is_alive() or of(v):
		return null
	var p := Prophet.new()
	p.good = is_good
	p.villager = v
	p.name = "Prophet"
	v.prophet = true
	if v.job != Jobs.Job.NONE:
		v.set_job(Jobs.Job.NONE, v.global_position)
	v.add_child(p)
	if not quiet:
		Chronicle.grant(v, "prophet")
		Effects.anoint(v.get_parent(), v.global_position, is_good)
		if is_good:
			Events.say(Quips.good_prophet_anointed(v.villager_name, v.settlement.village_name))
		else:
			Events.say(Quips.prophet_anointed(v.villager_name))
			Events.feel_dread(8.0)
	return p


func _ready() -> void:
	add_to_group("prophets")
	_rng.randomize()
	_regalia = Effects.prophet_regalia(good)
	var model := villager.model()
	if model:
		model.add_child(_regalia)
		model.set_hand_taken(true)
	else:
		add_child(_regalia)
	_aura = Effects.preach_aura(good)
	add_child(_aura)
	_aura.position = Vector3(0.0, 0.15, 0.0)
	_set_aura(false)
	_next_pulpit()


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _ended:
		return
	if not is_instance_valid(villager) or not villager.is_alive():
		_fall()
		return
	if villager.undead or villager.spectral or (villager.settlement and villager.settlement.good != good and not villager.settlement.is_converted) \
			or (good and villager.settlement and villager.settlement.is_converted):
		end()  # Raised, stolen or converted: the calling is over.
		return
	if villager.is_held or villager.indoors or villager.burning:
		return
	match phase:
		Phase.WALK:
			_walk_time += delta
			if _flat(villager.global_position, _pulpit) <= PULPIT_REACH:
				_begin_preaching()
			elif villager.state == Villager.State.IDLE or _walk_time > 90.0:
				if _walk_time > 90.0:
					_next_pulpit()  # Lost; try somewhere else.
				else:
					villager.order_move(_pulpit)
		Phase.PREACH:
			_timer -= delta
			if _flat(villager.global_position, _pulpit) > Balance.PROPHET_RADIUS * 0.5 and villager.state == Villager.State.IDLE:
				villager.order_move(_pulpit)  # Back to the pulpit.
			preach(delta)
			if _timer <= 0.0:
				_next_pulpit()


## Where to preach next: home and abroad by turns.
func _next_pulpit() -> void:
	_set_aura(false)
	phase = Phase.WALK
	_walk_time = 0.0
	var abroad := _abroad_pulpits()
	if _away and not abroad.is_empty():
		_pulpit = abroad[_rng.randi() % abroad.size()]
	else:
		_pulpit = _home_pulpit()
	_away = not _away
	if is_instance_valid(villager):
		villager.order_move(_pulpit)


func _home_pulpit() -> Vector3:
	var home := villager.settlement
	var spots: Array[Vector3] = []
	if home:
		var temple := home.temple()
		if temple:
			spots.append(temple.to_global(Vector3(0.0, 0.0, Temple.SIZE.z * 0.5 + 7.0)))
		if home.storehouse and is_instance_valid(home.storehouse):
			spots.append(home.storehouse.global_position + Vector3(0.0, 0.0, 8.0))
		for house in home.houses():
			spots.append(house.global_position + Vector3(0.0, 0.0, 5.0))
	if spots.is_empty():
		return villager.global_position
	return spots[_rng.randi() % spots.size()]


## Pulpits abroad: for the evil god's prophet, every good village its
## influence reaches; for the good god's, the player's store.
func _abroad_pulpits() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var player := Settlement.player
	if player == null or not is_instance_valid(player):
		return out
	if good:
		if player.storehouse and is_instance_valid(player.storehouse) and player != villager.settlement:
			out.append(player.storehouse.global_position + Vector3(0.0, 0.0, 9.0))
		return out
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival == null or rival.is_converted or rival.storehouse == null or not is_instance_valid(rival.storehouse):
			continue
		var at := rival.storehouse.global_position + Vector3(0.0, 0.0, 8.0)
		if player.in_influence(at):
			out.append(at)
	return out


func _begin_preaching() -> void:
	phase = Phase.PREACH
	_timer = Balance.PROPHET_PREACH_TIME
	_set_aura(true)
	var among := _village_at(_pulpit)
	if among and among != villager.settlement:
		Events.say(Quips.prophet_abroad(villager.villager_name, among.village_name, good))


## The village whose store is nearest [param point], within 40 m.
func _village_at(point: Vector3) -> Settlement:
	var best: Settlement = null
	var best_d := 40.0
	for node in get_tree().get_nodes_in_group("settlements"):
		var s := node as Settlement
		if s and not s.is_converted and s.storehouse and is_instance_valid(s.storehouse):
			var d := _flat(s.storehouse.global_position, point)
			if d < best_d:
				best_d = d
				best = s
	return best


## A second's worth (or [param delta]'s) of preaching to everyone in earshot.
func preach(delta: float) -> void:
	var at := villager.global_position
	var player := Settlement.player
	if good:
		for node in get_tree().get_nodes_in_group("villagers"):
			var v := node as Villager
			if v == villager or not v.is_alive() or v.undead or _flat(v.global_position, at) > Balance.PROPHET_RADIUS:
				continue
			v.add_hope(Balance.GOOD_PROPHET_HOPE * delta)
			v.fear = maxf(v.fear - Balance.GOOD_PROPHET_CALM * delta, 0.0)
		return
	var home := villager.settlement
	for v in home.villagers:
		if v == villager or not v.is_alive() or v.undead or _flat(v.global_position, at) > Balance.PROPHET_RADIUS:
			continue
		if v.fear < Balance.PROPHET_FEAR_CAP:
			v.add_fear(minf(Balance.PROPHET_FEAR * delta, Balance.PROPHET_FEAR_CAP - v.fear))
		v.add_hope(-Balance.PROPHET_HOPE_DRAIN * delta)
	_recruit_timer -= delta
	if _recruit_timer <= 0.0:
		_recruit_timer = Balance.PROPHET_RECRUIT_EVERY
		recruit()
	_dread_timer -= delta
	if _dread_timer <= 0.0:
		_dread_timer = Balance.PROPHET_DREAD_EVERY
		for node in get_tree().get_nodes_in_group("rivals"):
			var rival := node as Settlement
			if rival == null or rival.is_converted or player == null or not player.in_influence(at):
				continue
			rival.terrify(at, Balance.PROPHET_DREAD, Balance.PROPHET_RADIUS, true)
			for v in rival.villagers:
				if v.is_alive() and _flat(v.global_position, at) <= Balance.PROPHET_RADIUS:
					v.add_hope(-Balance.PROPHET_HOPE_DRAIN * Balance.PROPHET_DREAD_EVERY)


## Sends an idle adult in earshot to pray at the temple, if it has room.
## Returns who went, or null.
func recruit() -> Villager:
	var home := villager.settlement
	var temple := home.temple() if home else null
	if temple == null:
		return null
	for v in home.villagers:
		if v == villager or v.job != Jobs.Job.NONE or v.is_child or v.undead or v.broken or v.is_preacher() or v.is_held:
			continue
		if v.state != Villager.State.IDLE or _flat(v.global_position, villager.global_position) > Balance.PROPHET_RADIUS:
			continue
		if not temple.work_slots.is_free_for(v):
			return null
		Jobs.give_order(v, temple, temple.global_position)
		if v.job == Jobs.Job.WORSHIPPER:
			return v
	return null


func _set_aura(on: bool) -> void:
	if _aura:
		for node in [_aura] + _aura.find_children("*", "", true, false):
			if node is CPUParticles3D or node is GPUParticles3D:
				node.set("emitting", on)
	if on and (_voice == null or not is_instance_valid(_voice)) and is_inside_tree():
		_voice = Sound.attach_loop(self, &"homily_loop" if good else &"sermon_loop")
	elif not on and _voice and is_instance_valid(_voice):
		_voice.queue_free()
		_voice = null


## The prophet is dead: their god's people are frightened, or (for the good
## god's, killed where the player's influence reaches) their hope dies too.
func _fall() -> void:
	var at := global_position
	var v_name := villager.villager_name if is_instance_valid(villager) else "The prophet"
	var home := villager.settlement if is_instance_valid(villager) else null
	if good:
		var player := Settlement.player
		if home and player and is_instance_valid(player) and player.in_influence(at):
			for v in home.villagers:
				v.add_hope(-Balance.PROPHET_MARTYR_HOPE)
			Events.say(Quips.good_prophet_died(v_name, home.village_name))
		else:
			Events.say(Quips.good_prophet_died_far(v_name))
	else:
		Events.terrify(at, Balance.PROPHET_LOSS_FEAR, 25.0)
		Events.say(Quips.prophet_died(v_name))
	end()


## The calling is over: the regalia come off and the prophet is a villager
## again (if alive).
func end() -> void:
	if _ended:
		return
	_ended = true
	_set_aura(false)
	if is_instance_valid(villager):
		villager.prophet = false
		if villager.model():
			villager.model().set_hand_taken(false)
	if _regalia and is_instance_valid(_regalia):
		_regalia.queue_free()
	queue_free()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
