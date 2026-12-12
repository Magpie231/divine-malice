class_name Herds
extends Node
## The island's goats as herds: where each wild herd grazes, the kids the
## wild herds have, and how they take fright. Goats themselves walk, flee
## and stampede (Goat); this keeps them together and passes the god's
## frights on to them. See the design's "Animals".

## Grazing grounds wander a step this often (seconds).
const DRIFT_TICK := 5.0
## A goat set down alone joins a herd grazing within this distance.
const JOIN_DISTANCE := 40.0

static var current: Herds

@export var terrain: Terrain
## Where new goats go (the props node).
@export var props: Node3D

## Herd id -> where it grazes now.
var homes := {}

var _next_id := 0
var _birth_timer := 0.0
var _drift_timer := 0.0
var _trample_report := 0.0
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self
	if not Events.terror.is_connected(_on_terror):
		Events.terror.connect(_on_terror)


func _exit_tree() -> void:
	if current == self:
		current = null
	if Events.terror.is_connected(_on_terror):
		Events.terror.disconnect(_on_terror)


func _ready() -> void:
	_rng.seed = (terrain.map_seed if terrain else 0) + 3131
	_birth_timer = Balance.GOAT_BIRTH_INTERVAL


func _physics_process(delta: float) -> void:
	step(delta)


## Advances births and the wandering of the grazing grounds.
func step(dt: float) -> void:
	_trample_report -= dt
	_birth_timer -= dt
	if _birth_timer <= 0.0:
		_birth_timer = Balance.GOAT_BIRTH_INTERVAL
		try_birth()
	_drift_timer += dt
	if _drift_timer >= DRIFT_TICK:
		_drift(_drift_timer)
		_drift_timer = 0.0


## Puts [constant Balance.GOAT_HERDS] wild herds on open grass away from
## the villages and from [param avoid] (the clearings). Returns how many
## goats it placed.
func populate(avoid: Array[Vector3] = []) -> int:
	var placed := 0
	var herds_made := 0
	var guard := 0
	var extent := terrain.half_extent * 0.9
	while herds_made < roundi(Balance.GOAT_HERDS * (terrain.area_scale() if terrain else 1.0)) and guard < 400:
		guard += 1
		var p := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
		p.y = terrain.height_at(p.x, p.z)
		if not can_graze(p):
			continue
		var crowded := false
		for other: Vector3 in avoid:
			if Vector2(p.x - other.x, p.z - other.z).length() < 60.0:
				crowded = true
		for id: int in homes:
			var h: Vector3 = homes[id]
			if Vector2(p.x - h.x, p.z - h.z).length() < 50.0:
				crowded = true
		if crowded:
			continue
		var id := new_herd(p)
		herds_made += 1
		for _k: int in _rng.randi_range(Balance.GOAT_HERD_MIN, Balance.GOAT_HERD_MAX):
			var at := p + Vector3(_rng.randf_range(-4.0, 4.0), 0.0, _rng.randf_range(-4.0, 4.0))
			spawn_goat(at, id)
			placed += 1
	return placed


