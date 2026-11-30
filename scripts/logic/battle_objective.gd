class_name BattleObjective
extends RefCounted
## A battlefield object. Not a soldier: it does not move, join a formation, or
## choose targets. Destroy is attacked by the player. Protect is attacked by
## the enemy and must survive for survival_duration seconds.

var id: StringName = &""
var display_name: String = ""
var kind: BattleObjectiveData.Kind = BattleObjectiveData.Kind.DESTROY
var max_health: int = 1
var health: int = 1
var defense: int = 0
var radius: float = 26.0
var position: Vector2 = Vector2.ZERO
var survival_duration: float = 0.0
var destroyed := false


static func from_data(data: BattleObjectiveData) -> BattleObjective:
	var objective := BattleObjective.new()
	if data == null:
		return objective
	objective.id = data.id
	objective.display_name = data.display_name
	objective.kind = data.kind
	objective.survival_duration = maxf(0.0, data.survival_duration)
	objective.max_health = maxi(1, data.max_health)
	objective.health = objective.max_health
	objective.defense = data.defense
	objective.radius = maxf(1.0, data.radius)
	objective.position = data.position
	return objective
