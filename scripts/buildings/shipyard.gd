class_name Shipyard
extends StaticBody3D
## The shipyard (roadmap 55; designed by Claude): a slipway of logs running
## down into the water, a reed shed and piles of timber. Its boatwrights
## (roadmap 79) build a hull on the slipway in four stages you can see (a
## log, hollowed, ribbed, rigged), paying wood as they go, and launch it:
## crossing boats up to SHIPYARD_BOATS, then a war canoe. They also mend a
## holed war canoe at the dock. A follower dropped on a hull in its last
## stage puts blood on the bow, and the boat it becomes is blessed. Boats
## carry anyone whose way lies across the water (see Fleet). It must stand
## within SHIPYARD_SHORE metres of the water's edge. Reed and timber burn.

enum Build { NONE, BOAT, WAR_CANOE }

const COLLISION_LAYER := 8
const SIZE := Vector3(8.0, 3.4, 6.0)
## Where the hull lies on the slipway, from the yard's origin.
const HULL_AT := Vector3(2.2, 0.15, 0.6)

## Seconds of work done on the hull on the slipway, and what it will be.
var hull := 0.0
var hull_build := Build.NONE
## Blood on this hull's bow.
var blessed_next := false
## Seconds of work done mending the boat at the dock.
var mending := 0.0
var work_slots := WorkSlots.new(Balance.SHIPYARD_WRIGHTS)

var _dock := Vector3.INF
var _wood_owed := 0.0
var _stone_owed := 0.0
var _short_said := -100000
var _hull_model: Node3D
var _hull_stages: Array[Node3D] = []


func _ready() -> void:
	add_to_group("shipyards")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, SIZE.y, 3.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(-2.0, SIZE.y * 0.5, -1.2)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.shipyard)
	_hull_model = make_hull_stages()
	_hull_model.position = HULL_AT
	add_child(_hull_model)
	for k: int in 4:
		var stage := _hull_model.find_child("stage_%d" % k, true, false) as Node3D
		if stage:
			_hull_stages.append(stage)
	_show_hull()


func _physics_process(delta: float) -> void:
	step(delta)


func footprint_radius() -> float:
	return 3.6


## The village it belongs to: whoever owns it now (an absorbed village's
## yard works for its new owner), or the village it was built in.
func village() -> Settlement:
	var owner_village := Settlement.owner_of(self)
	return owner_village if owner_village else get_parent() as Settlement


## Nothing happens here without boatwrights (roadmap 79): see [method
## labour].
func step(_dt: float) -> void:
	pass


## What the slipway builds next: crossing boats up to its limit, then war
## canoes; nothing once it has them all.
func next_build() -> Build:
	if Fleet.current == null:
		return Build.NONE
	if Fleet.current.boats_of(self).size() < Balance.SHIPYARD_BOATS:
		return Build.BOAT
	if Fleet.current.war_canoes_of(self).size() < Balance.SHIPYARD_WAR_CANOES:
		return Build.WAR_CANOE
	return Build.NONE


## A holed boat of this yard's moored at its dock, or null.
func boat_to_mend() -> WarCanoe:
	if Fleet.current == null:
		return null
	for boat in Fleet.current.war_canoes_of(self):
		var war := boat as WarCanoe
		if war and war.is_damaged() and war.state == Boat.State.MOORED:
			return war
	return null


func can_be_worked() -> bool:
	return village() != null and dock_point() != Vector3.INF and (hull > 0.0 or next_build() != Build.NONE or boat_to_mend() != null)


