class_name VillageMood
extends Node
## Shows each village's mood on the land and on its shrine (design, "Hope"
## and "Fear and despair"): hope warms the ground round a village towards
## the good god's gold, despair drains it grey, fear darkens it under a cold
## shade, and a good village's shrine glows as brightly as its people hope.
## Eased, so a blessing or a massacre shows over seconds.

const UPDATE := 0.25
const EASE := 1.2  # Per second.
## How strongly the mood shows: hope minus despair, scaled and clamped.
const STRENGTH := 1.4
const SHRINE_LIGHT_ENERGY := 4.0

var terrain: Terrain
var _timer := 0.0
var _shown := {}  # Settlement -> the mood drawn now
var _fear_shown := {}  # Settlement -> the fear drawn now
var _lights := {}  # Temple -> OmniLight3D


static func mood_of(settlement: Settlement) -> float:
	return clampf((settlement.average_hope() - settlement.average_despair()) * STRENGTH, -1.0, 1.0)


## How dark the land round [param settlement] is: nothing below
## FEAR_SHOWS_FROM average fear, full at FEAR_SHOWS_FULL.
static func fear_of(settlement: Settlement) -> float:
	return smoothstep(Balance.FEAR_SHOWS_FROM, Balance.FEAR_SHOWS_FULL, settlement.average_fear())


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	var dt := UPDATE - _timer
	_timer = UPDATE
	var zones := PackedVector4Array()
	var fears := PackedFloat32Array()
	var alive := {}
	for node in get_tree().get_nodes_in_group("settlements"):
		var settlement := node as Settlement
		if settlement == null or settlement.is_converted or settlement.villagers.is_empty():
			continue
		if settlement.storehouse == null or not is_instance_valid(settlement.storehouse):
			continue
		alive[settlement] = true
		var target := mood_of(settlement)
		var shown: float = _shown.get(settlement, target)
		shown = move_toward(shown, target, EASE * dt)
		_shown[settlement] = shown
		var at := settlement.storehouse.global_position
		zones.append(Vector4(at.x, at.z, Balance.MOOD_RADIUS, shown))
		var fear := move_toward(float(_fear_shown.get(settlement, 0.0)), fear_of(settlement), EASE * dt)
		_fear_shown[settlement] = fear
		fears.append(fear)
		_light_shrine(settlement, dt)
	for settlement in _shown.keys():
		if not alive.has(settlement):
			_shown.erase(settlement)
			_fear_shown.erase(settlement)
	for temple in _lights.keys():
		if not is_instance_valid(temple) or not temple.good:
			if is_instance_valid(_lights[temple]):
				_lights[temple].queue_free()
			_lights.erase(temple)
	if terrain:
		terrain.set_moods(zones, fears)


## A good village's shrine glows gold with its people's hope.
func _light_shrine(settlement: Settlement, dt: float) -> void:
	if not settlement.good:
		return
	var shrine := settlement.temple()
	if shrine == null or not shrine.good:
		return
	var light: OmniLight3D = _lights.get(shrine)
	if light == null or not is_instance_valid(light):
		light = OmniLight3D.new()
		light.name = "HopeLight"
		light.light_color = Temple.GOOD_GLOW
		light.omni_range = 22.0
		light.shadow_enabled = false
		light.position = Vector3(0.0, 7.5, 5.0)
		light.light_energy = 0.0
		shrine.add_child(light)
		_lights[shrine] = light
	var target := settlement.average_hope() * SHRINE_LIGHT_ENERGY
	light.light_energy = move_toward(light.light_energy, target, SHRINE_LIGHT_ENERGY * 0.5 * dt)
