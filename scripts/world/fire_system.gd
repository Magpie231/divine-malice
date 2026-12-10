class_name FireSystem
extends Node3D
## Fire: what is burning, how it spreads and what it leaves behind.
##
## Anything that can burn joins the "flammable" group and provides:
##   flammability() -> float     0 (won't catch) to 1 (tinder)
##   burn_duration() -> float    seconds it burns for
##   fire_extent() -> Vector3    rough size of the flames (metres)
##   burn_out() -> void          called when it has burned for its duration
## and optionally:
##   on_ignite() / on_extinguish()
##
## Spread is checked a few times a second against neighbours found in a
## coarse spatial hash, so thousands of trees cost little. Wind pushes the
## fire downwind and wetness damps it; the weather sets both.

const CELL := 8.0
const TICK := 0.25
## Neighbours within this distance (plus their size) can catch.
const SPREAD_RADIUS := 6.0
## Fire only spreads between things within this height of each other, so a
## burning tree carried low over a village sets it alight, but not high up.
const SPREAD_HEIGHT := 10.0
## How often the spatial hash is rebuilt while anything burns (seconds).
const REHASH_INTERVAL := 3.0

## There is only one fire in the world. Set when the node enters the tree.
static var current: FireSystem

## Wind over the island in metres per second (x, z). Set by the weather.
var wind := Vector2.ZERO
## 0 dry to 1 soaked. Rain raises it; set by the weather.
var wetness := 0.0
## 0 to 1. Drought raises it: everything catches more easily.
var dryness := 0.0
## How hard the cold bites, 0 to 1: frost damps the spread.
var chill := 0.0

var _burning := {}  # Node3D -> {"time": float, "effect": Node3D}
var _hash := {}  # Vector2i -> Array[Node3D]
var _hash_age := INF
var _timer := 0.0
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func is_burning(node: Node) -> bool:
	return _burning.has(node)


func burning_count() -> int:
	return _burning.size()


## Everything burning now.
func burning_nodes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for key in _burning:
		if is_instance_valid(key):
			out.append(key as Node3D)
	return out


