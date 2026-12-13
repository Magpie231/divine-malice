class_name Altar
extends StaticBody3D
## The sacrificial altar. A villager set down on it by the hand is laid on
## the slab and, after a short ceremony, killed for a burst of belief.
## Anyone who dies on the slab some other way (thrown onto it, struck by
## lightning, burned) counts too, for less. Each offering gluts the altar
## for a while, so offerings in quick succession are worth less.
##
## Followers ordered to the altar kneel in a ring around it as celebrants.
## A full ring chanting builds up power ([member charge]): a sigil burns
## into the ground round them, embers climb from the slab and the chant
## swells. A great miracle consumes a ring of them at once (see
## MiracleCaster), cheaper from a fully charged ring.

const COLLISION_LAYER := 8
const SIZE := Vector3(5.0, 1.4, 5.0)
## Height of the top of the slab.
const SLAB_TOP := 1.25
## Anyone dying within this distance of the centre died on the altar.
const SLAB_RADIUS := 2.0
## Celebrants kneel this far from the centre (clear of the nav cells the
## altar blocks, or walkers stop short).
const RING_RADIUS := 6.0
const GLOW := Color(0.95, 0.20, 0.30)

var work_slots := WorkSlots.new(Balance.ALTAR_CELEBRANTS)
## 0 to ALTAR_GLUT_MAX: how sated the god is with recent offerings here.
var glut := 0.0
## 0 to 1: the power a full ring has built up by chanting.
var charge := 0.0
## 0 to 1: the sigil blazing as the power is spent, dying away.
var flare := 0.0

var _victims := {}  # Villager -> seconds left in the ceremony
var _ember: OmniLight3D
var _sigil: MeshInstance3D
var _embers: Node3D
var _chant: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("altars")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x - 1.6, SLAB_TOP, SIZE.z - 1.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SLAB_TOP * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.altar, false).wall_color = Structure.STONE
	_ember = OmniLight3D.new()
	_ember.light_color = GLOW
	_ember.omni_range = 7.0
	_ember.light_energy = 0.4
	_ember.position.y = SLAB_TOP + 1.0
	_ember.shadow_enabled = false
	add_child(_ember)
	_sigil = Effects.ritual_sigil(RING_RADIUS + 1.5)
	_sigil.position.y = 0.08
	_sigil.visible = false
	add_child(_sigil)
	_embers = Effects.ritual_embers()
	_embers.position.y = SLAB_TOP + 0.3
	add_child(_embers)


func footprint_radius() -> float:
	return 2.5


func can_be_worked() -> bool:
	return true


## Where a victim lies: the middle of the slab, in world space.
func slab_point() -> Vector3:
	return to_global(Vector3(0.0, SLAB_TOP, 0.0))


## Whether [param point] is on the slab (ignoring height).
func is_on_slab(point: Vector3) -> bool:
	var p := global_position
	return Vector2(point.x - p.x, point.z - p.z).length() <= SLAB_RADIUS


