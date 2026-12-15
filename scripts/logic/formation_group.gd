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
## Friendly group this body was sent to answer. -1 means none.
## Cleared when that group is wiped, and never replaced.
var objective_group_id := -1
## Opening soldiers of a campaign encounter. They use this formation's
## engagement rules against the player's army. A reinforcement does not
## inherit this, and a spent counter assignment is still not replaced.
var seeks_battle := false
## Copied from the army or the encounter when the group is formed.
## Disciplined keeps this formation's own engagement rules.
var doctrine := EngagementDoctrine.Kind.DISCIPLINED
## Where the body is trying to go. Tactical fights do not replace this.
## A group id is an enemy formation. A unit id is one ungrouped soldier.
var strategic_group_id := -1
var strategic_unit_id := -1
var strategic_objective := false
## Friendly bodies on a Protect objective hold near it instead of chasing.
var strategic_defend := false
var strategic_active := false
var strategic_point := Vector2.ZERO
## Explicit player order for this body. Members inherit it unless a soldier
## has an override. Separate from the strategic destination above.
var order := BattleOrder.new()


## `home_offset.x` is along the facing, `.y` is across the rank.
func slot_position(home_offset: Vector2) -> Vector2:
	var forward := facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	else:
		forward = forward.normalized()
	var across := -forward.orthogonal()
	return anchor + forward * home_offset.x + across * home_offset.y
