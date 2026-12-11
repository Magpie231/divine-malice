class_name Fireball
extends Grabbable
## A ball of fire that appears in the god's hand. Throw it (or just let go)
## and it bursts on whatever it hits first. In the sea, it fizzles.

const RADIUS := 0.7
## Bursts on its own if it hasn't hit anything after this long.
const FUSE := 8.0

var armed := false
var _age := 0.0
var _done := false


func _ready() -> void:
	idle_when_still = false
	super()
	remove_from_group("grabbable")  # The hand can't pick a thrown one back up.
	mass = 30.0
	throw_multiplier = 1.25
	hold_offset = 0.4
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	var shape := CollisionShape3D.new()
	shape.shape = sphere
	add_child(shape)
	var custom := Assets.instance_or_null(Assets.FIREBALL)
	if custom:
		add_child(custom)
		var players := custom.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty() and (players[0] as AnimationPlayer).has_animation("loop"):
			var player := players[0] as AnimationPlayer
			player.get_animation("loop").loop_mode = Animation.LOOP_LINEAR
			player.play("loop")
	else:
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = RADIUS
		mesh.height = RADIUS * 2.0
		mesh.radial_segments = 10
		mesh.rings = 5
		ball.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.5, 0.1)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.45, 0.08)
		material.emission_energy_multiplier = 3.0
		ball.material_override = material
		add_child(ball)
		var flames := Effects.flames(Vector3(1.2, 1.2, 1.2))
		flames.position.y = -0.5
		add_child(flames)
	# A trail of combustion left behind it in the world as it flies (WI-12).
	var wake := Assets.instance_or_null(Assets.FX_FIREBALL_WAKE)
	if wake:
		add_child(wake)
	var light := OmniLight3D.new()
	light.light_color = Effects.FLAME_COLOR
	light.omni_range = 10.0
	light.light_energy = 2.0
	add_child(light)


func can_grab() -> bool:
	return false


func release(velocity: Vector3) -> void:
	super(velocity)
	armed = true


func _physics_process(delta: float) -> void:
	super(delta)
	if is_held and not _done and _beyond_influence():
		_done = true
		Effects.steam(get_parent(), global_position)
		Events.say(Quips.fireball_out())
		queue_free()  # The hand notices and lets go of nothing.
		return
	if not armed or _done:
		return
	_age += delta
	if _age > FUSE or global_position.y < Terrain.SEA_LEVEL - 0.3:
		burst()


func _on_body_entered(_body: Node) -> void:
	if armed:
		burst()


## Carried out of the god's influence: thrown ones may fly on, but the
## hand can't take one there.
func _beyond_influence() -> bool:
	var player := Settlement.player
	return player != null and is_instance_valid(player) and not player.in_influence(global_position)


## Explodes (or fizzles, in water) and disappears.
func burst() -> void:
	if _done:
		return
	_done = true
	var parent := get_parent()
	if global_position.y < Terrain.SEA_LEVEL - 0.3:
		MiracleEffects.fizzle(parent, global_position)
	else:
		MiracleEffects.fireball_blast(parent, global_position)
	queue_free()
