class_name DayNight
extends Node
## The island's day and night. A clock turns the sun and the moon across
## the sky (one day every Balance.DAY_LENGTH seconds, night a quarter of
## it), lights the island by whichever is up, colours the sky and lights
## the lamps of every house with someone asleep in it. Villagers ask
## [method is_night] to know when to go to bed.
##
## The god can grab the sky with the hand and drag it: the sun (or the
## moon) follows the hand round its arc, and the time of day with it.
## Nothing else hurries along: crops don't grow faster, nobody ages. The
## sun simply goes where the god puts it. It costs a little belief for
## every hour moved, and everyone awake on the island sees the sun lurch:
## the god's own people are terrified, and a good village is awed. People
## get used to it if it keeps happening.
##
## Weather dims and tints the light on top of this (see Weather._update_light).

## There is only one sky.
static var current: DayNight

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

## Days since the game began; the fraction is the time of day (0 midnight,
## 0.5 noon).
var clock := Balance.DAY_START_HOUR / 24.0
## The moon's light, made at start.
var moon: DirectionalLight3D
## True while the hand holds the sky.
var dragging := false

## The island's latitude, in degrees: the sun's arc leans to the south.
const LATITUDE := 55.0
## Sun's (and moon's) light energy at full strength, before the weather.
const SUN_ENERGY := 1.0
const MOON_ENERGY := 0.42
## Light colours. Bible: "Day and night".
const SUN_LOW := Color(1.0, 0.56, 0.32)
const SUN_HIGH := Color(1.0, 1.0, 1.0)
const MOON_LIGHT := Color(0.62, 0.72, 1.0)
const NIGHT_AMBIENT := Color(0.24, 0.28, 0.46)
## The day's fill light in the shadows (environment pass, roadmap 60): a cool
## blue-grey, so a hill's shadow reads as shade rather than a black hole.
const DAY_AMBIENT := Color(0.52, 0.58, 0.72)
const AMBIENT_ENERGY_DAY := 1.25
const AMBIENT_ENERGY_NIGHT := 0.5
## The ambient light at sunrise and sunset, and how far the sun's warm haze
## spreads in the fog then (roadmap 53).
const DUSK_AMBIENT := Color(0.62, 0.42, 0.36)
const DUSK_SCATTER := 0.45
## Shadow softness: crisp at noon, long and soft with the sun low.
const SHADOW_BLUR_NOON := 1.1
const SHADOW_BLUR_LOW := 2.8
## A Blood Night's moon, its light, and the night it casts (bible: blood moon).
const BLOOD_MOON := Color(0.95, 0.16, 0.12)
const BLOOD_LIGHT := Color(1.0, 0.36, 0.30)
const BLOOD_AMBIENT := Color(0.40, 0.14, 0.16)
## Sky palettes: top, horizon, ground.
const DAY_SKY := [Color(0.17, 0.18, 0.22), Color(0.52, 0.45, 0.38), Color(0.10, 0.11, 0.14)]
const DUSK_SKY := [Color(0.16, 0.12, 0.21), Color(0.78, 0.40, 0.22), Color(0.09, 0.07, 0.09)]
const NIGHT_SKY := [Color(0.015, 0.02, 0.055), Color(0.07, 0.08, 0.14), Color(0.01, 0.012, 0.025)]
## How far one drag step may turn the sky, in days (a jumpy mouse near
## the pole would otherwise spin it round).
const MAX_DRAG_STEP := 2.0 / 24.0
## The feed remarks on a drag that moves the sky at least this many hours.
const DRAG_REMARK_HOURS := 2.0
const LAMP_CHECK := 0.5

