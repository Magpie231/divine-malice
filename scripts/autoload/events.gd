extends Node
## Global signal bus: messages for the player, and frightening things
## happening in the world (settlements turn those into fear).

signal message(text: String)
## Something terrible happened at [param point]. Villagers within
## [param radius] metres take up to [param amount] fear.
signal terror(point: Vector3, amount: float, radius: float)


func say(text: String) -> void:
	message.emit(text)


func terrify(point: Vector3, amount: float, radius: float) -> void:
	terror.emit(point, amount, radius)
