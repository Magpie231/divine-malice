class_name VillagerModel
extends Node3D
## Drives the villager rig, job accents, and visible health states. The same
## behaviours have a procedural visual when the asset slot is empty.

enum Pose { NORMAL, HELD, FLAIL, DEAD }

const JOB_COLORS := {
	Jobs.Job.NONE: Color(0.80, 0.72, 0.56),
	Jobs.Job.WOODCUTTER: Color(0.58, 0.34, 0.17),
	Jobs.Job.QUARRIER: Color(0.50, 0.52, 0.58),
	Jobs.Job.FARMER: Color(0.86, 0.70, 0.22),
	Jobs.Job.FISHER: Color(0.24, 0.46, 0.72),
	Jobs.Job.BUILDER: Color(0.78, 0.40, 0.18),
	Jobs.Job.WORSHIPPER: Color(0.37, 0.17, 0.45),
	Jobs.Job.CELEBRANT: Color(0.62, 0.08, 0.12),
	Jobs.Job.SOLDIER: Color(0.14, 0.12, 0.13),
	## Morticians: a stained, bloodless grey-green.
	Jobs.Job.MORTICIAN: Color(0.36, 0.40, 0.33),
	## Jailers: soot-dark, with a ring of keys they don't need.
	Jobs.Job.JAILER: Color(0.30, 0.22, 0.18),
	Jobs.Job.MASON: Color(0.55, 0.52, 0.48),
	## Gravediggers: red earth to the knees.
	Jobs.Job.GRAVEDIGGER: Color(0.40, 0.24, 0.16),
	## Boatwrights: sawdust and pitch.
	Jobs.Job.BOATWRIGHT: Color(0.62, 0.46, 0.28),
	## Hunters: hide-brown, darker than the boatwrights' sawdust.
	Jobs.Job.HUNTER: Color(0.34, 0.26, 0.16),
	## Foragers: faded grass-green, stained at the knees.
	Jobs.Job.FORAGER: Color(0.46, 0.50, 0.30),
	## Healers: bleached and clean, the only clean cloth in the village.
	Jobs.Job.HEALER: Color(0.82, 0.78, 0.66),
}
const SKIN := Color(0.22, 0.13, 0.09)
## Undyed barkcloth and plant fibre.
const CLOTH := Color(0.58, 0.48, 0.32)
## Painted cloth's own tint: a little under white, so the weave's undyed
## colour shows (CLOTH, multiplied over the painting, halved it).
const PAINTED_CLOTH := Color(0.94, 0.9, 0.82)
## The devout's tunic darkens towards dried blood; a zealot's smoulders.
const ZEALOT_TUNIC := Color(0.30, 0.06, 0.08)
## A champion of the arena: a dark, blood-black wrap, a bigger frame.
const CHAMPION_TUNIC := Color(0.12, 0.05, 0.05)
## How much faster than it was made for the `sneak` clip plays.
const SNEAK_PACE := 1.6
const CHAMPION_SCALE := 1.18
const DEAD_TINT := Color(0.45, 0.47, 0.42)
## The plague's sallow cast, and the grey-green of the risen dead.
const SICK_TINT := Color(0.42, 0.40, 0.18)
## The face material of a model that paints the face apart from the skin.
const FACE := "Raised brow and cheek pigment"
const UNDEAD_SKIN := Color(0.27, 0.32, 0.24)
## A good god's people: cloth bleached almost white, accents washed out.
const BLEACHED := Color(0.90, 0.87, 0.78)
## Women's tall indigo head wraps, the way to tell them apart from above.
const HEAD_WRAP := Color(0.20, 0.23, 0.50)

var walking := false
var working := false
var work_animation: StringName = &"work"
## A pastime (VillageLife): drum, tell, listen, cheer or play; empty for
## none. Reset every tick by the villager.
var leisure: StringName = &""
## Creeping somewhere they shouldn't be (a zealot's arson or kidnapping):
## the `sneak` clip in place of the walk, when the model has it (WI-65).
## Reset every tick by the villager.
var sneaking := false
## How fast the sneak clip plays: a zealot creeps at about twice the pace
## it was made for, a hunter at two-thirds.
var sneak_pace := SNEAK_PACE
## The artist's clips each pastime looks for, best first.
const LEISURE_CLIPS := {
	&"drum": [&"drum", &"beat", &"work"],
	&"tell": [&"tell", &"preach", &"idle"],
	&"listen": [&"listen", &"idle"],
	&"cheer": [&"cheer", &"idle"],
	&"play": [&"play", &"walk"],
	# The day's shape (roadmap 80, WI-83).
	&"sit": [&"sit", &"listen", &"idle"],
	&"wash": [&"wash", &"idle"],
	&"eat": [&"eat", &"listen", &"idle"],
	# Asking the god for something (roadmap 72, WI-06).
	&"plead": [&"plead", &"pray", &"idle"],
	# Crewing a fishing canoe (roadmap 79, WI-82).
	&"paddle": [&"paddle", &"listen", &"idle"],
	&"cast_net": [&"cast_net", &"strike", &"work"],
	&"haul_net": [&"haul_net", &"work"],
}
var _drum: Node3D
var _shackles: Node3D
var _shackled := false
var _arms_posed := false
var _carrying_kind := ""
var pose := Pose.NORMAL
var _hanging := false
var fear := 0.0
var despair := 0.0
var broken := false
## Asleep on the ground.
var sleeping := false

var _rig: Node3D
## The job-coloured wrap and headband.
var _body_material := StandardMaterial3D.new()
## A champion of the arena (set before it enters the tree): his own model
## (Assets.CHAMPION), or the villager made bigger and dressed for it.
var champion := false
## A dread champion (set before it enters the tree): its own model
## (Assets.CHAMPION_DREAD) if there is one.
var dread := false
var _own_model := false
var _zeal := 0.0
var _zealot := false
var _cloth_material := StandardMaterial3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _skin_material := StandardMaterial3D.new()
## The face's own material on a model that paints it apart from the body
## ("Raised brow and cheek pigment"), tinted along with the skin.
var _face_material: StandardMaterial3D
## The artist's skin texture already holds the skin tone, so tints are
## applied relative to SKIN instead of over it.
var _painted_skin := false
var _carry: Dictionary = {}  # kind -> Node3D
var _ring: MeshInstance3D
var _phase := 0.0
var _time := 0.0
var _custom: Node3D
var _anim: AnimationPlayer
## Level of detail (the LOD pass): far from the camera the clips are
## stepped every _anim_stride frames (the skeleton is what costs) and the
## body casts no shadow. Checked now and then, not every frame.
var _lod_check := 0.0
var _anim_stride := 1
var _anim_frame := 0
var _anim_owed := 0.0
var _job := Jobs.Job.NONE
var _job_color := Color.WHITE
var _flinch := 0.0
var _sick := false
var _undead := false
var _cough := 0.0
var _cough_pose := 0.0
var _striking := 0.0
var _strike_clip: StringName = &"strike"
## Fighting (the combat pass), laid over whatever clip plays: a blow's
## wind-up and lunge, a hit knocking them back, a dodge to one side, the
## guard they hold between blows, and the dead toppling over.
var _swing := 0.0
var _swing_power := 1.0
var _swing_side := 1.0
var _recoil := 0.0
var _recoil_wait := 0.0
var _recoil_dir := Vector3.BACK
var _recoil_power := 1.0
var _dodge := 0.0
var _dodge_wait := 0.0
var _dodge_side := 1.0
var _guard := 0.0
var _guard_blend := 0.0
var _fall := 0.0
var _combat_moved := false
var _bleached := false
var _woman := false
## The head wrap: the model's own `head_wrap` mesh if it has one, or one
## made here.
var _wrap: Node3D
var _wrap_material := StandardMaterial3D.new()
var _spear: MeshInstance3D
## A hunter's light throwing spear (roadmap 80): the model's own
## `throwing_spear`, or one made here.
var _hunt_spear: Node3D
## What a soldier carries instead of the spear: a bow or a torch, the
## model's own `bow` or `torch` mesh if it has one, or one made here.
var _weapon := Jobs.Arms.SPEAR
var _bow: Node3D
var _torch: Node3D
var _armed := false
var _elder := false
## An elder's walking staff.
var _staff: MeshInstance3D
## Something else is in the right hand (a prophet's staff): the elder's
## staff stays hidden.
var _hand_taken := false
var _work_tools: Dictionary[StringName, Node3D] = {}
## A shade of the soul host: drawn with the spectre shader, hovering.
var _spectral := false
var _spectre_material: ShaderMaterial
var _flare := 0.0
## Hope: a glimmer of the good god's gold about the hopeful (design, "Hope").
var _hope := 0.0
var _hope_glow: Node3D
var _dread_aura: Node3D
const HOPE_GLOW_ON := 0.65
const HOPE_GLOW_OFF := 0.55

