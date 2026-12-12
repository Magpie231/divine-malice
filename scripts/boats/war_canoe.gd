class_name WarCanoe
extends Boat
## A war canoe (roadmap 79; designed by Claude): a long dugout seating
## twelve, outriggers both sides, a carved prow with the god's eye. A
## shipyard builds one once its village has its crossing boats. Raids that
## must cross the sea sail in it, so the whole party lands at once, and
## archers aboard shoot at the enemy from the water. Lightning or a fireball
## holes it rather than sinking it: a second hole sends it down. A holed
## canoe goes slower until the boatwrights mend it at its dock.

const WAR_LENGTH := 12.0

var holes := 0

var _volley := 0.0


func _make_model() -> Node3D:
	return make_war_visual(village != null and village.good)


func seats() -> int:
	return Balance.WAR_CANOE_SEATS


func speed() -> float:
	return super.speed() * (Balance.WAR_CANOE_HOLED_SPEED if holes > 0 else 1.0)


## Whether its boatwrights have something to mend.
func is_damaged() -> bool:
	return holes > 0 and state != State.SUNK


func mend() -> void:
	holes = maxi(holes - 1, 0)


func seat_point(k: int) -> Vector3:
	var n := seats()
	var along := -4.5 + (k % n) * 9.0 / maxf(n - 1, 1)
	return global_transform * Vector3(0.0, 0.2, along)


## A fireball or a bolt: a hole the first time, the bottom of the sea the
## second.
func strike() -> void:
	if state == State.SUNK:
		return
	holes += 1
	if holes >= Balance.WAR_CANOE_HOLES:
		sink()
		return
	Sound.play(&"crumble", global_position)
	Effects.sea_splash(get_parent(), global_position, 2.0)
	if village:
		village.say(Quips.war_canoe_holed(village.good))


func step(dt: float, fleet: Fleet) -> void:
	super.step(dt, fleet)
	if state in [State.SAILING, State.RUN_UP, State.UNLOADING, State.LOADING]:
		_shoot(dt)


## Archers aboard loose at enemies in range of the water.
func _shoot(dt: float) -> void:
	_volley -= dt
	if _volley > 0.0:
		return
	_volley = Balance.ARCHER_DRAW_TIME
	for v: Villager in passengers:
		if not is_instance_valid(v) or not v.is_alive() or v.arms != Jobs.Arms.BOW or v.job != Jobs.Job.SOLDIER:
			continue
		var foe := v.boat_foe(global_position, Balance.WAR_CANOE_SHOOT_RANGE)
		if foe:
			v.loose_from_boat(foe)


# --- Look ---------------------------------------------------------------

## The artist's war canoe (its `pennant` shown only with blood on the bow),
## or a placeholder: a long dark hull, floats both sides, a carved prow with
## a red eye, a row of shields and a short mast for the pennant.
static func make_war_visual(bleached := false) -> Node3D:
	var custom := Assets.instance_or_null(Assets.WAR_CANOE_GOOD if bleached else Assets.WAR_CANOE)
	if custom == null and bleached:
		custom = Assets.instance_or_null(Assets.WAR_CANOE)
	if custom:
		return custom
	var root := Node3D.new()
	var hull := VillageStyle.material(Color(0.24, 0.16, 0.10) if not bleached else Color(0.70, 0.64, 0.52))
	var inside := VillageStyle.material(Color(0.16, 0.10, 0.07))
	var pole := VillageStyle.material(Color(0.42, 0.30, 0.18))
	var hide := VillageStyle.material(Color(0.55, 0.40, 0.26) if not bleached else Color(0.88, 0.84, 0.72))
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.95, 0.20, 0.30) if not bleached else Color(1.0, 0.82, 0.38)
	eye.emission_enabled = true
	eye.emission = eye.albedo_color
	eye.emission_energy_multiplier = 1.2
	var body := CapsuleMesh.new()
	body.radius = 0.6
	body.height = WAR_LENGTH
	var h := VillageStyle._add(root, body, Vector3(0.0, 0.05, 0.0), hull, Vector3(1.0, 0.55, 1.0))
	h.rotation.x = PI * 0.5
	h.name = "Hull"
	var hollow := BoxMesh.new()
	hollow.size = Vector3(0.8, 0.06, WAR_LENGTH * 0.8)
	VillageStyle._add(root, hollow, Vector3(0.0, 0.33, 0.0), inside)
	for side: float in [-1.0, 1.0]:
		var float_mesh := CapsuleMesh.new()
		float_mesh.radius = 0.18
		float_mesh.height = WAR_LENGTH * 0.55
		var f := VillageStyle._add(root, float_mesh, Vector3(side * 2.2, 0.02, 0.0), hull)
		f.rotation.x = PI * 0.5
		for z: float in [-2.0, 2.0]:
			var boom := CylinderMesh.new()
			boom.top_radius = 0.05
			boom.bottom_radius = 0.05
			boom.height = 2.3
			var b := VillageStyle._add(root, boom, Vector3(side * 1.1, 0.36, z), pole)
			b.rotation.z = PI * 0.5
		for k: int in 5:
			var shield := CylinderMesh.new()
			shield.top_radius = 0.32
			shield.bottom_radius = 0.32
			shield.height = 0.05
			var s := VillageStyle._add(root, shield, Vector3(side * 0.62, 0.45, -3.6 + k * 1.8), hide)
			s.rotation.z = PI * 0.5
	var prow := BoxMesh.new()
	prow.size = Vector3(0.22, 1.6, 0.4)
	var p := VillageStyle._add(root, prow, Vector3(0.0, 0.9, -WAR_LENGTH * 0.5 + 0.3), hull)
	p.rotation.x = -0.3
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.12
	eye_mesh.height = 0.24
	VillageStyle._add(root, eye_mesh, Vector3(0.0, 1.35, -WAR_LENGTH * 0.5 + 0.05), eye)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.04
	mast.bottom_radius = 0.06
	mast.height = 2.6
	VillageStyle._add(root, mast, Vector3(0.0, 1.5, -2.0), pole)
	return root
