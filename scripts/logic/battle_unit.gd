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
## Side this soldier was given when added. Charm expiry returns here.
## Combat reads `team`, which is the side they are fighting for right now.
var home_team: Team
## Static definition. Presentation may read it (e.g. placeholder colour).
var data: UnitData

# Stats, copied from the definition (and scaled) when the unit is created.
var max_health: int
var attack: int
var defense: int
var ability_power: int
## Added to the opening charge only. Copied from the ability. 0 has no charge hit.
var charge_power: int
## Logical pixels a landed charge pushes its target before size and armour.
## Copied from the ability. 0 does not shove.
var charge_knockback: float = 0.0
## Copied from the definition. Medium and unarmoured take a knockback in full.
var size_class: UnitData.SizeClass = UnitData.SizeClass.MEDIUM
var armour_class: UnitData.ArmourClass = UnitData.ArmourClass.UNARMOURED
## Seconds a connecting charge locks out the next one. Copied from the ability. 0 does not lock.
var charge_cooldown: float = 0.0
## Seconds left before another charge may start. Counts down from impact. Ordinary attacks ignore it.
var charge_cooldown_remaining: float = 0.0
var ability_kind: AbilityData.Kind = AbilityData.Kind.MELEE
var fire_bomb: FireBombProfile
var move_speed: float
var attack_range: float
## Logical pixels per second. 0 for a melee unit or a profiled throw.
var projectile_speed: float = 0.0
## Lob or other configured shot. Empty for a straight arrow and for melee.
var projectile_profile: ProjectileProfile
## Launched shots from this soldier. Special ammunition reads this.
var shots_launched := 0
## 0 means every shot uses projectile_profile.
var special_every := 0
var special_profiles: Array[ProjectileProfile] = []
## Edge distance this soldier tries to keep. 0 means close to attack range.
var preferred_distance: float = 0.0
## Chance from 0 to 1 to avoid a direct hit. Copied from the definition.
var evasion: float = 0.0
## Chance from 0 to 1 to dodge a direct hit that would otherwise land.
## Copied from the definition. 0 never dodges. Area damage does not read it.
var dodge_chance: float = 0.0
## Share of damage actually dealt that heals nearby wounded allies. 0 does not heal.
var heal_share := 0.0
var heal_radius := 0.0
var heal_targets := 0
## Below this fraction of max health, Last Testament can begin. 0 never begins it.
var testament_ratio := 0.0
var testament_seconds := 0.0
## Barrier hit points granted when Last Testament begins. 0 means it never begins.
var testament_barrier_max := 0
## Hit points left on the current barrier. 0 means no barrier is up.
var testament_barrier := 0
## Seconds before another barrier can appear. The count starts as the barrier appears.
var testament_cooldown := 0.0
var testament_cooldown_left := 0.0
## Seconds left on the current barrier. 0 means the barrier is not up.
var testament_remaining := 0.0
## Seconds left on the activation animation. He plants only for this, then fights.
var testament_pose := 0.0
## True only while the damage signal for a barrier-breaking hit is being delivered.
## The view uses it to skip an ordinary damage number. The leftover does not reach health.
var testament_break_hit := false
## Attack-speed fraction this soldier grants to other allies inside frenzy_radius.
var frenzy_bonus := 0.0
var frenzy_radius := 0.0
## Set while this soldier is inside a living Shaman's Blood Frenzy. Null outside it.
var frenzy_application: StatusApplication
## Set for the whole Charm. Null when the soldier is not Charmed.
var charm_application: StatusApplication
## Copied from this unit's own data. The family does not grant it.
var poison_immune := false
## Copied from this unit's own data. A boss spawn can set it as well.
var charm_immune := false
## Seconds of Charm left. Zero means they are fighting for home_team with no timer.
var charm_remaining := 0.0
## Copied from this unit's own data. A chance of 0 means melee hits do not Charm.
var charm_chance := 0.0
## Seconds passed to Charm when this unit's melee hit procs. 0 does not Charm.
var charm_duration := 0.0
## Copied from the basic ability. A chance of 0 means hits do not poison.
var poison_chance := 0.0
var poison_power := 0
var poison_duration := 0.0
var poison_interval := 1.0
## One poison at a time. A new application replaces the remaining time.
var poison_remaining := 0.0
var poison_tick_damage := 0
var poison_tick_interval := 1.0
## Time since the last pulse. A refresh does not put this back to zero.
var poison_since := 0.0
## Changes when poison is applied, refreshed, or cleared so the view redraws.
var poison_token := 0
## Independent Burning and Poisoning stacks. Goblin poison stays on the fields above.
var status_stacks: Array = []
## Seconds between attacks at the unit's base attack speed: ability cooldown / attack_speed.
## Blood Rain does not write this. It changes effective_attack_cooldown().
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
## Scumbucket walk clock, in seconds. Negative means he is not in the hop cycle.
## Other units leave this untouched. Only the simulation advances it, so a
## tactical pause freezes the phase together with the tick.
var hop_elapsed := -1.0

