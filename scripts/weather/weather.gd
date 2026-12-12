class_name Weather
extends Node3D
## The island's weather: a wind that wanders, clouds carried on it, rain,
## storms and drought. It feeds the fire (wind, dryness, rain), waters the
## fields, knocks people over in a gale, throws down lightning from storm
## clouds, and darkens the light when the sky fills up. Fog rolls in on
## calm, wet days, and the god can bring on fog and cold snaps.
##
## The god can push all of it around: the hand drags clouds, and miracles
## summon rain, storms, gusts of wind, heatwaves, fog and cold snaps (see
## MiracleCaster).

## There is only one sky. Set when the node enters the tree.
static var current: Weather

@export var terrain: Terrain
@export var fire: FireSystem
@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment
## Natural weather: clouds come and go on their own. Tests turn it off.
@export var natural := true

## Wind over the island in metres per second (x, z): the natural wind plus
## any gust the god has summoned.
## Shortest gap between "blown over" messages (seconds).
const GALE_MESSAGE_INTERVAL := 20.0
## How long a villager remembers being rained on (physics frames): a
## little longer than the half-second between soakings.
const RAIN_MEMORY_FRAMES := 45
## Fog's colour (bible: pale, damp grey) and the cold's light (a thin blue).
const FOG_COLOR := Color(0.74, 0.76, 0.76)
const COLD_LIGHT := Color(0.78, 0.86, 1.0)

var wind := Vector2.ZERO
## How wet the island's climate is, 0 to 1. Rain raises it, heat dries it.
var moisture := Balance.MOISTURE_BASE
## 0 to 1: how far into drought the island is.
var dryness := 0.0
## 0 (clear) to 1 (black storm sky). Smoothed.
var overcast := 0.0
var clouds: Array[Cloud] = []

var _base_wind := Vector2(3.0, 1.0)
var _wind_target := Vector2(3.0, 1.0)
var _wind_timer := 0.0
var _gust := Vector2.ZERO
var _gust_time := 0.0
var _heat_time := 0.0
## How thick the fog is, 0 (none) to 1 (full).
var fog := 0.0
## How hard the cold bites, 0 (normal) to 1 (a hard frost).
var cold := 0.0
var _fog_time := 0.0
var _fog_natural := true  # Natural fog lifts in a wind; the god's doesn't.
var _fog_check := Balance.FOG_CHECK_TIME
var _cold_time := 0.0
var _fog_color := Color(0.6, 0.65, 0.7)
var _fog_announced := false
var _spawn_timer := 5.0
var _effect_timer := 0.0
var _effect_elapsed := 0.0
var _gale_message_time := 0.0
var _rng := RandomNumberGenerator.new()
var _sun_energy := 1.0
var _ambient := 0.38
var _fog := 0.0012
var _drought_announced := false
## The moisture the climate is drifting towards in this spell.
var _climate := Balance.MOISTURE_BASE
var _climate_timer := Balance.CLIMATE_CHANGE_TIME


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	_rng.randomize()
	if sun:
		_sun_energy = sun.light_energy
	if world_environment and world_environment.environment:
		_ambient = world_environment.environment.ambient_light_energy
		_fog = world_environment.environment.fog_density
		_fog_color = world_environment.environment.fog_light_color
	var a := _rng.randf() * TAU
	_base_wind = Vector2(cos(a), sin(a)) * _rng.randf_range(Balance.WIND_MIN, Balance.WIND_MAX * 0.6)
	_wind_target = _base_wind
	wind = _base_wind
	if natural:
		_scatter_clouds.call_deferred()
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		var fx := WeatherFx.new()
		fx.weather = self
		add_child(fx)


func _physics_process(delta: float) -> void:
	step(delta)


## Hands the clouds' shadows to the terrain, which paints them soft.
func _cast_cloud_shadows() -> void:
	var discs := PackedVector4Array()
	for cloud in clouds:
		if is_instance_valid(cloud) and cloud.shadow_strength > 0.0:
			var p := cloud.global_position
			discs.append(Vector4(p.x, p.z, cloud.radius, cloud.shadow_strength))
	var toward_sun := sun.global_basis.z if sun else Vector3.UP
	if DayNight.current:
		toward_sun = DayNight.current.light_direction()
	# A locust swarm darkens the ground under it like a low cloud. The
	# terrain casts every shadow from cloud height, so its disc is moved to
	# land where a swarm a few metres up would throw it.
	if is_inside_tree():
		var slope := Vector2(toward_sun.x, toward_sun.z) / maxf(toward_sun.y, 0.2)
		for node in get_tree().get_nodes_in_group("locust_swarms"):
			var swarm := node as Node3D
			if swarm == null or swarm.get(&"dead"):
				continue
			var p := swarm.global_position
			var c := Vector2(p.x, p.z) + slope * (Cloud.ALTITUDE - p.y - LocustSwarm.FLIGHT)
			discs.append(Vector4(c.x, c.y, Balance.LOCUST_RADIUS * 0.8, LocustSwarm.SHADOW))
	terrain.set_cloud_shadows(discs, toward_sun)