static var _ring_material: StandardMaterial3D
static var _carry_meshes: Dictionary = {}
static var _carry_materials: Dictionary = {}


func _ready() -> void:
	_phase = randf() * TAU
	var own: Node3D = null
	if champion:
		own = Assets.instance_or_null(Assets.CHAMPION_DREAD) if dread else null
		if own == null:
			own = Assets.instance_or_null(Assets.CHAMPION)
	_own_model = own != null
	_custom = own if own else Assets.instance_or_null(Assets.VILLAGER)
	if _custom:
		add_child(_custom)
		_rig = _custom
		_anim = _custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_spear = _custom.find_child("spear", true, false) as MeshInstance3D
		_hunt_spear = _custom.find_child("throwing_spear", true, false) as Node3D
		if _hunt_spear:
			_hunt_spear.visible = _job == Jobs.Job.HUNTER
		_staff = _custom.find_child("staff", true, false) as MeshInstance3D
		if _staff:
			_staff.visible = _elder and not _hand_taken
		_bind_custom_materials()
		_bind_head_wrap()
		_bow = _custom.find_child("bow", true, false) as Node3D
		_torch = _custom.find_child("torch", true, false) as Node3D
		_show_spear(false)
		_bind_work_tool(&"beat", "FireSack")
		_bind_work_tool(&"dig", "GraveSpade")
		var paint := _custom.find_child("zealot_paint", true, false) as Node3D
		if paint:
			paint.visible = _zealot
		# The artist's irons stay hidden until someone is put in chains.
		_shackles = _custom.find_child("shackles", true, false) as Node3D
		if _shackles:
			_shackles.visible = _shackled
	else:
		_build_placeholder()
	if champion and own == null:
		_dress_champion()
	_build_carry_items()
	_build_ring()
	_show_hunt_spear(_job == Jobs.Job.HUNTER)


## Which arms a soldier carries (Jobs.Arms); shown with the job.
func set_arms(arms: Jobs.Arms) -> void:
	_weapon = arms
	_show_spear(_armed)


## [param clip] if the model has it, else [param fallback].
func clip_or(clip: StringName, fallback: StringName) -> StringName:
	return clip if _anim and _anim.has_animation(clip) else fallback


## Cupped hands to the mouth, calling across the village (WI-83 `call`):
## nothing without the clip.
func call_out() -> void:
	if _anim and _anim.has_animation(&"call"):
		strike(&"call")


func set_job(job: Jobs.Job) -> void:
	_job = job
	_job_color = JOB_COLORS.get(job, JOB_COLORS[Jobs.Job.NONE])
	_apply_tunic()
	_show_spear(job == Jobs.Job.SOLDIER)
	_show_hunt_spear(job == Jobs.Job.HUNTER)


## A hunter carries a light throwing spear in the right hand.
func _show_hunt_spear(on: bool) -> void:
	if on and _hunt_spear == null and _rig:
		var spear := MeshInstance3D.new()
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.018
		shaft.bottom_radius = 0.022
		shaft.height = 1.6
		spear.mesh = shaft
		spear.material_override = _flat(Color(0.40, 0.29, 0.18))
		spear.position = Vector3(0.36, 1.0, -0.05)
		spear.rotation.x = -0.15
		var tip := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.04
		cone.height = 0.2
		tip.mesh = cone
		tip.position.y = 0.9
		tip.material_override = _flat(Color(0.30, 0.28, 0.26))
		spear.add_child(tip)
		_rig.add_child(spear)
		_hunt_spear = spear
	if _hunt_spear:
		_hunt_spear.visible = on


## Soldiers carry their arms at their side: a tall spear upright, a bow,
## or a burning torch.
func _show_spear(on: bool) -> void:
	_armed = on
	if on and _weapon == Jobs.Arms.BOW and _bow == null:
		_bow = _custom.find_child("bow", true, false) as Node3D if _custom else null
		if _bow == null:
			_bow = _make_bow()
			_rig.add_child(_bow)
	if on and _weapon == Jobs.Arms.TORCH and _torch == null:
		_torch = _custom.find_child("torch", true, false) as Node3D if _custom else null
		if _torch == null:
			_torch = _make_torch()
			_rig.add_child(_torch)
	if _bow:
		_bow.visible = on and _weapon == Jobs.Arms.BOW
	if _torch:
		_torch.visible = on and _weapon == Jobs.Arms.TORCH
	on = on and _weapon == Jobs.Arms.SPEAR
	if _custom:
		if _spear:
			_spear.visible = on
		return
	if on and _spear == null:
		_spear = MeshInstance3D.new()
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.025
		shaft.bottom_radius = 0.03
		shaft.height = 2.4
		_spear.mesh = shaft
		_spear.position = Vector3(0.38, 1.15, -0.05)
		_spear.material_override = _flat(Color(0.30, 0.22, 0.15))
		var tip := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.06
		cone.height = 0.3
		tip.mesh = cone
		tip.position.y = 1.35
		tip.material_override = _flat(Color(0.75, 0.74, 0.70))
		_spear.add_child(tip)
		_rig.add_child(_spear)
	if _spear:
		_spear.visible = on


## A placeholder bow held upright at the side: a tall arc of dark wood with
## a pale string.
func _make_bow() -> Node3D:
	var bow := Node3D.new()
	bow.name = "bow"
	bow.position = Vector3(0.42, 1.15, -0.05)
	var wood := _flat(Color(0.26, 0.17, 0.10))
	var arc := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.78
	torus.rings = 12
	arc.mesh = torus
	arc.material_override = wood
	# Half a ring, standing in the Y-Z plane, bulging forward.
	arc.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	arc.scale = Vector3(1.0, 0.45, 1.0)
	arc.position.z = 0.25
	bow.add_child(arc)
	var string := MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.008
	line.bottom_radius = 0.008
	line.height = 1.5
	string.mesh = line
	string.material_override = _flat(Color(0.85, 0.80, 0.68))
	string.position.z = -0.08
	bow.add_child(string)
	# A quiver on the back.
	var quiver := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.09
	tube.bottom_radius = 0.07
	tube.height = 0.6
	quiver.mesh = tube
	quiver.material_override = _flat(Color(0.45, 0.30, 0.18))
	quiver.position = Vector3(-0.55, 0.35, 0.25)
	quiver.rotation_degrees.z = -20.0
	bow.add_child(quiver)
	return bow


## A placeholder torch: a stick with a flame on top.
func _make_torch() -> Node3D:
	var torch := Node3D.new()
	torch.name = "torch"
	torch.position = Vector3(0.4, 1.0, -0.15)
	var stick := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.05
	shaft.bottom_radius = 0.035
	shaft.height = 0.9
	stick.mesh = shaft
	stick.material_override = _flat(Color(0.22, 0.15, 0.10))
	torch.add_child(stick)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.22
	cone.height = 0.7  # Large, to read from the god's camera.
	flame.mesh = cone
	var fire := StandardMaterial3D.new()
	fire.albedo_color = Color(1.0, 0.55, 0.15)
	fire.emission_enabled = true
	fire.emission = Color(1.0, 0.5, 0.1)
	fire.emission_energy_multiplier = 2.5
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fire
	flame.position.y = 0.75
	flame.name = "flame"
	torch.add_child(flame)
	return torch


