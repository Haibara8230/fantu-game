extends RefCounted
## Something to do once the containers have settled, for a control that may be drawn anew before then. A
## deferred lambda that holds a freed node logs an engine error even when it checks for one itself, so the
## check is made here, by the node's id, before the lambda is touched.

static func run(node: Node, act: Callable) -> void:
	_run.call_deferred(node.get_instance_id(), act)

static func _run(node_id: int, act: Callable) -> void:
	var node := instance_from_id(node_id) as Node
	if node != null and not node.is_queued_for_deletion():
		act.call()