## Boatwrights work along the slipway, either side of the hull.
func work_position(from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var side := 1.0 if global_basis.x.dot(from - global_position) > 0.0 else -1.0
	var along := rng.randf_range(-1.6, 1.6)
	return to_global(HULL_AT + Vector3(side * 1.4, 0.0, along))


## The middle of the hull on the slipway, in the world.
func hull_point() -> Vector3:
	return to_global(HULL_AT)


## Which of the four stages the hull is at, or -1 with none begun.
func hull_stage() -> int:
	if hull <= 0.0:
		return -1
	return clampi(floori(4.0 * hull / _work_for(hull_build)), 0, 3)


func _work_for(build: Build) -> float:
	return Balance.WAR_CANOE_WORK if build == Build.WAR_CANOE else Balance.BOAT_WORK


## [param worker] puts [param amount] seconds of work in: mending first,
## then the hull on the slipway, paying the hull's wood (and a war canoe's
## stone) as it goes. With the store out, nothing is done. Returns whether
## any work was done.
func labour(worker: Villager, amount: float) -> bool:
	var v := village()
	if v == null or amount <= 0.0:
		return false
	var patient := boat_to_mend()
	if patient:
		if not _pay(v, Balance.MEND_WOOD * amount / Balance.MEND_WORK, 0.0):
			return false
		mending += amount
		if mending >= Balance.MEND_WORK:
			mending = 0.0
			patient.mend()
		return true
	if hull <= 0.0:
		hull_build = next_build()
		if hull_build == Build.NONE:
			return false
	var work := _work_for(hull_build)
	var share := amount / work
	var wood := (Balance.WAR_CANOE_WOOD if hull_build == Build.WAR_CANOE else Balance.BOAT_WOOD) * share
	var stone := (Balance.WAR_CANOE_STONE if hull_build == Build.WAR_CANOE else 0) * share
	if not _pay(v, wood, stone):
		return false
	hull += amount
	if hull >= work - 0.001:
		_launch(v)
	_show_hull()
	return true


## Takes [param wood] and [param stone] from [param v]'s store, whole
## units at a time. False (and nothing taken) if it hasn't got them.
func _pay(v: Settlement, wood: float, stone: float) -> bool:
	_wood_owed += wood
	_stone_owed += stone
	var w := floori(_wood_owed + 0.0001)
	var st := floori(_stone_owed + 0.0001)
	if int(v.stock.get("wood", 0)) < w or int(v.stock.get("stone", 0)) < st:
		_wood_owed -= wood
		_stone_owed -= stone
		if Engine.get_process_frames() - _short_said > 600:
			_short_said = Engine.get_process_frames()
			v.report_shortage("wood" if int(v.stock.get("wood", 0)) < w else "stone")
		return false
	if w > 0:
		v.take_resource("wood", w)
		_wood_owed -= w
	if st > 0:
		v.take_resource("stone", st)
		_stone_owed -= st
	return true


## The hull is finished: down the slipway it goes.
func _launch(v: Settlement) -> void:
	var war := hull_build == Build.WAR_CANOE
	var first := Fleet.current.boats_of_village(v).is_empty()
	var boat := Fleet.current.launch(self, war, blessed_next)
	hull = 0.0
	hull_build = Build.NONE
	blessed_next = false
	_wood_owed = 0.0
	_stone_owed = 0.0
	Sound.play(&"launch", dock_point())
	Sound.play(&"splash", dock_point())
	if war:
		v.say(Quips.war_canoe_launched(v.good, boat.blessed))
	elif first:
		v.say(Quips.boat_launched(v.good))
	elif boat.blessed:
		v.say(Quips.blessed_boat_launched())


## A follower dropped on the hull while it's being rigged: killed on it, a
## libation, and the boat it becomes is blessed. False if the hull isn't
## that far on (or there is none).
func bless_with(victim: Villager) -> bool:
	if victim == null or not victim.is_alive() or hull_stage() < 3 or blessed_next:
		return false
	blessed_next = true
	victim.die("sacrificed")
	Sound.play(&"sacrifice", hull_point())
	Effects.sacrifice(get_parent(), hull_point() + Vector3.UP * 0.6, 0.8)
	Events.terrify(hull_point(), Balance.FEAR_OF_DEATH, Balance.WITNESS_RADIUS)
	var v := village()
	if v:
		v.add_belief(Balance.BLOOD_BOW_BELIEF)
		v.say(Quips.blood_on_the_bow(victim.villager_name))
	return true


## The shipyard whose hull is under [param point], or null.
static func hull_at(tree: SceneTree, point: Vector3, settlement: Settlement) -> Shipyard:
	for node in tree.get_nodes_in_group("shipyards"):
		var yard := node as Shipyard
		if yard == null or (settlement and not Jobs.belongs_to(yard, settlement)) or yard.hull <= 0.0:
			continue
		var p := yard.hull_point()
		if Vector2(p.x - point.x, p.z - point.z).length() <= 3.0:
			return yard
	return null


## Shows the stage the hull is at (none with nothing begun), scaled to
## what it will be.
func _show_hull() -> void:
	if _hull_model == null:
		return
	var stage := hull_stage()
	_hull_model.visible = stage >= 0
	var length := WarCanoe.WAR_LENGTH if hull_build == Build.WAR_CANOE else Boat.LENGTH
	_hull_model.scale = Vector3.ONE * (length / Boat.LENGTH)
	for k: int in _hull_stages.size():
		_hull_stages[k].visible = k == stage


## For the save: the hull and what this yard has afloat.
func capture() -> Dictionary:
	var out := {"hull": hull, "build": int(hull_build), "blessed_next": blessed_next, "mending": mending}
	if Fleet.current:
		var boats := Fleet.current.boats_of(self)
		var war := Fleet.current.war_canoes_of(self)
		out["boats"] = boats.size()
		out["war"] = war.size()
		out["blessed_boats"] = boats.filter(func(b: Boat) -> bool: return b.blessed).size()
		out["blessed_war"] = war.filter(func(b: Boat) -> bool: return b.blessed).size()
	return out


func apply(data: Dictionary) -> void:
	hull = float(data.get("hull", 0.0))
	hull_build = int(data.get("build", Build.BOAT if hull > 0.0 else Build.NONE)) as Build
	blessed_next = bool(data.get("blessed_next", false))
	mending = float(data.get("mending", 0.0))
	if Fleet.current:
		var blessed_boats := int(data.get("blessed_boats", 0))
		for k: int in int(data.get("boats", 0)):
			Fleet.current.launch(self, false, k < blessed_boats)
		var blessed_war := int(data.get("blessed_war", 0))
		for k: int in int(data.get("war", 0)):
			Fleet.current.launch(self, true, k < blessed_war)
	_show_hull()


## The open water by the shipyard where its boats moor, or INF if the
## water has gone (the land rose).
func dock_point() -> Vector3:
	var terrain := village().terrain if village() else null
	if terrain == null:
		return _dock
	var sea := terrain.sea_grid()
	if _dock == Vector3.INF or not sea.is_sailable(sea.cell_of(_dock)):
		_dock = sea.nearest_water(global_position)
	return _dock


## Where people wait on the shore to board, near the shipyard.
func shore_point() -> Vector3:
	var terrain := village().terrain if village() else null
	if terrain == null:
		return global_position
	var mass := terrain.landmass_at(global_position.x, global_position.z)
	var p := terrain.shore_of(mass, dock_point() if dock_point() != Vector3.INF else global_position)
	return p if p != Vector3.INF else global_position


## A village landed on an island with no way back (a good god arriving
## offshore): a shipyard on the shore nearest [param near], finished, and a
## boat at its dock. Returns the shipyard, or null if there is no shore.
static func found_for(v: Settlement, near: Vector3) -> Shipyard:
	var terrain := v.terrain
	var mass := terrain.landmass_at(near.x, near.z)
	var shore := terrain.shore_of(mass, near)
	if shore == Vector3.INF:
		return null
	# Step inland from the water's edge until there's room to build.
	var inland := Vector3(near.x - shore.x, 0.0, near.z - shore.z).normalized()
	# The slipway (+Z) runs down to the water.
	var quarter := posmod(roundi(atan2(-inland.x, -inland.z) / (PI * 0.5)), 4)
	for k: int in 8:
		var at := shore + inland * (4.0 + k * 1.5)
		at.y = terrain.height_at(at.x, at.z)
		if v.can_place(BuildingDefs.Kind.SHIPYARD, at, quarter, true) == "":
			var yard := v.build_now(BuildingDefs.Kind.SHIPYARD, at, quarter) as Shipyard
			if yard and Fleet.current:
				Fleet.current.launch(yard)
			return yard
	return null


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.5


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.6


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Shipyard"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("shipyard"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a reed shed at the back (its roof
## under `roof`), a slipway of logs running out on +Z with a half-built
## hull on it, and stacked timber.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.SHIPYARD)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := VillageStyle.material(Color(0.28, 0.19, 0.12))
	var wood := VillageStyle.material(Color(0.45, 0.31, 0.18))
	var reed := VillageStyle.material(Color(0.62, 0.50, 0.29))
	var fresh := VillageStyle.material(Color(0.66, 0.50, 0.32))
	# The shed: four posts and a sloping reed roof.
	for corner: Vector2 in [Vector2(-3.7, -2.7), Vector2(-0.3, -2.7), Vector2(-3.7, 0.3), Vector2(-0.3, 0.3)]:
		VillageStyle._add(root, _box_mesh(Vector3(0.18, 2.6, 0.18)), Vector3(corner.x, 1.3, corner.y), bark)
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	var slab := VillageStyle._add(roof, _box_mesh(Vector3(4.2, 0.18, 3.8)), Vector3(-2.0, 2.75, -1.2), reed)
	slab.rotation.x = -0.18
	# Timber stacked under the shed.
	for k: int in 4:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.16
		log_mesh.bottom_radius = 0.16
		log_mesh.height = 3.0
		var timber := VillageStyle._add(root, log_mesh, Vector3(-2.0, 0.18 + (k / 2) * 0.3, -2.0 + (k % 2) * 0.34), wood)
		timber.rotation.z = PI * 0.5
	# The slipway: two rails of logs running down to the water on +Z.
	for x: float in [1.4, 3.0]:
		var rail := CylinderMesh.new()
		rail.top_radius = 0.14
		rail.bottom_radius = 0.14
		rail.height = 6.4
		var r := VillageStyle._add(root, rail, Vector3(x, 0.12, 0.6), bark)
		r.rotation.x = PI * 0.5
	# Chocks on the slipway for the hull to sit on.
	for z: float in [-1.0, 0.6, 2.2]:
		VillageStyle._add(root, _box_mesh(Vector3(1.4, 0.14, 0.3)), Vector3(2.2, 0.2, z), fresh)
	return root


## The hull on the slipway in its four stages (WI-82 `hull_stages.glb`,
## sibling nodes `stage_0` to `stage_3`), or a placeholder: a felled log,
## a hollowed one, one with outrigger poles lashed on, and one with its
## mast stepped and sail furled. Built for the crossing boat's length.
static func make_hull_stages() -> Node3D:
	var custom := Assets.instance_or_null(Assets.HULL_STAGES)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := VillageStyle.material(Color(0.28, 0.19, 0.12))
	var fresh := VillageStyle.material(Color(0.66, 0.50, 0.32))
	var inside := VillageStyle.material(Color(0.45, 0.31, 0.18))
	var sail := VillageStyle.material(Color(0.62, 0.47, 0.30))
	for k: int in 4:
		var stage := Node3D.new()
		stage.name = "stage_%d" % k
		root.add_child(stage)
		var body := CapsuleMesh.new()
		body.radius = 0.55
		body.height = Boat.LENGTH
		var h := VillageStyle._add(stage, body, Vector3(0.0, 0.5, 0.0), bark if k == 0 else fresh, Vector3(1.0, 1.0 if k == 0 else 0.55, 1.0))
		h.rotation.x = PI * 0.5
		if k >= 1:
			VillageStyle._add(stage, _box_mesh(Vector3(0.7, 0.06, Boat.LENGTH * 0.78)), Vector3(0.0, 0.78, 0.0), inside)
		if k >= 2:
			for z: float in [-1.4, 1.4]:
				var boom := VillageStyle._add(stage, _box_mesh(Vector3(2.4, 0.08, 0.08)), Vector3(1.05, 0.8, z), bark)
				boom.name = "boom"
			var float_mesh := CapsuleMesh.new()
			float_mesh.radius = 0.16
			float_mesh.height = Boat.LENGTH * 0.6
			var f := VillageStyle._add(stage, float_mesh, Vector3(2.1, 0.5, 0.0), bark)
			f.rotation.x = PI * 0.5
		if k == 3:
			var mast := CylinderMesh.new()
			mast.top_radius = 0.05
			mast.bottom_radius = 0.07
			mast.height = 4.2
			VillageStyle._add(stage, mast, Vector3(0.0, 2.7, -0.9), bark)
			VillageStyle._add(stage, _box_mesh(Vector3(0.3, 0.3, 2.2)), Vector3(0.0, 1.0, -0.9), sail)
	return root


static func _box_mesh(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box
