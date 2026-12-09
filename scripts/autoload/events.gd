extends Node
## Global signal bus for things the interface reports to the player.

signal message(text: String)


func say(text: String) -> void:
	message.emit(text)
