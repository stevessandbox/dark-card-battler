class_name RegionData
extends GameDefinition
## A region's encounter map: a fixed graph of MapNodeData that branches and
## ends in a single boss. Plain data, loaded from data/regions/ by GameData.

@export var start_node_id: StringName = &""
@export var nodes: Array[MapNodeData] = []


func find_node(node_id: StringName) -> MapNodeData:
	for map_node in nodes:
		if map_node != null and map_node.id == node_id:
			return map_node
	return null


## Returns a list of problems with the map; an empty list means it is valid.
## Checks: unique ids, the start exists, every exit leads to a real node, exactly
## one boss and it has no exits, no dead ends, enemy data present on fights,
## every node reachable from the start, and no cycles (so the map always moves
## forward and ends at the boss).
func validate() -> Array[String]:
	var errors: Array[String] = []
	var by_id := {}
	for map_node in nodes:
		if map_node == null or map_node.id == &"":
			errors.append("a node has an empty id")
		elif by_id.has(map_node.id):
			errors.append("duplicate node id '%s'" % map_node.id)
		else:
			by_id[map_node.id] = map_node

	if not by_id.has(start_node_id):
		errors.append("start node '%s' does not exist" % start_node_id)

	var boss_count := 0
	for map_node: MapNodeData in by_id.values():
		for next_id in map_node.next_ids:
			if not by_id.has(next_id):
				errors.append("node '%s' leads to '%s', which does not exist" % [map_node.id, next_id])
		if map_node.type == MapNodeData.Type.BOSS:
			boss_count += 1
			if not map_node.next_ids.is_empty():
				errors.append("boss '%s' must have no exits" % map_node.id)
		elif map_node.next_ids.is_empty():
			errors.append("node '%s' is a dead end" % map_node.id)
		if map_node.type != MapNodeData.Type.CAMP and (map_node.enemy_id == &"" or map_node.enemy_count < 1):
			errors.append("node '%s' needs an enemy_id and an enemy_count of at least 1" % map_node.id)
	if boss_count != 1:
		errors.append("there must be exactly one boss (found %d)" % boss_count)

	# The graph checks below need every reference to be valid.
	if not errors.is_empty():
		return errors

	var reachable := {}
	var pending: Array[StringName] = [start_node_id]
	while not pending.is_empty():
		var node_id: StringName = pending.pop_back()
		if reachable.has(node_id):
			continue
		reachable[node_id] = true
		for next_id in (by_id[node_id] as MapNodeData).next_ids:
			pending.append(next_id)
	for node_id: StringName in by_id:
		if not reachable.has(node_id):
			errors.append("node '%s' is unreachable from the start" % node_id)

	var visit_state := {}
	for node_id: StringName in by_id:
		if _has_cycle_from(node_id, by_id, visit_state):
			errors.append("the map contains a cycle")
			break
	return errors


## Depth-first search. visit_state: 1 = on the current path, 2 = fully explored.
func _has_cycle_from(node_id: StringName, by_id: Dictionary, visit_state: Dictionary) -> bool:
	var state: int = visit_state.get(node_id, 0)
	if state == 2:
		return false
	if state == 1:
		return true
	visit_state[node_id] = 1
	for next_id in (by_id[node_id] as MapNodeData).next_ids:
		if _has_cycle_from(next_id, by_id, visit_state):
			return true
	visit_state[node_id] = 2
	return false
