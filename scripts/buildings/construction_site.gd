class_name ConstructionSite
extends StaticBody3D
## A building in progress. Builders fetch its materials from the store and
## carry them here; once everything is on site, they work until it is done
## and the finished building replaces the site. The hand can speed things
## up by dropping uprooted trees and boulders on it.

signal completed(site: ConstructionSite, building: Node3D)

const COLLISION_LAYER := 8
const INTAKE_INTERVAL := 0.25
## The order builders fetch materials in.
const MATERIAL_ORDER := ["wood", "stone"]

var kind := BuildingDefs.Kind.HOUSE
## Quarter-turns about Y.
var quarter := 0
var settlement: Settlement
var terrain: Terrain
var work_slots := WorkSlots.new(Balance.SITE_BUILDERS)

var cost := {}
var delivered := {}
var work_done := 0.0
var work_needed := 1.0

var _incoming := {}  # villager -> {"kind": String, "amount": int}
var _finished := false
var _intake: Area3D
var _intake_timer := 0.0
var _rising: Node3D
var _whitewashed := false
var _piles := {}  # resource -> Node3D: the artist's pile (WI-92) or a placeholder block


func _ready() -> void:
	add_to_group("sites")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	cost = BuildingDefs.cost(kind).duplicate()
	for resource: String in cost.keys():
		if int(cost[resource]) <= 0:
			cost.erase(resource)  # Nothing owed: no "0/0 stone", no empty pile.
	for resource: String in cost:
		delivered[resource] = 0
	work_needed = BuildingDefs.work(kind)
	rotation.y = quarter * PI * 0.5
	var footprint := BuildingDefs.size(kind)
	var shape := BoxShape3D.new()
	shape.size = Vector3(footprint.x, 0.6, footprint.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.3
	add_child(collision)
	_whitewashed = kind in [BuildingDefs.Kind.PEST_HOUSE, BuildingDefs.Kind.GRAVEYARD] and settlement != null and settlement.good
	_build_visual(footprint)
	_intake = Area3D.new()
	_intake.collision_layer = 0
	_intake.collision_mask = Grabbable.COLLISION_LAYER
	var box := BoxShape3D.new()
	box.size = Vector3(footprint.x + 4.0, 8.0, footprint.y + 4.0)
	var area_shape := CollisionShape3D.new()
	area_shape.shape = box
	area_shape.position.y = 2.0
	_intake.add_child(area_shape)
	add_child(_intake)
	_update_visual()


func display_name() -> String:
	return BuildingDefs.display_name(kind)


func footprint_rect() -> Rect2:
	return BuildingDefs.footprint_rect(global_position, BuildingDefs.size(kind), quarter)


func footprint_radius() -> float:
	var s := BuildingDefs.size(kind)
	return minf(s.x, s.y) * 0.5


func can_be_worked() -> bool:
	return not _finished


func is_finished() -> bool:
	return _finished


# --- Materials ----------------------------------------------------------

## Amount of [param resource] still missing, not counting what is on its way.
func missing(resource: String) -> int:
	return maxi(0, cost.get(resource, 0) - delivered.get(resource, 0))


## Amount of [param resource] nobody has promised to bring yet.
func unclaimed(resource: String) -> int:
	var due := missing(resource)
	for v in _incoming:
		var entry: Dictionary = _incoming[v]
		if entry.kind == resource and is_instance_valid(v):
			due -= entry.amount
	return maxi(0, due)


## The next material someone should fetch, or "" if it is all covered.
func next_need() -> String:
	for resource: String in MATERIAL_ORDER:
		if unclaimed(resource) > 0:
			return resource
	return ""


func materials_complete() -> bool:
	for resource: String in cost:
		if missing(resource) > 0:
			return false
	return true


## [param villager] promises to bring [param amount] of [param resource].
func reserve(villager: Node, resource: String, amount: int) -> void:
	_incoming[villager] = {"kind": resource, "amount": amount}


func cancel(villager: Node) -> void:
	_incoming.erase(villager)


## Hands over materials. Returns how much was used; any surplus stays with
## whoever brought it.
func deliver(villager: Node, resource: String, amount: int) -> int:
	cancel(villager)
	var used := mini(amount, missing(resource))
	if used > 0:
		delivered[resource] += used
		_update_visual()
	return used


# --- Work ---------------------------------------------------------------

## Adds [param seconds] of building work. Does nothing until the materials
## are all here. Finishes the building when the work is done.
func add_work(seconds: float) -> void:
	if _finished or not materials_complete():
		return
	work_done += seconds
	_update_visual()
	if work_done >= work_needed:
		_complete()


## 0 to 1: half for materials, half for work.
func progress() -> float:
	var total := 0
	var have := 0
	for resource: String in cost:
		total += cost[resource]
		have += delivered[resource]
	var materials := float(have) / total if total > 0 else 1.0
	return 0.5 * materials + 0.5 * clampf(work_done / work_needed, 0.0, 1.0)


## A spot just outside the footprint, on the side facing [param from].
func work_position(from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var local := to_local(from)
	var angle := atan2(local.z, local.x) + rng.randf_range(-0.6, 0.6)
	return to_global(_edge_point(angle, 1.0))


func describe() -> String:
	if materials_complete():
		return "%s under construction: %d%% built" % [display_name(), roundi(clampf(work_done / work_needed, 0.0, 1.0) * 100.0)]
	var parts: Array[String] = []
	for resource: String in cost:
		parts.append("%d/%d %s" % [delivered[resource], cost[resource], resource])
	return "%s under construction: %s" % [display_name(), ", ".join(parts)]


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.5


func burn_duration() -> float:
	return 12.0


func fire_extent() -> Vector3:
	var footprint := BuildingDefs.size(kind)
	return Vector3(footprint.x, 3.0, footprint.y)


## The scaffolding and everything delivered so far go up in smoke.
func burn_out() -> void:
	var footprint := BuildingDefs.size(kind)
	Settlement.tell(settlement, Quips.burned_down(display_name() + " site"))
	Effects.scorch(get_parent(), global_position, footprint + Vector2(1.0, 1.0))
	queue_free()


func _edge_point(angle: float, gap: float) -> Vector3:
	var half := BuildingDefs.size(kind) * 0.5 + Vector2(gap, gap)
	var d := Vector2(cos(angle), sin(angle))
	var t := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	return Vector3(d.x * t, 0.0, d.y * t)


func _complete() -> void:
	_finished = true
	_incoming.clear()
	var building := BuildingDefs.create(kind, terrain)
	if building is PestHouse or building is Graveyard:
		building.set("whitewashed", _whitewashed)
	completed.emit(self, building)
	queue_free()


# --- Hand deliveries ----------------------------------------------------

func _physics_process(delta: float) -> void:
	_intake_timer -= delta
	if _intake_timer > 0.0 or _finished:
		return
	_intake_timer = INTAKE_INTERVAL
	for body in _intake.get_overlapping_bodies():
		var prop := body as Grabbable
		if prop == null or prop.is_held or prop.is_queued_for_deletion() or not prop.released_by_hand:
			continue
		if prop is TreeProp and not (prop as TreeProp).rooted:
			_absorb(prop, "wood")
		elif prop is Boulder:
			_absorb(prop, "stone")


func _absorb(prop: Grabbable, resource: String) -> void:
	var want := missing(resource)
	if want <= 0:
		return
	var got: int = prop.take(want)
	if got <= 0:
		return
	delivered[resource] += got
	_update_visual()
	Settlement.tell(settlement, Quips.site_delivery(resource, got))


# --- Looks --------------------------------------------------------------

func _build_visual(footprint: Vector2) -> void:
	var custom := Assets.instance_or_null(Assets.SCAFFOLD)
	if custom:
		# The scaffold is modelled for a 1 x 1 m footprint and stretched.
		custom.scale = Vector3(footprint.x, 1.0, footprint.y)
		add_child(custom)
		Lod.apply(custom)
	else:
		add_child(_placeholder_frame(footprint))
	_rising = BuildingDefs.make_visual(kind, _whitewashed)
	if _rising:
		add_child(_rising)
		if kind == BuildingDefs.Kind.HOUSE:
			(func() -> void: House.pick_variant(_rising, global_position)).call_deferred()
	var pile_colors := {"wood": Color(0.52, 0.34, 0.18), "stone": Color(0.55, 0.53, 0.50)}
	var pile_slots := {"wood": Assets.PILE_WOOD, "stone": Assets.PILE_STONE}
	var k := 0
	for resource: String in cost:
		# The artist's stack (WI-92), built up in stages, or a placeholder
		# block that grows and shrinks.
		var pile: Node3D = Assets.instance_or_null(pile_slots[resource]) if pile_slots.has(resource) else null
		if pile == null:
			var block := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(1.4, 1.0, 1.0)
			block.mesh = mesh
			block.material_override = _material(pile_colors.get(resource, Color.GRAY))
			pile = block
		pile.position = Vector3(-footprint.x * 0.5 - 1.0, 0.0, -footprint.y * 0.25 + k * 1.6)
		add_child(pile)
		_piles[resource] = pile
		k += 1


func _placeholder_frame(footprint: Vector2) -> Node3D:
	var root := Node3D.new()
	var wood := _material(Color(0.62, 0.45, 0.26))
	var hx := footprint.x * 0.5
	var hz := footprint.y * 0.5
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var stake := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.2, 1.4, 0.2)
		stake.mesh = mesh
		stake.position = Vector3(corner.x * hx, 0.7, corner.y * hz)
		stake.material_override = wood
		root.add_child(stake)
	# Marking string between the stakes.
	var string := _material(Color(0.92, 0.88, 0.75))
	for side: Array in [[Vector3(0, 1.2, hz), Vector3(footprint.x, 0.05, 0.05)], [Vector3(0, 1.2, -hz), Vector3(footprint.x, 0.05, 0.05)],
			[Vector3(hx, 1.2, 0), Vector3(0.05, 0.05, footprint.y)], [Vector3(-hx, 1.2, 0), Vector3(0.05, 0.05, footprint.y)]]:
		var line := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = side[1]
		line.mesh = mesh
		line.position = side[0]
		line.material_override = string
		root.add_child(line)
	# Bare earth inside the footprint.
	var ground := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(footprint.x, 0.08, footprint.y)
	ground.mesh = plane
	ground.position.y = 0.04
	ground.material_override = _material(Color(0.45, 0.33, 0.21))
	root.add_child(ground)
	return root


func _update_visual() -> void:
	if not is_inside_tree():
		return
	for resource: String in _piles:
		# Piles grow as materials arrive, then shrink as they are used up.
		var have := float(delivered[resource]) / maxf(cost[resource], 1.0)
		var used := clampf(work_done / work_needed, 0.0, 1.0)
		var amount := have * (1.0 - used)
		var pile: Node3D = _piles[resource]
		pile.visible = amount > 0.02
		if pile is MeshInstance3D:
			pile.scale = Vector3(1.0, maxf(amount, 0.05), 1.0)
			pile.position.y = 0.5 * pile.scale.y
		else:
			show_pile_stages(pile, amount)
	if _rising:
		var t := clampf(work_done / work_needed, 0.0, 1.0)
		_rising.visible = t > 0.0
		_rising.scale = Vector3(1.0, maxf(t, 0.02), 1.0)


## Shows as much of an artist's pile (WI-92) as [param amount] (0 to 1) of
## its load is there: its `stage_1`, `stage_2`… children one after another,
## each kept once shown; a model without stages is scaled down instead.
static func show_pile_stages(pile: Node3D, amount: float) -> void:
	var stages: Array[Node3D] = []
	for child in pile.get_children():
		if child is Node3D and String(child.name).begins_with("stage_"):
			stages.append(child)
	if stages.is_empty():
		pile.scale = Vector3.ONE * lerpf(0.4, 1.0, clampf(amount, 0.0, 1.0))
		return
	stages.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
	var shown := clampi(ceili(amount * stages.size()), 1, stages.size())
	for k: int in stages.size():
		stages[k].visible = k < shown


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m
