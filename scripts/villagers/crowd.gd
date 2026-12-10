class_name Crowd
extends RefCounted
## Who stands where, so that walkers step around each other instead of
## through. A grid of everyone on foot, rebuilt at most once a physics
## frame, the first time a walker asks.

const CELL := 2.0

static var _frame := -1
static var _cells: Dictionary = {}  # Vector2i -> Array of Villager


## A push away from the people within [param radius] of [param who],
## stronger the closer they are; zero with nobody near.
static func push_from(who: Villager, radius: float) -> Vector2:
	var frame := Engine.get_physics_frames()
	if frame != _frame:
		_frame = frame
		_rebuild(who.get_tree())
	var p := Vector2(who.global_position.x, who.global_position.z)
	var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	var push := Vector2.ZERO
	for dx: int in [-1, 0, 1]:
		for dz: int in [-1, 0, 1]:
			var bucket: Array = _cells.get(c + Vector2i(dx, dz), [])
			for other: Variant in bucket:
				if other == who or not is_instance_valid(other):
					continue
				var o: Vector3 = (other as Node3D).global_position
				var away := p - Vector2(o.x, o.z)
				var d := away.length()
				if d >= radius:
					continue
				if d < 0.01:
					# Standing in the same spot: split by who is who.
					away = Vector2.RIGHT.rotated(float(who.get_instance_id() % 628) * 0.01)
					d = 0.01
				push += away / d * (1.0 - d / radius)
	return push


## Makes the next question rebuild the grid, for code that moves people
## without physics frames passing (tests, tools).
static func forget() -> void:
	_frame = -1


static func _rebuild(tree: SceneTree) -> void:
	_cells.clear()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_on_foot():
			continue
		var key := Vector2i(floori(v.global_position.x / CELL), floori(v.global_position.z / CELL))
		if _cells.has(key):
			(_cells[key] as Array).append(v)
		else:
			_cells[key] = [v]