# Bookkeeping used by the simulation's "never stay stuck" safeguard.
var move_step_requested := 0.0
## True when the previous tick asked this soldier to step forward.
## Read once, when the next strike is chosen.
var approached := false
## Clip the current or next melee swing plays. Attack unless a charge clip applies.
var strike_animation: StringName = &"attack"
## The target this charge is being considered against. A new target starts over.
var charge_target: int = NO_TARGET
## True once that target has come inside the acquisition distance.
var charge_armed := false
## True during the run-up, once the anticipation pause is over. The lance has not started.
var charge_moving := false
## Current run-up speed. Catalog move_speed is left unchanged.
var charge_pace := 0.0
## Edge gap from the gallop's first step to the impact line. 0 until that step.
## The pace rises across this gap, so a short charge and a long one both arrive
## near top speed.
var charge_span := 0.0
## Pixels of the current trot still to play after the charge is committed.
## Negative when she is not finishing a cycle.
var charge_trot_left := -1.0
## Seconds she stands on the collected pose before the ramp. Zero when she is not waiting.
var charge_hold := 0.0
## How far the on-screen trot has travelled through its stride, in pixels.
var gait_travel := 0.0
## True when the target was already in weapon reach, so this meeting is a thrust.
var charge_blocked := false
## True while the lance clip is closing and she should keep moving.
var charge_closing := false
## Target that already took this soldier's charge. She will not charge them again.
var charge_spent_id: int = NO_TARGET
## Units already moved aside by this charge. One shove per body, then left alone.
var charge_path_ids: Dictionary = {}
## A displacement reaction in progress. Movement waits until it finishes.
## The distance is asked for up front; each tick slides only as far as bodies
## and the battlefield still allow, and a block ends the reaction there.
var shove_active := false
var shove_direction := Vector2.ZERO
var shove_distance := 0.0
var shove_elapsed := 0.0
## How long this slide takes. Knockback uses the shared duration. Firing recoil
## can take longer so a siege weapon settles instead of twitching.
var shove_seconds := 0.0
## How far this reaction has actually slid. A block leaves this short of shove_distance.
var shove_moved := 0.0
## Pixels of one post-charge step back to weapon reach. It is not refilled when
## the enemy walks closer, and it is cleared once that step is finished.
var charge_settle_left := 0.0
var edge_distance_before_move := 0.0
var stuck_time := 0.0
var sidestep_remaining := 0.0
## Friendly body currently being walked around. Cleared when the straight route is open.
var steer_blocker_id := NO_TARGET
## +1 or -1, kept for the same blocker so the arc does not flip each tick.
var steer_side := 0
## Last side chosen. Survives a brief clear so a moving friend does not swap sides.
var steer_bias := 0
## Seconds the bearing around the blocker has failed to improve.
var steer_stall := 0.0
## The committed side may reverse once. It does not alternate after that.
var steer_flipped := false
## Last bearing from the blocker toward the destination. Negative until a side is chosen.
var steer_gap := -1.0
## Offset from the blocker's predicted centre. Held so the waypoint is not rebuilt every tick.
var steer_anchor := Vector2.ZERO
## Blocker travel direction when the side was chosen.
var steer_seen := Vector2.ZERO
## Previous step, so a new route blends in instead of snapping.
var steer_heading := Vector2.ZERO
## Seconds to keep walking straight after a route opens, so a moving friend does not re-engage every tick.
var steer_calm := 0.0
## How long a blocker's new direction has been held.
var steer_turn_time := 0.0
## Set only for the move that is closing a blocked melee Attack. Enemies other
## than this id can then be steered around. Zero for every other kind of step.
var melee_pursuit_id := NO_TARGET
## Contact kept around a blocked Attack target. Zero side means the straight hold.
var flank_target_id := NO_TARGET
var flank_side := 0
var flank_angle := 0.0
## Offset from the target to the contact, so the point does not slide as the soldier turns.
var flank_offset := Vector2.ZERO
## Target position when that contact was chosen.
var flank_origin := Vector2.ZERO
## The stored side has already changed once. It does not swap back.
var flank_switched := false
## Displacement during the previous tick, sampled before anyone moves.
var travel := Vector2.ZERO
## Position at the previous travel sample.
var travel_origin := Vector2.ZERO

