class_name Arena
extends StaticBody3D
## The gladiators' arena (roadmap step 58, Magpie's call; designed by
## Claude). A ring of sand fenced with stakes, benches round it. Set a man
## down in the ring with the hand and he waits there; set down a second and
## they fight, circling and striking, until one of them is dead. The
## village's idle crowd round to watch and roar at every blow, and the
## crowd's blood-lust feeds the god belief and awe. The one who walks out
## is a champion: a warrior three times a soldier, in his own look, who
## does nothing else ever again (design, "Spending people", The arena).

const COLLISION_LAYER := 8
const SIZE := Vector3(14.0, 1.6, 12.0)
## The fighting ring's radius (inside the stakes).
const RING := 4.2
## Where the first man waits, and how far apart the two circle.
const WAIT_SPOT := Vector3(-2.2, 0.0, 0.0)
const GAP := 1.5
## How far out the crowd's first ring stands.
const CROWD_RING := 7.6

## The men in the ring (none, one waiting, or two fighting).
var fighters: Array[Villager] = []
## Whether two are fighting now.
var bout := false
var _crowd: VillageLife.Gathering
var _angle := 0.0
var _swing_in := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("arenas")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	# Only the benches are solid; the ring is walked into.
	for side: float in [-1.0, 1.0]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(SIZE.x, 0.8, 0.9)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3(0.0, 0.4, side * (SIZE.z * 0.5 - 0.45))
		add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.arena)
	_rng.randomize()


func footprint_radius() -> float:
	return 5.5


## Whether [param v] could be put in the ring now: a grown man, alive and
## his own (no shade, no prophet), not already a champion, and if he is one
## of the walking dead, a soldier: the arena binds an undead soldier who
## wins into a dread champion.
func can_take(v: Villager) -> bool:
	_prune()
	if fighters.size() >= 2 or v == null or fighters.has(v):
		return false
	return v.is_alive() and not v.is_child and not v.female and (not v.undead or v.job == Jobs.Job.SOLDIER) and not v.spectral and not v.prophet and not v.champion


## Where a man set down in the ring stands at first.
func drop_point(_v: Villager = null) -> Vector3:
	var side := WAIT_SPOT if fighters.is_empty() else -WAIT_SPOT
	return to_global(side)


## Where someone leaving the ring stands: just outside it, on the open side.
func release_point(_v: Villager = null) -> Vector3:
	return to_global(Vector3(SIZE.x * 0.5 + 1.0, 0.0, 0.0))


## Puts [param v] in the ring. The second one starts the bout. Returns
## whether it was done.
func accept(v: Villager) -> bool:
	if not can_take(v):
		return false
	var at := drop_point(v)
	fighters.append(v)
	v.confine(self, Villager.State.FIGHTING, at)
	v.bout_wounds = 0
	v.look_at_point(global_position)
	var village := Settlement.owner_of(self)
	if fighters.size() == 2:
		_begin()
	elif village:
		Settlement.tell(village, Quips.arena_waiting(v.villager_name))
	return true


func _begin() -> void:
	bout = true
	_angle = _rng.randf() * TAU
	for f in fighters:
		f.in_bout = true
		_swing_in[f] = _rng.randf_range(Balance.ARENA_SWING_MIN, Balance.ARENA_SWING_MAX)
	var village := Settlement.owner_of(self)
	Sound.play(&"war_drum", global_position)
	if village:
		Settlement.tell(village, Quips.arena_bout(fighters[0].villager_name, fighters[1].villager_name))
		if VillageLife.current and _crowd == null:
			_crowd = VillageLife.current.spectacle(village, self, CROWD_RING, Balance.ARENA_CROWD_REACH, Balance.ARENA_CROWD)


## Drops anyone who has left the ring (lifted out, dead, gone), and stops
## the bout if a man is missing.
func _prune() -> void:
	for f in fighters.duplicate():
		if f == null or not is_instance_valid(f) or f.is_queued_for_deletion() or not f.is_alive() or f.is_held or f.pen != self:
			fighters.erase(f)
			_swing_in.erase(f)
			if f != null and is_instance_valid(f):
				f.in_bout = false
	if bout and fighters.size() < 2:
		_stop()


func _stop() -> void:
	bout = false
	_swing_in.clear()
	for f in fighters:
		f.in_bout = false
	if _crowd:
		if VillageLife.current:
			VillageLife.current.end(_crowd)
		_crowd = null


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the bout by [param delta] seconds (the tests call this).
func step(delta: float) -> void:
	_prune()
	if not bout:
		return
	# Circling each other round the middle of the ring.
	_angle += delta * 0.7
	var a := fighters[0]
	var b := fighters[1]
	var across := Vector3(cos(_angle), 0.0, sin(_angle)) * GAP * 0.5
	a.global_position = Vector3(global_position.x, global_position.y, global_position.z) + across
	b.global_position = Vector3(global_position.x, global_position.y, global_position.z) - across
	a.look_at_point(b.global_position)
	b.look_at_point(a.global_position)
	var village := Settlement.owner_of(self)
	if village:
		var crowd := watchers()
		village.add_belief(Balance.ARENA_BELIEF * crowd.size() * delta)
		for v in crowd:
			if v.serves_the_god():
				v.awe = minf(v.awe + Balance.ARENA_AWE * delta, 1.0)
	for f: Villager in [a, b]:
		_swing_in[f] = float(_swing_in.get(f, 1.0)) - delta
		if _swing_in[f] > 0.0:
			continue
		_swing_in[f] = _rng.randf_range(Balance.ARENA_SWING_MIN, Balance.ARENA_SWING_MAX)
		var foe := b if f == a else a
		var chance := Balance.ARENA_SOLDIER_HIT if f.job == Jobs.Job.SOLDIER else Balance.ARENA_HIT
		var lands := _rng.randf() < chance
		f.arena_swing(foe, lands)
		if lands:
			Sound.play(&"arena_cheer", global_position, -4.0)
			_cheer_crowd()
			if foe.bout_wounds >= Balance.ARENA_WOUNDS:
				_finish(f, foe)
				return