## Positions of the things burning within [param radius] of [param point].
func burning_near(point: Vector3, radius: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for key in _burning:
		if is_instance_valid(key):
			var p := (key as Node3D).global_position
			if Vector2(p.x - point.x, p.z - point.z).length() <= radius:
				out.append(p)
	return out


## Sets [param node] alight if it can burn. Returns whether it did.
func ignite(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return false
	if _burning.has(node) or not node.is_in_group("flammable"):
		return false
	if node.flammability() <= 0.0:
		return false
	var effect := Effects.flames(node.fire_extent())
	effect.set_meta(&"fx", true)
	node.add_child(effect)
	Sound.attach_loop(effect, &"fire_loop")
	var duration: float = node.burn_duration()
	# A building that burned before picks up where it left off.
	var structure := Structure.of(node)
	var left := 1.0
	if structure:
		left = clampf(1.0 - structure.burnt / maxf(structure.max_burn, 0.01), 0.1, 1.0)
	_burning[node] = {"time": duration * left, "duration": duration, "effect": effect, "fought": 0.0, "fought_age": INF, "water": 0.0}
	if node.has_method("on_ignite"):
		node.on_ignite()
	if node is StaticBody3D:
		_cry_out(node.global_position)
	if not node.has_meta(&"fire_watched"):
		# Once per node: it may be put out and catch again later.
		node.set_meta(&"fire_watched", true)
		node.tree_exiting.connect(_forget.bind(node))
	_hash_age = INF  # Make sure the next spread check sees the newest map.
	return true


## A building catching fire with people about: the village screams.
func _cry_out(point: Vector3) -> void:
	for v in get_tree().get_nodes_in_group("villagers"):
		if v.is_alive() and not v.undead and v.global_position.distance_to(point) < Balance.CRY_OUT_RADIUS:
			Sound.play(&"crowd_scream", point, 0.0, 0.1, 1.15 if v.female else 1.0)
			return


## Puts [param node] out without burning it up.
func extinguish(node: Node3D) -> void:
	if not _burning.has(node):
		return
	var entry: Dictionary = _burning[node]
	_burning.erase(node)
	if is_instance_valid(entry.effect):
		entry.effect.queue_free()
	var structure := Structure.of(node)
	if structure:
		structure.set_burn(1.0 - entry.time / entry.duration, false)
	if is_instance_valid(node) and node.has_method("on_extinguish"):
		node.on_extinguish()


## Someone beating at the flames on [param node] for [param effort]
## person-seconds. While it is fought it burns at half speed. Enough effort
## (more for bigger fires) puts out a field or a building site, whose
## flames are low; a building's walls and roof need water. Returns whether
## that did it.
func fight(node: Node3D, effort: float) -> bool:
	if not _burning.has(node):
		return false
	var entry: Dictionary = _burning[node]
	entry.fought += effort
	entry.fought_age = 0.0
	if needs_water(node):
		return false
	if entry.fought >= effort_to_put_out(node):
		extinguish(node)
		return true
	return false


## Whether beating can't put [param node] out and it needs water.
func needs_water(node: Node3D) -> bool:
	return Structure.of(node) != null


## A bucket of water thrown on [param node]. Water slows a fire as beating
## does, and enough of it, thrown faster than the flames dry it off, puts
## it out. Returns whether that did it.
func douse(node: Node3D, buckets := 1.0) -> bool:
	if not _burning.has(node):
		return false
	var entry: Dictionary = _burning[node]
	entry.water += buckets
	entry.fought_age = 0.0
	if entry.water >= water_to_put_out(node):
		extinguish(node)
		return true
	return false


## Buckets it takes, thrown quickly, to put out [param node].
func water_to_put_out(node: Node3D) -> float:
	var extent: Vector3 = node.fire_extent()
	return Balance.BUCKETS_TO_PUT_OUT * clampf(extent.x * extent.z / 30.0, 1.0, 4.0)


## How far along [param node]'s fire is, 0 (just caught) to 1 (burned up).
func progress(node: Node3D) -> float:
	if not _burning.has(node):
		return 0.0
	var entry: Dictionary = _burning[node]
	return 1.0 - entry.time / entry.duration


## Person-seconds of beating it takes to put out [param node].
func effort_to_put_out(node: Node3D) -> float:
	var extent: Vector3 = node.fire_extent()
	return Balance.FIRE_FIGHT_EFFORT * clampf(extent.x * extent.z / 30.0, 1.0, 4.0)


## Sets light to everything flammable within [param radius] of [param point].
func ignite_area(point: Vector3, radius: float) -> int:
	_rehash()
	var lit := 0
	for node in _near(point, radius + 4.0):
		if _flat_distance(node.global_position, point) <= radius + _size_of(node):
			if ignite(node):
				lit += 1
	return lit


func _physics_process(delta: float) -> void:
	if _burning.is_empty():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = TICK
	step(TICK)


## Advances every fire by [param dt] seconds: burning down, spreading,
## and going out in the rain.
func step(dt: float) -> void:
	_hash_age += dt
	if _hash_age >= REHASH_INTERVAL:
		_rehash()
	var to_spread: Array[Node3D] = []
	var doused: Array[Node3D] = []
	# Untyped: a burning thing may have been freed since the last tick.
	for key in _burning.keys():
		if not is_instance_valid(key):
			_burning.erase(key)
			continue
		var node := key as Node3D
		var entry: Dictionary = _burning[node]
		# Rain shortens fires, puts them out and stops them spreading.
		var wet := wetness_at(node.global_position)
		if node.global_position.y < Terrain.SEA_LEVEL - 0.3:
			doused.append(node)  # Thrown in the sea.
			continue
		var fought := 0.5 if entry.fought_age < 1.0 else 1.0
		entry.fought_age += dt
		entry.water = maxf(0.0, entry.water - Balance.WATER_EVAPORATION * dt)
		entry.time -= dt * (1.0 + wet * 3.0) * fought
		var structure := Structure.of(node)
		if structure and entry.time > 0.0:
			structure.set_burn(1.0 - entry.time / entry.duration, true)
		if wet > 0.3 and _rng.randf() < wet * Balance.RAIN_PUTS_OUT * dt:
			doused.append(node)
		elif entry.time <= 0.0:
			_burning.erase(node)
			if is_instance_valid(entry.effect):
				entry.effect.queue_free()
			var burned := Structure.of(node)
			if burned:
				burned.set_burn(1.0, false)
			node.burn_out()
		else:
			to_spread.append(node)
	for node in doused:
		extinguish(node)
	for node in to_spread:
		if is_instance_valid(node) and _burning.has(node):
			_spread_from(node, dt)


func _spread_from(source: Node3D, dt: float) -> void:
	var origin := source.global_position
	var wind_strength := wind.length()
	var wind_dir := wind / wind_strength if wind_strength > 0.01 else Vector2.ZERO
	var max_reach := SPREAD_RADIUS + wind_strength * 0.6
	for node in _near(origin, max_reach + 6.0):
		if node == source or _burning.has(node) or not is_instance_valid(node):
			continue
		var offset := Vector2(node.global_position.x - origin.x, node.global_position.z - origin.z)
		var d := offset.length()
		if absf(node.global_position.y - origin.y) > SPREAD_HEIGHT:
			continue  # Flames don't jump far up or down: a torch held high is safe.
		var along := offset.dot(wind_dir) / maxf(d, 0.01)
		# Downwind, flames reach further.
		var reach := SPREAD_RADIUS + maxf(along, 0.0) * wind_strength * 0.6
		if d > reach + _size_of(node) + _size_of(source):
			continue
		var wind_factor := clampf(1.0 + along * wind_strength * 0.15, 0.15, 4.0)
		var close := 1.0 - clampf(d / (reach + _size_of(node) + _size_of(source)), 0.0, 1.0)
		var chance: float = node.flammability() * Balance.FIRE_SPREAD_RATE * wind_factor * (0.4 + close) * dt
		chance *= (1.0 - wetness_at(node.global_position) * 0.9) * (1.0 + dryness) * (1.0 - chill * Balance.COLD_FIRE_CUT)
		if _rng.randf() < chance:
			ignite(node)


## How wet it is at [param point], 0 to 1: the island's wetness or the
## rain falling there, whichever is more.
func wetness_at(point: Vector3) -> float:
	var rain := Weather.current.rain_at(point) if Weather.current else 0.0
	return maxf(wetness, rain)


func _rehash() -> void:
	_hash_age = 0.0
	_hash.clear()
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("flammable"):
		var n := node as Node3D
		if n == null or n.is_queued_for_deletion():
			continue
		var key := _key(n.global_position)
		if not _hash.has(key):
			_hash[key] = []
		_hash[key].append(n)


func _near(point: Vector3, radius: float) -> Array:
	var result := []
	var lo := _key(point - Vector3(radius, 0.0, radius))
	var hi := _key(point + Vector3(radius, 0.0, radius))
	for j: int in range(lo.y, hi.y + 1):
		for i: int in range(lo.x, hi.x + 1):
			var cell: Array = _hash.get(Vector2i(i, j), [])
			for n in cell:
				if is_instance_valid(n):
					result.append(n)
	return result


func _key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func _size_of(node: Node3D) -> float:
	var e: Vector3 = node.fire_extent()
	return maxf(e.x, e.z) * 0.5


func _forget(node: Node3D) -> void:
	if _burning.has(node):
		var entry: Dictionary = _burning[node]
		_burning.erase(node)
		if is_instance_valid(entry.effect):
			entry.effect.queue_free()


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
