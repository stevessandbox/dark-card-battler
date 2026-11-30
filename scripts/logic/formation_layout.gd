class_name FormationLayout
extends RefCounted
## Turns a FormationData and a soldier count into world positions.
##
## Pure and deterministic: no randomness, no nodes, no army. The same count,
## facing and centre always return the same points, in the same order.
##
## Rank 0 is the front and faces `facing`. Further ranks sit behind it. Within
## a rank, soldiers run from the top of the field downward when the group faces
## right, which is the same order as the original column. The whole group is
## then shifted so its centroid sits on `centre`. A partial last rank keeps
## however many soldiers remain; it is not stretched to full width.


static func positions(formation: FormationData, count: int, facing: Vector2, centre: Vector2) -> PackedVector2Array:
	var placed := PackedVector2Array()
	if formation == null or count <= 0:
		return placed
	var forward := facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	else:
		forward = forward.normalized()
	var across := -forward.orthogonal()
	var ranks := _rank_widths(formation, count)
	var local := PackedVector2Array()
	for rank_index in ranks.size():
		var width := ranks[rank_index]
		for index in width:
			var across_offset := (float(index) - float(width - 1) * 0.5) * formation.front_spacing
			var depth_offset := -float(rank_index) * formation.depth_spacing
			local.append(forward * depth_offset + across * across_offset)
	var centroid := Vector2.ZERO
	for point in local:
		centroid += point
	centroid /= float(local.size())
	for point in local:
		placed.append(point - centroid + centre)
	return placed


## Front rank first. A wedge grows by one soldier per rank. Every other shape
## fills `rank_width`, then starts the next rank behind.
static func _rank_widths(formation: FormationData, count: int) -> Array[int]:
	var ranks: Array[int] = []
	var remaining := count
	if formation.shape == FormationData.Shape.WEDGE:
		var width := 1
		while remaining > 0:
			var taken := mini(width, remaining)
			ranks.append(taken)
			remaining -= taken
			width += 1
		return ranks
	var file_size := maxi(1, formation.rank_width)
	while remaining > 0:
		var taken := mini(file_size, remaining)
		ranks.append(taken)
		remaining -= taken
	return ranks
