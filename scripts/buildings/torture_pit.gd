class_name TorturePit
extends StaticBody3D
## The torture pit (roadmap step 57, Magpie's call; designed by Claude). A
## hole in the ground ringed with sharpened stakes, with a frame of poles
## over it. Set someone down in it with the hand (one of yours, or a
## captive from a good village) and they suffer there, loudly, until they
## die of it (PIT_TIME), or the hand lifts them out. The village's idle
## gather round to watch (VillageLife's spectacle). While it goes on, the
## village's people near it stay afraid and work and pray harder, those
## who serve the god grow in awe (and so in devotion: the tormentors grow
## crueller), every onlooker wrings belief out of it, and good villagers
## who see it within the god's influence are awed. A captive's hope drains
## away; once it is gone they are turned, let out alive and yours (design,
## "Spending people", The torture pit).

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 1.6, 6.0)
## Where the one in the pit stands: down in the hole, so only their head
## and shoulders show above the rim.
const DEPTH := 1.1
## How far out the crowd's first ring stands.
const CROWD_RING := 4.6

## Who is in the pit now, if anyone.
var victim: Villager
## Seconds the one in the pit has suffered.
var suffered := 0.0
var _crowd: VillageLife.Gathering
var _scream_in := 0.0
var _tick := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("pits")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x - 1.0, SIZE.y, SIZE.z - 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, SIZE.y * 0.5, 0.0)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.pit)
	_rng.randomize()


func footprint_radius() -> float:
	return 3.0


## Whether someone suffers in the pit now.
func is_occupied() -> bool:
	if victim == null or not is_instance_valid(victim) or victim.is_queued_for_deletion():
		_clear()
		return false
	if not victim.is_alive() or victim.is_held or victim.pen != self:
		_clear()  # Dead, lifted out, or gone some other way.
		return false
	return true


## Whether [param v] could be put in the pit now.
func can_take(v: Villager) -> bool:
	return not is_occupied() and v != null and v.is_alive() and not v.is_child and not v.undead and not v.spectral and not v.champion


## Where the one in the pit stands.
func drop_point(_v: Villager = null) -> Vector3:
	return global_position + Vector3(0.0, -DEPTH, 0.0)


## Where someone let out of the pit stands: on its edge.
func release_point(v: Villager = null) -> Vector3:
	var side := global_basis.z * (SIZE.z * 0.5 + 0.9)
	if v and v.settlement and v.settlement.storehouse:
		var toward := v.settlement.storehouse.global_position - global_position
		toward.y = 0.0
		if toward.length() > 0.5:
			side = toward.normalized() * (SIZE.z * 0.5 + 0.9)
	return global_position + side


## Puts [param v] in the pit. Returns whether it was done.
func accept(v: Villager) -> bool:
	if not can_take(v):
		return false
	victim = v
	suffered = 0.0
	_scream_in = 0.5
	_tick = 0.0
	v.confine(self, Villager.State.TORMENTED, drop_point(v))
	v.fear = 1.0
	v.rotation.y = _rng.randf() * TAU
	var village := Settlement.owner_of(self)
	var captive := village != null and v.settlement != village
	Events.terrify(global_position, Balance.PIT_FEAR, Balance.PIT_RADIUS)
	if village:
		Settlement.tell(village, Quips.pit_thrown(v.villager_name, captive))
		if VillageLife.current and _crowd == null:
			_crowd = VillageLife.current.spectacle(village, self, CROWD_RING, Balance.PIT_CROWD_REACH, Balance.PIT_CROWD)
	return true


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the suffering by [param delta] seconds (the tests call this).
func step(delta: float) -> void:
	if not is_occupied():
		return
	suffered += delta
	victim.fear = 1.0
	_scream_in -= delta
	if _scream_in <= 0.0:
		_scream_in = _rng.randf_range(Balance.PIT_SCREAM_MIN, Balance.PIT_SCREAM_MAX)
		victim.say(&"scream")
		_cheer_crowd()
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		_haunt(1.0)
	if not is_occupied():
		return
	if _turned():
		return
	if suffered >= Balance.PIT_TIME:
		var who := victim
		var village := Settlement.owner_of(self)
		who.die("tormented")
		if village:
			Settlement.tell(village, Quips.pit_died(who.villager_name))
		_clear()


## A second of it: the village stays afraid round the pit and grows in
## awe, the crowd gives up belief, the good god's people who see it are
## awed, and a captive's hope runs out.
func _haunt(seconds: float) -> void:
	var village := Settlement.owner_of(self)
	if village == null:
		return
	if victim.settlement and victim.settlement != village and victim.settlement.good:
		victim.hope = maxf(victim.hope - Balance.PIT_HOPE_LOSS * seconds, 0.0)
	var awed := {}
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or v == victim or not v.is_alive() or v.undead or v.indoors:
			continue
		if Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length() > Balance.PIT_RADIUS:
			continue
		if v.settlement == village:
			v.fear = maxf(v.fear, Balance.PIT_FEAR)
			if v.serves_the_god():
				v.awe = minf(v.awe + Balance.PIT_AWE * seconds, 1.0)
		elif v.settlement and v.settlement.good and not v.settlement.is_converted and not village.good and village.in_influence(v.global_position):
			awed[v.settlement] = int(awed.get(v.settlement, 0)) + 1
	for rival: Settlement in awed:
		rival.awe_from_sight(Balance.PIT_RIVAL_AWE * seconds, awed[rival])
	village.add_belief(Balance.PIT_BELIEF * watchers().size() * seconds)


