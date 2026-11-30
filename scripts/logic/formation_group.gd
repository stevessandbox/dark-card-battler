class_name FormationGroup
extends RefCounted
## One formed body of soldiers. Logic only: no nodes and no presentation.
##
## The anchor and facing move as a whole. Each living member keeps the home
## offset it was given at creation, so a death leaves a gap instead of making
## everyone step into a new slot.

var id := -1
var formation: FormationData
var facing := Vector2.RIGHT
var anchor := Vector2.ZERO
var member_ids: Array[int] = []


## `home_offset.x` is along the facing, `.y` is across the rank.
func slot_position(home_offset: Vector2) -> Vector2:
	var forward := facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	else:
		forward = forward.normalized()
	var across := -forward.orthogonal()
	return anchor + forward * home_offset.x + across * home_offset.y
