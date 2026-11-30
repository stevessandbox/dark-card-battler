class_name BattleObjectiveData
extends Resource
## What ends a battle, and the entity a Destroy objective places on the field.
## Null on an encounter means Elimination: defeat every enemy soldier.

enum Kind { ELIMINATION, DESTROY }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.ELIMINATION
@export var max_health: int = 1
@export var defense: int = 0
@export var radius: float = 26.0
## Simulation coordinates. The view draws this same point.
@export var position: Vector2 = Vector2.ZERO
