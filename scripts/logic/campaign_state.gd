class_name CampaignState
extends RefCounted
## Progress through one region's encounter map. Pure logic: no nodes, no UI.
##
## Rules:
##   - The run starts at the region's start node; nothing else can be entered.
##   - While the current encounter is unfinished only that node can be entered
##     (so the army screen can be visited and the encounter retried after a defeat).
##   - Once it is resolved, only the nodes it leads to are available.
##   - Entering a different node completes the previous one. Completed and
##     bypassed nodes can never be entered, so there is no going back.
##   - Resolving the boss completes the region.
## Availability is always derived from this state, never stored per node.
##
## Nothing here touches disk. to_dict() / from_dict() give a plain, JSON-friendly
## form so a later save system can store it.

enum NodeStatus { LOCKED, AVAILABLE, CURRENT, COMPLETED }

var region: RegionData
var current_node_id: StringName = &""
## True once the current node's encounter has been won / finished.
var resolved := false
var region_complete := false
var _completed: Array[StringName] = []


## Starts (or restarts) progress through a region. Null is allowed and leaves an
## empty campaign in which nothing can be entered.
func enter_region(new_region: RegionData) -> void:
	region = new_region
	current_node_id = &""
	resolved = false
	region_complete = false
	_completed.clear()


func get_current_node() -> MapNodeData:
	if region == null or current_node_id == &"":
		return null
	return region.find_node(current_node_id)


func get_completed_ids() -> Array[StringName]:
	return _completed.duplicate()


func can_select(node_id: StringName) -> bool:
	if region == null or region_complete or region.find_node(node_id) == null:
		return false
	if current_node_id == &"":
		return node_id == region.start_node_id
	if not resolved:
		return node_id == current_node_id
	var current := get_current_node()
	return current != null and current.next_ids.has(node_id)


## Travels to a node. Returns false (and changes nothing) if it is not allowed.
func select_node(node_id: StringName) -> bool:
	if not can_select(node_id):
		return false
	if node_id == current_node_id:
		return true
	if current_node_id != &"":
		_completed.append(current_node_id)
	current_node_id = node_id
	resolved = false
	return true


## Marks the current encounter finished. Returns false if there is none or it
## was already resolved. Resolving the boss completes the region.
func resolve_current() -> bool:
	var current := get_current_node()
	if current == null or resolved:
		return false
	resolved = true
	if current.type == MapNodeData.Type.BOSS:
		region_complete = true
		_completed.append(current.id)
	return true


func get_node_status(node_id: StringName) -> NodeStatus:
	if _completed.has(node_id):
		return NodeStatus.COMPLETED
	if node_id == current_node_id:
		return NodeStatus.CURRENT
	if can_select(node_id):
		return NodeStatus.AVAILABLE
	return NodeStatus.LOCKED


## Plain data (strings, bools, arrays) that survives JSON.
func to_dict() -> Dictionary:
	var completed: Array = []
	for node_id in _completed:
		completed.append(String(node_id))
	return {
		"region_id": String(region.id) if region != null else "",
		"current_node_id": String(current_node_id),
		"resolved": resolved,
		"region_complete": region_complete,
		"completed": completed,
	}


## Rebuilds progress from to_dict() output. `content` is the GameData autoload
## (anything with get_region). Anything invalid is dropped, so loading can never
## produce progress that points at nodes that do not exist.
static func from_dict(data: Dictionary, content: Object) -> CampaignState:
	var campaign := CampaignState.new()
	var region_id: Variant = data.get("region_id", "")
	if not (region_id is String) or region_id == "":
		return campaign
	var loaded: RegionData = content.get_region(StringName(region_id))
	if loaded == null:
		return campaign
	campaign.enter_region(loaded)

	var current_value: Variant = data.get("current_node_id", "")
	if not (current_value is String) or loaded.find_node(StringName(current_value)) == null:
		return campaign
	var current := StringName(current_value)
	campaign.current_node_id = current
	campaign.resolved = data.get("resolved", false) == true
	campaign.region_complete = campaign.resolved and loaded.find_node(current).type == MapNodeData.Type.BOSS

	var completed_value: Variant = data.get("completed", [])
	if completed_value is Array:
		for entry in completed_value:
			var node_id := StringName(str(entry))
			if loaded.find_node(node_id) != null and node_id != current and not campaign._completed.has(node_id):
				campaign._completed.append(node_id)
	if campaign.region_complete:
		campaign._completed.append(current)
	return campaign
