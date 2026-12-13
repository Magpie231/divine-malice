class_name Graveyard
extends StaticBody3D
## The graveyard (roadmap 77, Magpie's call): a walled plot where the
## village buries its dead in four rows of four, with an ossuary of bones
## at the back. Its gravediggers fetch the bodies lying within reach and lay
## each in the next plot. Its graves don't sink away. When the plots are
## full the oldest is dug over and its bones go into the ossuary. Open the
## Graves raises a whole graveyard at once, however old its graves. The
## morticians rob it when the island is short of fresh dead (design, roadmap
## 77). Stone and bone don't burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(12.0, 2.6, 10.0)
const PLOTS := 16
## The ossuary hut at the back: the only solid part.
const OSSUARY := Vector3(0.0, 0.0, -3.6)
const OSSUARY_SIZE := Vector3(3.0, 2.6, 2.4)

var work_slots := WorkSlots.new(Balance.GRAVEYARD_DIGGERS)
## The good gods' graveyard: whitewashed, with flowers on the wall.
var whitewashed := false
## How many have been dug over into the ossuary.
var bones := 0
var _visual: Node3D
var _wisps: Array[Node3D] = []
var _fright_timer := 0.0


func _ready() -> void:
	add_to_group("graveyards")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = OSSUARY_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = OSSUARY + Vector3(0.0, OSSUARY_SIZE.y * 0.5, 0.0)
	add_child(collision)
	_visual = make_visual(whitewashed)
	add_child(_visual)
	Structure.attach(self, Balance.TOUGHNESS.graveyard)


func footprint_radius() -> float:
	return 5.0


func can_be_worked() -> bool:
	return true


## Gravediggers wait by the gate when there is nobody to bury.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	return to_global(Vector3(rng.randf_range(-1.6, 1.6), 0.0, 4.4))


# --- Plots ----------------------------------------------------------------

## Where plot [param k] lies, in the graveyard's own space: four rows of four
## from the front left, each grave lying along Z.
static func plot_offset(k: int) -> Vector3:
	var column := k % 4
	var row := k / 4
	return Vector3(-4.2 + column * 2.8, 0.0, 3.4 - row * 1.8)


## Plot [param k] in the world: the artist's marker if there is one.
func plot_point(k: int) -> Vector3:
	var marker := _visual.find_child("plot_%d" % k, true, false) as Node3D if _visual else null
	if marker:
		return marker.global_position
	return to_global(plot_offset(k))


## The graves in this graveyard, by plot (null where a plot is free).
func graves() -> Array[Grave]:
	var out: Array[Grave] = []
	out.resize(PLOTS)
	for node in get_tree().get_nodes_in_group("graves"):
		var grave := node as Grave
		if grave == null or grave.plot < 0 or grave.plot >= PLOTS or grave.is_queued_for_deletion():
			continue
		if _flat(grave.global_position, global_position) < SIZE.x * 0.6:
			out[grave.plot] = grave
	return out


func grave_count() -> int:
	var n := 0
	for grave in graves():
		if grave:
			n += 1
	return n


## The plot the next body goes in: the first free one, or the oldest grave's
## (dug over when the body arrives).
func next_plot() -> int:
	var all := graves()
	var oldest := -1
	var oldest_age := -1.0
	for k: int in PLOTS:
		if all[k] == null:
			return k
		if all[k]._age > oldest_age:
			oldest_age = all[k]._age
			oldest = k
	return oldest


## Lays a body to rest in the next plot: [param record] holds its name, sex
## and whether it could rise. If the plots are full, the oldest grave is
## dug over first and its bones go into the ossuary. Returns the new grave.
func inter(record: Dictionary, digger: Villager = null) -> Grave:
	var k := next_plot()
	var old: Grave = graves()[k]
	if old:
		old.risable = false
		old.remove_from_group("graves")
		old.queue_free()
		bones += 1
		Sound.play(&"ossuary", to_global(OSSUARY))
		Settlement.tell_about(self, Quips.dug_over(old.buried_name))
	var grave := Grave.new()
	grave.buried_name = String(record.get("name", ""))
	grave.female = bool(record.get("female", false))
	grave.risable = bool(record.get("risable", false))
	grave.plot = k
	var at := plot_point(k)
	var world := get_parent()
	world.add_child(grave)
	grave.global_position = at
	grave.global_rotation.y = global_rotation.y
	if digger and digger.settlement:
		digger.settlement.say(Quips.buried_in_graveyard(grave.buried_name, digger.villager_name))
	return grave


## Every grave in it that can give up its dead, for Open the Graves.
func openable() -> Array[Grave]:
	var out: Array[Grave] = []
	for grave in graves():
		if grave and grave.can_be_opened():
			out.append(grave)
	return out


# --- Bodies ---------------------------------------------------------------

