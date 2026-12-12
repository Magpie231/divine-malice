class_name Pestilence
extends Node3D
## Disease. The Pestilence miracle releases a miasma: a low, sickly haze
## that drifts with the wind and infects anyone it rolls over. The
## infected carry it unknowing for a while (incubating), then fall sick:
## they work at half pace, despair, and after a minute either die or
## recover for good. The sick, and to a lesser degree the incubating,
## pass it to anyone close by, further downwind. Plague corpses stay
## catching for a minute. Rain clears miasma; the undead can't catch it.

## The pestilence in play, for the miracle caster and tests.
static var current: Pestilence

const SPREAD_TICK := 0.5
## Incubating villagers are this contagious, relative to the sick.
const INCUBATING_SHARE := 0.35

var _rng := RandomNumberGenerator.new()
var _miasmas: Array[Dictionary] = []  # {node, at: Vector3, age, radius}
var _corpses := {}  # Villager (dead of plague) -> seconds still catching
var _tick := 0.0
var _report_cooldown := 0.0
var _shun_report_cooldown := 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	_rng.randomize()


func _physics_process(delta: float) -> void:
	step(delta)


## Releases a miasma centred on [param point].
func release_miasma(point: Vector3, radius := Balance.MIASMA_RADIUS) -> Node3D:
	var node := Effects.miasma(radius)
	Sound.play(&"miasma", point)
	node.position = point
	add_child(node)
	_miasmas.append({"node": node, "at": point, "age": 0.0, "radius": radius})
	Events.terrify(point, Balance.FEAR_OF_MIRACLE * 0.5, Balance.MIRACLE_FEAR_RADIUS * 0.5, true)
	return node


func miasma_count() -> int:
	return _miasmas.size()


## Infects [param villager] if they can catch it. Returns whether they did.
func infect(villager: Villager) -> bool:
	if villager == null or not villager.is_alive() or villager.undead or villager.health != Villager.Health.WELL:
		return false
	villager.health = Villager.Health.INCUBATING
	villager.health_time = Balance.PLAGUE_INCUBATION * _rng.randf_range(0.7, 1.3)
	return true


## How many villagers are infected now (incubating or sick).
## [param body], dead while sick, stays catching for a while.
func add_corpse(body: Villager) -> void:
	_corpses[body] = Balance.PLAGUE_CORPSE_TIME


func infected_count() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.health in [Villager.Health.INCUBATING, Villager.Health.SICK]:
			n += 1
	return n


## Advances disease by [param dt] seconds.
func step(dt: float) -> void:
	if not is_inside_tree():
		return
	var people := get_tree().get_nodes_in_group("villagers")
	_report_cooldown -= dt
	_shun_report_cooldown -= dt
	_advance_miasmas(dt, people)
	for node in people:
		var v := node as Villager
		if v and v.is_alive() and v.health in [Villager.Health.INCUBATING, Villager.Health.SICK]:
			_advance_illness(v, dt)
	# Untyped: a body may have been cleared away (freed) since it died.
	for corpse in _corpses.keys():
		_corpses[corpse] -= dt
		if not is_instance_valid(corpse) or (corpse as Villager).is_alive() or _corpses[corpse] <= 0.0:
			_corpses.erase(corpse)
	_tick -= dt
	if _tick <= 0.0:
		_tick = SPREAD_TICK
		_spread(people, SPREAD_TICK)


