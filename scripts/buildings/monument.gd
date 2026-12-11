class_name Monument
extends StaticBody3D
## A monument to the god (roadmap step 62, Magpie's call; designed by
## Claude). The followers have only ever seen the god's hand, so their
## likeness of it is a colossal stone hand reaching up out of the ground,
## clawed, its palm towards the village, a red handprint on it.
##
## Its builders lay only the stepped plinth (the footings); masons then
## raise it in five stages, the work drawing stone and wood from the store
## as it goes. The higher it gets the more often a mason falls from it. The
## god can hurry it by setting a follower down on it: they are walled into
## the stone, worth a good part of a stage. Each stage finished widens the
## village's influence round it, frightens and awes the god's own, and awes
## every good village; the finished monument wins the island
## (design, "Spending people", The monument).

const COLLISION_LAYER := 8
## The plinth's footprint, and the finished height.
const SIZE := Vector3(12.0, 26.0, 12.0)
## How many stages raise it from the footings (stage 0) to the finished hand.
const STAGES := 5
## The height of its top at each stage (metres).
const TOPS := [1.4, 6.0, 11.0, 16.5, 21.5, 26.0]
## Where a follower set down on it is walled in: this close to its middle.
const CORE := 4.5

var work_slots := WorkSlots.new(Balance.MONUMENT_MASONS)
## The stage reached (0, footings, to STAGES, finished) and how far through
## the next (0 to 1).
var stage := 0
var progress := 0.0
## Followers walled into it, and masons who fell from it.
var immured := 0
var fallen := 0
var _stone_owed := 0.0
var _wood_owed := 0.0
var _visual: Node3D
var _collision: CollisionShape3D
var _rng := RandomNumberGenerator.new()
var _short_said := -1000.0


func _ready() -> void:
	add_to_group("monuments")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	_collision = CollisionShape3D.new()
	_collision.shape = BoxShape3D.new()
	add_child(_collision)
	_rng.randomize()
	_refresh()
	Structure.attach(self, Balance.TOUGHNESS.monument)


## Puts it back as saved.
func restore(saved_stage: int, saved_progress: float, saved_immured: int, saved_fallen: int) -> void:
	stage = clampi(saved_stage, 0, STAGES)
	progress = clampf(saved_progress, 0.0, 0.999)
	immured = saved_immured
	fallen = saved_fallen
	if is_inside_tree():
		_refresh()


func footprint_radius() -> float:
	return SIZE.x * 0.5


func is_finished() -> bool:
	return stage >= STAGES


func can_be_worked() -> bool:
	return not is_finished()


## The height of the stone so far (metres).
func top() -> float:
	return float(TOPS[clampi(stage, 0, STAGES)]) + (float(TOPS[mini(stage + 1, STAGES)]) - float(TOPS[stage])) * progress * 0.6


## Masons work round the plinth's foot, spread about it.
func work_position(from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var away := Vector3(from.x - global_position.x, 0.0, from.z - global_position.z)
	var a := atan2(away.z, away.x) + rng.randf_range(-0.6, 0.6)
	var r := SIZE.x * 0.5 + 1.2
	return global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)


## How far round it the village's influence reaches (metres).
func influence_radius() -> float:
	return Balance.MONUMENT_INFLUENCE + Balance.MONUMENT_INFLUENCE_STAGE * stage


## [param worker] lays [param amount] seconds of work on it. The work draws
## its share of stone and wood from the village's store; with the store out,
## nothing goes up. Up on it, a mason may fall. Returns whether it rose.
func labour(worker: Villager, amount: float) -> bool:
	if is_finished() or amount <= 0.0:
		return false
	var village := worker.settlement if worker else null
	var share := amount / Balance.MONUMENT_STAGE_WORK
	if village:
		_stone_owed += Balance.MONUMENT_STAGE_STONE * share
		_wood_owed += Balance.MONUMENT_STAGE_WOOD * share
		var stone := floori(_stone_owed)
		var wood := floori(_wood_owed)
		if int(village.stock.get("stone", 0)) < stone or int(village.stock.get("wood", 0)) < wood:
			_stone_owed -= Balance.MONUMENT_STAGE_STONE * share
			_wood_owed -= Balance.MONUMENT_STAGE_WOOD * share
			if Engine.get_process_frames() - _short_said > 600:
				_short_said = Engine.get_process_frames()
				village.report_shortage("stone" if int(village.stock.get("stone", 0)) < stone else "wood")
			return false
		if stone > 0:
			village.stock["stone"] = int(village.stock["stone"]) - stone
			_stone_owed -= stone
		if wood > 0:
			village.stock["wood"] = int(village.stock["wood"]) - wood
			_wood_owed -= wood
	_advance(share)
	if worker and stage >= 1 and _rng.randf() < Balance.MONUMENT_FALL_CHANCE * stage * amount:
		fall(worker)
	return true