var _sky: ShaderMaterial
var _declination := 0.0
var _axis := Vector3.ZERO
var _noon := Vector3.ZERO
var _east := Vector3.RIGHT
var _drag_angle := 0.0
var _drag_hours := 0.0
var _drag_speed := 0.0
## Hours of sky-moving the island has seen lately: the more, the less it
## frightens anyone.
var jaded := 0.0
## Fright from the turning sky not yet handed out (it goes in lumps, so
## people flinch).
var _fright := 0.0
var _broke := false
var _was_night := false
var _nights := 0
## Whether it was night when the hand took hold of the sky.
var _night_at_grab := false
var _lamp_timer := 0.0
var _base_fog_color := Color(0.42, 0.42, 0.46)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _init() -> void:
	# The sun's declination that puts it below the horizon for NIGHT_SHARE
	# of the day: at sunset its hour angle h0 = PI * (1 - share), and
	# cos(h0) = -tan(latitude) * tan(declination).
	var lat := deg_to_rad(LATITUDE)
	var h0 := PI * (1.0 - Balance.NIGHT_SHARE)
	_declination = atan(-cos(h0) / tan(lat))
	_axis = Vector3(0.0, sin(lat), -cos(lat))  # Towards the pole, in the north (-z).
	_noon = Vector3(0.0, cos(lat), sin(lat))  # The equator's highest point, to the south.
	_east = Vector3.RIGHT


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # The god can drag the sky while the game is paused.
	_was_night = is_night()
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		_base_fog_color = env.fog_light_color
		_sky = ShaderMaterial.new()
		_sky.shader = load("res://shaders/sky.gdshader")
		var tex: Texture2D = Assets.texture_or_null(Assets.MOON_TEXTURE)
		if tex:
			_sky.set_shader_parameter("moon_texture", tex)
			_sky.set_shader_parameter("has_moon_texture", true)
		var comet_tex: Texture2D = Assets.texture_or_null(Assets.COMET_TEXTURE)
		if comet_tex:
			_sky.set_shader_parameter("comet_texture", comet_tex)
			_sky.set_shader_parameter("has_comet_texture", true)
		var clouds: Texture2D = Assets.texture_or_null(Assets.SKY_CLOUDS_TEXTURE)
		if clouds:
			_sky.set_shader_parameter("cloud_texture", clouds)
			_sky.set_shader_parameter("has_cloud_texture", true)
		if env.sky == null:
			env.sky = Sky.new()
		env.sky.sky_material = _sky
		env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
		# The fill light is set here, hour by hour, rather than taken from
		# the dark storm sky, which left shadows black.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		if RenderingServer.get_current_rendering_method() == "forward_plus":
			# Real shafts of light, where the renderer can draw them.
			env.volumetric_fog_enabled = true
			env.volumetric_fog_anisotropy = 0.7
			env.volumetric_fog_length = 320.0
			env.volumetric_fog_detail_spread = 2.5
			env.volumetric_fog_gi_inject = 0.0
			env.volumetric_fog_ambient_inject = 0.15
			env.volumetric_fog_sky_affect = 0.0
	if sun:
		moon = DirectionalLight3D.new()
		moon.name = "Moon"
		moon.light_color = MOON_LIGHT
		moon.shadow_enabled = true
		moon.directional_shadow_max_distance = sun.directional_shadow_max_distance
		moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		sun.get_parent().add_child.call_deferred(moon)
		sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_apply()


# --- The clock ------------------------------------------------------------

## Where the comet hangs: low in the east, a little to the north,
## climbing through its day from 12 to about 38 degrees.
func comet_direction() -> Vector3:
	var lift := deg_to_rad(lerpf(12.0, 38.0, clampf(comet_age, 0.0, 1.0)))
	var east := _east if _east.length() > 0.5 else Vector3.RIGHT
	var flat := (east + Vector3(0.0, 0.0, -0.35)).normalized()
	return (flat * cos(lift) + Vector3.UP * sin(lift)).normalized()


## The hour of the day, 0 to 24.
func hour() -> float:
	return fposmod(clock, 1.0) * 24.0


## Which day this is, counting from 1.
func day() -> int:
	return floori(clock) + 1


## Advances the clock by [param dt] seconds of game time.
func step(dt: float) -> void:
	if not dragging:
		clock += dt / Balance.DAY_LENGTH
	_check_nightfall()


## 0 to 1: how red the moon has turned (a Blood Night; see Ceremony).
var blood := 0.0
## The comet (roadmap 73): how plainly it shows (0 to 1, set by
## IslandEvents) and how far through its day it is (0 to 1).
var comet := 0.0
var comet_age := 0.0
## How much of the sky the high cloud layer covers, 0 to 1. The weather
## sets it from how overcast it is.
var sky_cover := 0.35