func _advance_miasmas(dt: float, people: Array) -> void:
	var wind := Weather.current.wind if Weather.current else Vector2.ZERO
	for k: int in range(_miasmas.size() - 1, -1, -1):
		var m := _miasmas[k]
		var at: Vector3 = m.at
		at += Vector3(wind.x, 0.0, wind.y) * Balance.MIASMA_DRIFT * dt
		var rain := Weather.current.rain_at(at) if Weather.current else 0.0
		m.age += dt * (1.0 + rain * Balance.MIASMA_RAIN_CLEAR)
		m.at = at
		var node: Node3D = m.node
		if is_instance_valid(node):
			node.position = at
		if m.age >= Balance.MIASMA_TIME:
			if is_instance_valid(node):
				node.queue_free()
			_miasmas.remove_at(k)
			continue
		var radius: float = m.radius
		for p in people:
			var v := p as Villager
			if v == null or v.health != Villager.Health.WELL or v.undead or not v.is_alive():
				continue
			var d := Vector2(v.global_position.x - at.x, v.global_position.z - at.z).length()
			if d <= radius and _rng.randf() < Balance.MIASMA_INFECT_RATE * dt * (1.0 - 0.5 * d / radius):
				infect(v)
		for beast in get_tree().get_nodes_in_group("goats"):
			var goat := beast as Goat
			if goat == null or not goat.can_catch():
				continue
			var d := Vector2(goat.global_position.x - at.x, goat.global_position.z - at.z).length()
			if d <= radius and _rng.randf() < Balance.MIASMA_INFECT_RATE * dt * (1.0 - 0.5 * d / radius):
				goat.infect()


func _advance_illness(v: Villager, dt: float) -> void:
	v.health_time -= dt
	if v.health == Villager.Health.SICK:
		v.despair = minf(v.despair + Balance.PLAGUE_DESPAIR * dt, 1.0)
	if v.health_time > 0.0:
		return
	if v.health == Villager.Health.INCUBATING:
		v.health = Villager.Health.SICK
		v.health_time = Balance.PLAGUE_SICK_TIME * _rng.randf_range(0.8, 1.2)
		v.on_sicken()
		Events.terrify(v.global_position, Balance.FEAR_OF_PLAGUE, Balance.WITNESS_RADIUS * 0.5, true)
		if _report_cooldown <= 0.0:
			_report_cooldown = 15.0
			Settlement.tell(v.settlement, Quips.fell_sick(v.villager_name))
		return
	# The end of the sickness: death or recovery.
	var chance := Balance.PLAGUE_CHILD_DEATH_CHANCE if v.is_child else Balance.PLAGUE_DEATH_CHANCE
	if v.hunger >= 1.0:
		chance += Balance.PLAGUE_HUNGER_DEATH
	chance = tended_death_chance(v, chance)
	if _rng.randf() < chance:
		v.die("plague")  # The body is remembered by add_corpse.
	else:
		v.health = Villager.Health.IMMUNE
		v.on_recover()
		if Chronicle.current and int(Chronicle.current.tallies.get("plague", 0)) >= Balance.TITLE_PLAGUE_DEATHS:
			Chronicle.grant(v, "plague")


## [param chance] of dying, for [param v] at the end of the sickness: a
## patient tended by a healer at the pest house survives HEAL_BONUS more
## often, using a herb from the village's stock (half the help without one).
static func tended_death_chance(v: Villager, chance: float) -> float:
	var house := v.sickbed
	if house == null or not is_instance_valid(house) or not house.is_tended():
		return chance
	var bonus := Balance.HEAL_BONUS * 0.5
	if v.settlement and v.settlement.take_resource("herbs", 1) > 0:
		bonus = Balance.HEAL_BONUS
	return clampf(1.0 - (1.0 - clampf(chance, 0.0, 1.0)) * (1.0 + bonus), 0.0, 1.0)