func _bind_work_tool(clip: StringName, node_name: String) -> void:
	var tool := _custom.find_child(node_name, true, false) as Node3D
	if tool:
		tool.hide()
		_work_tools[clip] = tool


## Fear hunches them; despair drains the colour from their clothes
## and, once broken, they slump.
func set_mood(new_fear: float, new_despair: float, is_broken: bool) -> void:
	fear = new_fear
	broken = is_broken
	if absf(new_despair - despair) > 0.02:
		despair = new_despair
		_apply_tunic()


## Hope: a glimmer of gold about them while it is high; it goes out as
## their hope falls (or they die, or rise again as something worse).
## A dread champion's look: the champion's, undead, wreathed in cold green
## wisps (WI-87).
func set_dread(on: bool) -> void:
	if on and _dread_aura == null:
		_dread_aura = Effects.dread_aura()
		_dread_aura.position.y = 1.0
		add_child(_dread_aura)
	elif not on and _dread_aura != null:
		if is_instance_valid(_dread_aura):
			Effects.stop_looping(_dread_aura, 1.0)
		_dread_aura = null


## Whether the dread champion's wisps are on (for tests).
func has_dread_aura() -> bool:
	return _dread_aura != null and is_instance_valid(_dread_aura)


func set_hope(value: float) -> void:
	_hope = value
	var lit := pose != Pose.DEAD and not _undead and not _spectral \
		and (value >= HOPE_GLOW_ON or (_hope_glow != null and value >= HOPE_GLOW_OFF))
	if lit and _hope_glow == null and is_inside_tree():
		_hope_glow = Effects.hope_glow()
		_hope_glow.position.y = 1.1
		add_child(_hope_glow)
	elif not lit and _hope_glow != null:
		if is_instance_valid(_hope_glow):
			Effects.stop_looping(_hope_glow, 1.2)
		_hope_glow = null


## How far despair bows their head as they go about (none below half).
## How far fear hunches them: shoulders in and head down, held steady
## rather than shaken (a fast side-to-side tremble read as a glitch).
func _cringe() -> float:
	if working or walking or sleeping or _undead or _spectral:
		return 0.0
	return 0.14 * smoothstep(0.55, 1.0, fear)


func _slump() -> float:
	if working or broken or sleeping or _undead or _spectral:
		return 0.0
	return 0.24 * smoothstep(0.5, 0.9, despair)


## A start of fright: a quick duck.
## Curled up asleep on the ground (sleeping rough by the store).
func set_sleeping(on: bool) -> void:
	sleeping = on


func flinch() -> void:
	_flinch = 0.8 if _anim and _anim.has_animation("startled") else 0.5


## How long a blow takes, wind-up to recovery; how far into it the blow
## lands (where the one struck reacts); how long a hit, a dodge and a
## death's fall take; and how long the guard lasts unless renewed.
const SWING_TIME := 0.55
const BLOW_LANDS := 0.25
const RECOIL_TIME := 0.45
const DODGE_TIME := 0.42
const FALL_TIME := 0.5
const GUARD_HOLD := 0.4


## A blow swung in earnest at a foe ahead: the clip (a model's alternate
## `strike_2` every other blow, where it has one), and over it a wind-up,
## a lunge and a recovery, from forehand and backhand by turns.
## [param power] is 1 for a soldier, more for a champion.
func swing(clip: StringName = &"strike", power := 1.0) -> void:
	_swing_side = -_swing_side
	if clip == &"strike" and _swing_side < 0.0 and _anim and _anim.has_animation(&"strike_2"):
		clip = &"strike_2"
	strike(clip)
	_swing = SWING_TIME
	_swing_power = power


## Held in a fight: on guard between blows, leaning in and weaving.
## Renewed every tick they fight; it lapses on its own.
func engage() -> void:
	_guard = GUARD_HOLD


func is_engaged() -> bool:
	return _guard > 0.0


## Struck by a blow from [param from] (a point in the world) that didn't
## kill: knocked back away from it, a shudder, a spray of grit. It plays
## when the blow lands, [param wait] seconds on (a lunge's peak).
func hit(from: Vector3, power := 1.0, wait := BLOW_LANDS) -> void:
	if pose != Pose.NORMAL:
		return
	_recoil_dir = _away_from(from)
	_recoil_power = power
	_recoil_wait = wait
	_recoil = RECOIL_TIME + wait
	_dodge = 0.0


## A blow from [param from] that missed: a ducking sidestep, to whichever
## side, as it lands.
func dodge(_from: Vector3, wait := BLOW_LANDS) -> void:
	if pose != Pose.NORMAL:
		return
	_dodge_side = 1.0 if randf() < 0.5 else -1.0
	_dodge_wait = wait
	_dodge = DODGE_TIME + wait
	_recoil = 0.0


## A blow that didn't kill: taken or dodged, about even.
func parry(from: Vector3, power := 1.0) -> void:
	if randf() < 0.5:
		dodge(from)
	else:
		hit(from, power)


## The body toppling over as it dies, instead of lying down at once: the
## villager's own body is laid flat by then, so this tips the look back
## upright and lets it fall, faster and faster, onto its back.
func fall() -> void:
	_fall = FALL_TIME
	rotation.x = -PI * 0.5


## Which way, in this model's own frame, is away from [param from].
func _away_from(from: Vector3) -> Vector3:
	if not is_inside_tree():
		return Vector3.BACK
	var local := to_local(from)
	local.y = 0.0
	if local.length() < 0.01:
		return Vector3.BACK
	return -local.normalized()


## The fighting moves this frame, as an offset and a turn for the body
## (the custom model's root or the placeholder's rig).
func _combat_offset(delta: float) -> Array:
	var at := Vector3.ZERO
	var turn := Vector3.ZERO
	_guard = maxf(_guard - delta, 0.0)
	_guard_blend = move_toward(_guard_blend, 1.0 if _guard > 0.0 else 0.0, delta * 5.0)
	if _guard_blend > 0.0:
		var g := _guard_blend
		turn.x -= 0.12 * g  # Leaning in.
		at.x += sin(_time * 2.6 + _phase) * 0.07 * g  # Weaving.
		turn.y += sin(_time * 1.7 + _phase) * 0.1 * g
		at.y += absf(sin(_time * 5.2 + _phase)) * 0.03 * g  # Up on the toes.
	if _swing > 0.0:
		_swing = maxf(_swing - delta, 0.0)
		var t := 1.0 - _swing / SWING_TIME
		var lean: float
		var reach: float
		var twist: float
		if t < 0.3:  # The wind-up: back and round.
			var w := smoothstep(0.0, 0.3, t)
			lean = 0.2 * w
			reach = 0.12 * w
			twist = 0.35 * w
		elif t < 0.5:  # The lunge.
			var l := smoothstep(0.3, 0.5, t)
			lean = lerpf(0.2, -0.3, l)
			reach = lerpf(0.12, -0.4, l)
			twist = lerpf(0.35, -0.25, l)
		else:  # Back to guard.
			var r := smoothstep(0.5, 1.0, t)
			lean = lerpf(-0.3, 0.0, r)
			reach = lerpf(-0.4, 0.0, r)
			twist = lerpf(-0.25, 0.0, r)
		turn.x += lean * _swing_power
		at.z += reach * _swing_power
		turn.y += twist * _swing_side * _swing_power
	if _recoil > 0.0:
		_recoil = maxf(_recoil - delta, 0.0)
		if _recoil_wait > 0.0:
			_recoil_wait = maxf(_recoil_wait - delta, 0.0)
			if _recoil_wait == 0.0:
				_spray()
		elif _recoil > 0.0:
			var t := 1.0 - _recoil / RECOIL_TIME
			var e := t / 0.15 if t < 0.15 else 1.0 - smoothstep(0.15, 1.0, t)
			e *= _recoil_power
			at += _recoil_dir * 0.3 * e
			if not (_anim and _anim.has_animation("hit")):  # A clip rocks them itself.
				turn.x += _recoil_dir.z * 0.35 * e  # Rocked back away from it.
				turn.z -= _recoil_dir.x * 0.35 * e
				turn.y += sin(t * 40.0) * 0.08 * e  # A shudder.
	if _dodge > 0.0:
		_dodge = maxf(_dodge - delta, 0.0)
		if _dodge_wait > 0.0:
			_dodge_wait = maxf(_dodge_wait - delta, 0.0)
		elif _dodge > 0.0:
			var e := sin(PI * (1.0 - _dodge / DODGE_TIME))
			at.x += _dodge_side * 0.5 * e
			at.z += 0.15 * e
			if not (_anim and _anim.has_animation("dodge")):  # A clip ducks itself.
				at.y -= 0.15 * e  # Ducking under it.
				turn.z -= _dodge_side * 0.25 * e
	return [at, turn]