func new_herd(at: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	homes[id] = at
	return id


## A new goat at [param at]: wild in [param herd_id], or penned in
## [param in_pen].
func spawn_goat(at: Vector3, herd_id := -1, is_kid := false, in_pen: GoatPen = null) -> Goat:
	var goat := Goat.new()
	goat.terrain = terrain
	goat.herd = herd_id
	goat.pen = in_pen
	goat.kid = is_kid
	var ground := terrain.height_at(at.x, at.z) if terrain else at.y
	goat.position = Vector3(at.x, ground, at.z)
	goat.rotation.y = _rng.randf() * TAU
	(props if props else get_parent()).add_child(goat)
	return goat


## Living goats of [param herd_id].
func goats_of(herd_id: int) -> Array[Goat]:
	var out: Array[Goat] = []
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat and goat.herd == herd_id and goat.is_alive():
			out.append(goat)
	return out


func wild_count() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat and goat.is_alive() and goat.pen == null:
			n += 1
	return n


## Where [param herd_id] grazes, or [param fallback] if it has no ground.
func home_of(herd_id: int, fallback: Vector3) -> Vector3:
	return homes.get(herd_id, fallback)


## Whether a herd could graze at [param p]: dry, not too high or steep, and
## well clear of every village's influence.
func can_graze(p: Vector3) -> bool:
	if terrain == null or not terrain.is_inside(p.x, p.z):
		return false
	var h := terrain.height_at(p.x, p.z)
	if h < 2.0 or h > 45.0 or terrain.normal_at(p.x, p.z).y < 0.8:
		return false
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village.stores.is_empty():
			continue
		if village.in_influence(p) or village.in_influence(p + Vector3(Balance.HERD_KEEP_AWAY, 0, 0)) \
				or village.in_influence(p - Vector3(Balance.HERD_KEEP_AWAY, 0, 0)) \
				or village.in_influence(p + Vector3(0, 0, Balance.HERD_KEEP_AWAY)) \
				or village.in_influence(p - Vector3(0, 0, Balance.HERD_KEEP_AWAY)):
			return false
	return true


## One wild herd with room has a kid, if the island isn't full of goats.
## Returns the kid.
func try_birth() -> Goat:
	if wild_count() >= Balance.WILD_GOAT_MAX:
		return null
	var ids: Array = homes.keys()
	ids.shuffle()
	for id: int in ids:
		var members := goats_of(id)
		if members.size() >= 2 and members.size() < Balance.HERD_LIMIT:
			var mother := members[_rng.randi() % members.size()]
			return spawn_goat(mother.global_position + Vector3(0.8, 0.0, 0.3), id, true)
	return null


## The grazing grounds wander; a herd with no goats left is forgotten.
func _drift(dt: float) -> void:
	for id: int in homes.keys():
		var members := goats_of(id)
		if members.is_empty():
			homes.erase(id)
			continue
		var home: Vector3 = homes[id]
		for _try: int in 4:
			var a := _rng.randf() * TAU
			var to := home + Vector3(cos(a), 0.0, sin(a)) * Balance.HERD_DRIFT * dt
			to.y = terrain.height_at(to.x, to.z) if terrain else to.y
			if can_graze(to):
				homes[id] = to
				break


## The middle of [param herd_id]'s goats.
func centroid(herd_id: int) -> Vector3:
	var members := goats_of(herd_id)
	if members.is_empty():
		return homes.get(herd_id, Vector3.ZERO)
	var sum := Vector3.ZERO
	for goat in members:
		sum += goat.global_position
	return sum / members.size()


## A stampede is over: the herd grazes where it fetched up.
func settle(herd_id: int) -> void:
	if homes.has(herd_id):
		homes[herd_id] = centroid(herd_id)


## Something frightening happened: goats within half again its reach run,
## and a big enough fright sets a wild herd stampeding.
func _on_terror(point: Vector3, amount: float, radius: float, _signed: bool) -> void:
	if not is_inside_tree():
		return
	var reach := radius * Balance.GOAT_FRIGHT_REACH
	var stampeding := {}
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or not goat.is_on_foot():
			continue
		if Vector2(goat.global_position.x - point.x, goat.global_position.z - point.z).length() > reach:
			continue
		if amount >= Balance.GOAT_STAMPEDE_FEAR and goat.herd >= 0:
			if not stampeding.has(goat.herd):
				stampeding[goat.herd] = true
				stampede(goat.herd, point)
		else:
			goat.flee_from(point)


## [param herd_id] stampedes away from [param from], all one way.
func stampede(herd_id: int, from: Vector3) -> void:
	var members := goats_of(herd_id)
	if members.is_empty():
		return
	var middle := centroid(herd_id)
	var away := Vector3(middle.x - from.x, 0.0, middle.z - from.z)
	var dir := away.normalized() if away.length() > 0.5 else Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
	var any := false
	for goat in members:
		if goat.is_on_foot() and not goat.is_stampeding():
			goat.stampede(dir.rotated(Vector3.UP, _rng.randf_range(-0.15, 0.15)))
			any = true
	if any:
		Sound.play(&"stampede", middle)


## A goat of [param herd_id] was grabbed or killed at [param at]: the rest
## run from it.
func alarm(herd_id: int, at: Vector3, except: Goat = null) -> void:
	for goat in goats_of(herd_id):
		if goat != except and goat.global_position.distance_to(at) < 25.0:
			goat.flee_from(at)


## A goat set down outside any pen joins the nearest wild herd, or starts
## one of its own.
func join_nearest(goat: Goat) -> void:
	var p := goat.global_position
	var best := -1
	var best_d := JOIN_DISTANCE
	for id: int in homes:
		var d := Vector2(centroid(id).x - p.x, centroid(id).z - p.z).length()
		if d < best_d:
			best_d = d
			best = id
	if best < 0:
		best = new_herd(p)
	goat.herd = best


## Says, now and then, that a stampede has flattened a field.
func report_trampled(field: Field) -> void:
	if _trample_report > 0.0:
		return
	_trample_report = 20.0
	Settlement.tell_about(field, Quips.field_trampled())


# --- Saving -------------------------------------------------------------

func capture() -> Dictionary:
	var goats: Array = []
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat == null or goat.is_queued_for_deletion() or not goat.is_alive():
			continue
		goats.append({"at": goat.global_position, "yaw": goat.rotation.y, "herd": goat.herd, "kid": goat.kid, "age": goat.age,
			"pen": goat.pen.global_position if goat.pen and is_instance_valid(goat.pen) else null,
			"health": int(goat.health), "health_time": goat.health_time, "coat": goat.coat})
	var grounds := {}
	for id: int in homes:
		grounds[str(id)] = homes[id]
	return {"goats": goats, "homes": grounds, "next": _next_id, "birth": _birth_timer}


func restore(data: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group("goats"):
		node.queue_free()
	homes.clear()
	var grounds: Dictionary = data.get("homes", {})
	for key: String in grounds:
		homes[int(key)] = grounds[key]
	_next_id = int(data.get("next", homes.size()))
	_birth_timer = float(data.get("birth", Balance.GOAT_BIRTH_INTERVAL))
	for g: Dictionary in data.get("goats", []):
		var in_pen: GoatPen = null
		if g.pen != null:
			in_pen = GoatPen.at_point(get_tree(), g.pen)
		var goat := Goat.new()
		goat.terrain = terrain
		goat.herd = int(g.herd)
		goat.pen = in_pen
		goat.kid = g.kid
		goat.age = g.age
		goat.coat = int(g.coat)
		goat.health = int(g.health)
		goat.health_time = g.health_time
		goat.position = g.at
		goat.rotation.y = g.yaw
		(props if props else get_parent()).add_child(goat)
		goat._tint()