## Generic formation membership. NO_GROUP keeps the original chase behaviour.
## The simulation decides what a group does; this unit only remembers its slot.
const NO_GROUP := -1
var group_id := NO_GROUP
## This soldier's own player order. Null inherits the formation order.
## Clearing it does not change the formation. Combat does not read it.
var order_override: BattleOrder = null
## Scumqueen unit id for a spawned Human Slave. NO_TARGET for every other soldier.
## An id only: the simulation looks the leader up, and never stores the unit itself.
var leader_id := NO_TARGET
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
## Extra attack speed from an area such as Blood Rain. 0.2 means 20% more attacks.
## The base attack_speed on the definition is left alone.
var attack_speed_bonus := 0.0
var has_blood_rain := false
var blood_rain_radius := 0.0
var blood_rain_duration := 0.0
var blood_rain_cooldown_time := 0.0
## Seconds until this soldier may invoke again. Counts in simulation time from the moment the rain starts.
var blood_rain_cooldown := 0.0
var blood_rain_bonus := 0.0
var blood_rain_family: StringName = &""
## Invocation cast. The rain starts at invocation_release, not when the animation begins.
var invoking := false
var invocation_elapsed := 0.0
var invocation_length := 0.0
var invocation_release := 0.0
var invocation_released := false
## True when this Invocation should trigger Blood Ritual as soon as the cast finishes.
var ritual_pending := false
## True after this cast has already chosen its orb targets.
var ritual_orbs_checked := false
## Channel loop. Blood Ritual does not enter it.
var channeling := false
var channel_elapsed := 0.0
var channel_length := 0.0
## True during a Blood Ritual Invocation. Cleared when that cast finishes.
var ritual_holding := false
## True from the moment a Blood Ritual orb arrives until that root is gone.
## This only holds the soldier's position. It does not stop attacks or other actions.
var root_bound := false
var root_anchor := Vector2.ZERO
## Pinned when a root burst makes contact. Cleared when that root is gone.
var impaled := false
var impale_anchor := Vector2.ZERO
var has_blood_ritual := false
var ritual_range := 0.0
var ritual_target_count := 0
var ritual_burst_power := 0
var ritual_tick_power := 0
var ritual_duration := 0.0
var ritual_interval := 1.0
var ritual_cooldown_time := 0.0
## Seconds until the next ritual. Counts from the moment the roots erupt.
var ritual_cooldown := 0.0
## Seconds of Blind left. A new application replaces this. It does not stack.
var blind_remaining := 0.0
## The application that started the current Blind, including its hit factor and source.
## Empty when this soldier is not blinded. A refresh without a source keeps it.
var blind_application: StatusApplication
## Seconds until this Hobgoblin's next Sand Throw can blind. The swing itself is separate.
var sand_throw_cooldown := 0.0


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
	home_team = unit_team
	position = start_position
	travel_origin = start_position
	facing = Vector2.RIGHT if unit_team == Team.FRIENDLY else Vector2.LEFT

	max_health = maxi(1, roundi(unit_data.max_health * stat_multiplier))
	attack = roundi(unit_data.attack * stat_multiplier)
	defense = roundi(unit_data.defense * stat_multiplier)
	move_speed = unit_data.move_speed
	attack_range = unit_data.attack_range
	preferred_distance = maxf(0.0, unit_data.preferred_distance)
	if is_finite(unit_data.body_radius) and unit_data.body_radius > 0.0:
		radius = unit_data.body_radius
	size_class = unit_data.size_class
	armour_class = unit_data.armour_class
	evasion = clampf(unit_data.evasion, 0.0, 1.0)
	dodge_chance = clampf(unit_data.dodge_chance, 0.0, 1.0)
	heal_share = clampf(unit_data.heal_share, 0.0, 1.0)
	heal_radius = maxf(0.0, unit_data.heal_radius)
	heal_targets = maxi(0, unit_data.heal_targets)
	testament_ratio = clampf(unit_data.testament_ratio, 0.0, 1.0)
	testament_seconds = maxf(0.0, unit_data.testament_seconds)
	testament_barrier_max = maxi(0, unit_data.testament_barrier)
	testament_cooldown = maxf(0.0, unit_data.testament_cooldown)
	frenzy_bonus = maxf(0.0, unit_data.frenzy_bonus)
	frenzy_radius = maxf(0.0, unit_data.frenzy_radius)
	poison_immune = unit_data.poison_immune
	charm_immune = unit_data.charm_immune
	charm_chance = clampf(unit_data.charm_chance, 0.0, 1.0)
	charm_duration = maxf(0.0, unit_data.charm_duration)

	var base_cooldown := 1.0
	ability_power = 0
	if ability != null:
		base_cooldown = ability.cooldown
		ability_power = ability.power
		charge_power = maxi(0, ability.charge_power)
		charge_knockback = maxf(0.0, ability.charge_knockback)
		charge_cooldown = maxf(0.0, ability.charge_cooldown)
		ability_kind = ability.kind
		fire_bomb = ability.fire_bomb
		projectile_speed = maxf(0.0, ability.projectile_speed)
		projectile_profile = ability.projectile_profile
		special_every = maxi(0, ability.special_every)
		special_profiles.clear()
		for profile in ability.special_profiles:
			if profile != null:
				special_profiles.append(profile)
		poison_chance = clampf(ability.poison_chance, 0.0, 1.0)
		poison_power = maxi(0, ability.poison_damage)
		poison_duration = maxf(0.0, ability.poison_duration)
		if ability.poison_interval > 0.0:
			poison_interval = ability.poison_interval
	attack_cooldown = base_cooldown / maxf(unit_data.attack_speed, 0.01)
	if unit_data.signature_ability != null and unit_data.signature_ability.kind == AbilityData.Kind.BLOOD_RAIN:
		configure_blood_rain(unit_data.signature_ability)
	if unit_data.ritual_ability != null:
		configure_blood_ritual(unit_data.ritual_ability)

	health = max_health


