class_name BattleObjectiveData
extends Resource
## What ends a battle, and the entity a Destroy or Protect objective places on the field.
## Null on an encounter means Elimination: defeat every enemy soldier.
## Protect keeps that entity alive until survival_duration seconds of battle time.

enum Kind { ELIMINATION, DESTROY, PROTECT }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.ELIMINATION
@export var max_health: int = 1
@export var defense: int = 0
@export var radius: float = 26.0
## Simulation coordinates. The view draws this same point.
@export var position: Vector2 = Vector2.ZERO
## Protect only. Battle time, in seconds, the entity must survive.
@export var survival_duration: float = 90.0
