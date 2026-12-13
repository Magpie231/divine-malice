class_name LandShaper
extends Node
## Raises and lowers the land in real time, for the miracles that move the
## earth (Hellfire's craters now; a volcano or a sinking later). Each
## shaping is a smooth dome or bowl that grows over a few seconds, applied a
## little at a time to the low-resolution heightmap (one height every two
## metres). Everything on the land follows it: people, beasts, trees,
## graves, caves and corpses ride the ground; boulders, rubble and fallen
## trees wake and settle; buildings (stores too)
## rise or sink with it, crack where it heaves unevenly beneath them, and
## go under if it drops into the sea; fields are laid over the new ground.

static var current: LandShaper

var terrain: Terrain
## Shapings under way: each {center, radius, rise (still to come),
## time (seconds left)}.
var shapings: Array[Dictionary] = []
var _timer := 0.0
var _fields_to_lay := {}  # Field -> true
var _lay_timer := 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Raises the land within [param radius] of [param center] by [param rise]
## metres at the centre (lowers it if negative), spread over
## [param seconds] (at once if 0).
func shape(center: Vector3, radius: float, rise: float, seconds := 0.0) -> void:
	if seconds <= 0.0:
		_apply(center, radius, rise)
		_lay_fields()
		return
	shapings.append({"center": center, "radius": radius, "rise": rise, "time": seconds})


func is_shaping() -> bool:
	return not shapings.is_empty()


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if not shapings.is_empty():
		_timer -= dt
		if _timer <= 0.0:
			var span := Balance.LAND_STEP - _timer
			_timer = Balance.LAND_STEP
			# Every shaping under way moves its part at once: one pass over
			# what stands on the land and one catching up of the terrain,
			# however many there are (an earthquake lays dozens).
			var due: Array[Dictionary] = []
			for shaping: Dictionary in shapings.duplicate():
				var part: float = minf(span / shaping.time, 1.0)
				var rise: float = shaping.rise * part
				shaping.rise -= rise
				shaping.time -= span
				due.append({"center": shaping.center, "radius": shaping.radius, "rise": rise})
				if shaping.time <= 0.0:
					shapings.erase(shaping)
			_apply_all(due)
	if not _fields_to_lay.is_empty():
		_lay_timer -= dt
		if _lay_timer <= 0.0 or shapings.is_empty():
			_lay_timer = Balance.LAND_FIELD_RELAY
			_lay_fields()


## One step of a shaping: the ground moves, and everything on it with it.
func _apply(center: Vector3, radius: float, rise: float) -> void:
	_apply_all([{"center": center, "radius": radius, "rise": rise}])


## One step of several shapings ({center, radius, rise} each) together.
func _apply_all(due: Array[Dictionary]) -> void:
	if terrain == null:
		return
	var areas: Array[Rect2] = []
	var moving: Array[Dictionary] = []
	for s: Dictionary in due:
		if absf(s.rise) < 0.0001:
			continue
		var reach: float = s.radius + 1.0
		var c: Vector3 = s.center
		areas.append(Rect2(c.x - reach, c.z - reach, reach * 2.0, reach * 2.0))
		moving.append(s)
	if moving.is_empty():
		return
	move_many(areas, func() -> void:
		terrain.hold()
		for s: Dictionary in moving:
			terrain.reshape(s.center, s.radius, s.rise)
		terrain.release())


## Moves the land within [param area] (x, z) by calling [param change],
## which changes the terrain's heights there, and brings everything on that
## land along with it (see the class description). For the miracles that
## move a whole island at once.
func move(area: Rect2, change: Callable) -> void:
	move_many([area], change)


