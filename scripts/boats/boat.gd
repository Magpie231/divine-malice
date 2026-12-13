class_name Boat
extends Node3D
## A village's boat (roadmap 55; designed by Claude): a long dugout with an
## outrigger and a reed sail, built at a shipyard. The Fleet sends it to
## wherever people wait on a shore to cross; it takes up to BOAT_SEATS of
## them over the water to the shore of the land they're bound for, runs up
## onto the beach, sets them down and goes home to its dock. Fire and
## lightning sink it, and whoever is aboard drowns; so may a storm. A boat
## with blood on its bow (roadmap 79) sails faster under a red pennant and
## no storm can roll it over.

enum State { MOORED, TO_PICKUP, LOADING, SAILING, UNLOADING, RETURNING, SUNK, RUN_UP }

const LENGTH := 7.0
const SINK_TIME := 3.0

var yard: Shipyard
var village: Settlement
var state := State.MOORED
var passengers: Array[Villager] = []
## Where its passengers wait (on land), and where they're set down.
var pickup := Vector3.INF
var drop := Vector3.INF
var from_mass := -1
var to_mass := -1
## Blood on the bow (roadmap 79).
var blessed := false

var _route := PackedVector3Array()
var _route_index := 0
var _timer := 0.0
var _waited := 0.0
var _bob := 0.0
var _model: Node3D
var _stormed := false
## Where it was on open water when it began to run in (roadmap 79).
var _run_from := Vector3.INF
var _storm_rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("boats")
	_model = _make_model()
	add_child(_model)
	_show_pennant()
	_bob = randf() * TAU
	_storm_rng.seed = get_instance_id()


## Its look (a war canoe has its own).
func _make_model() -> Node3D:
	return make_visual(village != null and village.good)


## How many it carries.
func seats() -> int:
	return Balance.BOAT_SEATS


## Shows the red pennant of a blessed boat: the model's own `pennant`
## node, or a placeholder flag at the masthead.
func _show_pennant() -> void:
	if _model == null:
		return
	var flag := _model.find_child("pennant", true, false) as Node3D
	if flag == null and blessed:
		flag = make_pennant()
		flag.position = masthead(_model)
		_model.add_child(flag)
	if flag:
		flag.visible = blessed


func pennant_shown() -> bool:
	var flag := _model.find_child("pennant", true, false) as Node3D if _model else null
	return flag != null and flag.visible


## Marks it blessed (blood on the bow) and raises the pennant.
func bless() -> void:
	blessed = true
	_show_pennant()


## A placeholder pennant: a long red streamer on a short pole, its foot
## at its origin (set at the masthead).
static func make_pennant() -> Node3D:
	var root := Node3D.new()
	root.name = "pennant"
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.95, 0.20, 0.30)
	red.emission_enabled = true
	red.emission = red.albedo_color * 0.5
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.04
	pole.height = 1.0
	VillageStyle._add(root, pole, Vector3(0.0, 0.4, 0.0), VillageStyle.material(Color(0.42, 0.30, 0.18)))
	var cloth := QuadMesh.new()
	cloth.size = Vector2(1.2, 0.34)
	VillageStyle._add(root, cloth, Vector3(0.62, 0.72, 0.0), red)
	return root


## The top of [param model]'s mast: the middle of its highest vertices, in
## the model's own space.
static func masthead(model: Node3D) -> Vector3:
	var top := -INF
	var points := PackedVector3Array()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _relative(model, mi)
		for k: int in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in verts:
				var p := xf * v
				if p.y > top - 0.04:
					points.append(p)
					top = maxf(top, p.y)
	var sum := Vector3.ZERO
	var n := 0
	for p: Vector3 in points:
		if p.y > top - 0.04:
			sum += p
			n += 1
	return Vector3(sum.x / n, top, sum.z / n) if n > 0 else Vector3(0.0, 3.0, 0.0)


