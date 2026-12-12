class_name FishingCanoe
extends Boat
## A fishing hut's canoe (roadmap 79; designed by Claude): a small dugout
## with two seats, drawn up on the water by its hut. Two of the hut's
## fishers walk down and get in, paddle it to the nearest shoal within
## reach, cast a net for a while and paddle home, where each carries three
## times a shore fisher's load up to the hut. A canoe out in a storm may
## capsize, once a storm: its crew are in the water for a few seconds, and
## drown unless the hand plucks them out. Fire and lightning sink it like
## any boat, and the hut makes another in a while. It is a Boat so that
## everything that knows about people aboard boats (the hand, the save,
## the Drowning) knows about it; the Fleet doesn't send it anywhere.

enum Trip { BEACHED, OUT, CASTING, HOME, CAPSIZED }

const CANOE_LENGTH := 4.5
## How long the net takes to throw before the hauling starts (the
## `cast_net` clip, WI-82).
const THROW_TIME := 1.6

var hut: FishingHut
var trip := Trip.BEACHED
## Fishers signed on for the next trip, walking down or already aboard.
var crew: Array[Villager] = []
## The fish it brings home this trip.
var haul := 0

var _terrain: Terrain
var _shoal: FishShoal
var _wait := 0.0
var _cast := 0.0
var _paddle: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("boats")
	add_to_group("fishing_canoes")
	_model = make_canoe_visual()
	add_child(_model)
	_bob = randf() * TAU
	_rng.seed = get_instance_id()


func setup(owner_hut: FishingHut, terrain_ref: Terrain) -> void:
	hut = owner_hut
	_terrain = terrain_ref


func terrain() -> Terrain:
	return _terrain


func speed() -> float:
	return Balance.CANOE_SPEED


func seats() -> int:
	return Balance.CANOE_SEATS


## Its village: whoever owns its hut now.
func village_of() -> Settlement:
	return Settlement.owner_of(hut) if is_instance_valid(hut) else null


## Where it lies when it isn't out: the nearest open water to its hut.
func home_water() -> Vector3:
	if _terrain == null or not is_instance_valid(hut):
		return Vector3.INF
	return _terrain.sea_grid().nearest_water(hut.global_position)


## Where the crew walk down to and step in: the beach beside it.
func board_point() -> Vector3:
	if _terrain == null:
		return global_position
	var p := _terrain.nearest_shore(global_position, 40.0)
	return p if p != Vector3.INF else safe_point()


func seat_point(k: int) -> Vector3:
	return global_transform * Vector3(0.0, 0.15, -0.9 + (k % Balance.CANOE_SEATS) * 1.8)


## A shoal worth paddling to, or null.
func target_shoal() -> FishShoal:
	return FishShoal.nearest(get_tree(), global_position, Balance.SHOAL_REACH)


## Whether it would take [param v] on for the next trip.
func wants(v: Villager) -> bool:
	return trip == Trip.BEACHED and crew.size() < Balance.CANOE_SEATS and not crew.has(v) \
		and v.settlement != null and v.settlement == village_of() and target_shoal() != null


## The canoe nearest [param v]'s work that would take them, or null.
static func wanting_crew(tree: SceneTree, v: Villager) -> FishingCanoe:
	var best: FishingCanoe = null
	var best_d := Balance.CANOE_CREW_REACH
	for node in tree.get_nodes_in_group("fishing_canoes"):
		var c := node as FishingCanoe
		if c == null or not is_instance_valid(c.hut) or not c.wants(v):
			continue
		var d := c.hut.global_position.distance_to(v.work_center)
		if d <= best_d:
			best = c
			best_d = d
	return best


func sign_on(v: Villager) -> void:
	if not crew.has(v):
		crew.append(v)


## [param v] has walked down: they get in. False if it's gone.
func board(v: Villager) -> bool:
	if trip != Trip.BEACHED or passengers.size() >= Balance.CANOE_SEATS or not crew.has(v):
		return false
	passengers.append(v)
	v.aboard = self
	v.global_position = seat_of(v)
	return true


