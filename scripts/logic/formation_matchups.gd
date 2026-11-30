class_name FormationMatchups
extends RefCounted
## Which enemy formation answers a player formation.
## The lookup is data, not a decision tree: change the table to change the answer.

const COUNTERS := {
	&"phalanx": &"loose",
	&"wedge": &"line",
	&"column": &"line",
	&"line": &"wedge",
	&"loose": &"phalanx",
}


static func counter_for(formation_id: StringName) -> StringName:
	return COUNTERS.get(formation_id, &"")


static func player_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for formation_id in COUNTERS:
		ids.append(formation_id)
	return ids