static func _relative(model: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != model:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


func terrain() -> Terrain:
	return village.terrain if village else null


## Hands it to [param new_village] (its village was absorbed): the sail
## takes the new owner's colours.
func set_village(new_village: Settlement) -> void:
	var was_good := village != null and is_instance_valid(village) and village.good
	village = new_village
	if _model and is_inside_tree() and was_good != new_village.good:
		_model.queue_free()
		_model = make_visual(new_village.good)
		add_child(_model)


## Whether it can still take people anywhere.
func afloat() -> bool:
	return state != State.SUNK and is_instance_valid(village)


## Whether it's free to answer a new crossing.
func is_free() -> bool:
	return state in [State.MOORED, State.RETURNING]


## Sets a course over open water to [param point]. False if there's none.
func sail_to(point: Vector3) -> bool:
	var t := terrain()
	if t == null or point == Vector3.INF:
		return false
	_route = t.sea_grid().find_path(global_position, point)
	_route_index = 0
	return not _route.is_empty()


## How fast it sails (m/s).
func speed() -> float:
	return Balance.BOAT_SPEED * (Balance.BLOOD_BOW_SPEED if blessed else 1.0)


## Sails on along its course. True on arrival.
func _sail(dt: float) -> bool:
	if _route_index >= _route.size():
		return true
	var target := _route[_route_index]
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var step := speed() * dt
	if to.length() <= step:
		global_position = Vector3(target.x, global_position.y, target.z)
		_route_index += 1
		return _route_index >= _route.size()
	var dir := to.normalized()
	global_position += dir * step
	var heading := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, heading, minf(dt * 3.0, 1.0))
	return false


## Where passenger [param k] sits: single file along the hull.
func seat_point(k: int) -> Vector3:
	var along := -LENGTH * 0.36 + (k % seats()) * (LENGTH * 0.72 / maxf(seats() - 1, 1))
	return global_transform * Vector3(0.0, 0.2, along)


func seat_of(v: Villager) -> Vector3:
	return seat_point(maxi(passengers.find(v), 0))


## The nearest dry land, for passengers who must come ashore now (a save,
## a body washed up).
func safe_point() -> Vector3:
	var t := terrain()
	if t == null:
		return global_position
	var p := t.nearest_shore(global_position, INF)
	if p == Vector3.INF:
		return global_position
	return t.inland_of(p)


func step(dt: float, fleet: Fleet) -> void:
	_bob += dt
	if state == State.SUNK:
		_timer += dt
		position.y = -_timer * 1.2
		rotation.z = minf(_timer * 0.4, 0.9)
		if _timer >= SINK_TIME:
			fleet.forget(self)
			queue_free()
		return
	position.y = sin(_bob * 1.3) * 0.08
	rotation.x = sin(_bob * 0.9) * 0.03
	var t := terrain()
	if t:
		# On the sand, sitting on it.
		position.y = maxf(position.y, t.height_at(global_position.x, global_position.z) + 0.05)
	_drop_lost()
	if not passengers.is_empty() and state in [State.SAILING, State.TO_PICKUP, State.RETURNING]:
		_weather()
		if state == State.SUNK:
			return
	match state:
		State.MOORED, State.RETURNING:
			var req := fleet.next_request(self)
			if not req.is_empty():
				_take(req)
			elif state == State.RETURNING and _sail(dt):
				state = State.MOORED
		State.TO_PICKUP:
			if _sail(dt):
				state = State.LOADING
				_timer = Balance.BOAT_LOAD_WAIT
				_waited = 0.0
		State.LOADING:
			_timer -= dt
			_waited += dt
			_board(fleet)
			var coming := fleet.waiting_for(self)
			if passengers.size() >= seats() or (not passengers.is_empty() and (_timer <= 0.0 or coming == 0)):
				if sail_to(terrain().sea_grid().nearest_water(drop)):
					state = State.SAILING
				else:
					_unload(fleet, safe_point())
			elif passengers.is_empty() and (coming == 0 or _waited >= Balance.BOAT_IDLE_WAIT):
				_go_home()
		State.SAILING:
			if _sail(dt):
				state = State.UNLOADING
		State.UNLOADING:
			state = State.RUN_UP
			_timer = 0.0
			_run_from = global_position
		State.RUN_UP:
			if _run_up(dt):
				_unload(fleet, drop)


