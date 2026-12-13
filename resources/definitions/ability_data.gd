class_name AbilityData
extends GameDefinition
## Static definition of an ability.
##
## Only describes *what* the ability is. How effects are resolved will be
## implemented later in the logic layer, keyed off these fields.

enum Kind { MELEE, FIRE_BOMB, RANGED, BLOOD_RAIN, BLOOD_RITUAL }

@export var cooldown: float = 1.0
@export var power: int = 0
## Added only to an opening charge. 0 means this ability has no charge hit.
@export var charge_power: int = 0
## How far a landed charge pushes the target, in logical pixels, along the
## charger's facing. 0 does not shove. The slide itself is shared; this is the distance.
@export var charge_knockback: float = 0.0
## Seconds after a charge connects before this unit can start another. The
## timer begins on impact, not when the run starts. 0 does not lock the next charge.
## Each ability carries its own duration. Ordinary attacks do not use it.
@export var charge_cooldown: float = 0.0
@export var kind: Kind = Kind.MELEE
## Set only for a Fire Bomb. Melee and ranged abilities leave this empty.
@export var fire_bomb: FireBombProfile
## Logical pixels per second for a straight ranged shot. Melee, bombs, and
## profiled throws leave this at 0.
@export var projectile_speed: float = 0.0
## Set for a throw that uses a projectile profile, such as lobbed sludge.
## A straight shot leaves this empty and uses projectile_speed instead.
@export var projectile_profile: ProjectileProfile
## 0 keeps every launch on projectile_profile. 4 uses special_profiles for the
## 4th, 8th and 12th launched shots, in order, then repeats. The count is per
## soldier and advances when the shot leaves, not when it hits.
@export var special_every: int = 0
@export var special_profiles: Array[ProjectileProfile] = []
## Chance, from 0 to 1, that a successful non-evaded direct hit also poisons
## the target. 0 means this ability does not poison. Values set on an ability
## are balance placeholders until that attack is tuned.
@export_range(0.0, 1.0, 0.01) var poison_chance: float = 0.0
## Damage dealt on each poison pulse. Defence does not reduce it.
@export var poison_damage: int = 0
## How long the poison lasts, in seconds. A later hit refreshes this
## instead of adding a second poison.
@export var poison_duration: float = 0.0
## Seconds between poison pulses. The first pulse waits one full interval.
@export var poison_interval: float = 1.0
## Blood Rain area, in world pixels. Other abilities leave this at 0.
@export var area_radius: float = 0.0
## How long a Blood Rain stays up, in seconds. The cooldown is the ability cooldown.
@export var area_duration: float = 0.0
## Added to attack speed while inside the area. 0.2 is 20% more attacks, not a 20% shorter cooldown.
@export var attack_speed_bonus: float = 0.0
## Family that receives the bonus. Empty means nobody. Combat role is not used.
@export var affected_family_id: StringName = &""
## Blood Ritual. Other abilities leave these at 0.
## Targets are individual soldiers. The range is centre to centre.
@export var target_count: int = 0
@export var target_range: float = 0.0
## Raw damage before defence. The hit is max(1, power - defence).
@export var burst_power: int = 0
@export var tick_power: int = 0
## Seconds of periodic damage after the burst. The burst is not one of these ticks.
@export var tick_duration: float = 0.0
@export var tick_interval: float = 1.0
## Seconds of Blind this ability applies. 0 means it does not blind.
@export var blind_duration: float = 0.0
## Share of the target's direct hit chance that remains while that Blind lasts.
## 0.3 leaves 30 percent, which is a 70 percent reduction. Unused when the duration is 0.
@export_range(0.0, 1.0, 0.01) var blind_hit_factor: float = 1.0