## Advances the weather by [param dt] seconds.
func step(dt: float) -> void:
	_update_wind(dt)
	_update_climate(dt)
	_update_fog_and_cold(dt)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	# Clouds thin out when the camera comes down close over them.
	var view_alpha := clampf((camera.global_position.y - Cloud.ALTITUDE) / 60.0, 0.45, 1.0) if camera else 1.0
	for k: int in range(clouds.size() - 1, -1, -1):
		var cloud := clouds[k]
		if not is_instance_valid(cloud):
			clouds.remove_at(k)
			continue
		cloud.view_alpha = view_alpha
		var evaporation := 3.0 if _heat_time > 0.0 else 1.0
		if not cloud.advance(dt, wind, evaporation) or _blown_away(cloud):
			clouds.remove_at(k)
			cloud.queue_free()
			continue
		if cloud.kind == Cloud.Kind.STORM and cloud.is_raining():
			cloud.strike_timer -= dt
			if cloud.strike_timer <= 0.0:
				cloud.strike_timer = _rng.randf_range(Balance.STORM_STRIKE_MIN, Balance.STORM_STRIKE_MAX)
				_storm_strike(cloud)
	if natural:
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			_spawn_timer = Balance.CLOUD_SPAWN_INTERVAL * _rng.randf_range(0.6, 1.4)
			if clouds.size() < target_cloud_count():
				_spawn_natural_cloud()
	_effect_timer -= dt
	_effect_elapsed += dt
	_gale_message_time -= dt
	if _effect_timer <= 0.0:
		_effect_timer = 0.5
		_water_fields(_effect_elapsed)
		_blow_people_over(_effect_elapsed)
		_storm_dread(_effect_elapsed)
		_soak()
		_effect_elapsed = 0.0
		# The island's sound bed: the sea always, the wind as hard as it blows.
		Sound.set_ambient(&"sea_loop", 0.6)
		Sound.set_ambient(&"wind_loop", 0.15 + wind.length() / 14.0)
	if fire:
		fire.wind = wind
		fire.dryness = dryness
		fire.chill = cold
	_update_light(dt)
	if terrain:
		_cast_cloud_shadows()


# --- Questions ----------------------------------------------------------

## How hard it is raining at [param point], 0 to 1.
func rain_at(point: Vector3) -> float:
	var best := 0.0
	for cloud in clouds:
		if is_instance_valid(cloud):
			best = maxf(best, cloud.rain_at(point))
	return best


## Whether a storm cloud is raining over [param point].
func storm_at(point: Vector3) -> bool:
	for cloud in clouds:
		if is_instance_valid(cloud) and cloud.kind == Cloud.Kind.STORM and cloud.rain_at(point) > 0.0:
			return true
	return false


func is_heatwave() -> bool:
	return _heat_time > 0.0


## Whether the cold bites: snow, frozen shallows, frosted fields.
func is_freezing() -> bool:
	return cold >= Balance.COLD_BITES


## How far a terror is seen in this weather: [param radius], or less in fog.
func sight(radius: float) -> float:
	return lerpf(radius, minf(radius, Balance.FOG_SIGHT), fog)


func is_gale() -> bool:
	return wind.length() >= Balance.GALE_STRENGTH


func target_cloud_count() -> int:
	if _heat_time > 0.0:
		return 1
	return Balance.CLOUDS_BASE + roundi(moisture * Balance.CLOUDS_PER_MOISTURE)


