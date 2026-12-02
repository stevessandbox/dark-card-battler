class_name TrialBlock
extends Resource
## One formed group in a predefined battle.
##
## Count is the number of soldiers to spawn. It is not an army population
## and it is not read by campaign preparation.

@export var team: BattleUnit.Team = BattleUnit.Team.FRIENDLY
@export var unit_id: StringName = &""
@export var count: int = 1
@export var formation_id: StringName = &""
## EngagementDoctrine.Kind. Flexible and Disciplined are the only values.
@export var doctrine: EngagementDoctrine.Kind = EngagementDoctrine.Kind.DISCIPLINED
@export var centre: Vector2 = Vector2.ZERO
@export var facing: Vector2 = Vector2.RIGHT
