class_name Curse
extends Node3D
## A curse laid on someone or something (design, "Curses"): a child of what
## it curses, with a mark floating over it, until its time runs out.
## Barrenness lies on houses (no children) and fields (a poor harvest); Ill
## Luck and Madness lie on people, and this node does their work.

enum Kind { BARREN, ILL_LUCK, MADNESS }

const NAMES := {Kind.BARREN: "barren", Kind.ILL_LUCK: "ill_luck", Kind.MADNESS: "madness"}
## The mark's colour (bible, "Curses").
const COLORS := {
	Kind.BARREN: Color(0.62, 0.55, 0.40),
	Kind.ILL_LUCK: Color(0.55, 0.70, 0.35),
	Kind.MADNESS: Color(0.72, 0.35, 1.0),
}

var kind := Kind.BARREN
var time_left := 0.0
var _icon: Sprite3D
var _timer := 0.0
var _attack_timer := Balance.CURSE_MAD_ATTACK_EVERY
var _age := 0.0
var _rng := RandomNumberGenerator.new()


## The curse of [param kind] on [param node], or null.
static func of(node: Node, k: Kind) -> Curse:
	if node == null or not is_instance_valid(node):
		return null
	for child in node.get_children():
		if child is Curse and child.kind == k and not child.is_queued_for_deletion():
			return child
	return null


## Lays a curse of [param kind] on [param target] for [param seconds], or
## lengthens one already there. Returns it.
static func lay(k: Kind, target: Node3D, seconds: float) -> Curse:
	var curse := of(target, k)
	if curse:
		curse.time_left = maxf(curse.time_left, seconds)
		return curse
	curse = Curse.new()
	curse.kind = k
	curse.time_left = seconds
	curse.name = "Curse_%s" % NAMES[k]
	target.add_child(curse)
	return curse


## Whether [param villager] can be cursed (and stay cursed).
static func can_curse(villager: Villager) -> bool:
	return villager != null and is_instance_valid(villager) and villager.is_alive() and not villager.undead and not villager.spectral


## Lays [param k] where the god points ([param point]): every house and
## field in reach for Barrenness, the nearest few people for Ill Luck, the
## nearest one for Madness. Returns what was cursed.
static func cast(k: Kind, tree: SceneTree, point: Vector3) -> Array[Node3D]:
	var cursed := targets(k, tree, point)
	var seconds: float = {Kind.BARREN: Balance.CURSE_BARREN_TIME, Kind.ILL_LUCK: Balance.CURSE_ILL_LUCK_TIME, Kind.MADNESS: Balance.CURSE_MADNESS_TIME}[k]
	for target in cursed:
		lay(k, target, seconds)
	if not cursed.is_empty():
		var root := tree.current_scene if tree.current_scene else tree.root
		Effects.curse_mark(root, point, k, Balance.CURSE_BARREN_RADIUS if k == Kind.BARREN else Balance.CURSE_REACH)
		Events.terrify(point, 0.12, Balance.CURSE_BARREN_RADIUS, true)
		var first := cursed[0]
		match k:
			Kind.BARREN:
				Events.say(Quips.cursed_barren(cursed.size()))
			Kind.ILL_LUCK:
				Events.say(Quips.cursed_ill_luck((first as Villager).villager_name, cursed.size()))
			Kind.MADNESS:
				Events.say(Quips.cursed_madness((first as Villager).villager_name))
	return cursed


## What [param k] would lay itself on at [param point].
static func targets(k: Kind, tree: SceneTree, point: Vector3) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if k == Kind.BARREN:
		for building in tree.get_nodes_in_group("houses") + tree.get_nodes_in_group("fields"):
			if is_instance_valid(building) and not building.is_queued_for_deletion():
				if _flat(building.global_position, point) <= Balance.CURSE_BARREN_RADIUS:
					out.append(building)
		return out
	var near: Array = []
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if not can_curse(v) or v.is_held:
			continue
		var d := _flat(v.global_position, point)
		if d <= Balance.CURSE_REACH:
			near.append([d, v])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var most := Balance.CURSE_ILL_LUCK_MAX if k == Kind.ILL_LUCK else 1
	for k2: int in mini(most, near.size()):
		out.append(near[k2][1])
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _ready() -> void:
	add_to_group("curses")
	_rng.randomize()
	_timer = _rng.randf_range(Balance.CURSE_MISHAP_MIN, Balance.CURSE_MISHAP_MAX) if kind == Kind.ILL_LUCK else 0.0
	_icon = Sprite3D.new()
	_icon.texture = Effects.curse_icon(kind)
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.shaded = false
	_icon.no_depth_test = false
	_icon.modulate = (COLORS[kind] as Color).lightened(0.25)
	_icon.pixel_size = 1.3 / 128.0 if get_parent() is Villager else 4.0 / 128.0
	_icon.position.y = 2.7 if get_parent() is Villager else 7.0
	_icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_icon)


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_age += delta
	time_left -= delta
	if _icon:
		# A slow, sickly pulse; the last ten seconds flicker out.
		var pulse := 0.85 + 0.15 * sin(_age * 2.2)
		if time_left < 10.0:
			pulse *= 0.5 + 0.5 * sin(_age * 14.0)
		_icon.modulate.a = clampf(pulse, 0.1, 1.0)
		_icon.position.y = (2.7 if get_parent() is Villager else 7.0) + sin(_age * 1.3) * 0.12
	var villager := get_parent() as Villager
	if villager and not can_curse(villager):
		queue_free()  # Death, undeath: the curse has nothing left to hold.
		return
	match kind:
		Kind.ILL_LUCK:
			_tick_ill_luck(villager, delta)
		Kind.MADNESS:
			_tick_madness(villager, delta)
	if is_queued_for_deletion():
		return
	if time_left <= 0.0:
		if kind == Kind.MADNESS and villager:
			_come_round(villager)
		queue_free()