## Whether [param node] is a body the gravediggers may fetch: one of the
## dead lying still within reach, not already being carried or buried by
## someone else (other than [param fetcher]).
static func body_ok(node: Node, fetcher: Node = null) -> bool:
	if not (node is Villager) or not is_instance_valid(node) or node.is_queued_for_deletion():
		return false
	var body := node as Villager
	if body.has_meta(&"morgue_hauler"):
		var hauler = body.get_meta(&"morgue_hauler")
		if hauler != fetcher and is_instance_valid(hauler) and hauler is Villager and (hauler as Villager).is_hauling():
			return false
	return body.can_be_buried()


## The nearest body within reach that wants burying, or null.
func nearest_body(from: Vector3) -> Villager:
	var best: Villager = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("corpses"):
		if not body_ok(node):
			continue
		var body := node as Villager
		if _flat(body.global_position, global_position) > Balance.GRAVEYARD_REACH:
			continue
		var d := _flat(body.global_position, from)
		if d < best_d:
			best_d = d
			best = body
	return best


## Whether someone works here who will come for the dead: a gravedigger of
## its village posted here, even one away at the well, at a meal or asleep.
func has_digger() -> bool:
	return diggers() > 0 or work_slots.count() > 0


## How many of its village's gravediggers are posted here and able to work.
func diggers() -> int:
	var village := Settlement.owner_of(self)
	if village == null:
		return work_slots.count()
	var n := 0
	for v in village.villagers:
		if v.is_alive() and v.job == Jobs.Job.GRAVEDIGGER and not v.is_bedridden() and (v.work_target == self or _flat(v.work_center, global_position) < 3.0):
			n += 1
	return n


## Where a body is carried: through the gate to its plot.
func deposit_point(_from: Vector3) -> Vector3:
	return plot_point(next_plot()) + global_basis.z * 1.2


# --- Night ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_fright_timer -= delta
	if _fright_timer > 0.0:
		return
	_fright_timer = Balance.GRAVEYARD_FRIGHT_EVERY
	_update_wisps()
	if DayNight.current == null or not DayNight.current.is_night():
		return
	if grave_count() < Balance.GRAVEYARD_FRIGHT_GRAVES:
		return
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.undead or v.indoors:
			continue
		if _flat(v.global_position, global_position) < Balance.GRAVEYARD_FRIGHT_RADIUS + SIZE.x * 0.5:
			v.add_fear(Balance.GRAVEYARD_FRIGHT)


## Pale wisps over every grave on a Blood Night.
func _update_wisps() -> void:
	var village := Settlement.owner_of(self)
	var on := village != null and village.blood_night
	if on and _wisps.is_empty():
		for grave in graves():
			if grave:
				var wisp := Effects.grave_wisps()
				get_parent().add_child(wisp)
				wisp.global_position = grave.global_position
				_wisps.append(wisp)
	elif not on and not _wisps.is_empty():
		for wisp in _wisps:
			if is_instance_valid(wisp):
				Effects.stop_looping(wisp, 2.5)
		_wisps.clear()


# --- Damage -------------------------------------------------------------

func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("graveyard"))
	queue_free()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a knee-high wall of dry stone with