## Runs in over the shallows towards [param drop] until it grounds on the
## sand (roadmap 79). True once it has.
func _run_up(dt: float) -> bool:
	var t := terrain()
	_timer += dt
	if t == null or drop == Vector3.INF or _timer > 12.0:
		return true
	var to := Vector3(drop.x - global_position.x, 0.0, drop.z - global_position.z)
	if to.length() < 2.0 or t.height_at(global_position.x, global_position.z) >= Balance.BOAT_RUN_UP_DEPTH:
		return true
	var dir := to.normalized()
	global_position += dir * minf(Balance.BOAT_RUN_UP_SPEED * dt, to.length())
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(dt * 3.0, 1.0))
	return false


# --- Storms -------------------------------------------------------------

## Out in a storm with people aboard: once a storm, it may roll over.
func _weather() -> void:
	var w := Weather.current
	if w == null or not w.storm_at(global_position):
		_stormed = false
		return
	if _stormed:
		return
	_stormed = true
	roll_storm(_storm_rng.randf())


## A storm's throw of [param roll] (0 to 1): below the chance, it goes
## over and everyone aboard drowns. A blessed boat never does. Returns
## whether it went over.
func roll_storm(roll: float) -> bool:
	if blessed or state == State.SUNK or roll >= Balance.BOAT_CAPSIZE:
		return false
	Sound.play(&"capsize", global_position)
	sink()
	return true


## Takes on the crossing [param req] (from Fleet.next_request).
func _take(req: Dictionary) -> void:
	pickup = req.pickup
	drop = req.drop
	from_mass = req.from_mass
	to_mass = req.to_mass
	if sail_to(terrain().sea_grid().nearest_water(pickup)):
		state = State.TO_PICKUP
	else:
		state = State.LOADING  # Already there, or can't get closer.
		_timer = Balance.BOAT_LOAD_WAIT
		_waited = 0.0


## Lets on anyone waiting at the pickup for this crossing.
func _board(fleet: Fleet) -> void:
	for v: Villager in fleet.waiting_at(self):
		if passengers.size() >= seats():
			return
		if Vector2(v.global_position.x - pickup.x, v.global_position.z - pickup.z).length() > Balance.BOAT_BOARD_REACH:
			continue
		fleet.cancel(v)
		passengers.append(v)
		v.aboard = self
		v.global_position = seat_of(v)


## Sets everyone down at [param at] and goes on to the next crossing.
func _unload(fleet: Fleet, at: Vector3) -> void:
	var t := terrain()
	var k := 0
	for v: Villager in passengers:
		if not is_instance_valid(v):
			continue
		v.aboard = null
		var off := Vector3(cos(k * 2.4), 0.0, sin(k * 2.4)) * (0.6 + k * 0.25)
		var p := at + off
		if t:
			p.y = t.height_at(p.x, p.z)
		v.global_position = p
		v.came_ashore()
		k += 1
	if k > 0 and village:
		fleet.make_landing(village, at, _run_from if _run_from != Vector3.INF else global_position)
	_run_from = Vector3.INF
	passengers.clear()
	_go_home()


func _go_home() -> void:
	pickup = Vector3.INF
	drop = Vector3.INF
	state = State.RETURNING
	var dock := yard.dock_point() if is_instance_valid(yard) else Vector3.INF
	if dock == Vector3.INF or not sail_to(dock):
		_route = PackedVector3Array()
		_route_index = 0


## Forgets passengers the god has snatched or killed aboard.
func _drop_lost() -> void:
	for k: int in range(passengers.size() - 1, -1, -1):
		var v := passengers[k]
		if not is_instance_valid(v) or not v.is_alive() or v.is_held or v.aboard != self or v.state in [Villager.State.AIRBORNE, Villager.State.HELD]:
			if is_instance_valid(v) and v.aboard == self:
				v.aboard = null
			passengers.remove_at(k)