## The clip [param v] plays aboard (WI-82 `paddle`, `cast_net`,
## `haul_net`; the model falls back to older ones).
func clip_for(v: Villager) -> StringName:
	match trip:
		Trip.OUT, Trip.HOME:
			return &"paddle"
		Trip.CASTING:
			if passengers.find(v) == 0 and _cast > Balance.CANOE_CAST_TIME - THROW_TIME:
				return &"cast_net"
			return &"haul_net"
	return &""


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(dt: float) -> void:
	_bob += dt
	if state == State.SUNK:
		_timer += dt
		position.y = -_timer * 1.2
		rotation.z = minf(_timer * 0.4, 0.9)
		if _timer >= SINK_TIME:
			queue_free()
		return
	if not is_instance_valid(hut):
		_put_ashore(0)
		queue_free()
		return
	village = village_of()
	_drop_lost()
	_prune_crew()
	if trip == Trip.CAPSIZED:
		_swim(dt)
		return
	position.y = sin(_bob * 1.3) * 0.06
	rotation.x = sin(_bob * 0.9) * 0.03
	if trip != Trip.BEACHED:
		_weather()
		if trip == Trip.CAPSIZED:
			return
		if passengers.is_empty():
			_beach()  # Everyone snatched out of it: it drifts home.
			return
	match trip:
		Trip.BEACHED:
			_wait = _wait + dt if not passengers.is_empty() else 0.0
			if passengers.size() >= Balance.CANOE_SEATS:
				_set_out()
			elif not passengers.is_empty() and _wait >= Balance.CANOE_CREW_WAIT:
				_put_ashore(0)  # Nobody else is coming.
		Trip.OUT:
			if _shoal == null or not is_instance_valid(_shoal) or not _shoal.is_present():
				_shoal = target_shoal()
				if _shoal == null or not sail_to(_shoal.global_position):
					_go_back()
					return
			if _sail(dt):
				_start_cast()
		Trip.CASTING:
			_cast -= dt
			if _shoal and is_instance_valid(_shoal):
				_face_point(_shoal.global_position)
			if _cast <= 0.0:
				var want := Balance.FISH_LOAD * Balance.CANOE_CATCH * passengers.size()
				haul = _shoal.take(want) if _shoal and is_instance_valid(_shoal) else 0
				_go_back()
		Trip.HOME:
			if _sail(dt):
				_put_ashore(haul)


func _set_out() -> void:
	_shoal = target_shoal()
	if _shoal == null or not sail_to(_shoal.global_position):
		_put_ashore(0)
		return
	trip = Trip.OUT
	haul = 0
	_paddle = Sound.attach_loop(self, &"paddle_loop")


func _start_cast() -> void:
	trip = Trip.CASTING
	_cast = Balance.CANOE_CAST_TIME
	_stop_paddle()
	var side := global_transform.basis.x * 2.2
	Sound.play(&"net_cast", global_position + side)
	net_cast(get_parent(), global_position + side)


func _go_back() -> void:
	trip = Trip.HOME
	if not sail_to(home_water()):
		_route = PackedVector3Array()
		_route_index = 0
	if _paddle == null:
		_paddle = Sound.attach_loop(self, &"paddle_loop")


## Back at its place, empty.
func _beach() -> void:
	_stop_paddle()
	trip = Trip.BEACHED
	_shoal = null
	_wait = 0.0
	rotation.z = 0.0
	var home := home_water()
	if home != Vector3.INF:
		global_position = Vector3(home.x, global_position.y, home.z)


## The crew step out on the beach; each carries [param total] shared
## between them up to the hut.
func _put_ashore(total: int) -> void:
	var at := board_point()
	var share := total / maxi(passengers.size(), 1)
	var k := 0
	for v: Villager in passengers:
		if not is_instance_valid(v):
			continue
		v.aboard = null
		var p := at + Vector3(cos(k * 2.4), 0.0, sin(k * 2.4)) * 0.8
		if _terrain:
			p.y = _terrain.height_at(p.x, p.z)
		v.global_position = p
		v.came_ashore()
		v.landed_catch(share)
		k += 1
	for v: Villager in crew:
		if is_instance_valid(v) and v.canoe == self:
			v.canoe = null
	passengers.clear()
	crew.clear()
	haul = 0
	_beach()


## Forgets crew who died, were snatched up, changed jobs or (once it has
## put out) never got in.
func _prune_crew() -> void:
	for k: int in range(crew.size() - 1, -1, -1):
		var v := crew[k]
		var gone := not is_instance_valid(v) or not v.is_alive() or v.job != Jobs.Job.FISHER or v.canoe != self \
			or v.is_held or v.state in [Villager.State.HELD, Villager.State.AIRBORNE]
		if not gone and trip != Trip.BEACHED and not passengers.has(v):
			gone = true
		if gone:
			if is_instance_valid(v) and v.canoe == self:
				v.canoe = null
			crew.remove_at(k)


