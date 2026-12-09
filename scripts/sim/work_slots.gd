class_name WorkSlots
extends RefCounted
## Tracks which villagers are working a site, up to its capacity.

var capacity := 1
var holders: Array[Node] = []


func _init(slot_count := 1) -> void:
	capacity = slot_count


func is_free_for(worker: Node) -> bool:
	_prune()
	return holders.has(worker) or holders.size() < capacity


func claim(worker: Node) -> bool:
	if not is_free_for(worker):
		return false
	if not holders.has(worker):
		holders.append(worker)
	return true


func release(worker: Node) -> void:
	holders.erase(worker)


func count() -> int:
	_prune()
	return holders.size()


func _prune() -> void:
	for k: int in range(holders.size() - 1, -1, -1):
		var h := holders[k]
		if not is_instance_valid(h) or (h.has_method("is_alive") and not h.is_alive()):
			holders.remove_at(k)
