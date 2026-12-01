class_name EvolutionRecipe
extends GameDefinition
## One population transformation. The logic never names a unit family.
##
## A source may have several recipes. That is a branch. `source_count` and
## `yield_count` are one whole operation: three Footmen become one Veteran,
## two Footmen become one Archer, and two Veterans become one Warden or Ravager.
## A quantity that is not a whole number of operations is refused.
##
## `condition_id` is empty for a recipe the player can use now. A non-empty id
## is reserved for an objective, the Black Reliquary, or another future gate.
## Those recipes refuse until a later system knows how to satisfy them.

@export var source_id: StringName = &""
@export var destination_id: StringName = &""
@export var source_count: int = 1
@export var yield_count: int = 1
## Provisions charged per step, not per soldier. Zero is free.
@export var provisions_each: int = 0
@export var condition_id: StringName = &""
