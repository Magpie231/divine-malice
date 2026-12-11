class_name Prison
extends StaticBody3D
## The prison (roadmap step 59, Magpie's call; designed by Claude). A
## stockade of sharpened stakes round a yard and two barred huts, with a gate
## on its +Z side where the jailer stands. Set someone down in it with the
## hand and they are locked up: a captive from a good village stays theirs
## (a hostage, a larder for the altar, the pit, the gibbet and the arena),
## and one of the god's own people serves a sentence.
##
## While held, a captive's hope drains slowly; once it is gone, and they have
## been in long enough, they are turned and let out yours. Every captive
## held drains the hope of their whole village, which sends rescue parties to
## break them out (GoodGod.send_rescue). Prisoners must be fed from the
## village's store, or they go hungry and starve. With a jailer at the gate
## the prisoners break stones in the yard for the village and nobody gets
## out; without one, they slip out now and then. The village's own deserters
## and riot ringleaders are marched in by the jailer, and come out cowed
## (design, "Spending people", The prison).

const COLLISION_LAYER := 8
const SIZE := Vector3(10.0, 2.6, 8.0)
## Where the jailer stands, and where the marched-in and the let-out pass:
## just outside the gate on +Z.
const GATE := Vector3(0.0, 0.0, 4.9)

var work_slots := WorkSlots.new(1)
## Everyone held: {"v": Villager, "time": seconds held, "own": one of the
## village's own, serving a sentence, "slot": yard place, "labour": seconds
## to the next stone}.
var prisoners: Array[Dictionary] = []
var _tick := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("prisons")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	# Only the huts at the back are solid; the yard and the gate are walked.
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x - 1.0, SIZE.y, 2.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, SIZE.y * 0.5, -2.4)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.prison)
	_rng.randomize()


func footprint_radius() -> float:
	return 4.5


func can_be_worked() -> bool:
	return true


## The jailer stands by the gate.
func work_position(_from: Vector3, _rng_unused: RandomNumberGenerator) -> Vector3:
	return to_global(GATE + Vector3(1.4, 0.0, 0.0))


func gate_point() -> Vector3:
	return to_global(GATE)


## How many it holds now.
func count() -> int:
	_prune()
	return prisoners.size()


func has_room() -> bool:
	return count() < Balance.PRISON_CELLS


## Whether [param v] is held here.
func holds(v: Villager) -> bool:
	_prune()
	for p in prisoners:
		if p.v == v:
			return true
	return false


## The jailer at the gate, at work, if any.
func jailer() -> Villager:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.job == Jobs.Job.JAILER and v.work_target == self and v.state == Villager.State.WORKING and v.is_alive():
			return v
	return null


func has_jailer() -> bool:
	return jailer() != null


## Whether [param v] could be locked up here now.
func can_take(v: Villager) -> bool:
	if v == null or not v.is_alive() or v.is_child or v.undead or v.spectral or v.champion or v.missionary or Prophet.of(v) != null:
		return false
	return has_room() and not holds(v)


## Where someone is set down: their place in the yard.
func drop_point(_v: Villager = null) -> Vector3:
	return to_global(_slot_position(_free_slot()))


## Where someone let out stands: outside the gate.
func release_point(_v: Villager = null) -> Vector3:
	return to_global(GATE + Vector3(_rng.randf_range(-1.2, 1.2), 0.0, 1.0))


## Locks [param v] up. Returns whether it was done.
func accept(v: Villager) -> bool:
	if not can_take(v):
		return false
	var village := Settlement.owner_of(self)
	var own := village != null and v.settlement == village
	var slot := _free_slot()
	if v.is_rioting():
		v.stop_rioting()
	v.confine(self, Villager.State.IMPRISONED, to_global(_slot_position(slot)))
	v.rotation.y = rotation.y + PI + _rng.randf_range(-0.6, 0.6)  # Facing the gate, mostly.
	v.set_shackled(true)
	v.fear = maxf(v.fear, 0.6)
	prisoners.append({"v": v, "time": 0.0, "own": own, "slot": slot, "labour": Balance.PRISON_LABOUR_TIME})
	Sound.play(&"prison_gate", gate_point())
	if village:
		Settlement.tell(village, Quips.jailed(v.villager_name, not own, v.settlement.village_name if v.settlement else ""))
	return true


## Puts a prisoner back as they were when the game was saved.
func restore(v: Villager, time: float, own: bool) -> void:
	if not can_take(v):
		return
	var slot := _free_slot()
	v.confine(self, Villager.State.IMPRISONED, to_global(_slot_position(slot)))
	v.set_shackled(true)
	prisoners.append({"v": v, "time": time, "own": own, "slot": slot, "labour": Balance.PRISON_LABOUR_TIME})


## Seconds [param v] has been held, or -1.
func time_held(v: Villager) -> float:
	for p in prisoners:
		if p.v == v:
			return p.time
	return -1.0


