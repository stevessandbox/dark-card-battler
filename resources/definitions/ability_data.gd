class_name AbilityData
extends GameDefinition
## Static definition of an ability.
##
## Only describes *what* the ability is. How effects are resolved will be
## implemented later in the logic layer, keyed off these fields.

enum Kind { MELEE, FIRE_BOMB, RANGED }

@export var cooldown: float = 1.0
@export var power: int = 0
@export var kind: Kind = Kind.MELEE
## Set only for a Fire Bomb. Melee and ranged abilities leave this empty.
@export var fire_bomb: FireBombProfile
## Logical pixels per second for a ranged shot. Melee and bombs leave this at 0.
@export var projectile_speed: float = 0.0