## A few words for the interface: "Wind 6 m/s from the west, raining".
func describe(at: Vector3) -> String:
	var text := "Calm" if wind.length() < 0.8 else "Wind %d m/s from the %s" % [roundi(wind.length()), _compass(-wind)]
	if is_gale():
		text += " (a gale)"
	if storm_at(at):
		text += " · Storm"
	elif rain_at(at) > 0.0:
		text += " · Rain"
	if fog > 0.5:
		text += " · Fog"
	if is_freezing():
		text += " · Frost"
	if _heat_time > 0.0:
		text += " · Heatwave"
	elif dryness > 0.5:
		text += " · Drought"
	return text


# --- The god's hand in it -----------------------------------------------

## Makes a cloud of [param kind] over [param point].
func spawn_cloud(kind: Cloud.Kind, point: Vector3, radius := -1.0) -> Cloud:
	var cloud := Cloud.new()
	cloud.kind = kind
	cloud.radius = radius if radius > 0.0 else _rng.randf_range(11.0, 17.0)
	cloud.strike_timer = _rng.randf_range(1.0, 3.0)  # The first strike comes quickly.
	# Placed before it enters the tree: a physics body moved straight after
	# being added is snapped back by the physics server on the next tick.
	cloud.position = to_local(Vector3(point.x, Cloud.ALTITUDE, point.z)) if is_inside_tree() else Vector3(point.x, Cloud.ALTITUDE, point.z)
	add_child(cloud)
	clouds.append(cloud)
	return cloud


## A god-made wind in [param direction] at [param strength] m/s, for
## [param seconds], on top of the natural wind.
func gust(direction: Vector2, strength: float, seconds := Balance.GUST_TIME) -> void:
	_gust = direction.normalized() * strength
	_gust_time = seconds


## Hot, dry weather for [param seconds]: clouds burn off, the land dries.
func heatwave(seconds := Balance.HEATWAVE_TIME) -> void:
	_heat_time = seconds
	_cold_time = 0.0  # The one drives out the other.


## Fog over the whole island for [param seconds]. The god's fog holds in
## any wind; [param natural_fog] lifts in a strong one.
func fog_bank(seconds := Balance.FOG_TIME, natural_fog := false) -> void:
	if _fog_time <= 0.0:
		_fog_natural = natural_fog
	elif not natural_fog:
		_fog_natural = false  # The god's fog over a natural one: it holds.
	_fog_time = maxf(_fog_time, seconds)
	if not _fog_announced:
		_fog_announced = true
		Events.say(Quips.fog_rolls_in())


## A cold snap for [param seconds]: frost, snow and frozen shallows. One
## already on lasts as long as the longer of the two. Only the god's
## ([param by_god]) drives out a heatwave; the season's waits for it.
func cold_snap(seconds := Balance.COLD_TIME, by_god := false) -> void:
	if _heat_time > 0.0 and not by_god:
		return
	var already := _cold_time > 0.0
	_cold_time = maxf(_cold_time, seconds)
	_heat_time = 0.0
	if not already:
		Events.say(Quips.cold_snap())


# --- Inside -------------------------------------------------------------

func _update_wind(dt: float) -> void:
	_wind_timer -= dt
	if _wind_timer <= 0.0:
		_wind_timer = Balance.WIND_CHANGE_TIME * _rng.randf_range(0.6, 1.4)
		var angle := _base_wind.angle() + _rng.randf_range(-1.0, 1.0)
		_wind_target = Vector2(cos(angle), sin(angle)) * _rng.randf_range(Balance.WIND_MIN, Balance.WIND_MAX)
	_base_wind = _base_wind.lerp(_wind_target, 1.0 - exp(-dt / 20.0))
	var gust_now := Vector2.ZERO
	if _gust_time > 0.0:
		_gust_time -= dt
		gust_now = _gust * clampf(_gust_time / 5.0, 0.0, 1.0)  # Dies away over the last few seconds.
	wind = _base_wind + gust_now


## The season has turned: the climate picks a new spell at once.
func new_spell() -> void:
	_climate_timer = 0.0