func _tick_ill_luck(villager: Villager, delta: float) -> void:
	if villager == null or villager.is_held or villager.indoors:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = _rng.randf_range(Balance.CURSE_MISHAP_MIN, Balance.CURSE_MISHAP_MAX)
	mishap(villager, _rng.randf() < Balance.CURSE_MISHAP_DEATH)


## Something goes wrong for [param villager]: a fall, or with [param fatal]
## the last thing that ever goes wrong for them.
func mishap(villager: Villager, fatal: bool) -> void:
	var at := villager.global_position
	Effects.dust(villager.get_parent(), at, 1.5)
	Events.terrify(at, Balance.CURSE_MISHAP_ONLOOKERS, 10.0, true)
	if fatal:
		villager.die("mishap")
		return
	Sound.play(&"thud", at)
	villager.add_fear(Balance.CURSE_MISHAP_FEAR)
	if _rng.randf() < 0.3:
		Events.say(Quips.mishap(villager.villager_name))


func _tick_madness(villager: Villager, delta: float) -> void:
	if villager == null or villager.is_held:
		return
	villager.hope = 0.0
	villager.fear = maxf(villager.fear, 0.8)  # It shows: they shake.
	_timer -= delta
	if _timer <= 0.0:
		_timer = Balance.CURSE_MAD_RAVE * _rng.randf_range(0.7, 1.3)
		var away := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() * 3.0
		villager.flee_from(villager.global_position + away)  # Off at a run, anywhere.
		_frighten_around(villager, Balance.CURSE_MAD_FEAR)
		if _rng.randf() < 0.3:
			Sound.play(&"shriek", villager.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = Balance.CURSE_MAD_ATTACK_EVERY
		if _rng.randf() < Balance.CURSE_MAD_ATTACK_CHANCE:
			attack(villager, _rng.randf() < Balance.CURSE_MAD_KILL)


## Everyone but the raving one within CURSE_MAD_RADIUS takes [param amount].
func _frighten_around(villager: Villager, amount: float) -> void:
	var saved := villager.fear
	Events.terrify(villager.global_position, amount, Balance.CURSE_MAD_RADIUS, true)
	villager.fear = saved


## The mad one falls on the nearest neighbour; with [param kill], fatally.
## Returns who they fell on, or null.
func attack(villager: Villager, kill: bool) -> Villager:
	var victim: Villager
	var best := Balance.CURSE_MAD_ATTACK_REACH
	for node in get_tree().get_nodes_in_group("villagers"):
		var other := node as Villager
		if other == villager or not can_curse(other) or other.is_held or other.indoors:
			continue
		var d := _flat(other.global_position, villager.global_position)
		if d <= best:
			best = d
			victim = other
	if victim == null:
		return null
	Sound.play(&"strike", victim.global_position)
	if kill:
		victim.die("madness")
		Events.say(Quips.mad_killing(villager.villager_name, victim.villager_name))
	else:
		victim.add_fear(0.5)
		victim.flee_from(villager.global_position)
	_frighten_around(villager, 0.25)
	return victim


## The madness lifts: they drop dead, or come to themselves, shaken.
func _come_round(villager: Villager) -> void:
	if _rng.randf() < Balance.CURSE_MAD_DIE:
		villager.die("madness")
		return
	villager.despair = minf(villager.despair + Balance.CURSE_MAD_AFTER, 1.0)
	Events.say(Quips.mad_recovered(villager.villager_name))