## A spray of grit and dust where a blow lands.
func _spray() -> void:
	if _anim_stride > 2 or not is_inside_tree():
		return  # Too far off to see.
	var world := get_parent().get_parent() if get_parent() else null
	if world:
		Effects.blow(world, global_position + Vector3.UP * 1.2 * scale.y, (global_basis * _recoil_dir).normalized())


func _apply_tunic() -> void:
	if pose == Pose.DEAD:
		return
	var grey := Color(_job_color.get_luminance(), _job_color.get_luminance(), _job_color.get_luminance())
	_body_material.albedo_color = _job_color.lerp(grey, despair * 0.7)
	if _zeal > 0.5:
		_body_material.albedo_color = _body_material.albedo_color.lerp(ZEALOT_TUNIC, (_zeal - 0.5) * 1.3)
	_body_material.emission_enabled = _zealot and not _undead
	if _zealot:
		_body_material.emission = Color(0.95, 0.2, 0.3)
		_body_material.emission_energy_multiplier = 0.35
	if champion:
		_body_material.albedo_color = CHAMPION_TUNIC
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.95, 0.2, 0.3)
		_body_material.emission_energy_multiplier = 0.2
	if _bleached:
		_body_material.albedo_color = _body_material.albedo_color.lerp(BLEACHED, 0.6)
	if _undead:
		_body_material.albedo_color = _job_color.darkened(0.45)


## Something else held in the right hand hides the elder's staff.
func set_hand_taken(on: bool) -> void:
	_hand_taken = on
	if _staff:
		_staff.visible = _elder and not on


## Old: a stoop, faded cloth, a staff and slower movements.
func set_elder(on: bool) -> void:
	if on == _elder:
		return
	_elder = on
	if on and _staff == null:
		_staff = MeshInstance3D.new()
		var pole := CylinderMesh.new()
		pole.top_radius = 0.03
		pole.bottom_radius = 0.04
		pole.height = 1.6
		pole.radial_segments = 5
		_staff.mesh = pole
		_staff.material_override = _flat(Color(0.42, 0.30, 0.18))
		_staff.position = Vector3(0.38, 0.8, -0.15)
		_staff.rotation.x = -0.12
		add_child(_staff)
	if _staff:
		_staff.visible = on and not _hand_taken
	if _anim:
		_anim.speed_scale = 0.75 if on else 1.0
	if pose != Pose.DEAD and not _undead:
		_set_cloth(CLOTH.lerp(Color(0.74, 0.71, 0.66), 0.45) if on else CLOTH)


## Devotion (roadmap 56): the devout's tunic darkens towards dried blood,
## and a zealot's smoulders the god's red.
func set_zeal(value: float, is_zealot: bool) -> void:
	if absf(value - _zeal) < 0.02 and is_zealot == _zealot:
		return
	_zeal = value
	_zealot = is_zealot
	_apply_tunic()
	# The artist's body paint, if the model has it (WI-65).
	if _custom:
		var paint := _custom.find_child("zealot_paint", true, false) as Node3D
		if paint:
			paint.visible = is_zealot


func is_zealot_look() -> bool:
	return _zealot


## A Bloodlust frenzy: the cloth glows the god's red.
func set_frenzy(on: bool) -> void:
	_cloth_material.emission_enabled = on
	if on:
		_cloth_material.emission = Color(0.95, 0.2, 0.3)
		_cloth_material.emission_energy_multiplier = 0.8
	if _anim:
		_anim.speed_scale = 1.4 if on else (0.75 if _elder else 1.0)


## A grown woman wears a tall head wrap.
func set_woman(on: bool) -> void:
	_woman = on
	if on and _wrap == null:
		_wrap = _make_wrap()
	if _wrap:
		_wrap.visible = on
	_apply_wrap()


func _bind_head_wrap() -> void:
	var authored := _custom.find_child("head_wrap", true, false) as MeshInstance3D
	if authored == null:
		return
	var material := authored.get_active_material(0) as StandardMaterial3D
	if material:
		_wrap_material = material.duplicate() as StandardMaterial3D
	authored.material_override = _wrap_material
	_wrap = authored
	_wrap.visible = _woman
	_apply_wrap()


func _apply_wrap() -> void:
	if pose == Pose.DEAD:
		return
	var color := HEAD_WRAP
	if _bleached:
		color = color.lerp(BLEACHED, 0.75)
	if _undead:
		color = color.darkened(0.5)
	_wrap_material.albedo_color = color


## Placeholder cloth wrap, following the head bone when there is one.
func _make_wrap() -> Node3D:
	_wrap_material.roughness = 0.95
	var wrap := Node3D.new()
	for k: int in 2:
		var piece := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.2 - k * 0.04
		mesh.height = 0.26 - k * 0.04
		mesh.radial_segments = 10
		mesh.rings = 5
		piece.mesh = mesh
		piece.position = Vector3(0.0, k * 0.13, 0.02 + k * 0.03)
		piece.material_override = _wrap_material
		wrap.add_child(piece)
	# On the crown, leaning back a little (model space, facing -Z).
	var crown := Transform3D(Basis.from_euler(Vector3(0.25, 0.0, 0.0)), Vector3(0.0, 1.86, 0.03))
	var skeleton: Skeleton3D = null
	if _custom:
		for node in _custom.find_children("*", "Skeleton3D", true, false):
			skeleton = node as Skeleton3D
	var head := skeleton.find_bone("Head") if skeleton else -1
	if head >= 0:
		# Follow the head bone, placed so that it sits on the crown at rest.
		var attach := BoneAttachment3D.new()
		attach.bone_name = "Head"
		skeleton.add_child(attach)
		var skeleton_in_model := _custom.global_transform.affine_inverse() * skeleton.global_transform
		wrap.transform = skeleton.get_bone_global_rest(head).affine_inverse() * skeleton_in_model.affine_inverse() * crown
		attach.add_child(wrap)
		return wrap
	wrap.transform = crown
	_rig.add_child(wrap)
	return wrap