func _update_climate(dt: float) -> void:
	var raining := 0
	for cloud in clouds:
		if is_instance_valid(cloud) and cloud.is_raining():
			raining += 1
	if natural:
		_climate_timer -= dt
		if _climate_timer <= 0.0:
			_climate_timer = Balance.CLIMATE_CHANGE_TIME * _rng.randf_range(0.6, 1.5)
			_climate = clampf(Balance.MOISTURE_BASE + _rng.randf_range(-1.0, 1.0) * Balance.CLIMATE_SWING + Seasons.climate_shift(), 0.05, 0.95)
	moisture += raining * Balance.MOISTURE_PER_RAIN * dt
	moisture = lerpf(moisture, _climate, 1.0 - exp(-dt / Balance.MOISTURE_RELAX_TIME))
	if _heat_time > 0.0:
		_heat_time -= dt
		moisture -= Balance.HEATWAVE_DRYING * dt
	moisture = clampf(moisture, 0.0, 1.0)
	dryness = clampf((Balance.DROUGHT_BELOW - moisture) / Balance.DROUGHT_BELOW, 0.0, 1.0)
	if _heat_time > 0.0:
		dryness = maxf(dryness, 0.6)
	if dryness > 0.5 and not _drought_announced:
		_drought_announced = true
		Events.say(Quips.crops_failed())
	elif dryness < 0.2:
		_drought_announced = false


func _update_fog_and_cold(dt: float) -> void:
	if natural:
		_fog_check -= dt
		if _fog_check <= 0.0:
			_fog_check = Balance.FOG_CHECK_TIME * _rng.randf_range(0.7, 1.3)
			if _fog_time <= 0.0 and moisture >= Balance.FOG_MOISTURE and wind.length() <= Balance.FOG_MAX_WIND \
					and _heat_time <= 0.0 and _rng.randf() < Balance.FOG_CHANCE:
				fog_bank(Balance.FOG_TIME, true)
	if _fog_time > 0.0:
		_fog_time -= dt
		if _fog_natural and (_heat_time > 0.0 or wind.length() > Balance.FOG_CLEAR_WIND):
			_fog_time = 0.0  # Burned off, or blown away; the god's fog holds.
	fog = move_toward(fog, 1.0 if _fog_time > 0.0 else 0.0, dt / Balance.FOG_ROLL_TIME)
	if fog <= 0.0 and _fog_announced:
		_fog_announced = false
		Events.say(Quips.fog_lifts())
	if _cold_time > 0.0:
		_cold_time -= dt
	var was_freezing := is_freezing()
	cold = move_toward(cold, 1.0 if _cold_time > 0.0 else 0.0, dt / Balance.COLD_SET_TIME)
	if was_freezing and not is_freezing():
		Events.say(Quips.thaw())
	if terrain:
		terrain.set_frost(cold)
	if Water.current:
		Water.current.set_ice(cold)


func _water_fields(dt: float) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("fields"):
		var field := node as Field
		if field:
			field.weather(rain_at(field.global_position), moisture, _heat_time > 0.0, dt, is_freezing())


func _blow_people_over(dt: float) -> void:
	var strength := wind.length()
	if strength < Balance.GALE_STRENGTH or not is_inside_tree():
		return
	var chance := (strength - Balance.GALE_STRENGTH) / Balance.GALE_STRENGTH * Balance.GALE_KNOCK_RATE * dt
	var push := Vector3(wind.x, 0.0, wind.y).normalized() * minf(strength * 0.2, 5.0) + Vector3.UP * 3.0
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_on_foot() and _rng.randf() < chance:
			v.knock(push, true)
			if _gale_message_time <= 0.0:
				# One message now and then, not one per person.
				_gale_message_time = GALE_MESSAGE_INTERVAL
				Settlement.tell(v.settlement, Quips.blown_over(v.villager_name))


## Marks everyone under heavy rain, so that those with nothing to do go
## home to shelter, and everyone under a downpour goes inside. Snow doesn't
## drive anyone in (the cold has its own rules).
func _soak() -> void:
	if not is_inside_tree():
		return
	var raining: Array[Cloud] = []
	for cloud in clouds:
		if is_instance_valid(cloud) and cloud.is_raining():
			raining.append(cloud)
	if raining.is_empty():
		return
	var frame := Engine.get_physics_frames()
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive():
			continue
		var heaviest := 0.0
		for cloud in raining:
			heaviest = maxf(heaviest, cloud.rain_at(v.global_position))
		if heaviest >= Balance.SHELTER_RAIN:
			v.rained_on_frame = frame
		if heaviest >= Balance.SHELTER_INDOORS_RAIN and not is_freezing():
			v.downpour_frame = frame


## A raining storm frightens everyone under it, a little at a time. Over a
## rival village inside the god's influence, that is awe.
func _storm_dread(dt: float) -> void:
	for cloud in clouds:
		if is_instance_valid(cloud) and cloud.kind == Cloud.Kind.STORM and cloud.is_raining():
			var p := cloud.global_position
			var ground := Vector3(p.x, terrain.height_at(p.x, p.z) if terrain else 0.0, p.z)
			Events.terrify(ground, Balance.STORM_DREAD * dt, cloud.radius)