## [param winner] has killed [param loser]: the crowd roars, the god
## drinks it in, and the winner walks out a champion.
func _finish(winner: Villager, loser: Villager) -> void:
	var village := Settlement.owner_of(self)
	var crowd := watchers()
	loser.die("arena")
	fighters.erase(loser)
	_stop()
	fighters.erase(winner)
	Sound.play(&"arena_cheer", global_position)
	for v in crowd:
		v.cheer()
	if village:
		village.add_belief(Balance.ARENA_KILL_BELIEF * crowd.size())
		var captive := winner.settlement != village
		if captive:
			village.adopt(winner)
		winner.let_out_at(release_point(winner))
		winner.make_champion()
		if winner.is_dread():
			Settlement.tell(village, Quips.dread_crowned(winner.villager_name, loser.villager_name))
		else:
			Settlement.tell(village, Quips.champion_crowned(winner.villager_name, loser.villager_name, captive))
	else:
		winner.let_out_at(release_point(winner))


## The crowd round the ring, watching.
func watchers() -> Array[Villager]:
	var out: Array[Villager] = []
	if _crowd:
		for v in _crowd.living():
			if v.is_watching():
				out.append(v)
	return out


func _cheer_crowd() -> void:
	for v in watchers():
		v.cheer()


## Lets everyone in the ring out (the arena is going).
func let_out() -> void:
	_stop()
	for f in fighters.duplicate():
		if is_instance_valid(f) and f.is_alive() and f.pen == self:
			f.let_out_at(release_point(f))
	fighters.clear()


func _exit_tree() -> void:
	let_out()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("arena"))
	let_out()
	queue_free()


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.2


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.5


func fire_extent() -> Vector3:
	return Vector3(SIZE.x, 1.2, SIZE.z)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Arena"))
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 1.0, SIZE.z + 1.0))
	let_out()
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a round floor of pale sand stained
## dark in the middle, a fence of sharpened stakes round it with a gap on
## each side, two long benches of split logs along the long sides, a post
## at each end with skulls on it, and a red pennant over the gate.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.ARENA)
	if custom:
		return custom
	var root := Node3D.new()
	var sand := _material(Color(0.72, 0.58, 0.40))
	var stain := _material(Color(0.32, 0.10, 0.08))
	var wood := _material(Color(0.26, 0.17, 0.10))
	var bone := _material(Color(0.86, 0.82, 0.70))
	var red := _material(Color(0.95, 0.20, 0.30))
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RING + 0.6
	disc.bottom_radius = RING + 0.6
	disc.height = 0.06
	disc.radial_segments = 32
	floor_mesh.mesh = disc
	floor_mesh.material_override = sand
	floor_mesh.position.y = 0.03
	root.add_child(floor_mesh)
	var stain_mesh := MeshInstance3D.new()
	var stain_disc := CylinderMesh.new()
	stain_disc.top_radius = 1.6
	stain_disc.bottom_radius = 1.6
	stain_disc.height = 0.07
	stain_disc.radial_segments = 18
	stain_mesh.mesh = stain_disc
	stain_mesh.material_override = stain
	stain_mesh.position = Vector3(0.3, 0.04, -0.2)
	root.add_child(stain_mesh)
	# The fence of stakes, with gaps at the two ends (along X).
	for k: int in 28:
		var a := TAU * k / 28.0
		if absf(cos(a)) > 0.95:
			continue
		var stake := _box(root, Vector3(0.12, 1.3, 0.12), Vector3(cos(a) * RING, 0.6, sin(a) * RING), wood)
		stake.rotation = Vector3(sin(a) * 0.12, 0.0, -cos(a) * 0.12)
	# Benches along the long sides.
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(SIZE.x - 2.0, 0.22, 0.7), Vector3(0.0, 0.55, side * (SIZE.z * 0.5 - 0.45)), wood)
		for x: float in [-5.0, 0.0, 5.0]:
			_box(root, Vector3(0.25, 0.45, 0.25), Vector3(x, 0.22, side * (SIZE.z * 0.5 - 0.45)), wood)
	# Skull posts at the gates, and the pennant.
	for end: float in [-1.0, 1.0]:
		_box(root, Vector3(0.2, 2.6, 0.2), Vector3(end * (RING + 0.5), 1.3, 1.0), wood)
		_box(root, Vector3(0.3, 0.3, 0.35), Vector3(end * (RING + 0.5), 2.7, 1.0), bone)
	_box(root, Vector3(0.1, 4.0, 0.1), Vector3(RING + 0.5, 2.0, -1.0), wood)
	_box(root, Vector3(0.05, 0.6, 0.9), Vector3(RING + 0.5, 3.6, -1.45), red)
	return root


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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m
