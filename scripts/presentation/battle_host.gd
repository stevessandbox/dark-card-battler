class_name BattleHost
extends RefCounted
## Finds the battlefield that owns a presentation node.
## Kept off BattleView so soldier scripts can call it without a script cycle.


static func find(node: Node) -> Node:
	var here: Node = node
	while here != null:
		if here.has_method(&"combat_delta") and here.has_method(&"simulation_steps"):
			return here
		here = here.get_parent()
	return null
