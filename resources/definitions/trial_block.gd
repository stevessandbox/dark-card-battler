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
## False places the soldiers with the formation and then lets each one fight alone.
## Existing trials leave this on, so they stay formed.
@export var grouped: bool = true
## Spawned health when greater than 0. Zero keeps the unit definition's health.
@export var health_override: int = 0