## Sinks it. Everyone aboard drowns; their bodies wash up on the nearest
## shore.
func sink() -> void:
	if state == State.SUNK:
		return
	state = State.SUNK
	_timer = 0.0
	var shore := safe_point()
	var lost := 0
	for v: Villager in passengers:
		if not is_instance_valid(v):
			continue
		v.aboard = null
		v.global_position = shore
		v.die("drowned")
		lost += 1
	passengers.clear()
	Sound.play(&"splash", global_position)
	if village:
		village.say(Quips.boat_sunk(lost))


## A fireball or a bolt lands on it: it sinks (a war canoe only holes).
func strike() -> void:
	sink()


## Strikes every boat within [param radius] of [param point].
static func blast(scene_tree: SceneTree, point: Vector3, radius: float) -> void:
	for node in scene_tree.get_nodes_in_group("boats"):
		var boat := node as Boat
		if boat == null or boat.state == State.SUNK:
			continue
		var d := Vector2(boat.global_position.x - point.x, boat.global_position.z - point.z).length()
		if d <= radius + LENGTH * 0.4:
			boat.strike()
	EventBoat.blast(scene_tree, point, radius)  # A trader's canoe or a plague ship (roadmap 73).


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a dugout hull along Z with a
## float on outrigger poles to +X, a mast and a square reed sail.
## [param bleached] gives the good villages' pale sail.
static func make_visual(bleached := false) -> Node3D:
	var custom := Assets.instance_or_null(Assets.BOAT_GOOD if bleached else Assets.BOAT)
	if custom == null and bleached:
		custom = Assets.instance_or_null(Assets.BOAT)
	if custom:
		return custom
	var root := Node3D.new()
	var hull := VillageStyle.material(Color(0.30, 0.20, 0.13))
	var inside := VillageStyle.material(Color(0.20, 0.13, 0.09))
	var pole := VillageStyle.material(Color(0.42, 0.30, 0.18))
	# Its own copy: the shared village material is single-sided.
	var sail := VillageStyle.material(Color(0.90, 0.86, 0.74) if bleached else Color(0.62, 0.47, 0.30)).duplicate() as StandardMaterial3D
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := CapsuleMesh.new()
	body.radius = 0.55
	body.height = LENGTH
	var h := VillageStyle._add(root, body, Vector3(0.0, 0.05, 0.0), hull, Vector3(1.0, 0.55, 1.0))
	h.rotation.x = PI * 0.5
	h.name = "Hull"
	var hollow := BoxMesh.new()
	hollow.size = Vector3(0.7, 0.06, LENGTH * 0.78)
	VillageStyle._add(root, hollow, Vector3(0.0, 0.31, 0.0), inside)
	var float_mesh := CapsuleMesh.new()
	float_mesh.radius = 0.16
	float_mesh.height = LENGTH * 0.6
	var f := VillageStyle._add(root, float_mesh, Vector3(2.1, 0.02, 0.0), hull)
	f.rotation.x = PI * 0.5
	for z: float in [-1.4, 1.4]:
		var boom := CylinderMesh.new()
		boom.top_radius = 0.05
		boom.bottom_radius = 0.05
		boom.height = 2.4
		var b := VillageStyle._add(root, boom, Vector3(1.05, 0.34, z), pole)
		b.rotation.z = PI * 0.5
	var mast := CylinderMesh.new()
	mast.top_radius = 0.05
	mast.bottom_radius = 0.07
	mast.height = 4.2
	VillageStyle._add(root, mast, Vector3(0.0, 2.3, -0.9), pole)
	var cloth := QuadMesh.new()
	cloth.size = Vector2(2.2, 2.6)
	var s := VillageStyle._add(root, cloth, Vector3(0.0, 2.7, -0.85), sail)
	s.name = "Sail"
	return root
