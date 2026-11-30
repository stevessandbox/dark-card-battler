class_name AbilityData
extends GameDefinition
## Static definition of an ability.
##
## Only describes *what* the ability is. How effects are resolved will be
## implemented later in the logic layer, keyed off these fields.

enum Kind { MELEE, FIRE_BOMB }

@export var cooldown: float = 1.0
@export var power: int = 0
@export var kind: Kind = Kind.MELEE
## Set only for a Fire Bomb. Melee abilities leave this empty.
@export var fire_bomb: FireBombProfile