## As [method move], for the land within any of [param areas] at once.
func move_many(areas: Array[Rect2], change: Callable) -> void:
	if terrain == null:
		return
	# Where every building's corners stood before, to see how unevenly the
	# ground moved under it.
	var before := {}
	for building in _buildings_in(areas):
		before[building] = _corners(building)
	# The hanged and those on an altar's slab go with what holds them up,
	# not down onto the ground (looked at before anything moves: a gibbet
	# lets go of a body that is no longer at the rope's end).
	var gibbets := {}  # Villager -> the gibbet they hang from
	for node in get_tree().get_nodes_in_group("gibbets"):
		var gibbet := node as Gibbet
		if gibbet and gibbet.is_occupied():
			gibbets[gibbet.body] = gibbet
	var altars: Array[Altar] = []
	for node in get_tree().get_nodes_in_group("altars"):
		var altar := node as Altar
		if altar and altar.is_busy():
			altars.append(altar)
	change.call()
	for building: Node3D in before:
		_move_building(building, before[building])
	for group: StringName in [&"villagers", &"corpses"]:
		for node in get_tree().get_nodes_in_group(group):
			var v := node as Villager
			if v == null or not _inside(areas, v.global_position) or v.state in [Villager.State.HELD, Villager.State.AIRBORNE]:
				continue
			if gibbets.has(v):
				var gibbet: Gibbet = gibbets[v]
				if is_instance_valid(gibbet):
					v.global_position = gibbet.feet_point()
				continue
			var on_slab := false
			for altar in altars:
				if is_instance_valid(altar) and altar.has_victim(v):
					v.global_position = altar.slab_point()
					on_slab = true
					break
			if not on_slab:
				v.global_position.y = terrain.height_at(v.global_position.x, v.global_position.z)
	# Standing trees, graves, bear caves and the beasts on their feet ride
	# the ground; anything lying loose under physics (a fallen tree, a
	# thrown goat) is woken and lifted.
	for group: StringName in [&"trees", &"graves", &"bear_caves", &"critter_homes", &"goats", &"bears", &"abominations", &"critters"]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or not _inside(areas, thing.global_position):
				continue
			var loose := thing as Grabbable
			if loose and loose.is_held:
				continue
			if loose and not loose.freeze:
				_wake_and_lift(loose, 0.7 if loose is TreeProp else 0.3)
				continue
			thing.global_position.y = terrain.height_at(thing.global_position.x, thing.global_position.z)
	for group: StringName in [&"boulders", &"debris"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as RigidBody3D
			if body == null or not _inside(areas, body.global_position):
				continue
			var boulder := body as Boulder
			_wake_and_lift(body, boulder.current_radius() * 0.6 if boulder else 0.3)


## Wakes [param body] (a sleeping body never notices the ground move under
## it) and lifts it to [param lift] over the ground if the ground has
## risen through it: rising ground lifts what lies on it rather than
## swallowing it.
func _wake_and_lift(body: RigidBody3D, lift: float) -> void:
	body.sleeping = false
	var ground := terrain.height_at(body.global_position.x, body.global_position.z)
	if body.global_position.y < ground + lift:
		body.global_position.y = ground + lift


func _move_building(building: Node3D, was: PackedFloat32Array) -> void:
	if not is_instance_valid(building):
		return
	var now := _corners(building)
	var low := INF
	var high := -INF
	var mean := 0.0
	for k: int in now.size():
		var moved := now[k] - was[k]
		low = minf(low, moved)
		high = maxf(high, moved)
		mean += moved
	mean /= now.size()
	building.global_position.y += mean
	var field := building as Field
	if field:
		_fields_to_lay[field] = true
		return
	var structure := Structure.of(building)
	if structure == null:
		return
	var p := building.global_position
	if terrain.height_at(p.x, p.z) < Terrain.SEA_LEVEL - Balance.LAND_DROWN_DEPTH:
		structure.collapse()  # The sea has it.
		return
	# Slow heaving adds up: the walls crack each time it has twisted the
	# footings by another LAND_HEAVE_CHIP metres.
	var heaved: float = building.get_meta(&"heaved", 0.0) + high - low
	if heaved >= Balance.LAND_HEAVE_CHIP:
		structure.heave(heaved * Balance.LAND_SHEAR_DAMAGE)
		heaved = 0.0
	building.set_meta(&"heaved", heaved)


## The ground height under each corner of [param building] and its centre.
func _corners(building: Node3D) -> PackedFloat32Array:
	var half := _half_size(building)
	var out := PackedFloat32Array()
	for offset: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := building.global_transform * Vector3(offset.x * half.x, 0.0, offset.y * half.y)
		out.append(terrain.height_at(p.x, p.z))
	return out


func _half_size(building: Node3D) -> Vector2:
	var field := building as Field
	if field:
		return field.size * 0.5
	var structure := Structure.of(building)
	if structure:
		var r := structure.reach()
		return Vector2(r, r) * 0.8
	return Vector2(2.0, 2.0)


func _buildings_in(areas: Array[Rect2]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null:
			continue
		for building in village.buildings:
			if is_instance_valid(building) and not building.is_queued_for_deletion() and _touches(areas, building):
				out.append(building)
		for store in village.stores:
			if is_instance_valid(store) and not store.is_queued_for_deletion() and _touches(areas, store):
				out.append(store)
		for site in village.sites:
			if is_instance_valid(site) and not site.is_queued_for_deletion() and _touches(areas, site):
				out.append(site)
	return out


func _touches(areas: Array[Rect2], building: Node3D) -> bool:
	var half := _half_size(building)
	var r := maxf(half.x, half.y) * 1.5
	var at := Vector2(building.global_position.x, building.global_position.z)
	for area in areas:
		if area.grow(r).has_point(at):
			return true
	return false


func _inside(areas: Array[Rect2], p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	for area in areas:
		if area.has_point(at):
			return true
	return false


func _lay_fields() -> void:
	for field: Field in _fields_to_lay:
		if is_instance_valid(field) and not field.is_queued_for_deletion():
			field.redrape()
	_fields_to_lay.clear()


func capture() -> Array:
	var out := []
	for shaping in shapings:
		var c: Vector3 = shaping.center
		out.append([c.x, c.y, c.z, shaping.radius, shaping.rise, shaping.time])
	return out


func restore(data: Array) -> void:
	shapings.clear()
	for s: Array in data:
		shapings.append({"center": Vector3(s[0], s[1], s[2]), "radius": float(s[3]), "rise": float(s[4]), "time": float(s[5])})