## The champion's look when there is no model of his own: the villager
## grown a size, the cloth gone blood-black, a crown of goat horns and red
## quills on his head and a dark pelt over his shoulders.
func _dress_champion() -> void:
	_rig.scale = Vector3.ONE * CHAMPION_SCALE
	_set_cloth(CLOTH.darkened(0.55))
	var horn := StandardMaterial3D.new()
	horn.albedo_color = Color(0.86, 0.80, 0.66)
	horn.roughness = 0.6
	var quill := StandardMaterial3D.new()
	quill.albedo_color = Color(0.95, 0.20, 0.30)
	quill.emission_enabled = true
	quill.emission = Color(0.95, 0.2, 0.3)
	quill.emission_energy_multiplier = 0.4
	var pelt := StandardMaterial3D.new()
	pelt.albedo_color = Color(0.24, 0.16, 0.10)
	pelt.roughness = 1.0
	var crown := Node3D.new()
	crown.name = "champion_crown"
	for side: float in [-1.0, 1.0]:
		var h := MeshInstance3D.new()
		h.mesh = _cylinder(0.012, 0.06, 0.42)
		h.material_override = horn
		h.position = Vector3(0.12 * side, 0.14, 0.02)
		h.rotation = Vector3(0.35, 0.0, -0.75 * side)
		crown.add_child(h)
	for k: int in 5:
		var q := MeshInstance3D.new()
		q.mesh = _cylinder(0.008, 0.02, 0.36)
		q.material_override = quill
		q.position = Vector3((k - 2) * 0.05, 0.2, 0.08)
		q.rotation = Vector3(0.45, 0.0, (k - 2) * 0.15)
		crown.add_child(q)
	_attach_to_bone(crown, "Head", Transform3D(Basis.IDENTITY, Vector3(0.0, 1.8, 0.0)))
	var mantle := Node3D.new()
	mantle.name = "champion_pelt"
	# A beast's hide: a rounded cap over the shoulders, the rest hanging
	# down his back in a ragged tongue, two forepaws over his chest.
	var cap := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.26
	sphere.height = 0.52
	sphere.radial_segments = 12
	sphere.rings = 6
	cap.mesh = sphere
	cap.material_override = pelt
	cap.scale = Vector3(1.05, 0.38, 0.78)
	mantle.add_child(cap)
	var back := MeshInstance3D.new()
	var tongue := PrismMesh.new()
	tongue.size = Vector3(0.46, 0.62, 0.05)
	tongue.left_to_right = 0.5
	back.mesh = tongue
	back.material_override = pelt
	back.position = Vector3(0.0, -0.3, 0.17)
	back.rotation = Vector3(PI - 0.12, 0.0, 0.0)  # Point down, hanging off the shoulders.
	mantle.add_child(back)
	for side: float in [-1.0, 1.0]:
		var paw := MeshInstance3D.new()
		paw.mesh = _cylinder(0.035, 0.05, 0.26)
		paw.material_override = pelt
		paw.position = Vector3(0.09 * side, -0.12, -0.16)
		paw.rotation = Vector3(0.25, 0.0, 0.3 * side)
		mantle.add_child(paw)
		var claws := MeshInstance3D.new()
		claws.mesh = _cylinder(0.005, 0.03, 0.06)
		claws.material_override = horn
		claws.position = Vector3(0.12 * side, -0.26, -0.19)
		mantle.add_child(claws)
	_attach_to_bone(mantle, "Spine", Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.04)))


## Hangs [param node] on the custom rig's [param bone], placed so that it
## sits at [param at_rest] (model space) in the rest pose; on the
## placeholder, straight on the rig at [param at_rest].
func _attach_to_bone(node: Node3D, bone: String, at_rest: Transform3D) -> void:
	var skeleton: Skeleton3D = null
	if _custom:
		for found in _custom.find_children("*", "Skeleton3D", true, false):
			skeleton = found as Skeleton3D
	var index := skeleton.find_bone(bone) if skeleton else -1
	if index >= 0:
		var attach := BoneAttachment3D.new()
		attach.bone_name = bone
		skeleton.add_child(attach)
		var skeleton_in_model := _custom.global_transform.affine_inverse() * skeleton.global_transform
		node.transform = skeleton.get_bone_global_rest(index).affine_inverse() * skeleton_in_model.affine_inverse() * at_rest
		attach.add_child(node)
		return
	node.transform = at_rest
	_rig.add_child(node)


## Whether this model is dressed as a champion (for tests).
func is_champion_look() -> bool:
	return champion and (_own_model or _rig.scale.x > 1.01)


## A good god's follower: bleached cloth. Off again once converted.
func set_bleached(on: bool) -> void:
	if on == _bleached or pose == Pose.DEAD:
		return
	_bleached = on
	if not _undead:
		_set_cloth(BLEACHED if on else CLOTH)
	_apply_tunic()
	_apply_wrap()


## Sick with the plague: a sallow cast to the skin, and a cough now and then.
func set_sick(on: bool) -> void:
	_sick = on
	if not on:
		_cough_pose = 0.0
	if not _undead and pose != Pose.DEAD:
		_tint_skin(SKIN.lerp(SICK_TINT, 0.5) if on else SKIN)


## A shade of the soul host: every mesh drawn with the spectre shader
## (see-through, glowing, flickering), no shadow, hovering a little above
## the ground, trailing a cold mist.
func set_spectral() -> void:
	_spectral = true
	_sick = false
	_cough_pose = 0.0
	_spectre_material = ShaderMaterial.new()
	_spectre_material.shader = load("res://shaders/spectre.gdshader")
	var noise := Assets.texture_or_null(Assets.SPECTRE_NOISE)
	if noise:
		_spectre_material.set_shader_parameter("has_noise", true)
		_spectre_material.set_shader_parameter("noise", noise)
	for instance: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if instance == _ring:
			continue
		instance.material_override = _spectre_material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spectral_wrap_off()
	var mist := Effects.spectre_mist()
	mist.name = "SpectreMist"
	add_child(mist)
	set_carry("")


func _spectral_wrap_off() -> void:
	_woman = false
	if _wrap:
		_wrap.visible = false


## A shade coming apart: [param amount] from 1 (whole) to 0 (gone).
func set_fade(amount: float) -> void:
	if _spectre_material:
		_spectre_material.set_shader_parameter("fade", clampf(amount, 0.0, 1.0))


## A blow that a shade shrugs off: it flares and flickers.
func flare() -> void:
	_flare = 1.0
	_flinch = 0.3


## Risen from the dead: grey-green skin, mouldering cloth, arms out in
## front, a stiff shamble.
func set_undead() -> void:
	_undead = true
	_sick = false
	_cough_pose = 0.0
	pose = Pose.NORMAL
	# Down off the gibbet: no longer held still in the dangle.
	_hanging = false
	if _custom:
		_custom.rotation = Vector3.ZERO
		_custom.position = Vector3.ZERO
	if _anim:
		_anim.speed_scale = 0.75 if _elder else 1.0
	_tint_skin(UNDEAD_SKIN)
	_set_cloth(CLOTH.darkened(0.45))
	_apply_tunic()
	_apply_wrap()
	set_carry("")


## What is held overhead now ("" for nothing).
func carry_kind() -> String:
	return _carrying_kind


## How big the hunter's kill is (0.5 for a rabbit, 1.2 for a seal).
func set_carcass_size(size: float) -> void:
	var item: Node3D = _carry.get("carcass")
	if item:
		item.scale = Vector3.ONE * size


func set_carry(kind: String) -> void:
	_carrying_kind = kind
	for k: String in _carry:
		_carry[k].visible = (k == kind)
	# Arms up to hold the load overhead, or down at their sides (out in
	# front, for the undead).
	for k: int in _arms.size():
		_arms[k].rotation.z = (PI * 0.9 if kind != "" else 0.12) * (1.0 if k == 0 else -1.0)
		_arms[k].rotation.x = -1.3 if _undead and kind == "" else 0.0


func set_selected(on: bool) -> void:
	if _ring:
		_ring.visible = on


## Burnt black (by fire or lightning). Call after set_dead.
func set_charred() -> void:
	var soot := Color(0.07, 0.06, 0.06)
	_body_material.albedo_color = soot
	_set_cloth(soot)
	_tint_skin(soot)
	_wrap_material.albedo_color = soot


## In chains (the prison): the artist's `shackles` mesh, or a placeholder
## of wrist irons and a dragging chain. In the yard they mope, or break
## stones with the `labour` clip while the jailer watches (WI-69).
func set_shackled(on: bool) -> void:
	if on == _shackled:
		return
	_shackled = on
	if _shackles == null and on:
		if _custom:
			_shackles = _custom.find_child("shackles", true, false) as Node3D
		if _shackles == null:
			_shackles = _make_shackles()
			add_child(_shackles)
	if _shackles:
		_shackles.visible = on