## [param worker] falls from the top. From the lower stages they live.
func fall(worker: Villager) -> void:
	if worker == null or not worker.is_alive():
		return
	var away := Vector3(worker.global_position.x - global_position.x, 0.0, worker.global_position.z - global_position.z)
	away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	fallen += 1
	worker.global_position = global_position + away * 3.2 + Vector3.UP * top()
	worker.knock(away * 2.5 + Vector3.UP * 1.0)
	if top() > 9.0:
		Events.say(Quips.monument_fall(worker.villager_name))


## Walls [param villager] into it: their life goes into the stone.
## Returns whether it took them.
func immure(villager: Villager) -> bool:
	if is_finished() or villager == null or not villager.is_alive():
		return false
	var at := villager.global_position
	var village := Settlement.owner_of(self)
	immured += 1
	villager.die("immured")
	villager.visible = false
	villager.queue_free()
	Sound.play(&"immure", global_position)
	Events.terrify(at, Balance.MONUMENT_IMMURE_FEAR, Balance.WITNESS_RADIUS, true)
	Events.say(Quips.immured(villager.villager_name))
	if village:
		village.add_belief(Balance.MONUMENT_IMMURE_BELIEF)
	_advance(Balance.MONUMENT_IMMURE_WORK / Balance.MONUMENT_STAGE_WORK)
	return true


func _advance(share: float) -> void:
	progress += share
	while progress >= 1.0 and not is_finished():
		progress -= 1.0
		stage += 1
		_stage_done()
	if is_finished():
		progress = 0.0
	_place_scaffold()


func _stage_done() -> void:
	_refresh()
	var village := Settlement.owner_of(self)
	Sound.play(&"monument_stage", global_position)
	Events.terrify(global_position, Balance.MONUMENT_STAGE_FEAR, Balance.MONUMENT_STAGE_RADIUS, true)
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival and not rival.is_converted:
			rival.awe = minf(rival.awe + Balance.MONUMENT_STAGE_AWE, 1.0)
	if village:
		village.mark_influence_changed()
	Events.say(Quips.monument_stage(stage, STAGES))
	if is_finished():
		Chronicle.note(Quips.chronicle_monument(), 6.0)


## Shows the stone as far as it has risen, with scaffolding round the top
## while work goes on.
func _refresh() -> void:
	if _visual:
		_visual.queue_free()
	_visual = make_visual(stage)
	add_child(_visual)
	var box := _collision.shape as BoxShape3D
	var h := float(TOPS[stage])
	box.size = Vector3(SIZE.x * (0.9 if stage == 0 else 0.55), h, SIZE.z * (0.9 if stage == 0 else 0.55))
	_collision.position = Vector3(0.0, h * 0.5, 0.0)
	_place_scaffold()
	# The damage follows the stone as it rises, and stays on the new look.
	var structure := Structure.of(self)
	if structure and structure.building:
		structure.refit()
		structure.visual_changed()


func _place_scaffold() -> void:
	if _visual == null:
		return
	var scaffold := _visual.get_node_or_null("scaffold") as Node3D
	if scaffold:
		scaffold.visible = not is_finished()