func hop_active() -> bool:
	return hop_elapsed >= 0.0


## True while the activation animation is playing. Combat resumes when it ends.
func testament_posing() -> bool:
	return alive and testament_pose > 0.0


## True while the barrier still has hit points and time left.
func testament_warded() -> bool:
	return alive and testament_barrier > 0 and testament_remaining > 0.0


## The short activation. Older callers used this name for the whole cast.
func testament_casting() -> bool:
	return testament_posing()


func poisoned() -> bool:
	return alive and poison_remaining > 0.0 and not poison_immune


## Drops the timer only. The caller moves living counts when the side actually changes.
func clear_charm() -> void:
	charm_remaining = 0.0
	charm_application = null


## Drops the status and tells the view to redraw. A second call does nothing.
func clear_poison() -> void:
	if poison_remaining <= 0.0 and poison_since <= 0.0 and poison_tick_damage == 0:
		return
	poison_remaining = 0.0
	poison_since = 0.0
	poison_tick_damage = 0
	poison_token += 1


## Adds one stack. A later stack does not change the ones already running.
## Poison-immune soldiers refuse Poisoning and still accept Burning.
## source records who inflicted this stack. It does not change the damage.
func add_status_stack(kind: int, damage: int, duration: float, interval: float, slow: float, source: StatusApplication = null) -> bool:
	if not alive or kind == StatusStack.Kind.NONE or testament_warded():
		return false
	if kind == StatusStack.Kind.POISONING and poison_immune:
		return false
	if damage <= 0 or duration <= 0.0:
		return false
	var stack := StatusStack.new()
	stack.kind = kind
	stack.damage = damage
	stack.remaining = duration
	stack.interval = interval if interval > 0.0 else 1.0
	stack.slow = maxf(slow, 0.0)
	if source != null:
		stack.ability_id = source.ability_id
		stack.ability_name = source.ability_name
		stack.caster_id = source.caster_id
		stack.caster_name = source.caster_name
	status_stacks.append(stack)
	return true


func clear_status_stacks() -> void:
	status_stacks.clear()


const BLIND_DURATION := 3.0
## Multiplier on a direct hit. 0.3 leaves 30% of the usual chance, a 70% reduction.
const BLIND_HIT_FACTOR := 0.3
const SAND_THROW_COOLDOWN := 20.0


func blinded() -> bool:
	return alive and blind_remaining > 0.0


## Chance this soldier's direct hit connects, before the target's evasion.
## Blind multiplies it by the factor stored on the application that caused it.
func outgoing_hit_chance() -> float:
	var chance := 1.0
	if blinded():
		chance *= blind_hit_factor()
	return clampf(chance, 0.0, 1.0)


## Remaining direct-hit chance from the current Blind. The shared fallback is
## only used when a caller blinded this soldier without an application.
func blind_hit_factor() -> float:
	if blind_application != null:
		return clampf(blind_application.hit_factor, 0.0, 1.0)
	return BLIND_HIT_FACTOR