func is_shackled() -> bool:
	return _shackled


static func _make_shackles() -> Node3D:
	var root := Node3D.new()
	root.name = "shackles"
	var iron := VillageStyle.material(Color(0.12, 0.11, 0.11))
	var irons := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.38, 0.09, 0.12)
	irons.mesh = bar
	irons.material_override = iron
	irons.position = Vector3(0.0, 0.92, -0.22)
	root.add_child(irons)
	var chain := MeshInstance3D.new()
	var links := BoxMesh.new()
	links.size = Vector3(0.05, 0.05, 0.9)
	chain.mesh = links
	chain.material_override = iron
	chain.position = Vector3(0.0, 0.5, 0.0)
	chain.rotation.x = 1.0
	root.add_child(chain)
	return root


## Dead and hanging from a gibbet: upright, limp, head dropped.
func set_hanging() -> void:
	_hanging = true
	if _custom:
		_custom.rotation.x = 0.0
		_custom.position.z = 0.0
	if _anim and _anim.has_animation("held"):
		_anim.play("held")
		_anim.seek(0.35, true)
		_anim.speed_scale = 0.0


func set_dead() -> void:
	pose = Pose.DEAD
	_body_material.albedo_color = _body_material.albedo_color.lerp(DEAD_TINT, 0.7)
	_set_cloth(CLOTH.lerp(DEAD_TINT, 0.5))
	_tint_skin(SKIN.lerp(DEAD_TINT, 0.35))
	_wrap_material.albedo_color = _wrap_material.albedo_color.lerp(DEAD_TINT, 0.5)
	if _anim and _anim.has_animation("dead"):
		# The preview clip lies flat. The physics body already topples in play.
		_custom.rotation.x = -PI * 0.5
		_custom.position.z = 0.165
	_show_spear(false)
	set_carry("")
	set_selected(false)
	set_dread(false)  # The binding is broken with it.


## Play the optional soldier clip at the point the simulation strikes;
## [param clip] names another (a zealot's `cuff`) where the model has it.
func strike(clip: StringName = &"strike") -> void:
	if _anim == null:
		return
	if not _anim.has_animation(clip):
		clip = &"strike"
	if _anim.has_animation(clip):
		_strike_clip = clip
		_striking = _anim.get_animation(clip).length
		_anim.play(clip)
		_anim.seek(0.0, true)


func _bind_custom_materials() -> void:
	var overrides := {}
	for instance: MeshInstance3D in _custom.find_children("*", "MeshInstance3D", true, false):
		for index: int in instance.get_surface_override_material_count():
			var material := instance.mesh.surface_get_material(index) as StandardMaterial3D
			if material == null or material.resource_name not in ["JobAccent", "skin", "cloth", FACE]:
				continue
			if not overrides.has(material.resource_name):
				overrides[material.resource_name] = material.duplicate()
			instance.set_surface_override_material(index, overrides[material.resource_name])
	_body_material = overrides.get("JobAccent", _body_material)
	_skin_material = overrides.get("skin", _skin_material)
	_face_material = overrides.get(FACE)
	_cloth_material = overrides.get("cloth", _cloth_material)
	# A pale factor over a texture means the tone is painted in.
	_painted_skin = _skin_material.albedo_texture != null and _skin_material.albedo_color.get_luminance() > 0.5
	_tint_skin(SKIN)
	_set_cloth(CLOTH)


## Sets the cloth's colour: as given on plain cloth; over painted cloth, as
## a shift from CLOTH on a lighter base (PAINTED_CLOTH), so the undyed
## weave keeps its own pale colour and reads against the red earth from
## the god's height (the WI-56 review), while the bleached, the sick, the
## dead and the undead still show.
func _set_cloth(color: Color) -> void:
	if _cloth_material == null:
		return
	if _cloth_material.albedo_texture == null:
		_cloth_material.albedo_color = color
		return
	_cloth_material.albedo_color = Color(
		minf(color.r / CLOTH.r * PAINTED_CLOTH.r, 1.0),
		minf(color.g / CLOTH.g * PAINTED_CLOTH.g, 1.0),
		minf(color.b / CLOTH.b * PAINTED_CLOTH.b, 1.0))


## Sets the skin's colour: as given on a plain skin, or as a shift from
## SKIN over a painted one, so the sick, the dead and the undead still show.
func _tint_skin(color: Color) -> void:
	var tint := color
	if _painted_skin:
		tint = Color(minf(color.r / SKIN.r, 3.0), minf(color.g / SKIN.g, 3.0), minf(color.b / SKIN.b, 3.0))
	_skin_material.albedo_color = tint
	if _face_material:
		_face_material.albedo_color = tint


## How often the clips move, by how far the camera is (Balance.LOD_NEAR,
## LOD_FAR): every frame close up, then every VILLAGER_ANIM_STRIDE frames,
## then twice that. Far away the body casts no shadow.
func _update_lod() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var stride := 1
	if camera and Lod.enabled:
		var d := camera.global_position.distance_to(global_position)
		if d > Balance.LOD_FAR:
			stride = Balance.VILLAGER_ANIM_STRIDE * 2
		elif d > Balance.LOD_NEAR:
			stride = Balance.VILLAGER_ANIM_STRIDE
	if stride == _anim_stride:
		return
	var shadows := stride == 1
	if (_anim_stride == 1) != shadows and _custom:
		for node in _custom.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anim_stride = stride
	if _anim:
		if stride == 1:
			if _anim_owed > 0.0:
				_anim.advance(_anim_owed)
			_anim_owed = 0.0
			_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		else:
			_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			_anim_frame = randi() % stride  # Spread the stepped villagers over the frames.


## Moves a stepped clip on by the time it is owed, on its frame.
func _step_animation(delta: float) -> void:
	if _anim_stride <= 1:
		return
	_anim_owed += delta
	_anim_frame += 1
	if _anim_frame % _anim_stride == 0:
		_anim.advance(_anim_owed)
		_anim_owed = 0.0


