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
## Logical pixels per second for a straight ranged shot. Melee, bombs, and
## profiled throws leave this at 0.
@export var projectile_speed: float = 0.0
## Set for a throw that uses a projectile profile, such as lobbed sludge.
## A straight shot leaves this empty and uses projectile_speed instead.
@export var projectile_profile: ProjectileProfile