## Starts Blind, or replaces the time left. A source replaces the previous
## application. A refresh without one keeps the application already stored.
## A corpse is left alone.
func refresh_blind(duration: float, source: StatusApplication = null) -> void:
	if not alive or duration <= 0.0 or testament_warded():
		return
	blind_remaining = duration
	if source != null:
		blind_application = source.copy()
		blind_application.duration = duration
	elif blind_application == null:
		blind_application = StatusApplication.make_blind(BLIND_HIT_FACTOR, duration, &"", "", NO_TARGET, "")


func clear_blind() -> void:
	blind_remaining = 0.0
	blind_application = null


## Share of movement removed by Poisoning. Burning does not slow. The total stops at 100%.
func status_slow() -> float:
	var total := 0.0
	for entry in status_stacks:
		var stack := entry as StatusStack
		if stack != null and stack.kind == StatusStack.Kind.POISONING:
			total += stack.slow
	return minf(total, 1.0)


func clear_hop() -> void:
	hop_elapsed = -1.0


## Copies a Blood Ritual definition onto this soldier. The resource itself is not modified.
func configure_blood_ritual(ability: AbilityData) -> void:
	if ability == null or ability.kind != AbilityData.Kind.BLOOD_RITUAL:
		return
	has_blood_ritual = true
	ritual_range = maxf(0.0, ability.target_range)
	ritual_target_count = maxi(0, ability.target_count)
	ritual_burst_power = maxi(0, ability.burst_power)
	ritual_tick_power = maxi(0, ability.tick_power)
	ritual_duration = maxf(0.0, ability.tick_duration)
	ritual_interval = ability.tick_interval if ability.tick_interval > 0.0 else 1.0
	ritual_cooldown_time = maxf(0.0, ability.cooldown)


## Copies a Blood Rain definition onto this soldier. The resource itself is not modified.
func configure_blood_rain(ability: AbilityData) -> void:
	if ability == null or ability.kind != AbilityData.Kind.BLOOD_RAIN:
		return
	has_blood_rain = true
	blood_rain_radius = maxf(0.0, ability.area_radius)
	blood_rain_duration = maxf(0.0, ability.area_duration)
	blood_rain_cooldown_time = maxf(0.0, ability.cooldown)
	blood_rain_bonus = maxf(0.0, ability.attack_speed_bonus)
	blood_rain_family = ability.affected_family_id


## Seconds between attacks after attack_speed_bonus. A 0.2 bonus divides the wait by 1.2.
func effective_attack_cooldown() -> float:
	return attack_cooldown / maxf(1.0 + attack_speed_bonus, 0.01)


## Sets the attack-speed bonus and rescales an in-progress wait so the rate changes immediately.
## Setting the same value again does nothing, so a second rain cannot stack.
func set_attack_speed_bonus(bonus: float) -> void:
	var next := maxf(0.0, bonus)
	if is_equal_approx(next, attack_speed_bonus):
		return
	var before := effective_attack_cooldown()
	attack_speed_bonus = next
	var after := effective_attack_cooldown()
	if cooldown_remaining > 0.0 and before > 0.000001:
		cooldown_remaining *= after / before


func begin_attack_cooldown() -> void:
	cooldown_remaining = effective_attack_cooldown()


func cancel_invocation() -> void:
	invoking = false
	invocation_elapsed = 0.0
	invocation_length = 0.0
	invocation_released = false
	ritual_pending = false
	ritual_orbs_checked = false
	channeling = false
	channel_elapsed = 0.0
	channel_length = 0.0
	ritual_holding = false
	impaled = false


class StatusStack:
	extends RefCounted
	enum Kind { NONE, BURNING, POISONING, BLEEDING }
	var kind: int = Kind.NONE
	var damage := 0
	var interval := 1.0
	var remaining := 0.0
	var since := 0.0
	var ability_id: StringName = &""
	var ability_name := ""
	var caster_id := -1
	var caster_name := ""
	var slow := 0.0


	## A tooltip record for this stack. stack_count is how many matching stacks
	## the caller wants named. The damage and the source stay this stack's own.
	func as_application(stack_count: int = 1) -> StatusApplication:
		var application := StatusApplication.new()
		if kind == Kind.POISONING:
			application.kind = StatusApplication.Kind.POISONING
		elif kind == Kind.BURNING:
			application.kind = StatusApplication.Kind.BURNING
		application.damage = damage
		application.duration = remaining
		application.interval = interval
		application.slow = slow
		application.stacks = maxi(stack_count, 1)
		application.ability_id = ability_id
		application.ability_name = ability_name
		application.caster_id = caster_id
		application.caster_name = caster_name
		return application
