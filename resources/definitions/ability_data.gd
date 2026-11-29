class_name AbilityData
extends GameDefinition
## Static definition of an ability.
##
## Only describes *what* the ability is. How effects are resolved will be
## implemented later in the logic layer, keyed off these fields.

@export var cooldown: float = 1.0
@export var power: int = 0