func _process(delta: float) -> void:
	if not get_tree().paused:
		step(delta)
	var bleeding := Settlement.player != null and is_instance_valid(Settlement.player) and Settlement.player.blood_night
	blood = move_toward(blood, 1.0 if bleeding else 0.0, delta / (6.0 if bleeding else 20.0))
	_apply()
	_lamp_timer -= delta
	if _lamp_timer <= 0.0:
		_lamp_timer = LAMP_CHECK
		light_lamps()
	_drag_speed = move_toward(_drag_speed, 0.0, delta * 3.0)
	jaded = maxf(jaded - Balance.SKY_JADED_FADE * delta, 0.0)
	Sound.set_ambient(&"night_loop", darkness() * 0.8)
	Sound.set_ambient(&"sky_loop", clampf(_drag_speed, 0.0, 1.0) if dragging else 0.0)


## "Day 3, evening", for the HUD.
func describe() -> String:
	var h := hour()
	var part := "night"
	if h >= 3.0 and h < 5.0:
		part = "dawn"
	elif h >= 5.0 and h < 11.0:
		part = "morning"
	elif h >= 11.0 and h < 14.0:
		part = "midday"
	elif h >= 14.0 and h < 18.0:
		part = "afternoon"
	elif h >= 18.0 and h < 21.0:
		part = "evening"
	return "Day %d, %s" % [day(), part]


# --- The sun and the moon -------------------------------------------------

## The hour angle of [param hours] (radians, 0 at noon).
static func hour_angle(hours: float) -> float:
	return (hours / 24.0 - 0.5) * TAU


## The direction towards the sun at hour angle [param h].
func sky_direction(h: float) -> Vector3:
	var round_the_pole := _noon * cos(h) - _east * sin(h)
	return (_axis * sin(_declination) + round_the_pole * cos(_declination)).normalized()


## The direction towards the sun now (or [param hours_ahead] from now).
func sun_direction(hours_ahead := 0.0) -> Vector3:
	return sky_direction(hour_angle(hour() + hours_ahead))


## The moon rides the same arc, half a day behind the sun.
func moon_direction() -> Vector3:
	return sky_direction(hour_angle(hour()) + PI)


## 0 at night to 1 in full day, by the sun's height.
func daylight() -> float:
	return smoothstep(-0.12, 0.1, sun_direction().y)


func darkness() -> float:
	return 1.0 - daylight()


## Whether it's night: the sun is down. [param offset_hours] shifts the
## question, so that not everyone goes to bed (or gets up) at once.
func is_night(offset_hours := 0.0) -> bool:
	return sun_direction(offset_hours).y < -0.02


## The direction the light that casts shadows comes from: the sun by day,
## the moon by night.
func light_direction() -> Vector3:
	return sun_direction() if daylight() >= 0.5 else moon_direction()


## The sun's and the moon's light energy and colour before the weather:
## [sun energy, sun colour, moon energy].
func light_now() -> Array:
	var s := sun_direction()
	var sun_e := SUN_ENERGY * smoothstep(-0.05, 0.08, s.y)
	var sun_c := SUN_LOW.lerp(SUN_HIGH, smoothstep(0.02, 0.45, s.y))
	var m := moon_direction()
	var moon_e := MOON_ENERGY * smoothstep(-0.03, 0.2, m.y) * darkness()
	return [sun_e, sun_c, moon_e]


## How warm the sky is around sunrise and sunset, 0 to 1.
func dusk() -> float:
	var y := sun_direction().y
	return clampf(1.0 - absf(y - 0.02) / 0.16, 0.0, 1.0)


