class_name UnitData
extends GameDefinition
## Static definition of a player-side unit.

@export_group("Base Stats")
@export var max_health: int = 100
@export var attack: int = 10
@export var defense: int = 0
@export var speed: float = 1.0

@export_group("References")
## Ids of AbilityData entries this unit starts with.
@export var ability_ids: Array[StringName] = []
## Placeholder tint used until real art exists.
@export var placeholder_color: Color = Color.WHITE
