extends Node
## Global signal bus: messages for the player, and frightening things
## happening in the world (settlements turn those into fear).

signal message(text: String)
## Something terrible happened at [param point]. Villagers within
## [param radius] metres take up to [param amount] fear. A [param signed]
## terror (the plague) is known everywhere for the evil god's work, so it
## awes a rival village even beyond the god's influence.
signal terror(point: Vector3, amount: float, radius: float, signed: bool)
## The god is doing something vast and terrible (a great miracle, the sky
## turning): the music turns to dread for at least [param seconds].
signal dread(seconds: float)
## The ground shakes at [param point] with [param strength] (1 is a great
## earthquake at its heart) for [param seconds]: the camera shakes with it,
## less the further it looks from there.
signal shake(point: Vector3, strength: float, seconds: float)


func say(text: String) -> void:
	message.emit(text)


func terrify(point: Vector3, amount: float, radius: float, signed := false) -> void:
	terror.emit(point, amount, radius, signed)


func feel_dread(seconds: float) -> void:
	dread.emit(seconds)


func shake_ground(point: Vector3, strength: float, seconds: float) -> void:
	shake.emit(point, strength, seconds)