## Celebrants kneel in a ring, facing the altar. Each takes the free spot
## nearest to where they come from.
func work_position(from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var spots := Balance.ALTAR_CELEBRANTS
	var best := Vector3.ZERO
	var best_score := INF
	for k: int in spots:
		var a := TAU * k / spots
		var spot := to_global(Vector3(cos(a), 0.0, sin(a)) * RING_RADIUS)
		var score := spot.distance_to(from) * 0.01 + rng.randf() * 0.001
		for holder in work_slots.holders:
			var v := holder as Villager
			if v and is_instance_valid(v) and v.destination().distance_to(spot) < 1.0:
				score += 100.0
		if score < best_score:
			best_score = score
			best = spot
	return best


## Celebrants kneeling in the ring now (arrived, alive and on their knees).
func celebrants() -> Array[Villager]:
	var out: Array[Villager] = []
	for holder in work_slots.holders:
		var v := holder as Villager
		if v and is_instance_valid(v) and v.is_alive() and v.is_kneeling_at(self):
			out.append(v)
	return out


## Starts the ceremony for [param villager], who now lies on the slab.
func begin(villager: Villager) -> void:
	_victims[villager] = Balance.SACRIFICE_TIME
	_ember.light_energy = 1.2


## The victim was snatched off the slab: the ceremony is off.
func cancel(villager: Villager) -> void:
	_victims.erase(villager)


## Whether someone is on the slab now.
func is_busy() -> bool:
	for key in _victims.keys():
		if is_instance_valid(key):
			return true
	return false


func has_victim(villager: Villager) -> bool:
	return _victims.has(villager)


## What [param villager] is worth on this altar now, in belief.
func offering_value(villager: Villager, crude := false) -> float:
	if villager.undead:
		return 0.0  # Already spent.
	var value := Balance.SACRIFICE_BELIEF
	if villager.is_child:
		value *= Balance.SACRIFICE_CHILD
	if villager.broken:
		value *= Balance.SACRIFICE_BROKEN
	# A proper sacrifice is judged by the terror they brought to it; the
	# handling and the slab frighten everyone, so they don't count.
	var terror := villager.fear if crude else villager.fear_before_hand
	value *= 1.0 + terror * Balance.SACRIFICE_FEAR_BONUS
	if crude:
		value *= Balance.SACRIFICE_CRUDE
	if villager.stranger:
		value *= Balance.EVENT_STRANGER_OFFERING  # Nobody misses a castaway.
	return value * (1.0 - glut)


## [param villager] died on the slab: the god takes the offering. Returns
## the belief it gave. [param crude] is true for deaths that weren't a
## proper ceremony.
func receive(villager: Villager, settlement: Settlement, crude: bool) -> float:
	_victims.erase(villager)
	if villager.undead:
		Events.say(Quips.undead_offering(villager.villager_name))
		return 0.0
	var value := offering_value(villager, crude)
	glut = minf(glut + Balance.ALTAR_GLUT_PER_SACRIFICE, Balance.ALTAR_GLUT_MAX)
	if settlement:
		settlement.add_belief(value)
		for other in settlement.villagers:
			if other.is_alive() and other.global_position.distance_to(global_position) <= Balance.WITNESS_RADIUS:
				other.despair = maxf(other.despair - Balance.SACRIFICE_RELIEF, 0.0)
	Events.say(Quips.sacrificed(villager.villager_name, roundi(value), crude, glut >= Balance.ALTAR_GLUT_MAX))
	Petitions.note_sacrifice(Settlement.owner_of(self))
	Effects.sacrifice(get_parent(), slab_point(), 1.0)
	if Corruption.current and settlement and settlement == Settlement.player:
		Corruption.current.feed(global_position)
	return value


## A goat set down on the slab: offered at once, for a little belief.
## Returns the belief it gave.
func receive_goat(goat: Goat) -> float:
	var village := Settlement.owner_of(self)
	var value := Balance.GOAT_BELIEF * (1.0 - glut)
	glut = minf(glut + Balance.ALTAR_GLUT_PER_SACRIFICE * 0.5, Balance.ALTAR_GLUT_MAX)
	if village:
		village.add_belief(value)
	Settlement.tell_about(self, Quips.goat_sacrificed(roundi(value)))
	Effects.sacrifice(get_parent(), slab_point(), 0.6)
	Sound.play(&"sacrifice", slab_point(), -4.0)
	goat.global_position = slab_point()
	goat.die("sacrificed")
	if Corruption.current and village and village == Settlement.player:
		Corruption.current.feed(global_position)
	return value


## Whether the ring here has chanted long enough to be at full power.
func is_charged() -> bool:
	return charge >= 1.0


## The ring's power is spent (a great miracle or a Blood Night): the sigil
## blazes and dies away.
func discharge() -> void:
	charge = 0.0
	flare = 1.0
	Effects.ritual_flare(get_parent(), global_position + Vector3.UP * SLAB_TOP)


## The power builds while a full ring kneels, and drains when it is broken.
func _charge_up(delta: float) -> void:
	var was := charge
	if celebrants().size() >= Balance.RITUAL_SIZE:
		charge = minf(charge + delta / Balance.RITUAL_CHARGE_TIME, 1.0)
	else:
		charge = maxf(charge - delta / Balance.RITUAL_DISCHARGE_TIME, 0.0)
	flare = maxf(flare - delta * 0.8, 0.0)
	if was < 1.0 and charge >= 1.0 and Settlement.player and Settlement.player.altars().has(self):
		Events.say(Quips.ring_charged())
	var lit := charge > 0.0 or flare > 0.0
	if _sigil:
		if lit and not _sigil.visible and is_inside_tree():
			var settlement := get_parent() as Settlement
			if settlement and settlement.terrain:
				Effects.drape(_sigil, settlement.terrain, 0.08)  # The land may have moved.
		_sigil.visible = lit
		if lit:
			var material := _sigil.material_override as ShaderMaterial
			material.set_shader_parameter("charge", charge)
			material.set_shader_parameter("flare", flare)
	if _embers:
		var on := charge > 0.15
		for node in [_embers] + _embers.find_children("*", "", true, false):
			if (node is CPUParticles3D or node is GPUParticles3D) and node.get("emitting") != on:
				node.set("emitting", on)
	if charge > 0.0 and (_chant == null or not is_instance_valid(_chant)) and is_inside_tree():
		_chant = Sound.attach_loop(self, &"chant_loop")
	if _chant and is_instance_valid(_chant):
		if charge <= 0.0:
			_chant.queue_free()
			_chant = null
		else:
			_chant.volume_db = float(Sound.MIX[&"chant_loop"][0]) + linear_to_db(clampf(charge * 1.2, 0.05, 1.0))


func _physics_process(delta: float) -> void:
	_charge_up(delta)
	glut = maxf(glut - Balance.ALTAR_GLUT_RECOVERY * delta, 0.0)
	var done: Array[Villager] = []
	# Untyped: a victim may have been freed since the last tick.
	for key in _victims.keys():
		if not is_instance_valid(key):
			_victims.erase(key)
			continue
		var v := key as Villager
		if not v.is_alive() or not v.is_offered():
			_victims.erase(v)
			continue
		_victims[v] -= delta
		if _victims[v] <= 0.0:
			done.append(v)
	for v in done:
		_victims.erase(v)
		v.die("sacrificed")  # The settlement hands the body to receive().
	var target := 1.2 if not _victims.is_empty() else 0.4 + charge * 1.6
	_ember.light_energy = move_toward(_ember.light_energy, target, delta * 2.0)


## The altar's look: the artist's model if there is one, otherwise a
## placeholder: a stepped clay-and-stone plinth with a dark basalt slab, a
## red-stained channel, two ember bowls and a pair of cobalt jars.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.ALTAR)
	if custom:
		return custom
	var root := Node3D.new()
	_box(root, Vector3(SIZE.x, 0.4, SIZE.z), Vector3(0, 0.2, 0), VillageStyle.material(VillageStyle.STONE))
	_box(root, Vector3(SIZE.x - 1.2, 0.4, SIZE.z - 1.2), Vector3(0, 0.6, 0), VillageStyle.material(VillageStyle.CLAY))
	var basalt := VillageStyle.material(Color(0.13, 0.12, 0.13))
	_box(root, Vector3(1.4, 0.45, 2.6), Vector3(0, SLAB_TOP - 0.225, 0), basalt)
	_box(root, Vector3(0.25, 0.02, 2.4), Vector3(0, SLAB_TOP + 0.01, 0), VillageStyle.material(Color(0.40, 0.04, 0.06)))
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.28
		cylinder.bottom_radius = 0.18
		cylinder.height = 1.1
		post.mesh = cylinder
		post.material_override = basalt
		post.position = Vector3(side * 1.6, 0.8 + 0.55, -1.4)
		root.add_child(post)
		var ember := MeshInstance3D.new()
		var bowl := SphereMesh.new()
		bowl.radius = 0.26
		bowl.height = 0.3
		ember.mesh = bowl
		var glow := StandardMaterial3D.new()
		glow.albedo_color = GLOW
		glow.emission_enabled = true
		glow.emission = GLOW
		glow.emission_energy_multiplier = 1.2
		ember.material_override = glow
		ember.position = Vector3(side * 1.6, 1.95, -1.4)
		root.add_child(ember)
		VillageStyle.jar(root, Vector3(side * 1.7, 0.8, 1.5), 0.7)
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = at
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
