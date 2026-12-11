class_name Avatar
extends Node3D
## The Avatar great miracle (design, "Miracles", Avatar): the god's own
## body, built of the souls it has hoarded, climbing out of the ground where
## the god points. It walks the land for a while, a giant of black stone
## split by veins of the god's red, hunting the good god's people: it
## strides after the nearest of them and stamps them flat, thrown down,
## crushed and wrecked buildings round its foot. Everyone near it is
## terrified (the good god's people know whose it is, and are awed). With
## nobody to hunt it goes back to where it rose and roars. When its time is
## up it burns away from the head down, and its souls go free.

enum Phase { RISE, WALK, STOMP, DISSOLVE }

## Seconds into a stamp when the foot comes down, and when it is over.
const STOMP_IMPACT := 0.6
const STOMP_LENGTH := 1.3
## Ground lower than this is water to it (it doesn't wade).
const DRY_GROUND := 0.2
## Seconds stopped at the water's edge before it gives up on that prey.
const BLOCKED_GIVE_UP := 2.0
## Clips the mortal model stands in with, when the avatar's own art is
## missing.
const CLIP_FALLBACKS := {&"rise": &"idle", &"stomp": &"beat", &"roar": &"strike"}

var home := Vector3.ZERO
var settlement: Settlement
var phase := Phase.RISE
var quarry: Villager

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _life := Balance.AVATAR_TIME
var _phase_time := 0.0
var _stomp_cooldown := 0.0
var _stomped := false
var _step_timer := 0.0
var _fear_timer := 0.0
var _roar_timer := Balance.AVATAR_ROAR_EVERY * 0.5
var _hunt_timer := 0.0
## Seconds it has been stopped at the water's edge on the way to its prey.
var _blocked := 0.0
## Prey it couldn't reach without wading: it gives up on them.
var _out_of_reach: Array[Villager] = []
var _heat := 1.0
var _killed := 0
var _height := 1.8 * Balance.AVATAR_SCALE
var _body: Node3D
var _materials: Array[ShaderMaterial] = []
var _anim: AnimationPlayer
var _light: OmniLight3D


## An avatar rising at [param at] for [param god]'s village.
static func create(at: Vector3, god: Settlement, seed_value: int) -> Avatar:
	var a := Avatar.new()
	a.home = at
	a.settlement = god
	a._rng.seed = seed_value
	return a


