class_name TestCase
extends RefCounted
## Base class for tests run by tests/run_tests.gd.

var tree: SceneTree
var errors := PackedStringArray()
var _nodes: Array[Node] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		errors.append("%s (expected %.3f, got %.3f)" % [message, expected, actual])


## Adds a node to the running tree and frees it after the test.
func add(node: Node) -> Node:
	tree.root.add_child(node)
	_nodes.append(node)
	return node


func physics_frames(count: int) -> void:
	for _k: int in count:
		await tree.physics_frame


func cleanup() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