## The crowd round the pit, watching.
func watchers() -> Array[Villager]:
	var out: Array[Villager] = []
	if _crowd:
		for v in _crowd.living():
			if v.is_watching():
				out.append(v)
	return out


## A captive whose hope has run out is turned: out of the pit alive,
## yours, and broken in. Returns whether it happened.
func _turned() -> bool:
	var village := Settlement.owner_of(self)
	var home := victim.settlement
	if village == null or home == null or home == village or not home.good or home.is_converted:
		return false
	if victim.hope > 0.0 or suffered < Balance.PIT_TURN_TIME:
		return false
	var who := victim
	_clear()
	village.adopt(who)
	who.let_out_at(release_point(who))
	Chronicle.grant(who, "pit")
	who.fear = 1.0
	who.despair = maxf(who.despair, 0.7)
	who.awe = 1.0
	Settlement.tell(village, Quips.pit_turned(who.villager_name, home.village_name))
	return true


func _cheer_crowd() -> void:
	for v in watchers():
		v.cheer()


## Lets whoever is in the pit out onto the edge (the hand took the pit
## away, or it broke).
func let_out() -> void:
	if is_occupied():
		var who := victim
		var held_for := suffered
		_clear()
		who.let_out_at(release_point(who))
		if held_for >= Balance.TITLE_PIT_TIME:
			Chronicle.grant(who, "pit")
	_clear()


func _clear() -> void:
	victim = null
	suffered = 0.0
	if _crowd:
		if VillageLife.current:
			VillageLife.current.end(_crowd)
		_crowd = null


func _exit_tree() -> void:
	let_out()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("torture pit"))
	let_out()
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a dark hole in a ring of rough
## stones, sharpened stakes leaning in round it, a frame of three poles
## over it with a rope hanging down, and dark stains on the trodden earth.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.TORTURE_PIT)
	if custom:
		return custom
	var root := Node3D.new()
	var earth := _material(Color(0.30, 0.16, 0.10))
	var stain := _material(Color(0.16, 0.05, 0.05))
	var hole := _material(Color(0.03, 0.02, 0.02))
	var stone := _material(Color(0.26, 0.25, 0.26))
	var wood := _material(Color(0.24, 0.16, 0.10))
	var rope := _material(Color(0.55, 0.46, 0.32))
	var red := _material(Color(0.95, 0.20, 0.30))
	# Trodden earth, darker in a stain round the rim.
	var floor_mesh := MeshInstance3D.new()
	var floor_disc := CylinderMesh.new()
	floor_disc.top_radius = 3.0
	floor_disc.bottom_radius = 3.0
	floor_disc.height = 0.06
	floor_disc.radial_segments = 24
	floor_mesh.mesh = floor_disc
	floor_mesh.material_override = earth
	floor_mesh.position.y = 0.03
	root.add_child(floor_mesh)
	var stain_mesh := MeshInstance3D.new()
	var stain_disc := CylinderMesh.new()
	stain_disc.top_radius = 2.1
	stain_disc.bottom_radius = 2.1
	stain_disc.height = 0.07
	stain_disc.radial_segments = 20
	stain_mesh.mesh = stain_disc
	stain_mesh.material_override = stain
	stain_mesh.position.y = 0.04
	root.add_child(stain_mesh)
	# The hole: a black throat going down.
	var throat := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.25
	tube.bottom_radius = 1.0
	tube.height = 0.1
	tube.radial_segments = 18
	throat.mesh = tube
	throat.material_override = hole
	throat.position.y = 0.06
	root.add_child(throat)
	# A rim of rough stones.
	for k: int in 12:
		var a := TAU * k / 12.0 + 0.13
		var rock := _box(root, Vector3(0.55, 0.32, 0.4), Vector3(cos(a) * 1.5, 0.16, sin(a) * 1.5), stone)
		rock.rotation.y = -a
	# Sharpened stakes leaning in over the hole.
	for k: int in 9:
		var a := TAU * k / 9.0
		var stake := _box(root, Vector3(0.12, 1.5, 0.12), Vector3(cos(a) * 2.2, 0.65, sin(a) * 2.2), wood)
		stake.rotation = Vector3(sin(a) * 0.35, 0.0, -cos(a) * 0.35)
	# A frame of three poles over it, a rope down from the top.
	for k: int in 3:
		var a := TAU * k / 3.0 + 0.5
		var pole := _box(root, Vector3(0.14, 3.6, 0.14), Vector3(cos(a) * 1.05, 1.7, sin(a) * 1.05), wood)
		pole.rotation = Vector3(sin(a) * 0.3, 0.0, -cos(a) * 0.3)
	_box(root, Vector3(0.05, 1.6, 0.05), Vector3(0.0, 2.5, 0.0), rope)
	_box(root, Vector3(0.3, 0.06, 0.04), Vector3(0.0, 3.3, 0.1), red)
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
