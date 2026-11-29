class_name EnemyData
extends GameDefinition
## Static definition of an enemy.
##
## Reuses a UnitData for its stats and abilities, so units and enemies share
## the same combat model; this adds only enemy-specific data.

## Id of the UnitData that provides this enemy's stats and abilities.
@export var unit_id: StringName
## Multiplier applied to the unit's stats (difficulty scaling).
@export var stat_multiplier: float = 1.0
@export var reward_gold: int = 0