func _storm_strike(cloud: Cloud) -> void:
	var spot := cloud.random_point_below(_rng)
	var y := terrain.height_at(spot.x, spot.y) if terrain else 0.0
	if y < Terrain.SEA_LEVEL:
		Effects.bolt(get_parent(), Vector3(spot.x, Cloud.ALTITUDE, spot.y), Vector3(spot.x, Terrain.SEA_LEVEL, spot.y), _rng.randi())
		return
	MiracleEffects.lightning_strike(get_parent(), Vector3(spot.x, y, spot.y), _rng)


func _blown_away(cloud: Cloud) -> bool:
	if cloud.is_held:
		return false
	var limit := (terrain.half_extent if terrain else 256.0) + 80.0
	var at := Vector2(cloud.global_position.x, cloud.global_position.z)
	# Only once it is heading further out: new clouds start off at the edge.
	return at.length() > limit and at.dot(wind + cloud.drift) > 0.0


## Clouds come in from upwind, somewhere across the island's width.
func _spawn_natural_cloud() -> void:
	var half := terrain.half_extent if terrain else 256.0
	var dir := wind.normalized() if wind.length() > 0.3 else Vector2.RIGHT
	var across := Vector2(-dir.y, dir.x)
	var at := -dir * (half + 30.0) + across * _rng.randf_range(-half * 0.8, half * 0.8)
	spawn_cloud(_natural_kind(), Vector3(at.x, 0.0, at.y))


func _scatter_clouds() -> void:
	var half := terrain.half_extent if terrain else 256.0
	for _k: int in target_cloud_count() / 2:
		var at := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half)) * 0.8
		var cloud := spawn_cloud(_natural_kind(), Vector3(at.x, 0.0, at.y))
		cloud.age = _rng.randf() * Cloud.PLAIN_LIFETIME * 0.5


func _natural_kind() -> Cloud.Kind:
	var r := _rng.randf()
	if moisture > 0.7 and r < Balance.NATURAL_STORM_CHANCE:
		return Cloud.Kind.STORM
	if r < (moisture - 0.3) * 1.2:
		return Cloud.Kind.RAIN
	return Cloud.Kind.PLAIN


func _update_light(dt: float) -> void:
	var cover := 0.0
	var half := terrain.half_extent if terrain else 256.0
	var area := PI * pow(half * 0.6, 2.0)
	for cloud in clouds:
		if not is_instance_valid(cloud):
			continue
		var weight := 0.3
		if cloud.kind == Cloud.Kind.RAIN:
			weight = 0.8
		elif cloud.kind == Cloud.Kind.STORM:
			weight = 1.6
		cover += PI * cloud.radius * cloud.radius * weight / area
	cover = clampf(cover * 4.0, 0.0, 1.0)
	overcast = lerpf(overcast, cover, 1.0 - exp(-dt / 4.0))
	var heat := 1.15 if _heat_time > 0.0 else 1.0
	var dim := lerpf(1.0, 0.45, overcast) * heat * lerpf(1.0, 0.55, fog)
	var sky := DayNight.current
	if sky:
		sky.sky_cover = clampf(0.25 + overcast * 0.75 + fog * 0.3, 0.0, 1.0)
		sky.apply_light(dim * _sun_energy, cold)  # The sun or moon, wherever it is.
	elif sun:
		sun.light_energy = _sun_energy * dim
		sun.light_color = Color.WHITE.lerp(COLD_LIGHT, cold * 0.6)
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		# DayNight has just set the hour's fill light; the weather dims it.
		var base := env.ambient_light_energy if sky else _ambient
		env.ambient_light_energy = base * lerpf(1.0, 0.8, overcast) * lerpf(1.0, 1.25, fog)
		env.fog_density = _fog * lerpf(1.0, 2.2, overcast) * lerpf(1.0, Balance.FOG_DENSITY, fog)
		var fog_color := _fog_color.lerp(FOG_COLOR, fog).lerp(COLD_LIGHT, cold * 0.3)
		env.fog_light_color = sky.tint_fog(fog_color) if sky else fog_color


static func _compass(v: Vector2) -> String:
	# x is east, z is south (the camera looks north at yaw 0).
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var k := posmod(roundi(v.angle() / (TAU / 8.0)), 8)
	return names[k]