func _process(delta: float) -> void:
	_time += delta
	_lod_check -= delta
	if _lod_check <= 0.0:
		_lod_check = Balance.VILLAGER_LOD_CHECK * randf_range(0.8, 1.2)
		_update_lod()
	_show_drum(leisure == &"drum" and pose == Pose.NORMAL)
	if _hope_glow != null and pose == Pose.DEAD:
		set_hope(0.0)
	_flinch = maxf(_flinch - delta, 0.0)
	if _spectral:
		# Not quite touching the ground.
		position.y = Balance.SPECTRE_HOVER + sin(_time * 2.2 + _phase) * 0.12
		if _flare > 0.0:
			_flare = maxf(_flare - delta * 2.5, 0.0)
			_spectre_material.set_shader_parameter("flare", _flare)
	_cough_pose = maxf(_cough_pose - delta, 0.0)
	_striking = maxf(_striking - delta, 0.0)
	if _fall > 0.0:
		_fall = maxf(_fall - delta, 0.0)
		var down := 1.0 - _fall / FALL_TIME
		rotation.x = -PI * 0.5 * (1.0 - down * down)  # Gathering speed.
		if _fall == 0.0 and _anim_stride <= 2 and get_parent() and get_parent().get_parent():
			Effects.dust(get_parent().get_parent(), global_position, 1.2)
	var fight := _combat_offset(delta) if pose == Pose.NORMAL else [Vector3.ZERO, Vector3.ZERO]
	var fighting: bool = fight[0] != Vector3.ZERO or fight[1] != Vector3.ZERO
	if _sick and pose == Pose.NORMAL:
		_cough -= delta
		if _cough <= 0.0:
			_cough = randf_range(2.0, 5.0)
			if _anim and _anim.has_animation("cough"):
				_cough_pose = _anim.get_animation("cough").length
			else:
				_flinch = 0.3
	if _anim:
		_custom.position.x = 0.0
		if pose == Pose.NORMAL and not _undead:
			_custom.rotation.x = (-0.2 if _elder and not working else 0.0) - _slump() - _cringe()
		if pose == Pose.NORMAL and (fighting or _combat_moved):
			# Laid over the pose: zero again once the fight is over.
			_custom.position = fight[0]
			_custom.rotation = Vector3((_custom.rotation.x if not _undead else 0.0) + fight[1].x, fight[1].y, fight[1].z)
			_combat_moved = fighting
		elif _combat_moved:
			# Out of the fight some other way (dead, lifted): drop what it
			# left, but not what the new pose has set.
			_combat_moved = false
			_custom.position.y = 0.0
			_custom.rotation.y = 0.0
			_custom.rotation.z = 0.0
			if pose != Pose.DEAD:
				_custom.position.z = 0.0
		_play_custom()
		_step_animation(delta)
		return
	if _rig == null:
		return
	_rig.position = Vector3.ZERO
	_rig.rotation = Vector3.ZERO
	match pose:
		Pose.HELD:
			_rig.rotation.z = sin(_time * 12.0) * 0.35
			_rig.rotation.x = sin(_time * 9.0) * 0.2
		Pose.FLAIL:
			_rig.rotation.z = sin(_time * 22.0) * 0.6
		Pose.DEAD:
			if _hanging:
				_rig.rotation.x = 0.18  # Slumped forward on the rope.
		_:
			if _flinch > 0.0:
				_rig.position.y = -sin(_flinch / 0.5 * PI) * 0.35
			if sleeping and not walking:
				_rig.rotation.x = -1.25  # Curled up on the ground.
				_rig.position.y = -0.55
			elif broken and not walking:
				_rig.rotation.x = -0.45  # Head hung.
			elif working:
				# A rhythmic bow: chopping, digging, hauling in a line.
				_rig.rotation.x = -absf(sin(_time * 4.0)) * 0.55
			elif walking and _undead:
				# A stiff, lurching shamble.
				_phase += delta * 5.0
				_rig.position.y = absf(sin(_phase)) * 0.05
				_rig.rotation.z = sin(_phase) * 0.18
			elif walking:
				_phase += delta * (6.5 if _elder else 9.0)
				_rig.position.y = absf(sin(_phase)) * 0.12
				_rig.rotation.z = sin(_phase) * 0.06
			if _elder and not working and not broken:
				_rig.rotation.x -= 0.2  # A stoop.
			_rig.rotation.x -= _slump() + _cringe()  # Despair bows the head; fear hunches.
			if leisure != &"":
				_leisure_rig()
				_arms_posed = true
			elif _arms_posed:
				_arms_posed = false
				set_carry(_carrying_kind)  # Arms back as they were.
	if fighting:
		_rig.position += fight[0]
		_rig.rotation += fight[1]
	# Legs stride while walking and stand still otherwise.
	var stride := sin(_phase) * 0.6 if walking and pose == Pose.NORMAL else 0.0
	for k: int in _legs.size():
		_legs[k].rotation.x = stride * (1.0 if k == 0 else -1.0)


func _play_custom() -> void:
	var anim_name := "idle"
	match pose:
		Pose.HELD:
			anim_name = "held"
		Pose.FLAIL:
			anim_name = "flail"
		Pose.DEAD:
			anim_name = "dead"
		_:
			if sleeping and not walking:
				anim_name = "cower" if _anim.has_animation("cower") else "mope"
			elif _striking > 0.0:
				anim_name = String(_strike_clip)
			elif _recoil > 0.0 and _recoil_wait == 0.0 and _anim.has_animation("hit"):
				anim_name = "hit"
			elif _dodge > 0.0 and _dodge_wait == 0.0 and _anim.has_animation("dodge"):
				anim_name = "dodge"
			elif _guard > 0.0:
				if walking:
					anim_name = "walk"  # Circling.
				else:
					anim_name = "guard" if _anim.has_animation("guard") else "idle"
			elif _flinch > 0.0 and _anim.has_animation("startled") and not _any_carry_visible():
				anim_name = "startled"
			elif _flinch > 0.0 and _anim.has_animation("cower"):
				anim_name = "cower"
			elif _cough_pose > 0.0:
				anim_name = "cough"
			elif broken and not walking and _anim.has_animation("mope"):
				anim_name = "mope"
			elif leisure != &"" and (not walking or leisure == &"play"):
				anim_name = String(_leisure_clip())
			elif working and _shackled:
				# Breaking stones in the prison yard.
				for clip: StringName in [&"labour", &"dig", &"work"]:
					if _anim.has_animation(clip):
						anim_name = String(clip)
						break
			elif _shackled and not walking:
				anim_name = "mope" if _anim.has_animation("mope") else "idle"
			elif working:
				var ritual := _job in [Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT]
				if work_animation != &"work" and _anim.has_animation(work_animation):
					anim_name = String(work_animation)
				else:
					anim_name = "pray" if ritual and _anim.has_animation("pray") else "work"
			elif walking:
				if _any_carry_visible():
					anim_name = "carry"
				elif sneaking and _anim.has_animation("sneak"):
					anim_name = "sneak"
				else:
					anim_name = "shamble" if _undead and _anim.has_animation("shamble") else "walk"
			elif _zealot and not _undead and _anim.has_animation("zealot_idle"):
				anim_name = "zealot_idle"  # Standing too still, staring.
	for clip: StringName in _work_tools:
		_work_tools[clip].visible = clip == StringName(anim_name)
	if _hanging:
		return  # Held still in the dangle it was left in.
	if anim_name == "dead" and _anim.assigned_animation == "dead":
		return
	if _anim.has_animation(anim_name) and _anim.current_animation != anim_name:
		# The sneak is made for 1.2 m/s; a zealot creeps at about twice that.
		_anim.play(anim_name, -1.0, sneak_pace if anim_name == "sneak" else 1.0)


func _leisure_clip() -> StringName:
	for clip: StringName in LEISURE_CLIPS.get(leisure, [&"idle"]):
		if _anim.has_animation(clip):
			return clip
	return &"idle"


## A hand drum held between the knees, shown while drumming.
func _show_drum(on: bool) -> void:
	if not on and _drum == null:
		return
	if _drum == null:
		var custom := Assets.instance_or_null(Assets.HAND_DRUM)
		_drum = custom if custom else _make_drum()
		add_child(_drum)
		_drum.position = Vector3(0.0, 0.0, -0.32)
	_drum.visible = on


static func _make_drum() -> Node3D:
	var root := Node3D.new()
	var wood := VillageStyle.material(Color(0.36, 0.22, 0.12))
	var skin := VillageStyle.material(Color(0.80, 0.70, 0.52))
	var body := CylinderMesh.new()
	body.top_radius = 0.2
	body.bottom_radius = 0.13
	body.height = 0.62
	body.radial_segments = 10
	VillageStyle._add(root, body, Vector3(0.0, 0.31, 0.0), wood)
	var head := CylinderMesh.new()
	head.top_radius = 0.21
	head.bottom_radius = 0.21
	head.height = 0.03
	head.radial_segments = 10
	VillageStyle._add(root, head, Vector3(0.0, 0.63, 0.0), skin)
	return root


