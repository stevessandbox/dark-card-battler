class_name FireBombProfile
extends Resource
## Tunable Fire Bomb. Times are seconds. Distances are battlefield pixels.
## Dry and snow read the same profile and then diverge.

@export var travel_speed: float = 240.0
## How far a soldier can throw. Melee reach is untouched.
@export var cast_range: float = 180.0
## How far it keeps rolling after it lands on dry ground.
@export var roll_distance: float = 48.0
@export var roll_speed: float = 120.0
## How far it still slides on snow before it stops.
@export var snow_slide_distance: float = 12.0
## Wait after the snow slide, before the burst.
@export var fuse_duration: float = 0.5
@export var explosion_radius: float = 70.0
@export var explosion_damage: int = 12
@export var burn_radius: float = 70.0
@export var burn_duration: float = 2.0
@export var burn_damage: int = 2
## Extra reach of the warning beyond the burst, so nearby soldiers can start moving.
@export var evade_margin: float = 24.0