## Whether [param v] is one of the village's own, serving a sentence.
func is_own(v: Villager) -> bool:
	for p in prisoners:
		if p.v == v:
			return p.own
	return false


## The good village's people held here.
func captives_of(village: Settlement) -> Array[Villager]:
	_prune()
	var out: Array[Villager] = []
	for p in prisoners:
		if not p.own and p.v.settlement == village:
			out.append(p.v)
	return out


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the prison by [param delta] seconds (the tests call this).
func step(delta: float) -> void:
	_prune()
	if prisoners.is_empty():
		return
	var village := Settlement.owner_of(self)
	var guarded := has_jailer()
	for p in prisoners.duplicate():
		var v: Villager = p.v
		p.time += delta
		_feed(v, village)
		v.set_labouring(guarded)
		if guarded and village:
			p.labour -= delta
			if p.labour <= 0.0:
				p.labour = Balance.PRISON_LABOUR_TIME
				village.add_resource("stone", Balance.PRISON_LABOUR_STONE)
				if _rng.randf() < 0.35:
					Sound.play(&"quarry", v.global_position, -10.0)
		if p.own:
			# Locked up and left to think about it.
			v.despair = maxf(v.despair - Balance.PRISON_CALM * delta, 0.0)
			v.fear = maxf(v.fear, 0.6)
			if p.time >= Balance.PRISON_SENTENCE:
				_free(p)
				if village:
					Settlement.tell(village, Quips.sentence_served(v.villager_name))
			continue
		var home := v.settlement
		if home == village or home == null or home.is_converted:
			_free(p)  # Their village is the god's now: welcome home.
			continue
		v.fear = maxf(v.fear, 0.6)
		v.hope = maxf(v.hope - Balance.PRISON_HOPE_LOSS * delta, 0.0)
		if v.hope <= 0.0 and p.time >= Balance.PRISON_TURN_TIME and village:
			_turn(p, village)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		_each_second(village, guarded)


## Once a second: captives' villages fret, rescuers at the gate break their
## people out, and with nobody at the gate a prisoner may slip away.
func _each_second(village: Settlement, guarded: bool) -> void:
	var held := {}
	for p in prisoners:
		if not p.own:
			held[p.v.settlement] = int(held.get(p.v.settlement, 0)) + 1
	for home: Settlement in held:
		if not is_instance_valid(home):
			continue
		var loss := Balance.PRISON_HOSTAGE_HOPE * mini(int(held[home]), Balance.PRISON_HOSTAGE_MAX)
		for v in home.villagers:
			if v.is_alive() and not v.confined():
				v.hope = maxf(v.hope - loss, 0.0)
		if _rescuers_at_gate(home):
			var freed := 0
			for p in prisoners.duplicate():
				if not p.own and p.v.settlement == home:
					_free(p)
					freed += 1
			if freed > 0:
				Settlement.tell(village, Quips.prison_rescue(freed, home.village_name))
				Sound.play(&"prison_gate", gate_point())
	if guarded:
		return
	for p in prisoners.duplicate():
		if _rng.randf() < Balance.PRISON_ESCAPE_CHANCE:
			var who: Villager = p.v
			_free(p)
			if village:
				Settlement.tell(village, Quips.prison_escape(who.villager_name))


## Armed defenders of [param home] come for their people, at the gate.
func _rescuers_at_gate(home: Settlement) -> bool:
	for v in home.villagers:
		if v.is_alive() and v.is_armed_soldier() and not v.is_held and not v.confined():
			var d := Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length()
			if d <= Balance.PRISON_RESCUE_REACH:
				return true
	return false


## Prisoners eat from the village's store, a meal at a time, when they've
## nothing on them. An empty store and they go hungry (and starve, as
## anyone does).
func _feed(v: Villager, village: Settlement) -> void:
	if village == null or v.rations > 0 or v.hunger < Balance.PRISON_FEED_AT:
		return
	if village.take_resource("food", Balance.FOOD_PER_MEAL) > 0:
		v.rations += 1


## A captive whose hope is gone: let out alive, the god's, broken in.
func _turn(p: Dictionary, village: Settlement) -> void:
	var who: Villager = p.v
	var home := who.settlement
	_free(p)
	village.adopt(who)
	who.fear = 0.8
	who.despair = maxf(who.despair, 0.5)
	who.awe = maxf(who.awe, 0.5)
	Settlement.tell(village, Quips.prison_turned(who.villager_name, home.village_name if home else ""))


## Lets one prisoner out at the gate.
func _free(p: Dictionary) -> void:
	prisoners.erase(p)
	var who: Villager = p.v
	if not is_instance_valid(who):
		return
	who.set_shackled(false)
	who.set_labouring(false)
	if who.is_inside_tree() and is_inside_tree():
		who.let_out_at(release_point(who))


