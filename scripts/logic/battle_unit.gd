class_name BattleUnit
extends RefCounted
## Runtime state of one soldier during a battle.
##
## Pure logic: no nodes, no UI. Built from a UnitData (static definition) and an
## AbilityData (its basic attack). Stats are copied in once at creation, so the
## definition resources are never modified.
##
## Units refer to each other by id (never by direct reference) because
## RefCounted objects that point at each other are never freed.

enum Team { FRIENDLY, ENEMY }

const DEFAULT_RADIUS := 14.0
const NO_TARGET := -1
## target_id used when a soldier is striking the battle objective, not a soldier.
const OBJECTIVE_TARGET := -2

var id: int
var team: Team
## Static definition. Presentation may read it (e.g. placeholder colour).
var data: UnitData

# Stats, copied from the definition (and scaled) when the unit is created.
var max_health: int
var attack: int
var defense: int
var ability_power: int
var ability_kind: AbilityData.Kind = AbilityData.Kind.MELEE
var fire_bomb: FireBombProfile
var move_speed: float
var attack_range: float
## Logical pixels per second. 0 for a melee unit or a profiled throw.
var projectile_speed: float = 0.0
## Lob or other configured shot. Empty for a straight arrow and for melee.
var projectile_profile: ProjectileProfile
## Edge distance this soldier tries to keep. 0 means close to attack range.
var preferred_distance: float = 0.0
## Chance from 0 to 1 to avoid a direct hit. Copied from the definition.
var evasion: float = 0.0
## Seconds between attacks: ability cooldown / attack_speed.
var attack_cooldown: float
var radius: float = DEFAULT_RADIUS

# Battle state.
var health: int
var alive := true
var position: Vector2
var facing: Vector2
var target_id: int = NO_TARGET
var cooldown_remaining := 0.0
## Seconds left in a ranged attack animation. The soldier does not step until it ends.
var attack_motion_remaining := 0.0

# Bookkeeping used by the simulation's "never stay stuck" safeguard.
var move_step_requested := 0.0
var edge_distance_before_move := 0.0
var stuck_time := 0.0
var sidestep_remaining := 0.0

## Generic formation membership. NO_GROUP keeps the original chase behaviour.
## The simulation decides what a group does; this unit only remembers its slot.
const NO_GROUP := -1
var group_id := NO_GROUP
var rank := 0
## Local slot: x along the group's facing, y across the rank. Not a formation rule.
var home_offset := Vector2.ZERO
## Set by the simulation while a telegraphed area is being avoided.
var evading := false
## Bomb currently being avoided, or -1. Kept until the soldier is clear of it
## so a step outside the warning does not turn them back into it.
var evade_bomb_id := -1
## This soldier has joined a fight the formation judged to be nearby.
## Kept until that target dies, so they can finish it past the anchor radius.
var flexible_commit := false
## False only while this soldier is still walking in from outside the arena.
## The first time their centre is inside the playable rect, this stays true.
var bounds_entered := false
## Slimebug panic. flee_used stays set for the rest of the combat.
var flee_used := false
var flee_remaining := 0.0
## Distance travelled since the last slime patch, in world pixels.
var slime_travel := 0.0
## Seconds of movement slow left from standing in enemy slime.
var slime_slow_remaining := 0.0
## Brief readable cue when the panic starts. Presentation only reads it.
var flee_panic_remaining := 0.0


func _init(
	unit_id: int,
	unit_data: UnitData,
	ability: AbilityData,
	unit_team: Team,
	start_position: Vector2,
	stat_multiplier: float = 1.0
) -> void:
	id = unit_id
	data = unit_data
	team = unit_team
	position = start_position
	facing = Vector2.RIGHT if unit_team == Team.FRIENDLY else Vector2.LEFT

	max_health = maxi(1, roundi(unit_data.max_health * stat_multiplier))
	attack = roundi(unit_data.attack * stat_multiplier)
	defense = roundi(unit_data.defense * stat_multiplier)
	move_speed = unit_data.move_speed
	attack_range = unit_data.attack_range
	preferred_distance = maxf(0.0, unit_data.preferred_distance)
	if is_finite(unit_data.body_radius) and unit_data.body_radius > 0.0:
		radius = unit_data.body_radius
	evasion = clampf(unit_data.evasion, 0.0, 1.0)

	var base_cooldown := 1.0
	ability_power = 0
	if ability != null:
		base_cooldown = ability.cooldown
		ability_power = ability.power
		ability_kind = ability.kind
		fire_bomb = ability.fire_bomb
		projectile_speed = maxf(0.0, ability.projectile_speed)
		projectile_profile = ability.projectile_profile
	attack_cooldown = base_cooldown / maxf(unit_data.attack_speed, 0.01)

	health = max_health