# --- Storms -------------------------------------------------------------

func _weather() -> void:
	var w := Weather.current
	var storm := w != null and w.storm_at(global_position)
	if not storm:
		_stormed = false
		return
	if _stormed:
		return
	_stormed = true
	if _rng.randf() < Balance.CANOE_CAPSIZE:
		capsize()


## Rolls it over: the crew are in the water until the hand plucks them
## out or they drown.
func capsize() -> void:
	if trip == Trip.CAPSIZED or state == State.SUNK:
		return
	trip = Trip.CAPSIZED
	_timer = 0.0
	_stop_paddle()
	Sound.play(&"capsize", global_position)
	Effects.sea_splash(get_parent(), global_position, 1.5)
	var village := village_of()
	if village:
		village.say(Quips.canoe_capsized(passengers.size()))


func _swim(dt: float) -> void:
	_timer += dt
	rotation.z = lerpf(rotation.z, PI * 0.9, minf(dt * 3.0, 1.0))
	position.y = sin(_bob * 1.3) * 0.06
	if _timer < Balance.CANOE_SWIM_TIME and not passengers.is_empty():
		return
	var lost := 0
	var shore := safe_point()
	for v: Villager in passengers:
		if not is_instance_valid(v):
			continue
		v.aboard = null
		v.global_position = shore
		v.canoe = null
		v.die("drowned")
		lost += 1
	passengers.clear()
	crew.clear()
	var village := village_of()
	if lost > 0 and village:
		village.say(Quips.canoe_drowned(lost))
	_beach()  # Washed up by its hut, upside down no longer.


func sink() -> void:
	_stop_paddle()
	for v: Villager in crew:
		if is_instance_valid(v) and v.canoe == self:
			v.canoe = null
	crew.clear()
	super.sink()


func _stop_paddle() -> void:
	if _paddle and is_instance_valid(_paddle):
		_paddle.queue_free()
	_paddle = null


func _face_point(point: Vector3) -> void:
	var d := Vector2(point.x - global_position.x, point.z - global_position.z)
	if d.length() > 0.5:
		# Side on to the shoal, so the net goes over the side.
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y) + PI * 0.5, 0.05)


# --- Look ---------------------------------------------------------------

## The net flung out over the side (WI-82 `net_cast.tscn`), or a
## placeholder: a ring of spray.
static func net_cast(parent: Node, point: Vector3) -> Node3D:
	if parent == null:
		return null
	var custom := Assets.instance_or_null(Assets.FX_NET_CAST)
	if custom:
		parent.add_child(custom)
		custom.global_position = point
		custom.get_tree().create_timer(2.0).timeout.connect(custom.queue_free)
		return custom
	return Effects.sea_splash(parent, point, 1.6)


## The artist's canoe, or a placeholder: a small dark dugout with two
## paddles laid across it and a coil of net in the bottom.
static func make_canoe_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FISHING_CANOE)
	if custom:
		return custom
	var root := Node3D.new()
	var hull := VillageStyle.material(Color(0.30, 0.20, 0.13))
	var inside := VillageStyle.material(Color(0.20, 0.13, 0.09))
	var pole := VillageStyle.material(Color(0.42, 0.30, 0.18))
	var net := VillageStyle.material(Color(0.72, 0.66, 0.52))
	var body := CapsuleMesh.new()
	body.radius = 0.38
	body.height = CANOE_LENGTH
	var h := VillageStyle._add(root, body, Vector3(0.0, 0.02, 0.0), hull, Vector3(1.0, 0.5, 1.0))
	h.rotation.x = PI * 0.5
	h.name = "Hull"
	var hollow := BoxMesh.new()
	hollow.size = Vector3(0.46, 0.05, CANOE_LENGTH * 0.74)
	VillageStyle._add(root, hollow, Vector3(0.0, 0.2, 0.0), inside)
	for z: float in [-0.5, 0.5]:
		var paddle := BoxMesh.new()
		paddle.size = Vector3(1.3, 0.04, 0.12)
		VillageStyle._add(root, paddle, Vector3(0.0, 0.25, z), pole)
	var coil := CylinderMesh.new()
	coil.top_radius = 0.22
	coil.bottom_radius = 0.26
	coil.height = 0.12
	VillageStyle._add(root, coil, Vector3(0.0, 0.26, 1.5), net)
	return root