func _apply() -> void:
	var s := sun_direction()
	var m := moon_direction()
	if sun:
		_point(sun, s)
	if moon and moon.is_inside_tree():
		_point(moon, m)
	if Weather.current == null:
		apply_light(1.0, 0.0)  # Weather does this, dimmed, when there is weather.
	if _sky:
		var light := daylight()
		var warm := dusk()
		var colors: Array = []
		for k: int in 3:
			var c: Color = (NIGHT_SKY[k] as Color).lerp(DAY_SKY[k], light)
			colors.append(c.lerp(DUSK_SKY[k], warm * 0.85))
		_sky.set_shader_parameter("top_color", colors[0])
		_sky.set_shader_parameter("horizon_color", colors[1])
		_sky.set_shader_parameter("ground_color", colors[2])
		_sky.set_shader_parameter("sun_dir", s)
		_sky.set_shader_parameter("sun_color", SUN_LOW.lerp(Color(1.0, 0.92, 0.78), smoothstep(0.0, 0.35, s.y)))
		_sky.set_shader_parameter("sun_strength", smoothstep(-0.06, 0.02, s.y))
		_sky.set_shader_parameter("moon_dir", m)
		_sky.set_shader_parameter("moon_color", Color(0.85, 0.88, 1.0).lerp(BLOOD_MOON, blood))
		_sky.set_shader_parameter("moon_strength", smoothstep(-0.03, 0.05, m.y) * lerpf(0.25, 1.0, darkness()))
		_sky.set_shader_parameter("stars", smoothstep(0.55, 0.95, darkness()))
		_sky.set_shader_parameter("haze", clampf(0.15 + warm * 0.85, 0.0, 1.0))
		_sky.set_shader_parameter("cloud_cover", sky_cover)
		_sky.set_shader_parameter("comet_strength", comet * lerpf(0.3, 1.0, darkness()))
		if comet > 0.0:
			var c := comet_direction()
			_sky.set_shader_parameter("comet_dir", c)
			_sky.set_shader_parameter("comet_tail", -s if absf(s.dot(c)) < 0.98 else Vector3.UP)


## Sets the lights and the environment, with the weather's [param dim]
## (1 clear, less under cloud or fog) and [param cold] (0 to 1) applied.
func apply_light(dim: float, cold: float) -> void:
	var l := light_now()
	if sun:
		sun.light_energy = float(l[0]) * dim
		sun.light_color = (l[1] as Color).lerp(Weather.COLD_LIGHT, cold * 0.6)
		sun.visible = sun.light_energy > 0.002
		sun.shadow_blur = lerpf(SHADOW_BLUR_LOW, SHADOW_BLUR_NOON, smoothstep(0.05, 0.5, sun_direction().y))
	if moon:
		moon.light_energy = float(l[2]) * lerpf(1.0, dim, 0.6)
		moon.light_color = MOON_LIGHT.lerp(Weather.COLD_LIGHT, cold * 0.4).lerp(BLOOD_LIGHT, blood)
		moon.visible = moon.light_energy > 0.002
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		var light := daylight()
		# The sky lights the island by day; by night a cold blue does.
		var warm := dusk() * light
		var fill := NIGHT_AMBIENT.lerp(DAY_AMBIENT, light).lerp(BLOOD_AMBIENT, blood).lerp(DUSK_AMBIENT, warm * 0.6)
		env.ambient_light_color = fill
		env.ambient_light_energy = lerpf(AMBIENT_ENERGY_NIGHT, AMBIENT_ENERGY_DAY, light)
		env.fog_sun_scatter = 0.06 + DUSK_SCATTER * warm * dim
		env.ambient_light_sky_contribution = lerpf(0.3, 0.45, light)
		if env.volumetric_fog_enabled:
			# Shafts of sun through the haze, thickest at dawn and dusk, and a
			# mist lying in the hollows in the early morning.
			var morning := clampf(1.0 - absf(hour() - 6.5) / 2.5, 0.0, 1.0)
			env.volumetric_fog_density = 0.0015 + 0.006 * warm * dim + 0.004 * morning
			env.volumetric_fog_albedo = Color(1.0, 0.92, 0.82).lerp(Color(0.7, 0.75, 0.9), darkness())
		# The clouds, the sky's cloud layer and the rain share this light.
		var sun_c: Color = l[1]
		RenderingServer.global_shader_parameter_set(&"sun_direction", sun_direction() if light > 0.02 else moon_direction())
		RenderingServer.global_shader_parameter_set(&"sun_light", sun_c * float(l[0]) * dim + MOON_LIGHT * float(l[2]))
		RenderingServer.global_shader_parameter_set(&"sky_light", fill * lerpf(0.55, 1.0, light))


## How the fog's colour changes with the light: [param color] darkened
## and cooled at night, warmed at dusk.
func tint_fog(color: Color) -> Color:
	var night := color * Color(0.16, 0.18, 0.28)
	return night.lerp(color, daylight()).lerp(Color(0.62, 0.42, 0.34), dusk() * 0.35)


static func _point(light: DirectionalLight3D, toward: Vector3) -> void:
	var up := Vector3.UP if absf(toward.y) < 0.98 else Vector3.FORWARD
	light.global_basis = Basis.looking_at(-toward, up)


# --- Night falling --------------------------------------------------------