## The monument at [param stage]: the artist's model shows its node
## stage_<n> (and its scaffold), the placeholder builds it in code.
static func make_visual(at_stage := STAGES) -> Node3D:
	var custom := Assets.instance_or_null(Assets.MONUMENT)
	if custom:
		var found := false
		for k: int in STAGES + 1:
			var node := custom.find_child("stage_%d" % k, true, false) as Node3D
			if node:
				node.visible = k == at_stage
				found = true
		if found or at_stage == STAGES:
			return custom
		custom.free()
	var root := Node3D.new()
	var basalt := _material(Color(0.13, 0.12, 0.13))
	var stone := _material(Color(0.36, 0.33, 0.32))
	var claw := _material(Color(0.22, 0.04, 0.07))
	var earth := _material(Color(0.36, 0.21, 0.13))
	var wood := _material(Color(0.30, 0.20, 0.12))
	var red := _material(Color(0.95, 0.2, 0.3))
	red.emission_enabled = true
	red.emission = Color(0.95, 0.2, 0.3)
	red.emission_energy_multiplier = 1.2
	_box(root, Vector3(SIZE.x + 2.0, 0.08, SIZE.z + 2.0), Vector3(0.0, 0.04, 0.0), earth)
	# The stepped plinth.
	_box(root, Vector3(SIZE.x, 0.7, SIZE.z), Vector3(0.0, 0.35, 0.0), basalt)
	_box(root, Vector3(SIZE.x - 2.4, 0.7, SIZE.z - 2.4), Vector3(0.0, 1.05, 0.0), basalt)
	var top := float(TOPS[clampi(at_stage, 0, STAGES)])
	if at_stage >= 1:
		# The forearm, rising out of the plinth, as high as it has got.
		var arm_top := minf(top, 11.0)
		_cylinder(root, 2.3, 2.7, arm_top - 1.4, Vector3(0.0, 1.4 + (arm_top - 1.4) * 0.5, 0.0), stone)
	if at_stage >= 3:
		# The wrist and the palm, facing the village (+Z), the red handprint on it.
		_box(root, Vector3(5.6, 5.5, 2.4), Vector3(0.0, 13.75, 0.0), stone)
		var print_mark := _box(root, Vector3(2.2, 2.4, 0.06), Vector3(0.0, 14.2, 1.23), red)
		print_mark.name = "handprint"
	if at_stage >= 4:
		# The fingers, reaching up; claws once it is finished.
		var finger_len := 5.0 if at_stage == 4 else 9.0
		for x: float in [-2.0, -0.65, 0.65, 2.0]:
			var len := finger_len * (0.85 if absf(x) > 1.5 else 1.0)
			var f := _cylinder(root, 0.55, 0.65, len, Vector3(x, 16.5 + len * 0.5, 0.0), stone)
			f.rotation.x = -0.12  # Curling forward, over the village.
			if at_stage >= STAGES:
				var c := _cylinder(root, 0.0, 0.5, 1.4, Vector3(x, 16.5 + len + 0.6, 0.35), claw)
				c.rotation.x = -0.5
		# The thumb, out to the side.
		var thumb := _cylinder(root, 0.6, 0.7, 4.0, Vector3(3.4, 13.5, 0.3), stone)
		thumb.rotation.z = -0.7
	if at_stage < STAGES:
		# Scaffolding of lashed poles round the work, a little above it.
		var scaffold := Node3D.new()
		scaffold.name = "scaffold"
		root.add_child(scaffold)
		var h := top + 2.5
		for corner: Vector2 in [Vector2(-3.6, -3.6), Vector2(3.6, -3.6), Vector2(-3.6, 3.6), Vector2(3.6, 3.6)]:
			_box(scaffold, Vector3(0.22, h, 0.22), Vector3(corner.x, h * 0.5, corner.y), wood)
		var y := 3.0
		while y < h:
			for side: float in [-3.6, 3.6]:
				_box(scaffold, Vector3(7.4, 0.14, 0.14), Vector3(0.0, y, side), wood)
				_box(scaffold, Vector3(0.14, 0.14, 7.4), Vector3(side, y, 0.0), wood)
			y += 3.0
		_box(scaffold, Vector3(7.6, 0.12, 7.6), Vector3(0.0, h - 0.6, 0.0), wood).transparency = 0.5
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


static func _cylinder(parent: Node3D, top_radius: float, bottom_radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_radius
	c.bottom_radius = bottom_radius
	c.height = height
	c.radial_segments = 14
	mesh.mesh = c
	mesh.position = at
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