func _ready() -> void:
	add_to_group("avatars")
	global_position = home
	rotation.y = _rng.randf() * TAU
	var made := Effects.avatar_body()
	_body = made.body
	_materials.assign(made.materials)
	add_child(_body)
	var bounds := _bounds()
	if bounds > 1.0:
		_height = bounds
	_body.position.y = -_height
	_anim = _body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play(&"rise")
	_light = OmniLight3D.new()
	_light.light_color = Effects.SACRIFICE_COLOR
	_light.omni_range = 18.0
	_light.light_energy = 2.0
	_light.position.y = _height * 0.6
	_light.shadow_enabled = false
	add_child(_light)
	Effects.avatar_rise(get_parent(), home)
	Events.shake_ground(home, 0.5, Balance.AVATAR_RISE_TIME)
	Events.terrify(home, Balance.FEAR_OF_MIRACLE * 1.5, Balance.AVATAR_ROAR_RADIUS, true)
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT + Balance.AVATAR_TIME)
	Events.say(Quips.avatar_rises())


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the avatar on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	_time += dt
	_phase_time += dt
	_stomp_cooldown = maxf(_stomp_cooldown - dt, 0.0)
	_heat = lerpf(_heat, 1.0, minf(dt * 1.5, 1.0))
	_set_param("heat", _heat)
	match phase:
		Phase.RISE:
			var t := clampf(_phase_time / Balance.AVATAR_RISE_TIME, 0.0, 1.0)
			_body.position.y = -_height * (1.0 - (1.0 - pow(1.0 - t, 3.0)))
			_ground()
			if t >= 1.0:
				_body.position.y = 0.0
				_roar()
				_begin(Phase.WALK)
			return
		Phase.DISSOLVE:
			var t := clampf(_phase_time / Balance.AVATAR_DISSOLVE_TIME, 0.0, 1.0)
			_set_param("cut_y", global_position.y + _height * (1.0 - t) + 1.0)
			_light.light_energy = 2.0 * (1.0 - t)
			if t >= 1.0:
				queue_free()
			return
	_life -= dt
	_fear_timer -= dt
	if _fear_timer <= 0.0:
		_fear_timer = 1.0
		Events.terrify(global_position, Balance.AVATAR_FEAR, Balance.AVATAR_FEAR_RADIUS, true)
	if _life <= 0.0:
		_dissolve()
		return
	if phase == Phase.STOMP:
		if not _stomped and _phase_time >= STOMP_IMPACT:
			_stomped = true
			stomp(stomp_point())
		if _phase_time >= STOMP_LENGTH:
			_begin(Phase.WALK)
		return
	_hunt_timer -= dt
	if _hunt_timer <= 0.0 or not _is_quarry(quarry):
		_hunt_timer = 1.0
		quarry = find_quarry()
	var goal := home
	if quarry:
		goal = quarry.global_position
		# Prey right beside it is turned on until it is under the foot, so the
		# stamp doesn't just knock them aside.
		var close := _flat(global_position, goal) <= Balance.AVATAR_STOMP_AHEAD
		var reach := Balance.AVATAR_STOMP_KILL if close else Balance.AVATAR_STOMP_REACH
		if _flat(stomp_point(), goal) <= reach and _stomp_cooldown <= 0.0:
			_face(goal, 1.0)
			_begin(Phase.STOMP)
			return
	if _flat(global_position, goal) > (2.0 if quarry == null else Balance.AVATAR_STOMP_AHEAD):
		if not _walk_towards(goal, dt):
			_blocked += dt
			if _blocked >= BLOCKED_GIVE_UP:
				_blocked = 0.0
				if quarry:
					_out_of_reach.append(quarry)  # Across the water: someone else.
				quarry = null
				_hunt_timer = 0.0
		else:
			_blocked = 0.0
	elif quarry:
		# Too close to walk to and not under the foot (beside or behind it):
		# turn on it, and the next stamp finds it.
		_play(&"walk")
		_face(goal, dt * 4.0)
	else:
		_play(&"idle")
		if quarry == null:
			_roar_timer -= dt
			if _roar_timer <= 0.0:
				_roar_timer = Balance.AVATAR_ROAR_EVERY
				_roar()


## The nearest of the good god's living people within AVATAR_HUNT metres,
## or null.
func find_quarry() -> Villager:
	var best: Villager = null
	var best_d := Balance.AVATAR_HUNT
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if not _is_quarry(v):
			continue
		var d := _flat(v.global_position, global_position)
		if d < best_d:
			best_d = d
			best = v
	return best


func _is_quarry(v: Villager) -> bool:
	if v == null or not is_instance_valid(v) or not v.is_alive() or v.is_held:
		return false
	var s := v.settlement
	if s == null or s == settlement or not s.good or s.is_converted or v in _out_of_reach:
		return false
	var terrain := _terrain()
	return terrain == null or terrain.height_at(v.global_position.x, v.global_position.z) > DRY_GROUND


## Where the foot comes down: a stride in front of it.
func stomp_point() -> Vector3:
	var ahead := -global_transform.basis.z
	ahead.y = 0.0
	var p := global_position + ahead.normalized() * Balance.AVATAR_STOMP_AHEAD
	var terrain := _terrain()
	if terrain:
		p.y = terrain.height_at(p.x, p.z)
	return p


