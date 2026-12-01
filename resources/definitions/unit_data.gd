class_name UnitData
extends GameDefinition
## Static definition of a player-side unit.
##
## Stats are plain numbers. How they combine in combat is decided by the logic
## layer (see BattleSimulation.calculate_damage).

@export_group("Base Stats")
@export var max_health: int = 100
@export var attack: int = 10
@export var defense: int = 0

@export_group("Movement and Attack Timing")
## How fast the unit walks, in pixels per second. Walking only; it never
## affects how often the unit attacks.
@export var move_speed: float = 60.0
## How close the unit must get before it can attack, measured in pixels between
## body edges. 0 means it must be touching its target.
@export var attack_range: float = 8.0
## How often the unit attacks, as a multiplier on its ability's cooldown:
## effective cooldown = ability cooldown / attack_speed. 2.0 attacks twice as
## often as 1.0. Attack frequency only; it never affects walking.
@export var attack_speed: float = 1.0
## Edge distance a ranged unit tries to keep from a hostile. 0 means it has no
## standoff and closes to attack range, which is every melee unit.
@export var preferred_distance: float = 0.0
## Chance, from 0 to 1, that this soldier avoids a direct hit. Area effects
## ignore it. 0 never rolls, so a unit without evasion fights as before.
@export_range(0.0, 1.0, 0.01) var evasion: float = 0.0

@export_group("References")
## Ids of AbilityData entries this unit starts with.
@export var ability_ids: Array[StringName] = []
## UnitFamily id. Empty hides the type from the army screen. A family is a
## navigation group, not an evolution chain and not a combat role.
@export var family_id: StringName = &""
## What the unit does in battle, such as "infantry" or "ranged". Descriptive
## only. UnitCatalog, evolution, and deployment do not read it.
@export var combat_role: StringName = &""
## Order inside the family browser. Lower comes first.
@export var roster_order: int = 0
## Placeholder tint used until real art exists.
@export var placeholder_color: Color = Color.WHITE