## The placeholder rig's pastimes: beating a drum, waving the arms over a
## story, swaying and clapping, arms out at a run.
func _leisure_rig() -> void:
	if _arms.size() < 2:
		return
	match leisure:
		&"drum":
			for k: int in 2:
				_arms[k].rotation.x = -0.9 + sin(_time * 11.0 + k * PI) * 0.4
				_arms[k].rotation.z = 0.12 * (1.0 if k == 0 else -1.0)
			_rig.rotation.x = -0.25
		&"tell":
			for k: int in 2:
				var side := 1.0 if k == 0 else -1.0
				_arms[k].rotation.z = (0.7 + sin(_time * 2.4 + k * 1.7) * 0.5) * side
				_arms[k].rotation.x = -0.5 + sin(_time * 1.9 + k) * 0.3
		&"cheer":
			for k: int in 2:
				_arms[k].rotation.z = (2.6 + sin(_time * 14.0) * 0.15) * (1.0 if k == 0 else -1.0)
			_rig.position.y = absf(sin(_time * 9.0)) * 0.1
		&"wash":
			# Cupping water to the face, then shaking the hands dry.
			var cup := absf(sin(_time * 2.4 + _phase))
			for k: int in 2:
				_arms[k].rotation.x = -1.6 * cup
				_arms[k].rotation.z = (0.25 - 0.2 * cup) * (1.0 if k == 0 else -1.0)
			_rig.rotation.x = 0.18 * cup
		&"eat":
			# A bowl in one hand, the other up to the mouth now and then.
			_arms[1].rotation.x = -0.7
			_arms[0].rotation.x = -1.9 * maxf(sin(_time * 2.0 + _phase), 0.0)
			_rig.rotation.x = 0.1
			_rig.position.y = -0.4  # Sitting.
		&"plead":
			# Arms up to the sky, beseeching, bobbing a little.
			var beg := sin(_time * 3.0 + _phase)
			for k: int in 2:
				_arms[k].rotation.x = -2.5 + beg * 0.2
				_arms[k].rotation.z = 0.35 * (1.0 if k == 0 else -1.0)
			_rig.rotation.x = 0.12 + beg * 0.04
		&"sit":
			_rig.rotation.z = sin(_time * 0.9 + _phase) * 0.04
			_rig.position.y = -0.4
			for k: int in 2:
				_arms[k].rotation.x = -0.6
				_arms[k].rotation.z = 0.2 * (1.0 if k == 0 else -1.0)
		&"listen":
			_rig.rotation.z = sin(_time * 1.3 + _phase) * 0.05
			for k: int in 2:
				_arms[k].rotation.z = 0.12 * (1.0 if k == 0 else -1.0)
				_arms[k].rotation.x = 0.0
		&"play":
			for k: int in 2:
				_arms[k].rotation.z = 1.2 * (1.0 if k == 0 else -1.0)


func _any_carry_visible() -> bool:
	for k: String in _carry:
		if _carry[k].visible:
			return true
	return false


func _build_placeholder() -> void:
	_body_material.roughness = 0.9
	_set_cloth(CLOTH)
	_cloth_material.roughness = 1.0
	_skin_material.albedo_color = SKIN
	_skin_material.roughness = 0.7
	_rig = Node3D.new()
	add_child(_rig)
	# Long thin legs, pivoting at the hip.
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.1 * side, 0.62, 0.0)
		_rig.add_child(hip)
		_limb(hip, 0.075, 0.62, _skin_material)
		_legs.append(hip)
	_part(_cylinder(0.19, 0.30, 0.48), Vector3(0.0, 0.78, 0.0), _cloth_material)  # Skirt.
	_part(_cylinder(0.23, 0.17, 0.5), Vector3(0.0, 1.24, 0.0), _body_material)  # Wrap, in the job's colour.
	# Arms, pivoting at the shoulder.
	for side: float in [1.0, -1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.27 * side, 1.44, 0.0)
		shoulder.rotation.z = 0.12 * side
		_rig.add_child(shoulder)
		_limb(shoulder, 0.055, 0.62, _skin_material)
		_arms.append(shoulder)
	_part(_cylinder(0.07, 0.08, 0.12), Vector3(0.0, 1.53, 0.0), _skin_material)  # Neck.
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.38
	head.radial_segments = 8
	head.rings = 5
	_part(head, Vector3(0.0, 1.7, 0.0), _skin_material)
	_part(_cylinder(0.175, 0.175, 0.07), Vector3(0.0, 1.76, 0.0), _body_material)  # Headband.
	# A nose, so you can tell which way they're facing (-Z).
	var nose := BoxMesh.new()
	nose.size = Vector3(0.07, 0.08, 0.1)
	_part(nose, Vector3(0.0, 1.68, -0.17), _skin_material)


func _part(mesh: Mesh, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	(parent if parent else _rig).add_child(instance)
	return instance


## A limb hanging down from [param joint].
func _limb(joint: Node3D, radius: float, length: float, material: Material) -> void:
	_part(_cylinder(radius, radius * 0.8, length), Vector3(0.0, -length * 0.5, 0.0), material, joint)


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 7
	return mesh


func _build_carry_items() -> void:
	if _carry_meshes.is_empty():
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.16
		log_mesh.bottom_radius = 0.16
		log_mesh.height = 1.3
		log_mesh.radial_segments = 6
		var stone := BoxMesh.new()
		stone.size = Vector3(0.55, 0.45, 0.5)
		var sack := SphereMesh.new()
		sack.radius = 0.33
		sack.height = 0.6
		sack.radial_segments = 8
		sack.rings = 5
		# A body for the morgue, wrapped in a stained mat, carried overhead.
		var bundle := CapsuleMesh.new()
		bundle.radius = 0.24
		bundle.height = 1.7
		bundle.radial_segments = 8
		bundle.rings = 3
		# A hunter's kill slung across the shoulders, and a forager's basket
		# (roadmap 80).
		var kill := CapsuleMesh.new()
		kill.radius = 0.2
		kill.height = 1.0
		kill.radial_segments = 8
		kill.rings = 3
		var basket := CylinderMesh.new()
		basket.top_radius = 0.28
		basket.bottom_radius = 0.2
		basket.height = 0.3
		basket.radial_segments = 10
		_carry_meshes = {"wood": log_mesh, "stone": stone, "food": sack, "water": Well.bucket_mesh(), "body": bundle, "carcass": kill, "basket": basket}
		_carry_materials = {
			"wood": _flat(Color(0.50, 0.32, 0.16)),
			"stone": _flat(Color(0.62, 0.60, 0.57)),
			"food": _flat(Color(0.88, 0.80, 0.50)),
			"water": _flat(Color(0.45, 0.30, 0.16)),
			"body": _flat(Color(0.52, 0.45, 0.36)),
			"carcass": _flat(Color(0.42, 0.30, 0.20)),
			"basket": _flat(Color(0.62, 0.48, 0.28)),
		}
	for kind: String in _carry_meshes:
		var slot: String = {"water": Assets.BUCKET, "carcass": Assets.CARCASS, "basket": Assets.FORAGE_BASKET,
			"wood": Assets.CARRY_WOOD, "stone": Assets.CARRY_STONE, "food": Assets.CARRY_FOOD}.get(kind, "")
		var custom := Assets.instance_or_null(slot) if slot != "" else null
		if custom:
			custom.position.y = 1.95
			custom.visible = false
			_rig.add_child(custom)
			_carry[kind] = custom
			continue
		var item := MeshInstance3D.new()
		item.mesh = _carry_meshes[kind]
		item.material_override = _carry_materials[kind]
		item.position.y = 1.95
		if kind == "water":
			# Water slopping at the brim.
			var surface := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 0.22
			disc.bottom_radius = 0.22
			disc.height = 0.02
			disc.radial_segments = 8
			surface.mesh = disc
			surface.material_override = _flat(Color(0.55, 0.70, 0.80))
			surface.position.y = 0.19
			item.add_child(surface)
		if kind in ["wood", "body", "carcass"]:
			item.rotation_degrees.z = 90.0
		item.visible = false
		_rig.add_child(item)
		_carry[kind] = item


func _build_ring() -> void:
	if _ring_material == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.72, 0.85, 1.0])
		gradient.colors = PackedColorArray([
			Color(0.9, 0.15, 0.25, 0.0), Color(0.9, 0.15, 0.25, 0.0), Color(0.95, 0.2, 0.3, 0.95),
			Color(0.95, 0.2, 0.3, 0.6), Color(0.9, 0.15, 0.25, 0.0),
		])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		_ring_material = StandardMaterial3D.new()
		_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	quad.orientation = PlaneMesh.FACE_Y
	_ring = MeshInstance3D.new()
	_ring.mesh = quad
	_ring.material_override = _ring_material
	_ring.position.y = 0.08
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
