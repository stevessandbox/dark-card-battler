class_name RegionGeography
extends Resource
## Where a region's encounters sit on the map. Presentation only.
##
## CampaignState never reads this. Travel follows MapNodeData.next_ids.
## The campaign map draws markers and roads from these coordinates.

const LABEL_SIZE := Vector2(168.0, 36.0)
## Design area the campaign map lays out into. The top bar occupies the first
## rows, so markers and labels stay inside SAFE.
const DESIGN_SIZE := Vector2(1280.0, 720.0)
const SAFE := Rect2(4.0, 74.0, 1272.0, 642.0)

const ROLE_BATTLE := &"battle"
const ROLE_ELITE := &"elite"
const ROLE_CAMP := &"camp"
const ROLE_CARAVAN := &"caravan"
const ROLE_LICH := &"lich"
const ROLE_BOSS := &"boss"

@export var node_ids: Array[StringName] = []
@export var positions: PackedVector2Array = PackedVector2Array()
## Top-left of each label, relative to that node's marker centre.
@export var label_offsets: PackedVector2Array = PackedVector2Array()
@export var river: PackedVector2Array = PackedVector2Array()
@export var forest_points: PackedVector2Array = PackedVector2Array()
@export var forest_radii: PackedFloat32Array = PackedFloat32Array()
@export var hill_points: PackedVector2Array = PackedVector2Array()
@export var mountain_peaks: PackedVector2Array = PackedVector2Array()


func position_of(node_id: StringName) -> Vector2:
	var index := node_ids.find(node_id)
	if index < 0 or index >= positions.size():
		return Vector2.ZERO
	return positions[index]


func label_offset_of(node_id: StringName) -> Vector2:
	var index := node_ids.find(node_id)
	if index < 0 or index >= label_offsets.size():
		return Vector2(-LABEL_SIZE.x * 0.5, 24.0)
	return label_offsets[index]


## How the marker is drawn. Camps are the region's vendors. Gate, caravan and
## lich are distinguished here and nowhere in the campaign rules.
func role_of(map_node: MapNodeData) -> StringName:
	if map_node == null:
		return ROLE_BATTLE
	if map_node.type == MapNodeData.Type.BOSS:
		return ROLE_BOSS
	if map_node.type == MapNodeData.Type.CAMP:
		return ROLE_CAMP
	if map_node.id == &"lich":
		return ROLE_LICH
	if map_node.id == &"caravan":
		return ROLE_CARAVAN
	if map_node.id == &"gate":
		return ROLE_ELITE
	return ROLE_BATTLE


func marker_radius(map_node: MapNodeData) -> float:
	match role_of(map_node):
		ROLE_BOSS:
			return 28.0
		ROLE_ELITE, ROLE_LICH, ROLE_CARAVAN:
			return 20.0
		ROLE_CAMP:
			return 18.0
		_:
			return 16.0


func marker_rect(map_node: MapNodeData) -> Rect2:
	var radius := marker_radius(map_node)
	return Rect2(position_of(map_node.id) - Vector2(radius, radius), Vector2(radius, radius) * 2.0)


func label_rect(map_node: MapNodeData) -> Rect2:
	return Rect2(position_of(map_node.id) + label_offset_of(map_node.id), LABEL_SIZE)


## The visible road: from the rim of one marker to the rim of the next.
## Empty when either id has no position.
func road_ends(region: RegionData, from_id: StringName, to_id: StringName) -> PackedVector2Array:
	if region == null or node_ids.find(from_id) < 0 or node_ids.find(to_id) < 0:
		return PackedVector2Array()
	var from_node := region.find_node(from_id)
	var to_node := region.find_node(to_id)
	if from_node == null or to_node == null:
		return PackedVector2Array()
	var start: Vector2 = position_of(from_id)
	var end: Vector2 = position_of(to_id)
	var delta := end - start
	if delta.length() < 1.0:
		return PackedVector2Array([start, end])
	var dir := delta.normalized()
	return PackedVector2Array([start + dir * marker_radius(from_node), end - dir * marker_radius(to_node)])


## Empty when every node has a place, nothing overlaps, and every label sits
## clear of markers and of the roads the campaign exits imply.
func layout_problems(region: RegionData) -> Array[String]:
	var problems: Array[String] = []
	if region == null:
		problems.append("no region")
		return problems
	var seen := {}
	for index in node_ids.size():
		var node_id := node_ids[index]
		if seen.has(node_id):
			problems.append("duplicate geography id '%s'" % node_id)
		seen[node_id] = true
		if index >= positions.size() or index >= label_offsets.size():
			problems.append("node '%s' is missing a position or a label offset" % node_id)
	for map_node in region.nodes:
		if map_node == null:
			continue
		if not seen.has(map_node.id):
			problems.append("node '%s' has no geographical position" % map_node.id)
	for node_id: StringName in seen:
		if region.find_node(node_id) == null:
			problems.append("geography id '%s' is not a campaign node" % node_id)
	if not problems.is_empty():
		return problems

	var markers: Array[Rect2] = []
	var labels: Array[Rect2] = []
	var ids: Array[StringName] = []
	for map_node in region.nodes:
		var marker := marker_rect(map_node)
		var label := label_rect(map_node)
		if not SAFE.encloses(marker) or not SAFE.encloses(label):
			problems.append("node '%s' or its label leaves the map" % map_node.id)
		markers.append(marker)
		labels.append(label)
		ids.append(map_node.id)
	for index in markers.size():
		for other in range(index + 1, markers.size()):
			if markers[index].grow(4.0).intersects(markers[other]):
				problems.append("markers '%s' and '%s' overlap" % [ids[index], ids[other]])
			if labels[index].grow(4.0).intersects(labels[other]):
				problems.append("labels '%s' and '%s' overlap" % [ids[index], ids[other]])
		for other in markers.size():
			if labels[index].grow(2.0).intersects(markers[other]):
				problems.append("label '%s' covers marker '%s'" % [ids[index], ids[other]])
		for map_node in region.nodes:
			for next_id in map_node.next_ids:
				var ends := road_ends(region, map_node.id, next_id)
				if ends.size() != 2:
					problems.append("exit '%s' -> '%s' has no road" % [map_node.id, next_id])
					continue
				if _segment_hits_rect(ends[0], ends[1], labels[index]):
					problems.append("label '%s' covers the road %s -> %s" % [ids[index], map_node.id, next_id])
	return problems


func _segment_hits_rect(start: Vector2, end: Vector2, rect: Rect2) -> bool:
	if rect.has_point(start) or rect.has_point(end):
		return true
	var corners := [rect.position, rect.position + Vector2(rect.size.x, 0.0), rect.end, rect.position + Vector2(0.0, rect.size.y)]
	var previous: Vector2 = corners[3]
	for corner in corners:
		if Geometry2D.segment_intersects_segment(start, end, previous, corner) != null:
			return true
		previous = corner
	return false