## Drops anyone dead, lifted out by the hand or otherwise gone.
func _prune() -> void:
	for p in prisoners.duplicate():
		var v: Villager = p.v
		if v == null or not is_instance_valid(v) or v.is_queued_for_deletion():
			prisoners.erase(p)
		elif not v.is_alive() or v.is_held or v.pen != self or v.state != Villager.State.IMPRISONED:
			prisoners.erase(p)
			v.set_shackled(false)
			v.set_labouring(false)


## Everyone out (the prison broke or went).
func let_out() -> void:
	for p in prisoners.duplicate():
		_free(p)
	prisoners.clear()


func _exit_tree() -> void:
	let_out()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("prison"))
	let_out()
	queue_free()


# --- Fire ---------------------------------------------------------------
# The stakes and the huts' thatch burn (design, The prison: "It burns").

func flammability() -> float:
	return 0.4


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.7


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


## Burned to the ground: everyone held walks out through the ashes.
func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Prison"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	let_out()
	queue_free()


## The first yard place nobody stands in.
func _free_slot() -> int:
	var taken := {}
	for p in prisoners:
		taken[int(p.slot)] = true
	for k: int in Balance.PRISON_CELLS:
		if not taken.has(k):
			return k
	return 0


## Yard places in two rows in front of the huts.
static func _slot_position(slot: int) -> Vector3:
	var row := slot / 4
	var col := slot % 4
	return Vector3(-3.0 + col * 2.0, 0.0, -0.4 + row * 2.0)


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a stockade of sharpened stakes round
## a yard of trodden earth, two squat barred huts at the back, a gate of
## lashed poles on +Z, a heap of broken stone in a corner and a scrap of the
## god's red on the gatepost.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.PRISON)
	if custom:
		return custom
	var root := Node3D.new()
	var earth := _material(Color(0.34, 0.20, 0.13))
	var wood := _material(Color(0.26, 0.17, 0.10))
	var clay := _material(Color(0.52, 0.30, 0.20))
	var reed := _material(Color(0.46, 0.38, 0.22))
	var dark := _material(Color(0.05, 0.04, 0.04))
	var stone := _material(Color(0.40, 0.39, 0.38))
	var red := _material(Color(0.95, 0.20, 0.30))
	_box(root, Vector3(SIZE.x, 0.06, SIZE.z), Vector3(0.0, 0.03, 0.0), earth)
	# The stockade: stakes all round, a gap for the gate on +Z.
	var half := Vector2(SIZE.x * 0.5 - 0.15, SIZE.z * 0.5 - 0.15)
	var step := 0.42
	var x := -half.x
	while x <= half.x + 0.01:
		for z: float in [-half.y, half.y]:
			if z > 0.0 and absf(x) < 1.1:
				continue  # The gate.
			_stake(root, Vector3(x, 0.0, z), wood)
		x += step
	var z := -half.y + step
	while z < half.y - 0.01:
		for side: float in [-half.x, half.x]:
			_stake(root, Vector3(side, 0.0, z), wood)
		z += step
	# The gate: two tall posts, a lintel and a leaf of lashed poles, ajar.
	for side: float in [-1.15, 1.15]:
		_box(root, Vector3(0.22, 3.0, 0.22), Vector3(side, 1.5, half.y), wood)
	_box(root, Vector3(2.6, 0.18, 0.2), Vector3(0.0, 2.9, half.y), wood)
	var leaf := _box(root, Vector3(1.0, 2.0, 0.12), Vector3(-0.7, 1.0, half.y + 0.45), wood)
	leaf.rotation.y = 0.9
	_box(root, Vector3(0.06, 0.5, 0.02), Vector3(1.15, 2.6, half.y + 0.13), red)
	# Two barred huts at the back.
	for side: float in [-2.4, 2.4]:
		_box(root, Vector3(4.0, 1.9, 2.4), Vector3(side, 0.95, -2.5), clay)
		var roof := _box(root, Vector3(4.4, 0.3, 2.9), Vector3(side, 2.05, -2.5), reed)
		roof.name = "roof"
		_box(root, Vector3(1.0, 1.3, 0.05), Vector3(side, 0.75, -1.28), dark)  # The doorway.
		for k: int in 4:
			_box(root, Vector3(0.06, 1.3, 0.06), Vector3(side - 0.36 + k * 0.24, 0.75, -1.24), wood)
	# A heap of broken stone in the yard, the prisoners' work.
	for k: int in 7:
		var a := k * 2.1
		var rock := _box(root, Vector3(0.45, 0.3, 0.38), Vector3(3.4 + cos(a) * 0.5, 0.15 + (k % 2) * 0.2, 2.4 + sin(a) * 0.45), stone)
		rock.rotation.y = a
	return root


static func _stake(parent: Node3D, at: Vector3, material: Material) -> void:
	var stake := _box(parent, Vector3(0.18, 2.4, 0.18), at + Vector3(0.0, 1.2, 0.0), material)
	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.12
	cone.height = 0.4
	cone.radial_segments = 5
	tip.mesh = cone
	tip.material_override = material
	tip.position = Vector3(0.0, 1.4, 0.0)
	stake.add_child(tip)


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