func _check_nightfall() -> void:
	var night := is_night()
	if night == _was_night:
		return
	_was_night = night
	if dragging:
		return  # The god is playing with it; it says so on letting go.
	if night:
		_nights += 1
		Events.say(Quips.nightfall(_nights))
	else:
		Events.say(Quips.daybreak())


# --- Lamps ------------------------------------------------------------------

## Lights the lamp of every house with someone asleep (or otherwise) inside
## it after dark, and puts the rest out.
func light_lamps() -> void:
	var dark := smoothstep(0.25, 0.8, darkness())
	for node in get_tree().get_nodes_in_group("houses"):
		var house := node as House
		if house == null or house.is_queued_for_deletion():
			continue
		var lit := 0.0
		if dark > 0.0 and not (FireSystem.current and FireSystem.current.is_burning(house)) and house.occupied():
			lit = dark
		house.set_lamp(lit)
		if lit > 0.0 and Weather.current:
			house.drift_smoke(Weather.current.wind)


# --- The god's hand on the sky ---------------------------------------------

## The angle round the sun's arc that the direction [param ray] points at.
func _arc_angle(ray: Vector3) -> float:
	return atan2(-ray.dot(_east), ray.dot(_noon))


## The hand closes on the sky along the view ray [param ray].
func begin_drag(ray: Vector3) -> void:
	dragging = true
	_drag_angle = _arc_angle(ray)
	_drag_hours = 0.0
	_broke = false
	_night_at_grab = is_night()
	Sound.play(&"grab")


## The hand, holding the sky, now points along [param ray]: the sky turns
## with it, carrying the sun and moon (and the hour).
func drag_to(ray: Vector3, delta: float) -> void:
	if not dragging:
		return
	var angle := _arc_angle(ray)
	var turn := wrapf(angle - _drag_angle, -PI, PI)
	_drag_angle = angle
	var days := clampf(turn / TAU, -MAX_DRAG_STEP, MAX_DRAG_STEP)
	days = maxf(clock + days, 0.0) - clock
	if days == 0.0 or _broke:
		return
	var hours := absf(days * 24.0)
	var payer := Settlement.player
	if payer and is_instance_valid(payer) and not payer.spend_belief(hours * Balance.SKY_BELIEF_PER_HOUR):
		# Not enough belief left: the sky slips out of the hand's grip.
		_broke = true
		Sound.play(&"no_belief")
		Events.say(Quips.sky_too_heavy())
		return
	clock += days
	_drag_hours += days * 24.0
	Events.feel_dread(Balance.MUSIC_DREAD_SKY)
	_fright += hours * Balance.SKY_FEAR_PER_HOUR / (1.0 + jaded / Balance.SKY_JADED_HOURS)
	jaded += hours
	if _fright >= Balance.SKY_FEAR_LUMP:
		_frighten()
	if delta > 0.0:
		_drag_speed = maxf(_drag_speed, hours / delta / 6.0)


## The hand lets go of the sky.
func end_drag() -> void:
	if not dragging:
		return
	dragging = false
	_frighten()
	if absf(_drag_hours) >= DRAG_REMARK_HOURS:
		Events.say(Quips.sky_moved(_drag_hours))
	# Only a drag that left the sky on the other side of dusk or dawn is
	# remarked on, and only one dragged forwards brings a new night.
	var night := is_night()
	_was_night = night
	if night == _night_at_grab:
		return
	if not night:
		Events.say(Quips.daybreak())
	elif _drag_hours > 0.0:
		_nights += 1
		Events.say(Quips.nightfall(_nights))
	else:
		Events.say(Quips.nightfall(maxi(_nights, 1)))


## Everyone awake who can see the sky takes the fright owed so far.
func _frighten() -> void:
	if _fright <= 0.0 or not is_inside_tree():
		_fright = 0.0
		return
	for node in get_tree().get_nodes_in_group("settlements"):
		(node as Settlement).see_the_sky_move(_fright)
	_fright = 0.0


# --- Saving -------------------------------------------------------------------

func capture() -> Dictionary:
	return {"clock": clock, "nights": _nights, "jaded": jaded}


func restore(data: Dictionary) -> void:
	clock = float(data.get("clock", clock))
	_nights = int(data.get("nights", 0))
	jaded = float(data.get("jaded", 0.0))
	_was_night = is_night()
	_apply()
