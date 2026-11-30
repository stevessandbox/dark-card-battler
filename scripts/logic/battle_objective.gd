class_name BattleObjective
extends RefCounted
## A battlefield object the army can destroy. Not a soldier: it does not move,
## join a formation, or choose targets.

var id: StringName = &""
var display_name: String = ""
var max_health: int = 1
var health: int = 1
var defense: int = 0
var radius: float = 26.0
var position: Vector2 = Vector2.ZERO
var destroyed := false


static func from_data(data: BattleObjectiveData) -> BattleObjective:
	var objective := BattleObjective.new()
	if data == null:
		return objective
	objective.id = data.id
	objective.display_name = data.display_name
	objective.max_health = maxi(1, data.max_health)
	objective.health = objective.max_health
	objective.defense = data.defense
	objective.radius = maxf(1.0, data.radius)
	objective.position = data.position
	return objective