## a gate on +Z, an ossuary hut of bones and clay at the back (its cap a
## node named `roof`), and a dead tree in a corner. Whitewashed, with
## flowers on the wall, for the good gods.
static func make_visual(use_whitewash := false) -> Node3D:
	var custom := Assets.instance_or_null(Assets.GRAVEYARD_GOOD if use_whitewash else Assets.GRAVEYARD)
	if custom == null and use_whitewash:
		custom = Assets.instance_or_null(Assets.GRAVEYARD)
	if custom:
		return custom
	var root := Node3D.new()
	var wall_color := Color(0.86, 0.84, 0.78) if use_whitewash else Color(0.42, 0.30, 0.24)
	var wall := _material(wall_color)
	var earth := _material(Color(0.36, 0.22, 0.15))
	var clay := _material(Color(0.82, 0.80, 0.74) if use_whitewash else Color(0.44, 0.27, 0.19))
	var bone := _material(Color(0.88, 0.84, 0.72))
	var reed := _material(Color(0.52, 0.40, 0.22))
	var dead_wood := _material(Color(0.10, 0.09, 0.09))
	var hx := SIZE.x * 0.5
	var hz := SIZE.z * 0.5
	_box(root, Vector3(SIZE.x - 0.4, 0.04, SIZE.z - 0.4), Vector3(0, 0.02, 0), earth)
	# The wall of dry stone, with a gap of 2.4 m for the gate on +Z.
	var stones: Array[Material] = [wall, _material(wall_color.darkened(0.12)), _material(wall_color.lightened(0.08))]
	_stone_wall(root, Vector3(-hx + 0.25, 0, -hz + 0.25), Vector3(hx - 0.25, 0, -hz + 0.25), stones, 1)
	for side: float in [-1.0, 1.0]:
		_stone_wall(root, Vector3(side * (hx - 0.25), 0, -hz + 0.25), Vector3(side * (hx - 0.25), 0, hz - 0.25), stones, 2 + int(side))
		_stone_wall(root, Vector3(side * (hx - 0.25), 0, hz - 0.25), Vector3(side * 1.2, 0, hz - 0.25), stones, 5 + int(side))
		var post := _box(root, Vector3(0.16, 2.0, 0.16), Vector3(side * 1.3, 1.0, hz - 0.2), dead_wood)
		post.rotation.z = side * 0.06
	# A string of bones and shells across the gate.
	for k: int in 7:
		var x := -1.1 + k * 0.37
		_box(root, Vector3(0.06, 0.18, 0.05), Vector3(x, 1.72 - sin(k / 6.0 * PI) * 0.22, hz - 0.2), bone)
	# The ossuary hut: a drum of clay with courses of long bones and skulls.
	var hut := Node3D.new()
	hut.name = "ossuary"
	root.add_child(hut)
	var drum := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.35
	cyl.height = 1.9
	cyl.radial_segments = 14
	drum.mesh = cyl
	drum.material_override = clay
	drum.position = OSSUARY + Vector3(0, 0.95, 0)
	hut.add_child(drum)
	for course: int in 3:
		for k: int in 10:
			var a := TAU * k / 10.0 + course * 0.3
			var b := _box(hut, Vector3(0.5, 0.07, 0.07), OSSUARY + Vector3(cos(a) * 1.33, 0.45 + course * 0.5, sin(a) * 1.33), bone)
			b.rotation.y = -a + PI * 0.5
	for k: int in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var skull := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.13
		s.height = 0.24
		skull.mesh = s
		skull.material_override = bone
		skull.position = OSSUARY + Vector3(cos(a) * 1.36, 1.6, sin(a) * 1.36)
		hut.add_child(skull)
	_box(hut, Vector3(0.7, 1.1, 0.06), OSSUARY + Vector3(0, 0.55, 1.36), _material(Color(0.04, 0.03, 0.03)))
	var roof := Node3D.new()
	roof.name = "roof"
	hut.add_child(roof)
	var cap := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 1.65
	cone.height = 1.5
	cone.radial_segments = 14
	cap.mesh = cone
	cap.material_override = reed
	cap.position = OSSUARY + Vector3(0, 2.6, 0)
	roof.add_child(cap)
	# The dead tree in the back corner.
	var trunk := _box(root, Vector3(0.28, 3.2, 0.28), Vector3(hx - 1.1, 1.6, -hz + 1.1), dead_wood)
	trunk.rotation.z = 0.12
	for k: int in 4:
		var branch := _box(root, Vector3(0.1, 1.3, 0.1), Vector3(hx - 1.1 - 0.15 * k, 2.6 + k * 0.2, -hz + 1.1), dead_wood)
		branch.rotation = Vector3(0.5 * (k % 2 * 2 - 1), k * 1.3, 0.8)
	if use_whitewash:
		for k: int in 8:
			var flower := _box(root, Vector3(0.18, 0.12, 0.18), Vector3(-hx + 0.8 + k * 1.4, 0.76, hz - 0.25), _material(Color(0.95, 0.80, 0.30) if k % 2 == 0 else Color(0.92, 0.55, 0.62)))
			flower.rotation.y = k
			flower.name = "flowers_%d" % k
	return root


## A dry-stone wall from [param from] to [param to] (on the ground, in the
## graveyard's space): two courses of uneven stones and a course of flat
## capstones, laid with a fixed [param seed] so it looks the same each time.
static func _stone_wall(parent: Node3D, from: Vector3, to: Vector3, stones: Array[Material], seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var run := to - from
	var length := run.length()
	var along := run / length
	var turn := atan2(along.x, along.z) + PI * 0.5
	var courses := [[0.0, 0.3, 0.52], [0.3, 0.28, 0.46], [0.58, 0.12, 0.56]]
	for c: int in courses.size():
		var base: float = courses[c][0]
		var height: float = courses[c][1]
		var depth: float = courses[c][2]
		var t := rng.randf_range(0.0, 0.25) if c == 1 else 0.0
		while t < length:
			var size := minf(rng.randf_range(0.45, 0.8), length - t)
			if size < 0.12:
				break
			var h := height * rng.randf_range(0.85, 1.12)
			var stone := _box(parent, Vector3(size - 0.04, h, depth * rng.randf_range(0.9, 1.05)),
					from + along * (t + size * 0.5) + Vector3(0.0, base + h * 0.5, 0.0), stones[rng.randi() % stones.size()])
			stone.rotation = Vector3(rng.randf_range(-0.04, 0.04), turn + rng.randf_range(-0.05, 0.05), rng.randf_range(-0.04, 0.04))
			t += size


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	return VillageStyle.material(color)