## The foot coming down at [param point]: kills, throws down and wrecks.
## Returns how many died.
func stomp(point: Vector3) -> int:
	var dead := 0
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.spectral:
			continue
		var d := _flat(v.global_position, point)
		if d <= Balance.AVATAR_STOMP_KILL:
			dead += 1
			v.die("trampled")
		elif d <= Balance.AVATAR_STOMP_RADIUS:
			var away := v.global_position - point
			away.y = 0.0
			v.knock(away.normalized() * 5.0 + Vector3.UP * 4.0, true)
	_killed += dead
	MiracleEffects.damage_buildings(get_tree(), point, Balance.AVATAR_STOMP_RADIUS * 0.7, Balance.AVATAR_STOMP_DAMAGE)
	if Corruption.current:
		Corruption.current.blot(point, 4.0, 0.4)
	Effects.avatar_stomp(get_parent(), point)
	Effects.quake_dust(get_parent(), point)
	Events.shake_ground(point, 0.5, 0.6)
	Events.terrify(point, Balance.AVATAR_ROAR_FEAR, Balance.AVATAR_STOMP_RADIUS * 3.0, true)
	_heat = 2.5
	_stomp_cooldown = Balance.AVATAR_STOMP_EVERY
	return dead


## How many it has killed.
func killed() -> int:
	return _killed


func is_walking() -> bool:
	return phase in [Phase.WALK, Phase.STOMP]


## Cuts its time short: it comes apart now.
func dismiss() -> void:
	if phase != Phase.DISSOLVE:
		_life = 0.0
		_dissolve()


func _begin(p: Phase) -> void:
	phase = p
	_phase_time = 0.0
	match p:
		Phase.WALK:
			_play(&"walk")
		Phase.STOMP:
			_stomped = false
			_play(&"stomp")


## Walks a step towards [param goal]. False if the way is water.
func _walk_towards(goal: Vector3, dt: float) -> bool:
	_play(&"walk")
	_face(goal, dt * 2.0)
	var to := goal - global_position
	to.y = 0.0
	var next := global_position + to.normalized() * minf(Balance.AVATAR_SPEED * dt, to.length())
	var terrain := _terrain()
	if terrain and terrain.height_at(next.x, next.z) < DRY_GROUND:
		return false  # The god doesn't wade.
	global_position = next
	_ground()
	_step_timer -= dt
	if _step_timer <= 0.0:
		_step_timer = Balance.AVATAR_STEP_EVERY
		var foot := global_position
		Events.shake_ground(foot, 0.15, 0.3)
		if Corruption.current:
			Corruption.current.blot(foot, 2.5, 0.25)
		Effects.dust(get_parent(), foot, 2.5)
	return true


func _face(goal: Vector3, weight: float) -> void:
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.1:
		return
	var yaw := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(weight, 0.0, 1.0))


func _roar() -> void:
	_play(&"roar")
	Sound.play(&"avatar_roar", global_position + Vector3.UP * _height)
	Events.terrify(global_position, Balance.AVATAR_ROAR_FEAR, Balance.AVATAR_ROAR_RADIUS, true)


func _dissolve() -> void:
	_begin(Phase.DISSOLVE)
	_play(&"dissolve")
	Effects.avatar_dissolve(get_parent(), global_position, _height)
	Events.say(Quips.avatar_gone(_killed))


func _ground() -> void:
	var terrain := _terrain()
	if terrain:
		var p := global_position
		global_position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)


func _terrain() -> Terrain:
	return settlement.terrain if settlement and is_instance_valid(settlement) else null


func _play(clip: StringName) -> void:
	if _anim == null:
		return
	var chosen := clip
	if not _anim.has_animation(chosen):
		chosen = CLIP_FALLBACKS.get(clip, &"idle")
		if not _anim.has_animation(chosen):
			return
	if _anim.current_animation == chosen:
		return
	_anim.play(chosen, 0.3)
	# The mortal model's walk is made for a mortal's pace: slow it to the
	# giant's stride. The avatar's own art is made at its own pace.
	var scaled := not ResourceLoader.exists(Assets.AVATAR)
	if clip == &"walk" and scaled:
		_anim.speed_scale = Balance.AVATAR_SPEED / (Balance.WALK_SPEED * Balance.AVATAR_SCALE) * 2.0
	else:
		_anim.speed_scale = 0.5 if scaled else 1.0


func _set_param(param: StringName, value: Variant) -> void:
	for m in _materials:
		m.set_shader_parameter(param, value)


## The body's height, from its meshes' bounds.
func _bounds() -> float:
	var top := 0.0
	for node in _body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.visible or mesh.mesh == null:
			continue
		var box: AABB = _body.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.end.y * _body.scale.y)
	return top


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