## The sick, the incubating and fresh plague corpses pass it on to those
## within reach: further downwind, hardly at all upwind.
func _spread(people: Array, dt: float) -> void:
	var sources: Array[Dictionary] = []  # {at, strength}
	# Indoors in a tenement, the whole block breathes the same air: the sick
	# inside reach everyone else inside, whatever the storey.
	var blocks := {}  # Tenement -> the strength of the sick inside it
	for node in people:
		var v := node as Villager
		if v == null or not v.is_alive():
			continue
		var strength := 0.0
		if v.health == Villager.Health.SICK:
			strength = 1.0
			sources.append({"at": v.global_position, "strength": 1.0, "seen": true})
		elif v.health == Villager.Health.INCUBATING:
			strength = INCUBATING_SHARE
			sources.append({"at": v.global_position, "strength": INCUBATING_SHARE, "seen": false})
		if strength > 0.0 and v.indoors and v.home is Tenement:
			blocks[v.home] = blocks.get(v.home, 0.0) + strength
	for corpse in _corpses:
		if is_instance_valid(corpse):
			sources.append({"at": (corpse as Node3D).global_position, "strength": 1.0, "seen": true})
	# Goats carry it too, to each other and to people.
	var goats := get_tree().get_nodes_in_group("goats")
	for node in goats:
		var goat := node as Goat
		if goat == null or not goat.is_alive():
			continue
		if goat.health == Villager.Health.SICK:
			sources.append({"at": goat.global_position, "strength": 1.0, "seen": true})
		elif goat.health == Villager.Health.INCUBATING:
			sources.append({"at": goat.global_position, "strength": INCUBATING_SHARE, "seen": false})
	if sources.is_empty():
		return
	for node in goats:
		var goat := node as Goat
		if goat == null or not goat.can_catch():
			continue
		var exposure := 0.0
		for s in sources:
			var at: Vector3 = s.at
			var d := Vector2(goat.global_position.x - at.x, goat.global_position.z - at.z).length()
			if d > 0.01 and d <= Balance.PLAGUE_SPREAD_RADIUS:
				exposure += s.strength * (1.0 - 0.5 * d / Balance.PLAGUE_SPREAD_RADIUS)
		if exposure > 0.0 and _rng.randf() < 1.0 - exp(-exposure * Balance.PLAGUE_SPREAD_RATE * dt):
			goat.infect()
	# Inside a pest house's fence, the sick (and the dead) only reach others
	# inside the same fence.
	var quarantine := not get_tree().get_nodes_in_group("pest_houses").is_empty()
	if quarantine:
		for s in sources:
			s.ward = PestHouse.containing(get_tree(), s.at)
	var wind := Weather.current.wind if Weather.current else Vector2.ZERO
	var wind_dir := wind.normalized() if wind.length() > 0.3 else Vector2.ZERO
	for node in people:
		var target := node as Villager
		if target == null or target.health != Villager.Health.WELL or target.undead or not target.is_alive():
			continue
		var p := target.global_position
		var target_ward: PestHouse = PestHouse.containing(get_tree(), p) if quarantine else null
		var exposure := 0.0
		if target.indoors and blocks.has(target.home):
			exposure += Balance.TENEMENT_CONTAGION * float(blocks[target.home])
		for s in sources:
			if quarantine and s.ward != null and s.ward != target_ward:
				continue
			var at: Vector3 = s.at
			var offset := Vector2(p.x - at.x, p.z - at.z)
			var d := offset.length()
			if d < 0.01:
				continue
			# The well keep their distance from what they can see is catching.
			if s.seen and d <= Balance.SHUN_RADIUS and target.shun(at) and _shun_report_cooldown <= 0.0:
				_shun_report_cooldown = 15.0
				Settlement.tell(target.settlement, Quips.shunned(target.villager_name))
			var along := offset.dot(wind_dir)
			var reach := Balance.PLAGUE_SPREAD_RADIUS + maxf(along, 0.0) / d * wind.length() * Balance.PLAGUE_WIND_REACH
			if d <= reach:
				exposure += s.strength * (1.0 - 0.5 * d / reach)
		if target.job == Jobs.Job.HEALER:
			exposure *= Balance.HEALER_CATCH  # Rags over the face, and herbs.
		if exposure > 0.0 and _rng.randf() < 1.0 - exp(-exposure * Balance.PLAGUE_SPREAD_RATE * dt):
			infect(target)
