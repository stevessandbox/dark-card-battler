class_name BattleSimulation
extends RefCounted
## Fixed-timestep auto-battle simulation. Pure logic: no nodes, no UI, no autoloads.
##
## Presentation drives it by calling advance(delta) every frame and listens to the
## signals below. Everything that decides what happens in a fight (targeting,
## movement, attack timing, damage, death, victory) lives here.
##
## Nothing in here assumes a maximum army size: units are kept in a flat array
## (a unit's id is its index), and the per-tick work that touches many units uses
## a spatial hash rather than comparing every pair.

signal unit_attacked(attacker_id: int, target_id: int)
## impact is Impact. Ordinary jolts. Significant plays a hit clip when the unit has one.
signal unit_damaged(unit_id: int, amount: int, attacker_id: int, impact: int)
## A direct attack reached its hit check and missed. Area damage does not emit this.
signal attack_missed(target_id: int)
## A direct hit passed its hit check and the defender dodged it.
## away is the direction of the slide, from the attack toward open ground.
signal unit_dodged(target_id: int, away: Vector2)
## Healing was applied. amount is the health actually restored.
signal unit_healed(unit_id: int, amount: int)
## A Divine Healing pulse should flash on this ally. Health may stay unchanged.
signal heal_flashed(unit_id: int)
## Amount is the HP actually restored. Zero means the ally was included and gained nothing.
signal heal_numbered(unit_id: int, amount: int)
## Development trace for a Charm-capable swing. The line names which of the
## four outcomes happened. Units with no Charm chance never emit it.
signal charm_traced(line: String)
signal unit_died(unit_id: int)
signal battle_ended(result: Result)
## Fired when an enemy wave has been added, before those soldiers act.
## start_index is the first new unit's id.
signal enemy_wave_arrived(start_index: int)
signal objective_damaged(objective_id: StringName, amount: int, health: int)
signal objective_destroyed(objective_id: StringName)
## Fired when a ranged attack creates a projectile. Damage has not been applied.
signal projectile_launched(projectile_id: int, source_id: int, target_id: int)
## Fired when a projectile arrives, expires, or is dropped because the battle ended.
## `hit` is true only when damage was applied to the aimed soldier.
signal projectile_resolved(projectile_id: int, target_id: int, hit: bool)
## Fired when a signature cast begins. The effect itself waits for the clip's release frame.
signal unit_invoked(unit_id: int)
## A displacement reaction started. No damage is implied. Direction is the slide.
signal unit_shoved(unit_id: int, direction: Vector2)
## Fired when Blood Rain becomes active. The bonus is applied in the same tick.
signal blood_rain_started(rain_id: int, caster_id: int)
## Fired when a Blood Ritual root actually reduces a target's health.
signal ritual_damaged(unit_id: int)

enum Result { ONGOING, VICTORY, DEFEAT }
## How hard a damage event should look. Ordinary is the default, so existing
## callers keep the shared jolt. Significant asks for the unit's hit clip.
enum Impact { ORDINARY, SIGNIFICANT }

## Simulation step. Fixed so results never depend on the frame rate.
const TICK_SECONDS := 1.0 / 60.0
## How long a displacement reaction takes when nothing blocks it.
## The distance eases out: a fast opening, then a settle.
const SHOVE_SECONDS := 0.28
## How long a Charm lasts when the caller does not pass a duration.
const CHARM_DURATION := 10.0
## If the game stalls, drop the backlog instead of running a huge catch-up burst.
## 20 ticks is one third of a simulation second. At 2× that is the same ~167 ms
## of wall time the previous cap of 10 absorbed at 1×, so a normal hitch still
## catches up at the fastest speed. A longer stall still discards the rest.
const MAX_TICKS_PER_ADVANCE := 20

## Every hit does at least this much, so a fight can never stall on high defense.
const MIN_DAMAGE := 1
## An attack clip below this fraction has its pending hit dropped when Blind lands.
const BLIND_ATTACK_CANCEL := 0.45
## Each Scumqueen brings this many Human Slaves.
const SLAVE_COUNT := 3
## Provisional. Slaves stop stepping once they are this close to the escort slot,
## so a separation nudge does not turn into a correction every tick.
const SLAVE_FOLLOW_DEAD_ZONE := 8.0
## Centre distance of every escort slot. Two pixels outside body 52 + Slave 14 + personal
## space, so a turn follows the tangent around her instead of stepping outward into the others.
const ESCORT_RING := 78.0
## Provisional. Centre-to-centre from the Scumqueen. New targets are chosen inside this.
const SLAVE_ENGAGE_RADIUS := 200.0
## Provisional. Centre-to-centre from the Scumqueen. A chase stops at this distance.
const SLAVE_LEASH := 300.0
## Provisional. An unclaimed enemy wins when it is this close to the claimed one's score.
const SLAVE_CLAIM_SLACK := 80.0
const _SLAVE_DATA: UnitData = preload("res://data/units/slave.tres")
const _SLAVE_STRIKE: AbilityData = preload("res://data/abilities/strike.tres")
## Incoming hits against a Phalanx member are reduced by 15 percent.
const PHALANX_INCOMING_SCALE := 0.85

# Separation: units closer than (radii + PERSONAL_SPACE) are pushed apart, so
# soldiers keep a small visible gap instead of touching. It never needs to be
# exact. PERSONAL_SPACE must stay smaller than any unit's attack_range, otherwise
# the push would fight a unit trying to stand in range of its target.
const PERSONAL_SPACE := 10.0
## Melee room around a body, in attacker-radius units per pixel of that body.
## TAU is one circumference. Equal attacker radii then rank two targets of the
## same size in the same order as a headcount. A full target is still eligible.
const ENGAGEMENT_BUDGET_SCALE := TAU
## A gap this close to the hold is smaller than a float step can close.
## Standing there used to leave an ungrouped soldier outside weapon reach for good.
const HOLD_ARRIVE := 0.01
const ORDER_ARRIVE := 8.0
const DEFEND_ZONE := 180.0
const SEPARATION_STRENGTH := 0.5
const MAX_SEPARATION_PER_TICK := 3.0
## Extra pixels past both bodies before a step counts as blocked by a friendly.
const STEER_SKIN := 2.0
## Bearing around a blocker that does not improve for this long reverses once.
const STEER_STALL_LIMIT := 0.5
## How far ahead a moving friend's body is estimated, in seconds.
const STEER_PREDICT := 0.4
## A moving friend whose travel turns past this alignment gets a new side.
const STEER_TURN_DOT := 0.64
## Steps off the straight hold, in degrees. The widest unoccupied step is used.
const MELEE_FLANK_STEP := 36.0
const MELEE_FLANK_COUNT := 3
## A stored contact is dropped when the target has moved this far.
const MELEE_FLANK_DRIFT := 36.0
## Extra clearance the straight ray must have before a stored contact is released.
const MELEE_FLANK_RELEASE := 12.0

# Stuck safeguard. A unit that is trying to walk but is not getting closer to its
# target (blocked by a crowd) for STUCK_TIME_LIMIT seconds picks a different
# target if one exists and strafes sideways for SIDESTEP_DURATION seconds.
const STUCK_PROGRESS_RATIO := 0.25
const STUCK_TIME_LIMIT := 0.4
const SIDESTEP_DURATION := 0.35
const SIDESTEP_SPEED_RATIO := 0.6

## Provisional Slimebug panic. These are tuning values, not final balance.
const SLIMEBUG_ID := &"slimebug"
const SLIME_FLEE_HEALTH_RATIO := 0.5
const SLIME_FLEE_SECONDS := 4.0
## World pixels travelled between slime patches. Time alone never drops one.
const SLIME_PATCH_INTERVAL := 28.0
const SLIME_PATCH_RADIUS := 16.0
const SLIME_PATCH_SECONDS := 6.0
## 0.6 means a 40 percent movement slow. Overlapping patches do not multiply it.
const SLIME_SLOW_SCALE := 0.6
## How long the slow lingers after a soldier leaves a patch. Staying inside refreshes it.
const SLIME_SLOW_LINGER := 0.5
const SLIME_PANIC_SECONDS := 0.45

## Provisional Scumqueen death pool. Not final balance.
## The picture grows with ToxicPool.expansion_ratio. Damage is flat environmental
## damage: it does not apply the poison status, and poison-immune soldiers ignore it.
const TOXIC_POOL_RADIUS := 200.0
const TOXIC_POOL_DURATION := 20.0
const TOXIC_POOL_DAMAGE := 4
const TOXIC_POOL_INTERVAL := 1.0

## Placeholder swings, and clips with no contact frame, connect this far through the plant.
const PLACEHOLDER_CONTACT_RATIO := 0.5
## A step that stops on the reach circle can land a fraction of a pixel outside it.
const REACH_EPSILON := 0.05
## Edge gap she is aimed at when the lance connects. Inside weapon reach, so the
## hit lands. She is not held on this line: the last step arrives with the blow.
const CHARGE_IMPACT_EDGE := 8.0

## Walkable area. Units are kept inside it.
var arena: Rect2
## Every unit ever added, alive or dead. unit.id == index in this array.
var units: Array[BattleUnit] = []
var result: Result = Result.ONGOING
var tick_count := 0
var elapsed := 0.0
## Null when the battle is won by eliminating every enemy soldier.
var objective: BattleObjective
## Empty data means the encounter did not configure terrain.
var terrain := BattlefieldTerrain.new()
var bombs: Array[FireBomb] = []
var projectiles: Array[Projectile] = []
var _armed_throws: Array[ArmedThrow] = []
var effects: Array[EnvironmentalEffect] = []
## One procedural ribbon per living Slimebug. The node is the shared trail
## prototype. Sludge patches stay in `effects` and are not these ribbons.
const _SlimeTrail = preload("res://scripts/presentation/slime_trail.gd")
var slime_trails: Dictionary = {}
## Scumqueen ids that have already spilled a toxic pool. One death, one pool.
var _toxic_spilled: Dictionary = {}
## Scumqueen id -> the three Slave ids she spawned. Ids only, never unit objects.
var _slave_ids: Dictionary = {}
## Slave id -> enemy id this Slave may chase out to the leash. Absent for a melee-only threat.
var _slave_chase: Dictionary = {}
## Active and expired Blood Rains. Expired entries stay so ids remain stable.
var blood_rains: Array[BloodRain] = []
var blood_roots: Array[BloodRoot] = []
var ritual_volleys: Array[RitualVolley] = []
var _next_root_id := 0
## While set, advance() and tick() do nothing. Durations stay on the simulation clock.
var paused := false
## Discrete battle speeds. 0 pauses. Tick length stays 1/60 s.
const SPEED_STEPS: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0]
## How fast the accumulator receives frame time. Individual ticks are unchanged.
var speed := 1.0
## Ticks run by the latest advance(). Zero when paused or when the frame did not reach a step.
var steps_this_frame := 0
var _has_evade := false

var _accumulator := 0.0
var _alive_counts: Array[int] = [0, 0]
## Boss encounters set this. Later enemy spawns, including waves, stay immune.
var _enemies_charm_immune := false
var _max_radius := BattleUnit.DEFAULT_RADIUS
## (attacker_id, target_id) pairs collected during a tick, applied together.
var _pending_attacks: Array[Vector2i] = []
var _melee_strikes: Array[MeleeStrike] = []
var _separation := PackedVector2Array()
var _grid: Dictionary = {}
## True while _grid indexes living soldiers for threat queries. Separation reuses
## the same dictionary afterwards and turns this off first.
var _threat_ready := false
var _threat_cell := 192.0
var _threat_cells: Dictionary = {}
## team, target_id -> living soldiers of that team currently selecting it.
## Rebuilt at the start of each tick's unit pass and adjusted as targets change,
## so a later soldier in the same tick sees the same counts a full scan would.
var _attacker_counts: Dictionary = {}
## team, target_id -> sum of melee body radii already assigned to that target.
## Ranged soldiers stay in the headcount and add nothing here. An assigned
## target counts while the soldier is still walking in.
var _attacker_load: Dictionary = {}
var _attacker_cache_tick := -1
## unit id -> tick_count of the last whole-army search that found nobody.
## That empty result is kept until the soldier's next slot. A target that
## dies is not in this map, so the replacement search still runs at once.
var _empty_search_tick: Dictionary = {}
## Formed bodies. Empty for a battle that never assigned a formation.
## Index == FormationGroup.id.
var groups: Array[FormationGroup] = []
var _enemy_waves: Array[PendingEnemyWave] = []
var _enemy_reserves: Array[PendingEnemyReserve] = []
var _counter_formations: Dictionary = {}
var _counter_delay := 0.0
## Stays unreachable until an encounter actually configures reserves.
var _next_counter_time := INF
var _next_projectile_id := 0
var _result_emitted := false

## Cap on how fast a formation may wheel, in radians per second.
## Wide ranks turn slower, so the outer slots stay within walking speed.
const GROUP_TURN_RATE := 1.5
## A protecting formation is on station once the objective is this close.
const DEFEND_STANDOFF := 120.0
## Body-scale reach used for formation contact, slot leashes and Flexible commits.
## A ranged weapon's attack range is not a melee contact, or a volley would freeze
## the formation and stretch every home slot across the field.
const RANGED_CONTACT_RANGE := 18.0
## How close to the preferred distance a ranged formation may sit without stepping.
const RANGED_HOLD_BAND := 16.0
## A shot still hits the soldier it was aimed at if that soldier has only been
## nudged a few pixels off the aim point. It does not hit anyone else.
const PROJECTILE_HIT_SLOP := 4.0
## One token per battle, so a finished population can be committed once.
static var _next_population_token := 1
var population_token := 0


func _init(battle_arena: Rect2) -> void:
	arena = battle_arena
	population_token = _next_population_token
	_next_population_token += 1


## Living friendlies by unit id. A type that fought and was wiped is present at 0.
## Types that never entered, and every enemy, are absent.
func friendly_survivors() -> Dictionary:
	var counts := {}
	for unit in units:
		if unit.team != BattleUnit.Team.FRIENDLY or unit.data == null:
			continue
		var unit_id: StringName = unit.data.id
		if not counts.has(unit_id):
			counts[unit_id] = 0
		if unit.alive:
			counts[unit_id] += 1
	return counts


## Friendlies that entered this battle, alive or dead, by unit id. Same keys as
## friendly_survivors(). Reinforcements are included. Reserves that stayed off
## the field are not.
func friendly_entered() -> Dictionary:
	var counts := {}
	for unit in units:
		if unit.team != BattleUnit.Team.FRIENDLY or unit.data == null:
			continue
		var unit_id: StringName = unit.data.id
		counts[unit_id] = int(counts.get(unit_id, 0)) + 1
	return counts


## Adds a unit and returns it. Ids are assigned in order, starting at 0.
func add_unit(
	unit_data: UnitData,
	ability: AbilityData,
	team: BattleUnit.Team,
	start_position: Vector2,
	stat_multiplier: float = 1.0
) -> BattleUnit:
	var unit := BattleUnit.new(units.size(), unit_data, ability, team, start_position, stat_multiplier)
	unit.bounds_entered = _body_inside(unit.position, unit.radius)
	units.append(unit)
	_alive_counts[team] += 1
	if team == BattleUnit.Team.ENEMY and _enemies_charm_immune:
		unit.charm_immune = true
	_max_radius = maxf(_max_radius, unit.radius)
	if unit_data != null and unit_data.id == &"scumqueen":
		_spawn_slaves(unit)
	return unit


## Three real Slaves, ungrouped, recorded by id against the Scumqueen who brought them.
## A Slave does not spawn further Slaves. Positions are the initial placement only.
func _spawn_slaves(queen: BattleUnit) -> void:
	var recorded: Array[int] = []
	_slave_ids[queen.id] = recorded
	for offset in slave_spawn_offsets(queen.facing):
		var slave := add_unit(_SLAVE_DATA, _SLAVE_STRIKE, queen.team, queen.position + offset)
		slave.leader_id = queen.id
		recorded.append(slave.id)


## Slave ids that belong to this Scumqueen, in spawn order. Empty when she has none.
func slaves_of(queen_id: int) -> Array[int]:
	var recorded: Array[int] = []
	if not _slave_ids.has(queen_id):
		return recorded
	for slave_id in _slave_ids[queen_id]:
		recorded.append(int(slave_id))
	return recorded


## World point of this Slave's stable escort slot. The index is its place in the
## Scumqueen's recorded id list, so the triangle does not get reassigned.
func escort_slot(queen_id: int, slave_id: int) -> Vector2:
	var queen := get_unit(queen_id)
	if queen == null:
		return Vector2.ZERO
	var offsets := slave_spawn_offsets(queen.facing)
	if offsets.is_empty():
		return queen.position
	var index := mini(_escort_index(queen_id, slave_id), offsets.size() - 1)
	return queen.position + offsets[index]


func _escort_index(queen_id: int, slave_id: int) -> int:
	var recorded: Array = _slave_ids.get(queen_id, [])
	for index in recorded.size():
		if int(recorded[index]) == slave_id:
			return index
	return 0


## A catch-up that runs mostly across the march can include a short step back
## toward a slot that swung with her aim. That step is not a turnaround.
func _escort_step_facing(queen: BattleUnit, step: Vector2) -> Vector2:
	var march := queen.facing
	if march.length_squared() < 0.0001:
		march = Vector2.RIGHT
	var along := step.dot(march)
	var across := absf(step.dot(march.orthogonal()))
	if along < 0.0 and absf(along) < across:
		return march.normalized()
	return step.normalized()


## Largest step along `direction` that keeps carry + step inside the speed budget.
## Carry is kept whole, so matching her walk is not spent on the detour.
func _escort_budget(carry: Vector2, direction: Vector2, budget: float) -> float:
	if direction.length_squared() < 0.000001:
		return 0.0
	var forward := carry.dot(direction)
	var spare := budget * budget - carry.length_squared()
	var disc := forward * forward + spare
	if disc <= 0.0:
		return 0.0
	return maxf(-forward + sqrt(disc), 0.0)


## Shortens a relative step until it fits beside her travel. A Slave already on
## this side of the ring keeps its gap by slowing down, so the tangent itself is
## not bent outward. Nothing is allowed to step into the Scumqueen.
func _escort_fit(unit: BattleUnit, queen: BattleUnit, carry: Vector2, relative: Vector2, budget: float) -> Vector2:
	var step := relative
	if step.length_squared() > 0.000001:
		var fitted := minf(_escort_budget(carry, step.normalized(), budget), step.length())
		step = step.normalized() * fitted
	var keep := unit.radius * 2.0 + PERSONAL_SPACE + 6.0
	var orbit := _escort_orbit_sign(queen.id, unit.id)
	for other in units:
		if other == unit or not other.alive or other.leader_id != queen.id:
			continue
		if absf(_escort_orbit_sign(queen.id, other.id) - orbit) > 0.01:
			continue
		var between := other.position - unit.position
		var dist := between.length()
		if dist < 0.01 or dist >= keep + 4.0 or step.length_squared() < 0.000001:
			continue
		var closing := step.dot(between / dist)
		var room := maxf(dist - keep, 0.0)
		if closing > room and closing > 0.0001:
			step *= room / closing
	# Keep the paced step on the escort ring. A dip inside her personal circle
	# makes the later tangent step outward instead of around her.
	var radial := unit.position + carry - queen.position
	var radius := radial.length()
	if radius > 0.01 and step.length_squared() > 0.000001:
		var radial_n := radial / radius
		var radial_step := step.dot(radial_n)
		var target := clampf(radius + radial_step, ESCORT_RING - 0.25, ESCORT_RING + 2.0)
		step += radial_n * (target - radius - radial_step)
	elif radius > 0.01 and radius < ESCORT_RING - 0.25:
		step += radial / radius * minf(ESCORT_RING - radius, 0.35)
	if step.length_squared() > 0.000001:
		var fitted_again := minf(_escort_budget(carry, step.normalized(), budget), step.length())
		step = step.normalized() * fitted_again
	return carry + step


## Both flanks and the centre circle the same way. The rear flank waits until the
## other two are in their slots, so the three of them do not meet on her nose,
## where the spare speed can no longer step around a body.
func _escort_orbit_sign(_queen_id: int, _slave_id: int) -> float:
	return 1.0


func _escort_yields_crossing(unit: BattleUnit, queen: BattleUnit) -> bool:
	if _escort_index(queen.id, unit.id) != 2:
		return false
	for slave_id in slaves_of(queen.id):
		if slave_id == unit.id:
			continue
		var other := get_unit(slave_id)
		if other == null:
			continue
		if other.position.distance_to(escort_slot(queen.id, slave_id)) > SLAVE_FOLLOW_DEAD_ZONE:
			return true
	return false


## Tangent around the Scumqueen while she stands on the straight route.
## The shorter arc is used once the slot is off the opposite side of her. A full
## about-face keeps a stable direction so the three Slaves do not trade sides.
func _escort_ring_direction(unit: BattleUnit, queen: BattleUnit, frame: Vector2, slot: Vector2) -> Vector2:
	var radial := frame - queen.position
	var radius := radial.length()
	if radius < 0.01:
		return Vector2.ZERO
	var tangent := radial.orthogonal().normalized()
	var to_slot := slot - queen.position
	var radial_n := radial / radius
	var tangential := to_slot - radial_n * to_slot.dot(radial_n)
	var sign := _escort_orbit_sign(queen.id, unit.id)
	# Near the opposite side of her both arcs are the same length. Keep the
	# stable direction there. A partial turn, where one arc is clearly shorter,
	# follows that arc.
	if tangential.length_squared() > 400.0:
		sign = 1.0 if tangent.dot(tangential) >= 0.0 else -1.0
	unit.steer_side = int(sign)
	unit.steer_blocker_id = queen.id
	unit.steer_anchor = Vector2(-1.0, 0.0)
	var gain := clampf((radius - ESCORT_RING) / 36.0, -0.65, 0.75)
	return (tangent * sign - radial_n * gain).normalized()


## Walks a linked Slave onto its escort slot. Escort and return share this path.
func _update_escort(unit: BattleUnit, dt: float) -> void:
	_retarget(unit, BattleUnit.NO_TARGET)
	_slave_chase.erase(unit.id)
	var queen := get_unit(unit.leader_id)
	if queen == null:
		return
	var slot := escort_slot(queen.id, unit.id)
	var budget := _travel_speed(unit) * dt
	# A separation nudge is not a stride. Match her only when this tick's travel
	# is a real step along the way she is facing. The slot is then measured
	# from where that step puts the Slave.
	var travel := queen.travel
	var travel_sq := travel.length_squared()
	var facing := queen.facing
	if facing.length_squared() < 0.0001:
		facing = Vector2.RIGHT
	var matching := travel_sq >= 0.81 and travel_sq <= 64.0 and travel.normalized().dot(facing.normalized()) > 0.85
	var carry := travel.limit_length(budget) if matching else Vector2.ZERO
	var frame := unit.position + carry
	var delta := slot - frame
	var distance := delta.length()
	if distance <= SLAVE_FOLLOW_DEAD_ZONE:
		var stick := travel.limit_length(8.0).limit_length(budget)
		if stick.length_squared() > 0.0001:
			_relocate(unit, unit.position + stick)
		unit.facing = queen.facing
		_clear_steer(unit)
		return
	var origin := unit.position
	if not matching:
		if unit.steer_anchor.x < 0.0:
			_clear_steer(unit)
		_move_toward(unit, slot, dt, 1.0, 1.0)
	else:
		var direction := Vector2.ZERO
		var queen_body := unit.radius + queen.radius + PERSONAL_SPACE
		if _escort_yields_crossing(unit, queen):
			direction = Vector2.ZERO
		elif distance > 28.0 and _segment_hits(frame, slot, queen.position, queen_body):
			direction = _escort_ring_direction(unit, queen, frame, slot)
		elif distance > 0.01:
			# Close to the slot, or the line is already clear: finish on the slot.
			# The moving-friend waypoint walks off the ring, so this step stays direct.
			direction = delta / distance
		var along := minf(_escort_budget(carry, direction, budget), distance)
		var combined := _escort_fit(unit, queen, carry, direction * along, budget)
		_relocate(unit, unit.position + combined)
		unit.move_step_requested = along
	var moved := unit.position - origin
	if moved.length_squared() > 0.0001:
		unit.facing = _escort_step_facing(queen, moved)
	elif delta.length_squared() > 0.0001:
		unit.facing = _escort_step_facing(queen, delta)


## Picks a melee target for a linked Slave, or clears it so she walks back to her slot.
## A kept target stays until it leaves the leash or a higher threat appears.
func _refresh_slave_target(unit: BattleUnit) -> void:
	var queen := get_unit(unit.leader_id)
	if queen == null:
		_retarget(unit, BattleUnit.NO_TARGET)
		return
	if unit.position.distance_to(queen.position) > SLAVE_LEASH:
		_slave_chase.erase(unit.id)
		if not _slave_melee_threat(unit, unit.target_id):
			_retarget(unit, BattleUnit.NO_TARGET)
		return
	if _slave_keeps_target(unit, queen):
		var better := _best_slave_target(unit, queen)
		if better != BattleUnit.NO_TARGET and _slave_band(unit, queen, better) < _slave_band(unit, queen, unit.target_id):
			_set_slave_target(unit, queen, better)
		return
	_set_slave_target(unit, queen, _best_slave_target(unit, queen))


func _set_slave_target(unit: BattleUnit, queen: BattleUnit, enemy_id: int) -> void:
	_retarget(unit, enemy_id)
	if enemy_id == BattleUnit.NO_TARGET:
		_slave_chase.erase(unit.id)
		return
	if units[enemy_id].position.distance_to(queen.position) <= SLAVE_ENGAGE_RADIUS:
		_slave_chase[unit.id] = enemy_id
	else:
		_slave_chase.erase(unit.id)


func _slave_keeps_target(unit: BattleUnit, queen: BattleUnit) -> bool:
	if not _living_foe(unit, unit.target_id):
		return false
	var enemy := units[unit.target_id]
	var from_queen := enemy.position.distance_to(queen.position)
	if int(_slave_chase.get(unit.id, BattleUnit.NO_TARGET)) == unit.target_id:
		if from_queen > SLAVE_LEASH:
			return _slave_melee_threat(unit, enemy.id)
		return _slave_contact_inside_leash(unit, queen, enemy)
	return _slave_melee_threat(unit, enemy.id)


func _best_slave_target(unit: BattleUnit, queen: BattleUnit) -> int:
	var chosen := BattleUnit.NO_TARGET
	var chosen_band := 99
	for other in units:
		if not _slave_candidate(unit, queen, other):
			continue
		var band := _slave_band(unit, queen, other.id)
		if band < chosen_band:
			chosen_band = band
			chosen = BattleUnit.NO_TARGET
		if band == chosen_band:
			chosen = _prefer_slave_target(unit, queen, chosen, other.id, band)
	return chosen


func _prefer_slave_target(unit: BattleUnit, queen: BattleUnit, current_id: int, other_id: int, band: int) -> int:
	if current_id == BattleUnit.NO_TARGET:
		return other_id
	var current_free := _slave_target_key(unit, queen, current_id, band)
	var other_free := _slave_target_key(unit, queen, other_id, band)
	if _slave_claimed(unit, current_id):
		current_free += SLAVE_CLAIM_SLACK
	if _slave_claimed(unit, other_id):
		other_free += SLAVE_CLAIM_SLACK
	if other_free < current_free:
		return other_id
	return current_id


## Band 0 protects the queen. Band 1 is the Slave's own reach. Band 2 is everyone else nearby.
func _slave_band(unit: BattleUnit, queen: BattleUnit, enemy_id: int) -> int:
	if enemy_id < 0 or enemy_id >= units.size():
		return 9
	var enemy := units[enemy_id]
	if enemy.target_id == queen.id:
		return 0
	if enemy.target_id == unit.id or _slave_melee_threat(unit, enemy_id):
		return 1
	return 2


func _slave_target_key(unit: BattleUnit, queen: BattleUnit, enemy_id: int, band: int) -> float:
	var enemy := units[enemy_id]
	var from_slave := unit.position.distance_to(enemy.position)
	if band < 2:
		return from_slave
	return enemy.position.distance_to(queen.position) + from_slave * 0.05


func _slave_candidate(unit: BattleUnit, queen: BattleUnit, enemy: BattleUnit) -> bool:
	if enemy == null or not enemy.alive or enemy.team == unit.team:
		return false
	var from_queen := enemy.position.distance_to(queen.position)
	if _slave_melee_threat(unit, enemy.id) and from_queen > SLAVE_ENGAGE_RADIUS:
		return true
	if from_queen > SLAVE_ENGAGE_RADIUS:
		return false
	return _slave_contact_inside_leash(unit, queen, enemy)


func _slave_contact_inside_leash(unit: BattleUnit, queen: BattleUnit, enemy: BattleUnit) -> bool:
	var offset := enemy.position - unit.position
	var distance := offset.length()
	var stop := unit.radius + enemy.radius + _hold_edge(unit)
	if distance <= stop:
		return unit.position.distance_to(queen.position) <= SLAVE_LEASH
	var contact := unit.position + offset / distance * (distance - stop)
	return contact.distance_to(queen.position) <= SLAVE_LEASH


func _slave_melee_threat(unit: BattleUnit, enemy_id: int) -> bool:
	if not _living_foe(unit, enemy_id):
		return false
	var enemy := units[enemy_id]
	var edge := unit.position.distance_to(enemy.position) - unit.radius - enemy.radius
	return edge <= _attack_reach(unit) + REACH_EPSILON


func _slave_claimed(unit: BattleUnit, enemy_id: int) -> bool:
	for other in units:
		if other.id == unit.id or not other.alive or other.leader_id != unit.leader_id:
			continue
		if other.target_id == enemy_id:
			return true
	return false


func _living_foe(unit: BattleUnit, enemy_id: int) -> bool:
	if enemy_id < 0 or enemy_id >= units.size():
		return false
	var enemy := units[enemy_id]
	return enemy.alive and enemy.team != unit.team


## True when this strike must be fought in place. Walking after it would leave the leash.
func _slave_holds_ground(unit: BattleUnit) -> bool:
	var queen := get_unit(unit.leader_id)
	if queen == null or not _living_foe(unit, unit.target_id):
		return false
	if unit.position.distance_to(queen.position) > SLAVE_LEASH:
		return true
	return int(_slave_chase.get(unit.id, BattleUnit.NO_TARGET)) != unit.target_id


func _step_inside_leash(origin: Vector2, direction: Vector2, centre: Vector2) -> float:
	var offset := origin - centre
	var along := offset.dot(direction)
	var discriminant := along * along - (offset.length_squared() - SLAVE_LEASH * SLAVE_LEASH)
	if discriminant < 0.0:
		return 0.0
	return maxf(-along + sqrt(discriminant), 0.0)




## In front of her centre, on the personal-space ring (body 52 + slave 14 + spacing 10).
## Index 1 is the forward centre. Indexes 0 and 2 sit closer to her, one to each side.
## Each Slave keeps her index, and the triangle turns with facing.
static func slave_spawn_offsets(facing: Vector2) -> Array[Vector2]:
	var forward := facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	forward = forward.normalized()
	var side := (-forward).orthogonal().normalized()
	var ring := ESCORT_RING
	var along := ring * 4.0 / 5.0
	var across := ring * 3.0 / 5.0
	return [
		forward * along - side * across,
		forward * ring,
		forward * along + side * across,
	]


## Builds a formation around soldiers that are already on the field.
## Home offsets are taken from where they stand now, so this does not move them.
## Later deaths do not reassign those offsets.
func add_group(formation: FormationData, facing: Vector2, member_ids: Array, doctrine: int = EngagementDoctrine.Kind.DISCIPLINED) -> FormationGroup:
	if formation == null or member_ids.is_empty():
		return null
	var forward := facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	else:
		forward = forward.normalized()
	var across := -forward.orthogonal()
	var anchor := Vector2.ZERO
	var living := 0
	for member_id in member_ids:
		var member := get_unit(int(member_id))
		if member == null:
			continue
		anchor += member.position
		living += 1
	if living == 0:
		return null
	anchor /= float(living)
	var group := FormationGroup.new()
	group.id = groups.size()
	group.formation = formation
	group.facing = forward
	group.anchor = anchor
	group.doctrine = EngagementDoctrine.Kind.DISCIPLINED if doctrine == EngagementDoctrine.Kind.DISCIPLINED else EngagementDoctrine.Kind.FLEXIBLE
	var ranks := FormationLayout.rank_widths(formation, member_ids.size())
	var rank_of: Array[int] = []
	for rank_index in ranks.size():
		for _slot in ranks[rank_index]:
			rank_of.append(rank_index)
	var cursor := 0
	for member_id in member_ids:
		var member := get_unit(int(member_id))
		if member == null:
			cursor += 1
			continue
		var offset := member.position - anchor
		member.group_id = group.id
		member.rank = rank_of[cursor] if cursor < rank_of.size() else 0
		member.home_offset = Vector2(offset.dot(forward), offset.dot(across))
		group.member_ids.append(member.id)
		cursor += 1
	groups.append(group)
	return group


## Writes the formation's player order. Members without an override inherit it.
## Move and Defend keep destination. Attack keeps target_id. The other value is cleared.
## A dead or missing target is still recorded. Returns false when the group or kind is unknown.
func set_formation_order(group_id: int, kind: int, destination: Vector2 = Vector2.ZERO, target_id: int = BattleUnit.NO_TARGET) -> bool:
	if group_id < 0 or group_id >= groups.size() or not BattleOrder.known(kind):
		return false
	_assign_order(groups[group_id].order, kind, destination, target_id)
	return true


## The formation has no player order. Individual overrides are left as they are.
func clear_formation_order(group_id: int) -> bool:
	return set_formation_order(group_id, BattleOrder.Kind.NONE)


## A copy of the formation order, or null when that group does not exist.
func formation_order(group_id: int) -> BattleOrder:
	if group_id < 0 or group_id >= groups.size():
		return null
	return groups[group_id].order.copy()


## Stores an order on this soldier alone. The formation order is not written.
## Kind.NONE is an override of "no order", which hides the formation order
## until clear_unit_order() lets the soldier inherit again.
func set_unit_order(unit_id: int, kind: int, destination: Vector2 = Vector2.ZERO, target_id: int = BattleUnit.NO_TARGET) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not BattleOrder.known(kind):
		return false
	if unit.order_override == null:
		unit.order_override = BattleOrder.new()
	_assign_order(unit.order_override, kind, destination, target_id)
	return true


## Drops this soldier's override so the formation order applies again.
func clear_unit_order(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null:
		return false
	unit.order_override = null
	return true


## True when this soldier is not inheriting the formation order.
func unit_order_overridden(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.order_override != null


## The order this soldier is under. An override wins. Otherwise the formation
## order, or None when the soldier is in no formation. The result is a copy.
func effective_order(unit_id: int) -> BattleOrder:
	var resolved := BattleOrder.new()
	var unit := get_unit(unit_id)
	if unit == null:
		return resolved
	if unit.order_override != null:
		return unit.order_override.copy()
	if unit.group_id >= 0 and unit.group_id < groups.size():
		return groups[unit.group_id].order.copy()
	return resolved


func _assign_order(order: BattleOrder, kind: int, destination: Vector2, target_id: int) -> void:
	order.kind = kind
	order.destination = Vector2.ZERO
	order.target_id = BattleUnit.NO_TARGET
	if kind == BattleOrder.Kind.MOVE or kind == BattleOrder.Kind.DEFEND:
		order.destination = destination
	elif kind == BattleOrder.Kind.ATTACK:
		order.target_id = target_id


func get_unit(unit_id: int) -> BattleUnit:
	if unit_id < 0 or unit_id >= units.size():
		return null
	return units[unit_id]


func alive_count(team: BattleUnit.Team) -> int:
	return _alive_counts[team]


## The one place that decides how much damage a hit does. Rebalance here.
## `incoming_scale` is 1 for every target except a Phalanx member.
static func calculate_damage(attacker: BattleUnit, target: BattleUnit, incoming_scale: float = 1.0) -> int:
	var raw := attacker.attack + attacker.ability_power - target.defense
	var dealt := raw
	if not is_equal_approx(incoming_scale, 1.0):
		dealt = roundi(float(raw) * incoming_scale)
	return maxi(MIN_DAMAGE, dealt)


## Blood Ritual hit. The ability's power is the raw amount. Defence reduces it.
## The weapon attack is not added, so the axe swing and the ritual stay separate.
static func ritual_hit(target: BattleUnit, power: int) -> int:
	if target == null:
		return MIN_DAMAGE
	return maxi(MIN_DAMAGE, power - target.defense)


## True when this direct hit is avoided. A target with no evasion never rolls,
## so those fights stay on the same path. Area damage does not call this.
## The roll is a pure function of the tick and the two ids.
func direct_hit_evaded(attacker: BattleUnit, target: BattleUnit) -> bool:
	return _direct_hit_evaded(attacker, target)


func _direct_hit_evaded(attacker: BattleUnit, target: BattleUnit) -> bool:
	if attacker == null or target == null or target.evasion <= 0.0:
		return false
	var span := 1000
	var threshold := clampi(roundi(target.evasion * float(span)), 0, span)
	if threshold <= 0:
		return false
	if threshold >= span:
		return true
	return _evasion_roll(tick_count, attacker.id, target.id) < threshold


## The attack was already valid. The hit check failed, so the target shows MISS.
func _note_direct_miss(target: BattleUnit) -> void:
	if target == null:
		return
	attack_missed.emit(target.id)


## True when this defender dodges a direct hit that would otherwise land.
## A soldier with no dodge chance never rolls. Area damage does not call this.
## The roll is a pure function of the tick and the two ids, mixed apart from
## evasion and Blind so those checks stay independent.
func direct_hit_dodged(attacker: BattleUnit, target: BattleUnit) -> bool:
	return _direct_hit_dodged(attacker, target)


func _direct_hit_dodged(attacker: BattleUnit, target: BattleUnit) -> bool:
	if target == null or target.dodge_chance <= 0.0:
		return false
	var span := 1000
	var threshold := clampi(roundi(target.dodge_chance * float(span)), 0, span)
	if threshold <= 0:
		return false
	if threshold >= span:
		return true
	var attacker_id := -1 if attacker == null else attacker.id
	return _dodge_roll(tick_count, attacker_id, target.id) < threshold


static func _dodge_roll(tick: int, attacker_id: int, target_id: int) -> int:
	var mixed := (tick + 1) * 1103515245
	mixed = (mixed ^ (attacker_id + 1) * 214013) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 2531011) & 0x7fffffff
	return posmod(mixed, 1000)


## The hit check passed. This soldier dodged, so nothing from the attack lands.
## travel is the shot's direction when the attacker has no body to measure from.
func _note_direct_dodge(target: BattleUnit, attacker: BattleUnit, travel: Vector2 = Vector2.ZERO) -> void:
	if target == null:
		return
	var away := Vector2.ZERO
	if attacker != null:
		away = target.position - attacker.position
	if away.length_squared() < 0.0001:
		away = travel
	if away.length_squared() < 0.0001:
		away = Vector2.RIGHT
	unit_dodged.emit(target.id, away.normalized())


## True when a direct hit stops before damage. A miss is noted as MISS.
## A dodge is noted as DODGE. Callers must not apply on-hit effects after this.
func _direct_hit_stopped(attacker: BattleUnit, target: BattleUnit, travel: Vector2 = Vector2.ZERO) -> bool:
	if _direct_hit_blind_miss(attacker, target) or _direct_hit_evaded(attacker, target):
		_note_direct_miss(target)
		return true
	if _direct_hit_dodged(attacker, target):
		_note_direct_dodge(target, attacker, travel)
		return true
	return false


## True when Blind makes this direct hit miss. A soldier who is not blinded
## never rolls, so those fights stay on the same path. Area damage does not
## call this. The roll is a pure function of the tick and the two ids.
func direct_hit_blind_miss(attacker: BattleUnit, target: BattleUnit) -> bool:
	return _direct_hit_blind_miss(attacker, target)


func _direct_hit_blind_miss(attacker: BattleUnit, target: BattleUnit) -> bool:
	if attacker == null or target == null or not attacker.blinded():
		return false
	var chance := attacker.outgoing_hit_chance()
	if chance >= 1.0:
		return false
	if chance <= 0.0:
		return true
	var span := 1000
	var threshold := clampi(roundi(chance * float(span)), 0, span)
	if threshold <= 0:
		return true
	if threshold >= span:
		return false
	return _blind_roll(tick_count, attacker.id, target.id) >= threshold


static func _blind_roll(tick: int, attacker_id: int, target_id: int) -> int:
	var mixed := (tick + 1) * 747796405
	mixed = (mixed ^ (attacker_id + 1) * 2891336453) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 374761393) & 0x7fffffff
	return posmod(mixed, 1000)


static func _evasion_roll(tick: int, attacker_id: int, target_id: int) -> int:
	var mixed := (tick + 1) * 2246822519
	mixed = (mixed ^ (attacker_id + 1) * 3266489917) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 668265263) & 0x7fffffff
	return posmod(mixed, 1000)


## True when this direct hit's poison chance succeeds. A chance of 0 never
## poisons and a chance of 1 always does. The roll is a pure function of the
## tick and the two ids, mixed differently from evasion so the two rolls are
## independent. Area damage does not call this.
static func poison_proc(tick: int, attacker_id: int, target_id: int, chance: float) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var span := 1000
	var threshold := clampi(roundi(chance * float(span)), 0, span)
	if threshold <= 0:
		return false
	if threshold >= span:
		return true
	return _poison_roll(tick, attacker_id, target_id) < threshold


## True when this melee hit's Charm chance succeeds. A chance of 0 never
## Charms and a chance of 1 always does. The mix differs from evasion and poison,
## so those rolls stay independent. Only a landed melee hit calls this.
func _trace_charm(attacker: BattleUnit, target: BattleUnit, kind: String) -> void:
	if attacker == null or attacker.charm_chance <= 0.0 or attacker.charm_duration <= 0.0:
		return
	var who := "the target"
	if target != null and target.data != null:
		who = target.data.display_name
	charm_traced.emit("%s — %s" % [kind, who])


static func charm_proc(tick: int, attacker_id: int, target_id: int, chance: float) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var span := 1000
	var threshold := clampi(roundi(chance * float(span)), 0, span)
	if threshold <= 0:
		return false
	if threshold >= span:
		return true
	return _charm_roll(tick, attacker_id, target_id) < threshold


static func _charm_roll(tick: int, attacker_id: int, target_id: int) -> int:
	var mixed := (tick + 1) * 668265263
	mixed = (mixed ^ (attacker_id + 1) * 374761393) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 3266489917) & 0x7fffffff
	return posmod(mixed, 1000)


## True when a bolt's Burning or Poisoning chance succeeds. The mix is not the
## Goblin poison roll, so the two chances stay independent. A chance of 0 never
## applies and a chance of 1 always does. Direct damage does not use this.
static func status_proc(tick: int, attacker_id: int, target_id: int, shot_id: int, chance: float) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var span := 1000
	var threshold := clampi(roundi(chance * float(span)), 0, span)
	if threshold <= 0:
		return false
	if threshold >= span:
		return true
	return _status_roll(tick, attacker_id, target_id, shot_id) < threshold


static func _status_roll(tick: int, attacker_id: int, target_id: int, shot_id: int) -> int:
	var mixed := (tick + 1) * 2654435761
	mixed = (mixed ^ (attacker_id + 1) * 2246822519) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 3266489917) & 0x7fffffff
	mixed = (mixed ^ (shot_id + 1) * 668265263) & 0x7fffffff
	return posmod(mixed, 1000)


static func _poison_roll(tick: int, attacker_id: int, target_id: int) -> int:
	var mixed := (tick + 1) * 374761393
	mixed = (mixed ^ (attacker_id + 1) * 1442695041) & 0x7fffffff
	mixed = (mixed ^ (target_id + 1) * 2146121005) & 0x7fffffff
	return posmod(mixed, 1000)


## Starts poison, or replaces the time left on an existing poison.
## The pulse clock is left where it is, so a refresh does not stack a second
## timer and does not postpone the next pulse. Immune and dead soldiers are
## unchanged. Returns true only when the status is now on the target.
func apply_poison(unit: BattleUnit, damage: int, duration: float, interval: float) -> bool:
	if unit == null or not unit.alive or unit.poison_immune or unit.testament_warded():
		return false
	if damage <= 0 or duration <= 0.0:
		return false
	unit.poison_remaining = duration
	unit.poison_tick_damage = damage
	unit.poison_tick_interval = interval if interval > 0.0 else 1.0
	unit.poison_token += 1
	return true


func _advance_poison(unit: BattleUnit, dt: float) -> void:
	if unit.poison_remaining <= 0.0:
		return
	if unit.poison_immune:
		unit.clear_poison()
		return
	unit.poison_since += dt
	unit.poison_remaining = maxf(0.0, unit.poison_remaining - dt)
	# A duration of whole seconds does not land on an exact tick boundary.
	if unit.poison_remaining <= 0.0000001:
		unit.poison_remaining = 0.0
	var pulse := unit.poison_since + 0.0000001 >= unit.poison_tick_interval
	if pulse:
		unit.poison_since = 0.0
	if pulse and unit.alive:
		inflict_damage(unit, unit.poison_tick_damage, BattleUnit.NO_TARGET)
	if not unit.alive or unit.poison_remaining <= 0.0:
		unit.clear_poison()


## Converts a living soldier to new_team for duration seconds, or refreshes that
## timer when they are already on new_team. home_team is never rewritten.
## A dead or immune soldier is left untouched. Returns true when the timer is set.
func apply_charm(target_id: int, new_team: BattleUnit.Team, duration: float = CHARM_DURATION, source: StatusApplication = null) -> bool:
	if result != Result.ONGOING:
		return false
	var unit := get_unit(target_id)
	if unit == null or not unit.alive or unit.charm_immune or unit.testament_warded() or duration <= 0.0:
		return false
	if new_team == unit.team:
		if unit.charm_remaining <= 0.0:
			return false
		unit.charm_remaining = duration
		if source != null:
			unit.charm_application = source.copy()
		return true
	_alive_counts[unit.team] -= 1
	_alive_counts[new_team] += 1
	unit.team = new_team
	unit.charm_remaining = duration
	unit.charm_application = source.copy() if source != null else StatusApplication.make_bribe(&"bribe", "Bribe", BattleUnit.NO_TARGET, "")
	_release_formation_member(unit)
	# The personal order belonged to the old allegiance. Drop the override so
	# the soldier inherits again, and leave the formation's order where it is.
	clear_unit_order(unit.id)
	_drop_same_side_target(unit)
	_empty_search_tick.erase(unit.id)
	_check_result(true)
	return true


## Counts down Blind and the Hobgoblin's Sand Throw cooldown. A refresh writes
## a new duration later in the same tick, so this pass does not eat that time.
func _advance_blind(unit: BattleUnit, dt: float) -> void:
	unit.sand_throw_cooldown = maxf(0.0, unit.sand_throw_cooldown - dt)
	if unit.blind_remaining <= 0.0:
		return
	unit.blind_remaining = maxf(0.0, unit.blind_remaining - dt)
	if unit.blind_remaining <= 0.0000001:
		unit.blind_remaining = 0.0


## A landed Hobgoblin Sand Throw blinds the living enemy it hit.
## The scimitar swing does not call this. A miss leaves the cooldown ready.
func _sand_throw_ready(unit: BattleUnit) -> bool:
	return unit != null and unit.alive and unit.data != null and unit.data.id == &"hobgoblin" and unit.sand_throw_cooldown <= 0.0


## The Sand Throw pose lasts for its own clip. The next decision uses the scimitar again.
func _finish_sand_throw_pose(unit: BattleUnit) -> void:
	if unit.attack_motion_remaining <= 0.0 and unit.strike_animation == &"sand_throw":
		unit.strike_animation = &"attack"


func _try_sand_throw(attacker: BattleUnit, target: BattleUnit) -> void:
	if attacker == null or target == null or not target.alive:
		return
	if attacker.data == null or attacker.data.id != &"hobgoblin":
		return
	if attacker.sand_throw_cooldown > 0.0:
		return
	var source := _blind_application(attacker)
	apply_blind(target, source.duration, source)
	attacker.sand_throw_cooldown = BattleUnit.SAND_THROW_COOLDOWN


## Blind carried by this soldier's Sand Throw ability. The strength and the names
## come from that ability and from the soldier. A soldier with no such ability
## falls back to the shared Blind numbers and an unnamed source.
func _blind_application(attacker: BattleUnit) -> StatusApplication:
	var ability: AbilityData = null
	var caster_id := BattleUnit.NO_TARGET
	var caster_name := ""
	if attacker != null:
		caster_id = attacker.id
		if attacker.data != null:
			ability = attacker.data.sand_throw
			caster_name = attacker.data.display_name
	var factor := BattleUnit.BLIND_HIT_FACTOR
	var duration := BattleUnit.BLIND_DURATION
	var ability_id: StringName = &""
	var ability_name := ""
	if ability != null and ability.blind_duration > 0.0:
		factor = ability.blind_hit_factor
		duration = ability.blind_duration
		ability_id = ability.id
		ability_name = ability.display_name
	return StatusApplication.make_blind(factor, duration, ability_id, ability_name, caster_id, caster_name)


func _advance_charm(unit: BattleUnit, dt: float) -> void:
	if unit.charm_remaining <= 0.0:
		return
	unit.charm_remaining = maxf(0.0, unit.charm_remaining - dt)
	if unit.charm_remaining > 0.0000001:
		return
	unit.charm_remaining = 0.0
	unit.charm_application = null
	if not unit.alive or unit.team == unit.home_team:
		return
	_alive_counts[unit.team] -= 1
	_alive_counts[unit.home_team] += 1
	unit.team = unit.home_team
	_release_formation_member(unit)
	_drop_same_side_target(unit)
	_empty_search_tick.erase(unit.id)
	_check_result()


## The charmed soldier stops chasing a new ally, and anyone now on that side
## stops chasing them. The next update picks a legal target.
func _drop_same_side_target(unit: BattleUnit) -> void:
	_retarget(unit, BattleUnit.NO_TARGET)
	for other in units:
		if other.id == unit.id or other.target_id != unit.id:
			continue
		if other.team == unit.team:
			_retarget(other, BattleUnit.NO_TARGET)
			_empty_search_tick.erase(other.id)


func _release_formation_member(unit: BattleUnit) -> void:
	if unit.group_id == BattleUnit.NO_GROUP:
		return
	if unit.group_id >= 0 and unit.group_id < groups.size():
		var group := groups[unit.group_id]
		var kept: Array[int] = []
		for member_id in group.member_ids:
			if member_id != unit.id:
				kept.append(member_id)
		group.member_ids = kept
	unit.group_id = BattleUnit.NO_GROUP
	unit.flexible_commit = false


## Marks every current enemy, and every enemy added later, as charm immune.
## Used for a boss encounter. Friendly soldiers and their definitions stay as authored.
func protect_enemies_from_charm() -> void:
	_enemies_charm_immune = true
	for unit in units:
		if unit.team == BattleUnit.Team.ENEMY:
			unit.charm_immune = true


func _stamp_poison(shot: Projectile, source_id: int) -> void:
	var source := get_unit(source_id)
	if source == null or source.poison_chance <= 0.0 or source.poison_power <= 0 or source.poison_duration <= 0.0:
		return
	shot.poison_chance = source.poison_chance
	shot.poison_damage = source.poison_power
	shot.poison_duration = source.poison_duration
	shot.poison_interval = source.poison_interval


func _try_poison_hit(shot: Projectile, target: BattleUnit) -> void:
	if target == null or not target.alive or shot.poison_chance <= 0.0:
		return
	if not poison_proc(tick_count, shot.source_id, target.id, shot.poison_chance):
		return
	apply_poison(target, shot.poison_damage, shot.poison_duration, shot.poison_interval)


## One new Burning or Poisoning stack when this bolt's own chance succeeds.
## Goblin poison is unchanged and is applied separately.
## A killing blow has already cleared the target, so it does not roll.
func _try_status_hit(shot: Projectile, target: BattleUnit) -> void:
	if target == null or not target.alive or shot.status_kind == BattleUnit.StatusStack.Kind.NONE:
		return
	if shot.status_chance <= 0.0 or shot.status_damage <= 0 or shot.status_duration <= 0.0:
		return
	shot.status_checked = true
	shot.status_tick = tick_count
	if not status_proc(tick_count, shot.source_id, target.id, shot.id, shot.status_chance):
		return
	shot.status_applied = target.add_status_stack(shot.status_kind, shot.status_damage, shot.status_duration, shot.status_interval, shot.status_slow)


func _advance_status_stacks(unit: BattleUnit, dt: float) -> void:
	var index := unit.status_stacks.size() - 1
	while index >= 0:
		if not unit.alive:
			unit.clear_status_stacks()
			return
		var stack := unit.status_stacks[index] as BattleUnit.StatusStack
		if stack == null:
			unit.status_stacks.remove_at(index)
			index -= 1
			continue
		if stack.kind == BattleUnit.StatusStack.Kind.POISONING and unit.poison_immune:
			unit.status_stacks.remove_at(index)
			index -= 1
			continue
		stack.since += dt
		stack.remaining = maxf(0.0, stack.remaining - dt)
		if stack.remaining <= 0.0000001:
			stack.remaining = 0.0
		var pulse := stack.since + 0.0000001 >= stack.interval
		if pulse:
			stack.since = 0.0
		if pulse and unit.alive:
			inflict_damage(unit, stack.damage, BattleUnit.NO_TARGET)
		if not unit.alive:
			unit.clear_status_stacks()
			return
		if stack.remaining <= 0.0:
			unit.status_stacks.remove_at(index)
		index -= 1


## Ordinary unless the caller asked for significant, or the attacker is Colossal.
## Future abilities can pass Impact.SIGNIFICANT without a new reaction path.
func resolve_impact(attacker_id: int, requested: int = Impact.ORDINARY) -> int:
	if requested == Impact.SIGNIFICANT:
		return Impact.SIGNIFICANT
	var attacker := get_unit(attacker_id)
	if attacker != null and attacker.data != null and attacker.data.classification_ids.has(&"colossal"):
		return Impact.SIGNIFICANT
	return Impact.ORDINARY


## Health, the damage signal, and death. Callers decide the amount.
## impact defaults to ordinary. A Colossal attacker promotes it to significant.
## attacker_id aims the jolt and supplies that classification. It does not change the amount.
func inflict_damage(unit: BattleUnit, amount: int, attacker_id: int = BattleUnit.NO_TARGET, impact: int = Impact.ORDINARY) -> void:
	if unit == null or not unit.alive or amount <= 0:
		return
	var broke_barrier := false
	if unit.testament_warded():
		# The barrier takes the blow. Leftover damage does not reach his health.
		# Spending the last point breaks the barrier and kills him.
		if amount >= unit.testament_barrier:
			broke_barrier = true
			unit.testament_barrier = 0
			unit.testament_remaining = 0.0
			unit.testament_pose = 0.0
			unit.health = 0
		else:
			unit.testament_barrier -= amount
			unit_damaged.emit(unit.id, amount, attacker_id, resolve_impact(attacker_id, impact))
			return
	else:
		unit.health = maxi(0, unit.health - amount)
	if ScumbucketHop.applies(unit):
		unit.clear_hop()
	if broke_barrier:
		unit.testament_break_hit = true
	unit_damaged.emit(unit.id, amount, attacker_id, resolve_impact(attacker_id, impact))
	unit.testament_break_hit = false
	if unit.health == 0:
		_release_attacker(unit)
		unit.clear_charm()
		unit.testament_remaining = 0.0
		unit.testament_barrier = 0
		unit.testament_pose = 0.0
		unit.alive = false
		unit.cancel_invocation()
		_abandon_ritual(unit)
		unit.set_attack_speed_bonus(0.0)
		unit.flee_remaining = 0.0
		unit.flee_panic_remaining = 0.0
		unit.clear_poison()
		unit.clear_status_stacks()
		unit.clear_blind()
		_release_slime_trail(unit.id)
		_spill_toxic_pool(unit)
		_alive_counts[unit.team] -= 1
		_forget_target(unit.id)
		_quiet_kill_slaves(unit)
		unit_died.emit(unit.id)


## Healing generated by damage that was actually removed, not the blow before defence and overkill.
static func healing_amount(dealt: int, share: float) -> int:
	if dealt <= 0 or share <= 0.0:
		return 0
	return maxi(0, int(round(float(dealt) * share)))


func _heal_from_hit(attacker: BattleUnit, target: BattleUnit, health_before: int) -> void:
	if attacker == null or target == null:
		return
	share_healing(attacker, health_before - target.health)


## Shows the healing flash on every living ally inside heal_radius, including
## allies who are already at full health. The caster is not included.
func _flash_healing(attacker: BattleUnit) -> void:
	for unit in units:
		if unit == null or not unit.alive or unit.id == attacker.id or unit.team != attacker.team:
			continue
		if attacker.position.distance_to(unit.position) > attacker.heal_radius:
			continue
		heal_flashed.emit(unit.id)


## Gives the pool to as many as heal_targets wounded allies inside heal_radius.
## The attacker is not a recipient. A full ally inside the radius is told +0.
## Anyone outside the radius, and wounded allies past heal_targets, are not numbered.
## Points are handed out one at a time, so the total never exceeds the pool or the missing health.
func share_healing(attacker: BattleUnit, dealt: int) -> int:
	if attacker == null or not attacker.alive or attacker.heal_share <= 0.0 or attacker.heal_targets <= 0:
		return 0
	var pool := healing_amount(dealt, attacker.heal_share)
	if pool <= 0:
		return 0
	_flash_healing(attacker)
	var full_ids: Array[int] = []
	var candidates: Array[BattleUnit] = []
	for unit in units:
		if unit == null or not unit.alive or unit.id == attacker.id or unit.team != attacker.team:
			continue
		if attacker.position.distance_to(unit.position) > attacker.heal_radius:
			continue
		if unit.health >= unit.max_health:
			full_ids.append(unit.id)
			continue
		candidates.append(unit)
	candidates.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		var missing_a := a.max_health - a.health
		var missing_b := b.max_health - b.health
		if missing_a != missing_b:
			return missing_a > missing_b
		var distance_a := attacker.position.distance_to(a.position)
		var distance_b := attacker.position.distance_to(b.position)
		if not is_equal_approx(distance_a, distance_b):
			return distance_a < distance_b
		return a.id < b.id
	)
	var chosen: Array[BattleUnit] = []
	for unit in candidates:
		if chosen.size() >= attacker.heal_targets:
			break
		chosen.append(unit)
	candidates = chosen
	var given := {}
	var restored := 0
	while pool > 0:
		var best: BattleUnit = null
		var best_missing := 0
		for unit in candidates:
			var missing := unit.max_health - unit.health
			if missing <= 0:
				continue
			if best == null or missing > best_missing or (missing == best_missing and unit.id < best.id):
				best = unit
				best_missing = missing
		if best == null:
			break
		best.health += 1
		pool -= 1
		restored += 1
		given[best.id] = int(given.get(best.id, 0)) + 1
	for unit_id in given.keys():
		unit_healed.emit(int(unit_id), int(given[unit_id]))
	for unit_id in full_ids:
		heal_numbered.emit(unit_id, 0)
	for unit in candidates:
		heal_numbered.emit(unit.id, int(given.get(unit.id, 0)))
	return restored


## Raises Last Testament when he is below the ratio and the cooldown is ready.
## The barrier absorbs damage for testament_seconds. Surviving it fully heals him.
## The activation animation plants him only for that clip. He then fights normally.
func _advance_testament(unit: BattleUnit, dt: float) -> void:
	if unit == null:
		return
	if not unit.alive:
		unit.testament_remaining = 0.0
		unit.testament_barrier = 0
		unit.testament_pose = 0.0
		return
	if unit.testament_cooldown_left > 0.0:
		unit.testament_cooldown_left = maxf(0.0, unit.testament_cooldown_left - dt)
	if unit.testament_pose > 0.0:
		unit.testament_pose = maxf(0.0, unit.testament_pose - dt)
	if unit.testament_remaining > 0.0:
		unit.testament_remaining = maxf(0.0, unit.testament_remaining - dt)
		if unit.testament_remaining <= 0.0000001:
			unit.testament_remaining = 0.0
			unit.testament_barrier = 0
			unit.testament_pose = 0.0
			var missing := unit.max_health - unit.health
			if missing > 0:
				unit.health = unit.max_health
				unit_healed.emit(unit.id, missing)
		return
	if unit.testament_seconds <= 0.0 or unit.testament_ratio <= 0.0 or unit.testament_barrier_max <= 0:
		return
	if unit.testament_cooldown_left > 0.0:
		return
	if float(unit.health) >= float(unit.max_health) * unit.testament_ratio:
		return
	unit.testament_barrier = unit.testament_barrier_max
	unit.testament_remaining = unit.testament_seconds
	unit.testament_cooldown_left = unit.testament_cooldown
	var pose := UnitBattleSprite.clip_seconds(unit.data.id if unit.data != null else &"", &"last_testament")
	unit.testament_pose = pose
	unit.attack_motion_remaining = 0.0
	unit.shove_active = false
	_cancel_melee_strikes(unit.id)


## Plants him for the activation clip only. The barrier does not hold him after that.
func _hold_for_testament(unit: BattleUnit) -> bool:
	if unit == null or not unit.testament_posing():
		return false
	unit.attack_motion_remaining = 0.0
	unit.shove_active = false
	_cancel_melee_strikes(unit.id)
	_release_charge_run(unit)
	return true


func terrain_at(point: Vector2) -> TerrainData.Kind:
	return terrain.terrain_at(point)


func launch_fire_bomb(from: Vector2, target: Vector2, profile: FireBombProfile) -> FireBomb:
	if profile == null:
		return null
	var bomb := FireBomb.launch(bombs.size(), from, target, profile, terrain_at(target))
	bombs.append(bomb)
	return bomb


## Weapon reach used by the strike test. A fire bomb throws to its cast range.
## Every other weapon uses attack_range. Preferred distance is not part of this.
func attack_reach(unit: BattleUnit) -> float:
	if unit.ability_kind == AbilityData.Kind.FIRE_BOMB and unit.fire_bomb != null:
		return unit.fire_bomb.cast_range
	return unit.attack_range


func _attack_reach(unit: BattleUnit) -> float:
	return attack_reach(unit)


func _throw_fire_bomb(unit: BattleUnit, target_position: Vector2) -> bool:
	if unit.ability_kind != AbilityData.Kind.FIRE_BOMB or unit.fire_bomb == null:
		return false
	launch_fire_bomb(unit.position, target_position, unit.fire_bomb)
	unit.begin_attack_cooldown()
	unit_attacked.emit(unit.id, unit.target_id)
	return true


func _is_ranged(unit: BattleUnit) -> bool:
	if unit == null:
		return false
	if unit.projectile_profile != null:
		return true
	return unit.ability_kind == AbilityData.Kind.RANGED and unit.projectile_speed > 0.0


## The charge rides in to the lance. Once that blow has landed, the Warden may
## take one step back to the weapon reach she uses on the approach. The distance
## is fixed at that moment. An enemy walking closer does not start another
## retreat, and reaching the reach or leaving it ends the step.
func _arm_charge_settle(unit: BattleUnit) -> void:
	unit.charge_settle_left = 0.0
	if unit.data == null or unit.data.id != &"warden":
		return
	var target := get_unit(unit.charge_spent_id)
	if target == null or not target.alive or target.team == unit.team:
		return
	var edge := unit.position.distance_to(target.position) - unit.radius - target.radius
	var hold := _hold_edge(unit)
	unit.charge_settle_left = maxf(0.0, hold - edge)


## A charge that connected cannot be started again until this ability's own
## lock expires. A miss, a cancel, and an ordinary thrust leave it alone.
func _arm_charge_cooldown(unit: BattleUnit) -> void:
	if unit == null or unit.charge_cooldown <= 0.0:
		return
	unit.charge_cooldown_remaining = unit.charge_cooldown


## Counts the charge lock down with the battle tick. A remainder smaller than
## half a tick is spent, so five seconds does not pick up an extra frame.
func _tick_charge_cooldown(unit: BattleUnit, dt: float) -> void:
	if unit.charge_cooldown_remaining <= 0.0:
		return
	unit.charge_cooldown_remaining = maxf(0.0, unit.charge_cooldown_remaining - dt)
	if unit.charge_cooldown_remaining < dt * 0.5:
		unit.charge_cooldown_remaining = 0.0


func _ease_out_to_weapon_reach(unit: BattleUnit, direction: Vector2, edge_distance: float, hold: float, dt: float) -> void:
	if unit.charge_settle_left <= 0.0 or unit.charge_closing:
		return
	if edge_distance >= hold - 0.5:
		unit.charge_settle_left = 0.0
		return
	var step := minf(unit.move_speed * dt, unit.charge_settle_left)
	step = minf(step, hold - edge_distance)
	_relocate(unit, unit.position - direction * step)
	unit.charge_settle_left = maxf(0.0, unit.charge_settle_left - step)


## Edge gap this soldier walks to. Preferred distance holds them short of the
## target, and never beyond the distance at which the weapon can still land.
## Zero means the weapon reach itself. Callers measure edge after both bodies.
func _hold_edge(unit: BattleUnit) -> float:
	var reach := _attack_reach(unit)
	if unit.preferred_distance > 0.0:
		return minf(unit.preferred_distance, reach)
	return reach


## Closes a leftover that a position step cannot represent. The soldier is then
## standing on the hold, so the attack check can succeed. A wider gap still walks.
func _arrive_at_hold(unit: BattleUnit, direction: Vector2, edge_distance: float, hold: float) -> float:
	var gap := edge_distance - hold
	if gap <= 0.0 or gap > HOLD_ARRIVE:
		return edge_distance
	if direction.length_squared() > 0.0001:
		_relocate(unit, unit.position + direction * gap)
	return hold


## The last step of an Attack order. A crowd can hold the designated enemy a
## fraction outside weapon reach, and an opportunistic swing would then hit
## whoever is already overlapping. If this tick can close that leftover, stand
## on the hold and drop a swing that is aimed at someone else.
func _claim_designated_hold(unit: BattleUnit, direction: Vector2, edge_distance: float, hold: float, dt: float) -> float:
	if not _attack_order_is_live(unit):
		return edge_distance
	var shortfall := edge_distance - hold
	if shortfall > _travel_speed(unit) * dt:
		return edge_distance
	if shortfall > 0.0 and direction.length_squared() > 0.0001:
		_relocate(unit, unit.position + direction * shortfall)
		edge_distance = hold
	var ordered := _commanded_attack_target(unit)
	var swinging := _unresolved_strike_target(unit)
	if swinging != BattleUnit.NO_TARGET and swinging != ordered:
		_cancel_melee_strikes(unit.id)
		unit.attack_motion_remaining = 0.0
		unit.cooldown_remaining = 0.0
	return edge_distance


func _clear_melee_flank(unit: BattleUnit) -> void:
	unit.flank_target_id = BattleUnit.NO_TARGET
	unit.flank_side = 0
	unit.flank_angle = 0.0
	unit.flank_offset = Vector2.ZERO
	unit.flank_origin = Vector2.ZERO
	unit.flank_switched = false


## Straight weapon hold, or a contact on that same circle when another living
## soldier blocks the ray. The designated target is not an obstacle. A clear
## ray keeps the straight point. A chosen contact stays until it is blocked,
## the target moves, or the ray opens up again.
func _melee_attack_destination(unit: BattleUnit, target_id: int, direction: Vector2, hold: float) -> Vector2:
	var target := get_unit(target_id)
	var straight := _straight_hold_point(unit, target, direction, hold)
	if target == null or unit.charge_closing or _is_ranged(unit) or unit.leader_id != BattleUnit.NO_TARGET or not _attack_order_is_live(unit):
		return straight
	var span := unit.radius + target.radius + hold
	if unit.flank_target_id == target.id and unit.flank_side != 0 and target.position.distance_to(unit.flank_origin) <= MELEE_FLANK_DRIFT:
		if not _approach_obstructed(unit, unit.position, straight, target.id, MELEE_FLANK_RELEASE):
			_clear_melee_flank(unit)
			return straight
		var kept := _kept_flank_point(target.position, unit.flank_offset, span)
		if not _contact_occupied(unit, kept, target.id):
			return kept
		var opened := _open_flank_angle(unit, target, direction, span, unit.flank_side)
		if opened > 0.0:
			return _store_melee_flank(unit, target, direction, span, unit.flank_side, opened)
		if not unit.flank_switched:
			var other_side := -unit.flank_side
			var other_angle := _open_flank_angle(unit, target, direction, span, other_side)
			if other_angle > 0.0:
				unit.flank_switched = true
				return _store_melee_flank(unit, target, direction, span, other_side, other_angle)
		return kept
	if not _approach_obstructed(unit, unit.position, straight, target.id, 0.0):
		_clear_melee_flank(unit)
		return straight
	return _choose_melee_flank(unit, target, direction, span)


func _straight_hold_point(unit: BattleUnit, target: BattleUnit, direction: Vector2, hold: float) -> Vector2:
	if target == null or direction.length_squared() < 0.0001:
		return unit.position
	return target.position - direction * (unit.radius + target.radius + hold)


func _choose_melee_flank(unit: BattleUnit, target: BattleUnit, direction: Vector2, span: float) -> Vector2:
	var left_angle := _open_flank_angle(unit, target, direction, span, 1)
	var right_angle := _open_flank_angle(unit, target, direction, span, -1)
	var left_cost := _flank_cost(unit, target, direction, span, 1, left_angle) if left_angle >= 0.0 else 1000
	var right_cost := _flank_cost(unit, target, direction, span, -1, right_angle) if right_angle >= 0.0 else 1000
	var side := 1 if unit.id % 2 == 0 else -1
	var angle := left_angle if side > 0 else right_angle
	if unit.flank_target_id == target.id and unit.flank_side != 0 and left_cost == right_cost:
		side = unit.flank_side
		angle = left_angle if side > 0 else right_angle
	elif left_cost < right_cost:
		side = 1
		angle = left_angle
	elif right_cost < left_cost:
		side = -1
		angle = right_angle
	if angle < 0.0:
		angle = MELEE_FLANK_STEP * float(MELEE_FLANK_COUNT)
	return _store_melee_flank(unit, target, direction, span, side, angle)


func _store_melee_flank(unit: BattleUnit, target: BattleUnit, direction: Vector2, span: float, side: int, angle: float) -> Vector2:
	var point := _flank_contact(target.position, direction, span, side, angle)
	unit.flank_target_id = target.id
	unit.flank_side = side
	unit.flank_angle = angle
	unit.flank_offset = point - target.position
	unit.flank_origin = target.position
	return point


func _kept_flank_point(target_position: Vector2, offset: Vector2, span: float) -> Vector2:
	if offset.length_squared() < 0.0001:
		return target_position
	return target_position + offset.normalized() * span


func _flank_contact(target_position: Vector2, direction: Vector2, span: float, side: int, degrees: float) -> Vector2:
	var turned := direction.rotated(deg_to_rad(degrees) * float(side))
	return target_position - turned * span


## Smallest step on this side that is not inside another soldier. A wider step
## replaces it only when that step meets fewer soldiers on the way.
func _open_flank_angle(unit: BattleUnit, target: BattleUnit, direction: Vector2, span: float, side: int) -> float:
	var found := -1.0
	var best := 1000
	for step in MELEE_FLANK_COUNT:
		var degrees := MELEE_FLANK_STEP * float(step + 1)
		var point := _flank_contact(target.position, direction, span, side, degrees)
		if _contact_occupied(unit, point, target.id):
			continue
		var cost := _flank_cost(unit, target, direction, span, side, degrees)
		if cost < best:
			best = cost
			found = degrees
	return found


func _flank_cost(unit: BattleUnit, target: BattleUnit, direction: Vector2, span: float, side: int, degrees: float) -> int:
	var point := _flank_contact(target.position, direction, span, side, degrees)
	var cost := 0
	for other in units:
		if _approach_blocker(unit, other, target.id) and _body_blocks_segment(unit, unit.position, point, other, 0.0):
			cost += 1
	return cost


func _contact_occupied(unit: BattleUnit, point: Vector2, target_id: int) -> bool:
	for other in units:
		if not _approach_blocker(unit, other, target_id):
			continue
		if point.distance_to(other.position) < unit.radius + other.radius + STEER_SKIN:
			return true
	return false


## Living soldiers other than the designated target and this formation.
func _approach_blocker(unit: BattleUnit, other: BattleUnit, target_id: int) -> bool:
	if other == null or not other.alive or other.id == unit.id or other.id == target_id:
		return false
	if unit.group_id != BattleUnit.NO_GROUP and other.group_id == unit.group_id:
		return false
	return true


func _approach_obstructed(unit: BattleUnit, start: Vector2, finish: Vector2, target_id: int, margin: float) -> bool:
	for other in units:
		if _approach_blocker(unit, other, target_id) and _body_blocks_segment(unit, start, finish, other, margin):
			return true
	return false


func _body_blocks_segment(unit: BattleUnit, start: Vector2, finish: Vector2, other: BattleUnit, margin: float) -> bool:
	var body := unit.radius + other.radius + STEER_SKIN + margin
	var delta := finish - start
	var length_sq := delta.length_squared()
	var closest := start
	if length_sq > 0.0001:
		var along := clampf((other.position - start).dot(delta) / length_sq, 0.0, 1.0)
		closest = start + delta * along
	return closest.distance_to(other.position) < body


## Enemy bodies are obstacles only while this step is closing a blocked melee Attack.
func _move_melee_attack(unit: BattleUnit, destination: Vector2, dt: float, speed_scale: float, target_id: int) -> void:
	var chase := BattleUnit.NO_TARGET
	if unit.flank_side != 0 and unit.flank_target_id == target_id and unit.leader_id == BattleUnit.NO_TARGET and not unit.charge_closing and not _is_ranged(unit) and _attack_order_is_live(unit):
		chase = target_id
	unit.melee_pursuit_id = chase
	_move_toward(unit, destination, dt, speed_scale, 1.0)
	unit.melee_pursuit_id = BattleUnit.NO_TARGET


## Distance that counts as standing in a fight. Ranged units keep their weapon
## range for shooting and use this shorter reach for formation rules.
func _contact_range(unit: BattleUnit) -> float:
	if _is_ranged(unit):
		return RANGED_CONTACT_RANGE
	return unit.attack_range


## Launches a straight shot at the target's current position. The shot does not
## turn to follow them. Returns false when this unit does not shoot.
func _launch_ranged(unit: BattleUnit, target_id: int) -> bool:
	if result != Result.ONGOING or not _is_ranged(unit):
		return false
	if target_id < 0 or target_id >= units.size():
		return false
	var target := units[target_id]
	if not target.alive or target.team == unit.team:
		return false
	if unit.projectile_profile != null:
		if not _arm_profiled_shot(unit, target):
			return false
		_begin_attack_hold(unit)
		return true
	var aim := target.position
	var travel := aim - unit.position
	var distance := travel.length()
	var direction := travel / distance if distance > 0.001 else unit.facing
	var shot := Projectile.new()
	shot.id = _next_projectile_id
	_next_projectile_id += 1
	shot.source_id = unit.id
	shot.team = unit.team
	shot.target_id = target.id
	shot.position = unit.position
	shot.aim = aim
	shot.direction = direction
	shot.speed = unit.projectile_speed
	shot.damage = calculate_damage(unit, target, _incoming_damage_scale(target))
	_stamp_poison(shot, unit.id)
	shot.remaining_lifetime = distance / maxf(unit.projectile_speed, 1.0) + TICK_SECONDS
	shot.active = true
	projectiles.append(shot)
	unit.begin_attack_cooldown()
	unit_attacked.emit(unit.id, target.id)
	projectile_launched.emit(shot.id, unit.id, target.id)
	_begin_attack_hold(unit)
	return true


## Remembers a forward step from the previous tick, then clears the request.
func _note_approach(unit: BattleUnit) -> void:
	unit.approached = unit.move_step_requested > 0.05
	unit.move_step_requested = 0.0


## Clip chosen for the swing that is already committed. Attack until then.
func _strike_clip(unit: BattleUnit) -> StringName:
	if unit != null and unit.strike_animation != &"":
		return unit.strike_animation
	return &"attack"


## The attack clip, or the placeholder span when this unit has no clip.
## Every committed attack waits out that span. A unit that should move
## while attacking would need its own exception; none is configured.
func _begin_attack_hold(unit: BattleUnit) -> void:
	if ScumbucketHop.applies(unit):
		unit.clear_hop()
	unit.attack_motion_remaining = _attack_clip_span(unit)


## Length of the clip this soldier is holding, in seconds. Placeholder units use the lunge.
func _attack_clip_span(unit: BattleUnit) -> float:
	var seconds := 0.0
	if unit != null and unit.data != null:
		seconds = UnitBattleSprite.clip_seconds(unit.data.id, _strike_clip(unit))
	if seconds <= 0.0:
		seconds = UnitView.LUNGE_DURATION
	return seconds


## Fraction of the current attack clip already played. Negative when no attack is held.
## This is the clip itself: frames played over the clip, not a clock beside it.
func attack_animation_progress(unit: BattleUnit) -> float:
	if unit == null or unit.attack_motion_remaining <= 0.0:
		return -1.0
	var span := _attack_clip_span(unit)
	if span <= 0.0:
		return 0.0
	return clampf((span - unit.attack_motion_remaining) / span, 0.0, 1.0)


## Starts or refreshes Blind. A swing that is still under 45% of its clip loses
## the pending hit. The clip itself keeps playing, and the next swing is normal.
func apply_blind(unit: BattleUnit, duration: float = BattleUnit.BLIND_DURATION, source: StatusApplication = null) -> void:
	if unit == null or not unit.alive or unit.testament_warded() or duration <= 0.0:
		return
	var progress := attack_animation_progress(unit)
	unit.refresh_blind(duration, source)
	if _blind_interrupts(progress):
		_drop_pending_attack(unit)


## True when this clip fraction is still short of the 45% mark.
## Rounding keeps an exact 45% on the side that finishes the attack.
func _blind_interrupts(progress: float) -> bool:
	if progress < 0.0:
		return false
	return int(round(progress * 1000.0)) < int(round(BLIND_ATTACK_CANCEL * 1000.0))


## Drops a hit that has not landed yet. The attack clip and combat AI stay in place.
func _drop_pending_attack(unit: BattleUnit) -> void:
	_cancel_melee_strikes(unit.id)
	var kept_throws: Array[ArmedThrow] = []
	for armed in _armed_throws:
		if armed.unit_id == unit.id and not armed.released:
			continue
		kept_throws.append(armed)
	_armed_throws = kept_throws
	for shot in projectiles:
		if shot.source_id == unit.id and shot.active and not shot.hit:
			shot.active = false
	var kept_attacks: Array[Vector2i] = []
	for pair in _pending_attacks:
		if pair.x == unit.id:
			continue
		kept_attacks.append(pair)
	_pending_attacks = kept_attacks


## Raises the gallop from its launch speed to its top speed across the gap that
## was left when the horse first moved. A nearer target climbs faster. The lance
## keeps climbing, so the blow is the fastest step of the run.
func _advance_charge_pace(unit: BattleUnit, edge: float) -> void:
	if not unit.charge_moving:
		return
	if unit.charge_trot_left > 0.0 or unit.charge_hold > 0.0:
		return
	var top := _charge_top_speed(unit)
	var launch := _charge_launch_speed(unit)
	if launch > top:
		launch = top
	if unit.charge_span <= 0.0:
		unit.charge_span = maxf(edge - CHARGE_IMPACT_EDGE, 1.0)
	var remaining := edge - CHARGE_IMPACT_EDGE
	var progress := 0.0
	if remaining < unit.charge_span:
		progress = clampf(1.0 - remaining / unit.charge_span, 0.0, 1.0)
	unit.charge_pace = lerpf(launch, top, progress)


## How fast the target is closing along the line between them. A planted
## soldier contributes nothing, so the lance is not started a stride too early.
func _charge_target_closing(unit: BattleUnit, target_id: int, target_position: Vector2) -> float:
	if target_id < 0 or target_id >= units.size():
		return 0.0
	var target := units[target_id]
	if not target.alive or target.move_speed <= 0.0:
		return 0.0
	if target.attack_motion_remaining > 0.0 and not target.charge_closing:
		return 0.0
	var to_attacker := unit.position - target_position
	var distance := to_attacker.length()
	if distance <= 0.0001:
		return 0.0
	var along := target.facing.dot(to_attacker / distance)
	if along <= 0.0:
		return 0.0
	return _travel_speed(target) * along


func _charge_acquire_distance(unit: BattleUnit) -> float:
	if unit.data == null:
		return 0.0
	return UnitBattleSprite.charge_acquire_distance_for(unit.data.id)


func _charge_top_speed(unit: BattleUnit) -> float:
	if unit.data == null:
		return unit.move_speed
	var authored := UnitBattleSprite.charge_speed_for(unit.data.id)
	if authored <= unit.move_speed:
		return unit.move_speed
	return authored


func _charge_launch_speed(unit: BattleUnit) -> float:
	var top := _charge_top_speed(unit)
	if unit.data == null:
		return top
	var authored := UnitBattleSprite.charge_launch_speed_for(unit.data.id)
	if authored <= 0.0:
		return top
	return minf(authored, top)


## Frames left when this charge strike was armed, the seconds it was armed
## with, and the seconds still left. x is negative when no charge strike is open.
func open_charge_forecast(attacker_id: int) -> Vector3:
	for strike in _melee_strikes:
		if strike.attacker_id != attacker_id or not strike.charge or strike.resolved:
			continue
		return Vector3(strike.forecast_frames, strike.armed_seconds, strike.remaining)
	return Vector3(-1.0, -1.0, -1.0)


func _release_charge_run(unit: BattleUnit) -> void:
	unit.charge_moving = false
	unit.charge_pace = 0.0
	unit.charge_span = 0.0
	unit.charge_armed = false
	unit.charge_closing = false
	unit.charge_trot_left = -1.0
	unit.charge_hold = 0.0
	unit.charge_path_ids.clear()


## The committed run finishes the trot, then holds still while the charge intro
## lowers the lance. The gallop starts on the launch frame. A stride that has
## just begun, or just ended, does not play another full cycle.
func _begin_charge_anticipation(unit: BattleUnit) -> void:
	unit.charge_pace = 0.0
	unit.charge_span = 0.0
	unit.charge_hold = 0.0
	unit.charge_trot_left = 0.0
	unit.charge_path_ids.clear()
	var windup := 0.0
	if unit.data != null:
		windup = UnitBattleSprite.charge_windup_seconds(unit.data.id)
	var stride := 0.0
	if unit.data != null:
		stride = UnitBattleSprite.walk_stride_for(unit.data.id)
	if stride <= 0.0 or windup <= 0.0:
		unit.charge_hold = windup
		return
	var into := fposmod(unit.gait_travel, stride)
	var left := stride - into
	if into <= 0.75 or left <= 0.75:
		unit.charge_hold = windup
		return
	unit.charge_trot_left = left


func _tick_charge_anticipation(unit: BattleUnit, dt: float) -> void:
	if not unit.charge_moving or unit.charge_closing or unit.charge_hold <= 0.0:
		return
	unit.charge_hold = maxf(0.0, unit.charge_hold - dt)
	if unit.charge_hold <= 0.0:
		unit.charge_pace = 0.0


func _note_charge_stride(unit: BattleUnit, before: Vector2) -> void:
	if unit.charge_trot_left <= 0.0:
		return
	unit.charge_trot_left = maxf(0.0, unit.charge_trot_left - unit.position.distance_to(before))
	if unit.charge_trot_left <= 0.35:
		unit.charge_trot_left = 0.0
		unit.charge_hold = UnitBattleSprite.charge_windup_seconds(unit.data.id) if unit.data != null else 0.0


## Acquires a charge inside this unit's authored radius and starts the run at once.
## A committed run ignores later fluctuations around that radius.
## The lance begins on the final approach, timed to the speed she is actually moving.
func _maybe_start_charge(unit: BattleUnit, target_id: int, target_position: Vector2, edge_distance: float) -> void:
	if unit.charge_closing or unit.cooldown_remaining > 0.0 or unit.charge_cooldown_remaining > 0.0 or target_id < 0:
		return
	if unit.data == null or UnitBattleSprite.clip_seconds(unit.data.id, &"charge") <= 0.0:
		return
	if unit.charge_spent_id == target_id:
		return
	for strike in _melee_strikes:
		if strike.attacker_id == unit.id and not strike.resolved:
			return
	if unit.charge_target != target_id:
		unit.charge_target = target_id
		unit.charge_armed = false
		unit.charge_blocked = edge_distance <= _attack_reach(unit)
	if unit.charge_blocked:
		return
	if not unit.charge_moving:
		var acquire := _charge_acquire_distance(unit)
		if acquire <= 0.0 or unit.position.distance_to(target_position) > acquire:
			return
		unit.charge_armed = true
		unit.charge_moving = true
		unit.charge_settle_left = 0.0
		_begin_charge_anticipation(unit)
	else:
		unit.charge_armed = true
	if unit.charge_trot_left > 0.0 or unit.charge_hold > 0.0:
		return
	var contact_frames := UnitBattleSprite.clip_contact_frames(unit.data.id, &"charge")
	if contact_frames < 0.0:
		return
	var closing := _charge_target_closing(unit, target_id, target_position)
	var forecast := _charge_arrival(unit, edge_distance, closing)
	# Start the lance when the frames still to play match the contact drawing.
	# The same forecast is how long that approach takes, so damage and the
	# drawing land together while the pace is still climbing.
	if forecast.x > contact_frames:
		return
	unit.charge_closing = true
	unit.strike_animation = &"charge"
	unit.begin_attack_cooldown()
	unit_attacked.emit(unit.id, target_id)
	var strike := MeleeStrike.new()
	strike.attacker_id = unit.id
	strike.target_id = target_id
	strike.charge = true
	strike.remaining = maxf(forecast.y, TICK_SECONDS)
	# The seconds already decide when damage lands. These two values only let a
	# presentation read the forecast that armed this strike. Combat does not.
	strike.forecast_frames = forecast.x
	strike.armed_seconds = strike.remaining
	_melee_strikes.append(strike)
	_begin_attack_hold(unit)


## Frames still to play, and seconds still to run, before the impact line.
## x is frames, y is seconds. Both follow the pace and the cadence climbing
## together across charge_span. A target walking in shortens both.
func _charge_arrival(unit: BattleUnit, edge: float, closing: float) -> Vector2:
	var remaining := maxf(edge - CHARGE_IMPACT_EDGE, 0.0)
	var launch := _charge_launch_speed(unit)
	var top := _charge_top_speed(unit)
	var pace := unit.charge_pace if unit.charge_pace > 0.0 else launch
	pace = clampf(pace, minf(launch, top), maxf(launch, top))
	var relative := maxf(pace + maxf(closing, 0.0), 1.0)
	var fps := _charge_playback_rate(unit, pace)
	if remaining <= 0.0:
		return Vector2(0.0, 0.0)
	var span := unit.charge_span if unit.charge_span > 0.0 else remaining
	var gain := top - launch
	if gain <= 1.0 or remaining >= span - 0.01:
		return Vector2(remaining / relative * fps, remaining / relative)
	var fps_launch := _charge_playback_rate(unit, launch)
	var fps_top := _charge_playback_rate(unit, top)
	var fps_gain := fps_top - fps_launch
	var approach := top + maxf(closing, 0.0)
	var ratio := approach / relative
	if ratio <= 1.0:
		return Vector2(0.0, 0.0)
	var seconds := span / gain * log(ratio)
	var level := fps_launch - fps_gain * (launch + maxf(closing, 0.0)) / gain
	var frames := remaining * fps_gain / gain + span * level / gain * log(ratio)
	return Vector2(maxf(frames, 0.0), maxf(seconds, 0.0))


## Gallop frames per second at this pace. The intro rate is the floor.
func _charge_playback_rate(unit: BattleUnit, pace: float) -> float:
	if unit.data == null:
		return 1.0
	var source := UnitBattleSprite.presentation_for(unit.data.id)
	if source == null or source.charge_animation_fps <= 0.0:
		return 1.0
	var floor_rate := source.charge_animation_fps
	var ceil_rate := source.charge_impact_animation_fps
	var launch := source.charge_launch_speed
	var top := source.charge_speed
	if ceil_rate <= floor_rate or top <= launch or launch <= 0.0:
		return floor_rate
	var blend := clampf((pace - launch) / (top - launch), 0.0, 1.0)
	return lerpf(floor_rate, ceil_rate, blend)


## Queues one melee strike, or throws a fire bomb, and plants the attacker
## for the attack clip. Returns false when this soldier cannot attack yet.
func _commit_melee(unit: BattleUnit, target_id: int, target_position: Vector2, edge_distance: float) -> bool:
	if edge_distance > _attack_reach(unit) or unit.cooldown_remaining > 0.0:
		return false
	if _throw_fire_bomb(unit, target_position):
		_begin_attack_hold(unit)
		return true
	for strike in _melee_strikes:
		if strike.attacker_id == unit.id and not strike.resolved:
			return false
	var sand_throw := _sand_throw_ready(unit)
	unit.strike_animation = &"sand_throw" if sand_throw else &"attack"
	unit.begin_attack_cooldown()
	unit_attacked.emit(unit.id, target_id)
	var strike := MeleeStrike.new()
	strike.attacker_id = unit.id
	strike.target_id = target_id
	strike.sand_throw = sand_throw
	strike.remaining = _melee_contact_seconds(unit)
	_melee_strikes.append(strike)
	_begin_attack_hold(unit)
	return true


## Swings at the nearest enemy already inside weapon reach when the assigned
## target is not. The strike stores that body. target_id, the reservation, and
## the walk toward the assigned target stay as they were. A committed strike
## is left alone. Ranged soldiers and Human Slaves never take this swing.
func _opportunistic_melee(unit: BattleUnit) -> bool:
	if unit == null or unit.leader_id != BattleUnit.NO_TARGET or _is_ranged(unit):
		return false
	if unit.ability_kind == AbilityData.Kind.FIRE_BOMB:
		return false
	if unit.charge_closing or unit.charge_moving or unit.charge_hold > 0.0 or unit.charge_trot_left > 0.0:
		return false
	if _disciplined_refuses_opportunistic(unit) or _attack_order_is_live(unit):
		return false
	var reach := _attack_reach(unit)
	var best_id := BattleUnit.NO_TARGET
	var best_gap := reach
	for other in units:
		if not other.alive or other.team == unit.team or other.id == unit.target_id:
			continue
		var gap := _gap_between(unit, other)
		if gap > reach:
			continue
		var nearer: bool = best_id == BattleUnit.NO_TARGET or gap < best_gap - 0.001
		var tied: bool = best_id != BattleUnit.NO_TARGET and absf(gap - best_gap) <= 0.001 and other.id < best_id
		if nearer or tied:
			best_id = other.id
			best_gap = gap
	if best_id == BattleUnit.NO_TARGET:
		return false
	var enemy := units[best_id]
	if not _commit_melee(unit, best_id, enemy.position, best_gap):
		return false
	var offset := enemy.position - unit.position
	if offset.length_squared() > 0.0001:
		unit.facing = offset.normalized()
	return true


## Time from the start of the swing until damage. Never the commitment tick itself.
func _melee_contact_seconds(unit: BattleUnit) -> float:
	var seconds := -1.0
	if unit.data != null:
		seconds = UnitBattleSprite.clip_contact_seconds(unit.data.id, _strike_clip(unit))
	if seconds < 0.0:
		var span := 0.0
		if unit.data != null:
			span = UnitBattleSprite.clip_seconds(unit.data.id, _strike_clip(unit))
		if span <= 0.0:
			span = UnitView.LUNGE_DURATION
		seconds = span * PLACEHOLDER_CONTACT_RATIO
	return maxf(seconds, TICK_SECONDS * 2.0)


func _cancel_melee_strikes(attacker_id: int) -> void:
	var open: Array[MeleeStrike] = []
	for strike in _melee_strikes:
		if strike.attacker_id == attacker_id and not strike.resolved:
			continue
		open.append(strike)
	_melee_strikes = open
	var attacker := get_unit(attacker_id)
	if attacker != null:
		attacker.charge_closing = false


func _advance_melee_strikes() -> void:
	if result != Result.ONGOING:
		return
	# Strikes that connect on this tick all use the living set from before any
	# of them land, so two soldiers can still kill each other together.
	var living := {}
	for unit in units:
		living[unit.id] = unit.alive
	var open: Array[MeleeStrike] = []
	var due: Array[MeleeStrike] = []
	for strike in _melee_strikes:
		if strike.resolved:
			continue
		strike.remaining -= TICK_SECONDS
		if strike.remaining > 0.0:
			open.append(strike)
			continue
		strike.resolved = true
		due.append(strike)
	for strike in due:
		_resolve_melee_strike(strike, living)
	_melee_strikes = open


func _resolve_melee_strike(strike: MeleeStrike, living: Dictionary) -> void:
	if strike.attacker_id < 0 or strike.attacker_id >= units.size():
		return
	var attacker := units[strike.attacker_id]
	if strike.charge:
		attacker.charge_spent_id = strike.target_id
		_release_charge_run(attacker)
		_arm_charge_settle(attacker)
	if not bool(living.get(attacker.id, false)):
		return
	if strike.target_id == BattleUnit.OBJECTIVE_TARGET:
		if _objective_alive():
			_damage_objective(attacker)
			if strike.charge:
				_arm_charge_cooldown(attacker)
		return
	if strike.target_id < 0 or strike.target_id >= units.size():
		return
	var target := units[strike.target_id]
	if not bool(living.get(target.id, false)) or target.team == attacker.team:
		_trace_charm(attacker, target, "Did not land")
		return
	var gap := attacker.position.distance_to(target.position) - attacker.radius - target.radius
	if gap > _attack_reach(attacker) + REACH_EPSILON:
		_trace_charm(attacker, target, "Did not land")
		return
	if _direct_hit_stopped(attacker, target):
		_trace_charm(attacker, target, "Did not land")
		return
	var amount := calculate_damage(attacker, target, _incoming_damage_scale(target))
	var impact := Impact.ORDINARY
	if strike.charge:
		amount += attacker.charge_power
		impact = Impact.SIGNIFICANT
	var health_before := target.health
	inflict_damage(target, amount, attacker.id, impact)
	_heal_from_hit(attacker, target, health_before)
	if strike.charge and target.alive and attacker.charge_knockback > 0.0:
		var shove := attacker.facing
		if shove.length_squared() < 0.0001:
			shove = target.position - attacker.position
		if displace_unit(target, shove, Knockback.distance(attacker.charge_knockback, target)) > 0.0:
			_arm_charge_settle(attacker)
	if strike.charge:
		_arm_charge_cooldown(attacker)
	if strike.sand_throw:
		_try_sand_throw(attacker, target)
	if attacker.charm_chance <= 0.0 or attacker.charm_duration <= 0.0:
		return
	if amount <= 0 or not target.alive:
		_trace_charm(attacker, target, "Landed, killing blow")
		return
	if not charm_proc(tick_count, attacker.id, target.id, attacker.charm_chance):
		_trace_charm(attacker, target, "Landed, roll failed")
		return
	_trace_charm(attacker, target, "Roll succeeded")
	if apply_charm(target.id, attacker.team, attacker.charm_duration, _bribe_application(attacker)):
		_trace_charm(attacker, target, "Charm applied")
	else:
		_trace_charm(attacker, target, "Roll succeeded, not applied")


## Arms the configured throw at the target's current ground position.
## One throw at a time. The profile's release frame, or its timer, lets it go.
func _arm_profiled_shot(unit: BattleUnit, target: BattleUnit) -> bool:
	for armed in _armed_throws:
		if armed.unit_id == unit.id and not armed.released:
			return false
	var dealt := calculate_damage(unit, target, _incoming_damage_scale(target))
	var profile := unit.projectile_profile
	# A poison pool is the whole attack. The landing point is the soldier's ground point.
	if profile != null and profile.impact == ProjectileProfile.Impact.GROUND and profile.impact_damage == 0 and profile.poison_radius > 0.0:
		dealt = 0
	arm_projectile(unit, target.position, profile, target.id, dealt)
	unit.begin_attack_cooldown()
	return true


## Starts an attack whose projectile waits for the profile's release frame.
## The animation signal or the simulation timer can release it, and only once.
## A negative damage uses the profile's own impact damage.
func arm_projectile(unit: BattleUnit, destination: Vector2, profile: ProjectileProfile, target_id: int = BattleUnit.NO_TARGET, damage: int = -1) -> void:
	if unit == null or profile == null or result != Result.ONGOING:
		return
	for armed in _armed_throws:
		if armed.unit_id == unit.id and not armed.released:
			armed.released = true
	var armed := ArmedThrow.new()
	armed.unit_id = unit.id
	armed.team = unit.team
	armed.destination = destination
	armed.profile = profile
	armed.target_id = target_id
	armed.damage = profile.impact_damage if damage < 0 else damage
	armed.remaining = _release_wait(unit, profile)
	_armed_throws.append(armed)
	unit_attacked.emit(unit.id, BattleUnit.NO_TARGET)
	if armed.remaining <= 0.0:
		_release_throw(armed)


## Seconds until the attack clip shows its release frame.
## The clip's own rate wins when it names the same frame, so a later fps change
## stays lined up with the sprite. A profile with no matching clip keeps its rate.
func _release_wait(unit: BattleUnit, profile: ProjectileProfile) -> float:
	if profile.release_frame <= 1:
		return 0.0
	if unit != null and unit.data != null:
		var source := UnitBattleSprite.presentation_for(unit.data.id)
		if source != null:
			var clip := source.clip(&"attack")
			if clip != null and clip.release_frame == profile.release_frame and clip.fps > 0.0:
				var index := maxi(mini(profile.release_frame, clip.last_frame) - clip.first_frame, 0)
				var frame_ticks := 60.0 / clip.fps
				if is_equal_approx(frame_ticks, round(frame_ticks)):
					var ticks := index * int(round(frame_ticks))
					# Counting whole ticks lands on the release frame. The float
					# product of the same span stays a crumb above zero for one extra step.
					return float(maxi(ticks - 1, 0)) * TICK_SECONDS
				return float(index) / clip.fps
	return float(profile.release_frame - 1) / maxf(profile.release_fps, 0.01)


## Releases the armed throw for this soldier if the animation reached its frame.
## A second call, or the timer afterwards, does not launch another shot.
func release_armed_throw(unit_id: int) -> void:
	if paused or result != Result.ONGOING:
		return
	for armed in _armed_throws:
		if armed.unit_id == unit_id and not armed.released:
			_release_throw(armed)
			return


func launch_projectile(from: Vector2, destination: Vector2, team: BattleUnit.Team, source_id: int, target_id: int, profile: ProjectileProfile, damage: int = 0) -> Projectile:
	var shot := Projectile.new()
	shot.id = _next_projectile_id
	_next_projectile_id += 1
	shot.source_id = source_id
	shot.team = team
	shot.target_id = target_id
	shot.aim = destination
	var uses_profile_damage := profile != null and profile.impact == ProjectileProfile.Impact.GROUND and damage <= 0
	shot.damage = profile.impact_damage if uses_profile_damage else damage
	shot.active = true
	var travel := destination - from
	var direction := travel.normalized() if travel.length_squared() > 0.0001 else Vector2.RIGHT
	var forward := 0.0 if profile == null else maxf(profile.launch_forward, 0.0)
	shot.origin = from + direction * forward
	shot.position = shot.origin
	shot.direction = direction
	if profile != null and profile.trajectory == ProjectileProfile.Trajectory.ARC:
		shot.trajectory = Projectile.Trajectory.ARC
		shot.impact = Projectile.Impact.GROUND if profile.impact == ProjectileProfile.Impact.GROUND else Projectile.Impact.UNIT
		shot.travel_duration = profile.travel_duration if profile.travel_duration > 0.0 else travel.length() / maxf(profile.speed, 1.0)
		shot.arc_height = maxf(profile.arc_height, 0.0)
		shot.launch_height = maxf(profile.launch_height, 0.0)
		shot.spin_speed = profile.spin_speed
		shot.visual_scale = maxf(profile.visual_scale, 0.1)
		if profile.drawn_scale > 0.0:
			shot.drawn_scale = profile.drawn_scale
		shot.impact_radius = maxf(profile.impact_radius, 0.0)
		shot.speed = profile.speed
		shot.impact_lifetime = maxf(profile.impact_lifetime, 0.0)
		shot.remaining_lifetime = shot.travel_duration + TICK_SECONDS
	else:
		var pace := 420.0 if profile == null else maxf(profile.speed, 1.0)
		shot.trajectory = Projectile.Trajectory.DIRECT
		shot.impact = Projectile.Impact.GROUND if profile != null and profile.impact == ProjectileProfile.Impact.GROUND else Projectile.Impact.UNIT
		shot.speed = pace
		shot.impact_radius = 0.0 if profile == null else maxf(profile.impact_radius, 0.0)
		shot.impact_lifetime = 0.0 if profile == null else maxf(profile.impact_lifetime, 0.0)
		shot.remaining_lifetime = travel.length() / maxf(pace, 1.0) + TICK_SECONDS
	shot.splash_radius = 0.0 if profile == null else maxf(profile.splash_radius, 0.0)
	shot.splash_scale = 0.0 if profile == null else maxf(profile.splash_scale, 0.0)
	shot.knockback = 0.0 if profile == null else maxf(profile.knockback, 0.0)
	shot.splash_knockback = 0.0 if profile == null else maxf(profile.splash_knockback, 0.0)
	if profile != null:
		shot.knockback_limit = int(profile.knockback_limit)
	if profile != null and not profile.sprite_path.is_empty():
		shot.sprite_path = profile.sprite_path
		shot.sprite_art_angle = profile.sprite_art_angle
		shot.sprite_tail = profile.sprite_tail
		shot.sprite_entry = profile.sprite_entry
		shot.sprite_muzzle = profile.sprite_muzzle
		shot.body_collision = profile.body_collision
	if profile != null:
		shot.ammo_id = profile.ammo_id
		shot.status_kind = profile.status_kind
		shot.status_chance = clampf(profile.status_chance, 0.0, 1.0)
		shot.status_damage = maxi(profile.status_damage, 0)
		shot.status_duration = maxf(profile.status_duration, 0.0)
		shot.status_interval = profile.status_interval if profile.status_interval > 0.0 else 1.0
		shot.status_slow = maxf(profile.status_slow, 0.0)
		shot.sprite_sheet = profile.sprite_sheet
		shot.sprite_sheet_columns = maxi(profile.sprite_sheet_columns, 0)
		shot.sprite_sheet_rows = maxi(profile.sprite_sheet_rows, 0)
		shot.sheet_loop_start = maxi(profile.sheet_loop_start, 0)
		shot.sheet_loop_count = maxi(profile.sheet_loop_count, 0)
		shot.sheet_settle_start = profile.sheet_settle_start
		shot.sheet_settle_count = maxi(profile.sheet_settle_count, 0)
		shot.sheet_rest_start = profile.sheet_rest_start
		shot.sheet_rest_count = maxi(profile.sheet_rest_count, 0)
		shot.poison_radius = maxf(profile.poison_radius, 0.0)
	shot.impact_height = _aimed_body_height(shot, profile)
	shot.directional_clip = profile != null and profile.directional_clip
	if shot.trajectory == Projectile.Trajectory.ARC:
		shot.flight_limit = shot.solve_ground_progress()
		shot.remaining_lifetime = shot.travel_duration * shot.flight_limit + TICK_SECONDS
	_stamp_poison(shot, source_id)
	projectiles.append(shot)
	projectile_launched.emit(shot.id, source_id, target_id)
	return shot


func _advance_projectiles() -> void:
	if result != Result.ONGOING:
		return
	for shot in projectiles:
		if not shot.active or result != Result.ONGOING:
			continue
		var before_progress := shot.progress
		var before_flight := shot.flight_time
		var before_position := shot.position
		var before_tip := shot.tip_position()
		var before_height := shot.tip_height()
		var finished := shot.advance(TICK_SECONDS)
		if shot.body_collision:
			var struck := _first_body_on_segment(shot, before_tip, before_height, shot.tip_position(), shot.tip_height())
			if not struck.is_empty():
				var along := float(struck["time"])
				shot.progress = lerpf(before_progress, shot.progress, along)
				shot.flight_time = lerpf(before_flight, shot.flight_time, along)
				if shot.trajectory == Projectile.Trajectory.ARC:
					shot.position = shot.origin.lerp(shot.aim, clampf(shot.progress, 0.0, maxf(shot.flight_limit, 1.0)))
				else:
					shot.position = before_position.lerp(shot.position, along)
				_resolve_body_strike(shot, struck["unit"] as BattleUnit)
				continue
		if finished:
			_resolve_projectile(shot)


## The enemy whose body the tip meets first. Friends, the shooter, and corpses are skipped.
func _first_body_on_segment(shot: Projectile, from: Vector2, from_height: float, to: Vector2, to_height: float) -> Dictionary:
	var best_time := 2.0
	var best: BattleUnit = null
	for unit in units:
		if unit == null or not unit.alive or unit.id == shot.source_id or unit.team == shot.team:
			continue
		var height := unit.radius * 2.0
		if unit.data != null:
			height = UnitBattleSprite.silhouette_for(unit.data.id, unit.radius).y
		var time := Projectile.sweep_time(from, from_height, to, to_height, unit.position, unit.radius, height)
		if time < 0.0 or time > best_time:
			continue
		if is_equal_approx(time, best_time) and best != null and unit.id > best.id:
			continue
		best_time = time
		best = unit
	if best == null:
		return {}
	return {"unit": best, "time": best_time}


## Height chosen once for an arrow aimed at a body. 0 keeps the ground aim.
## The band is a fraction of the visible body, and it is clamped to the knee and the head.
func _aimed_body_height(shot: Projectile, profile: ProjectileProfile) -> float:
	if shot == null or profile == null or profile.impact_band_high <= profile.impact_band_low:
		return 0.0
	var target := get_unit(shot.target_id)
	if target == null or not target.alive or target.team == shot.team:
		return 0.0
	var span := Vector2(maxf(target.radius, 1.0) * 0.64, maxf(target.radius, 1.0) * 2.0)
	if target.data != null:
		span = UnitBattleSprite.silhouette_for(target.data.id, target.radius)
	var knee := span.x
	var head := span.y
	var low := clampf(profile.impact_band_low, 0.0, 1.0) * head
	var high := clampf(profile.impact_band_high, 0.0, 1.0) * head
	low = clampf(low, knee, head)
	high = clampf(high, knee, head)
	if high < low:
		return head
	var distance := shot.origin.distance_to(shot.aim)
	if distance > 1.0:
		shot.impact_reach = clampf((distance - target.radius) / distance, 0.25, 1.0)
	return body_impact_height(tick_count, shot.source_id, shot.id, low, high)


## A pure mix of the launch tick and the two ids, so the same shot aims at the same height.
static func body_impact_height(tick: int, source_id: int, projectile_id: int, low: float, high: float) -> float:
	if high < low:
		return 0.0
	if is_equal_approx(high, low):
		return low
	return lerpf(low, high, float(_impact_roll(tick, source_id, projectile_id)) / 999.0)


static func _impact_roll(tick: int, source_id: int, projectile_id: int) -> int:
	var mixed := (tick + 1) * 1597334677
	mixed = (mixed ^ (source_id + 1) * 3812015801) & 0x7fffffff
	mixed = (mixed ^ (projectile_id + 1) * 2246822507) & 0x7fffffff
	return posmod(mixed, 1000)


## Stops the shot in the body it met and applies its damage once.
## The damage is rolled against that body. Friends never reach this.
func _resolve_body_strike(shot: Projectile, unit: BattleUnit) -> void:
	shot.active = false
	shot.arrived = false
	shot.struck_id = unit.id
	var landed := false
	if result == Result.ONGOING and unit.alive and unit.team != shot.team:
		var attacker := get_unit(shot.source_id)
		if not _direct_hit_stopped(attacker, unit, shot.direction):
			var amount := shot.damage
			if attacker != null:
				amount = calculate_damage(attacker, unit, _incoming_damage_scale(unit))
			landed = true
			shot.hit = true
			var health_before := unit.health
			inflict_damage(unit, amount, shot.source_id)
			_heal_from_hit(attacker, unit, health_before)
			if unit.alive:
				_try_poison_hit(shot, unit)
				_try_status_hit(shot, unit)
				_shove_from_shot(unit, shot, shot.knockback)
	projectile_resolved.emit(shot.id, shot.struck_id, landed)
	_check_result()


func _resolve_projectile(shot: Projectile) -> void:
	shot.active = false
	if shot.impact == Projectile.Impact.GROUND:
		_resolve_ground_impact(shot)
		return
	var landed := false
	if shot.arrived and result == Result.ONGOING:
		var direct_hit := false
		var dodged := false
		var target := get_unit(shot.target_id)
		if target != null and target.alive and target.team != shot.team:
			if target.position.distance_to(shot.aim) <= target.radius + PROJECTILE_HIT_SLOP:
				var attacker := get_unit(shot.source_id)
				if _direct_hit_blind_miss(attacker, target) or _direct_hit_evaded(attacker, target):
					_note_direct_miss(target)
				elif _direct_hit_dodged(attacker, target):
					dodged = true
					_note_direct_dodge(target, attacker, shot.direction)
				else:
					direct_hit = true
					landed = true
					shot.hit = true
					var health_before := target.health
					inflict_damage(target, shot.damage, shot.source_id)
					_heal_from_hit(attacker, target, health_before)
					if target.alive:
						_try_poison_hit(shot, target)
						_try_status_hit(shot, target)
						_shove_from_shot(target, shot, shot.knockback)
		_apply_splash(shot)
		if not direct_hit and not dodged:
			_splash_knockback_missed_target(shot)
	projectile_resolved.emit(shot.id, shot.target_id, landed)
	_check_result()


## Slides a living body along the shot. Size and armour scale the base.
## A dead body, a zero base, and a shove already in progress stay put.
func _shove_from_shot(unit: BattleUnit, shot: Projectile, base: float) -> void:
	if unit == null or not unit.alive or shot == null or base <= 0.0:
		return
	if int(unit.size_class) > shot.knockback_limit:
		return
	begin_displacement(unit, shot.direction, Knockback.distance(base, unit))


## Other living enemies around a unit impact. The aimed soldier is not hit again.
## Each body is rolled on its own, with its defence and Phalanx scale, then the
## splash scale. An evade or a step off the aim point does not cancel this.
func _apply_splash(shot: Projectile) -> void:
	if shot.splash_radius <= 0.0 or shot.splash_scale <= 0.0:
		return
	var attacker := get_unit(shot.source_id)
	if attacker == null:
		return
	for unit in units:
		if not unit.alive or unit.id == shot.target_id or unit.team == shot.team:
			continue
		if unit.position.distance_to(shot.position) > shot.splash_radius:
			continue
		var scale := _incoming_damage_scale(unit) * shot.splash_scale
		inflict_damage(unit, calculate_damage(attacker, unit, scale), shot.source_id)
		_shove_from_shot(unit, shot, shot.splash_knockback)


## A missed aim can still be inside the splash. That soldier takes the splash
## slide only. Splash damage stays with the other bodies, so a miss is not a hit.
func _splash_knockback_missed_target(shot: Projectile) -> void:
	if shot.splash_radius <= 0.0 or shot.splash_knockback <= 0.0:
		return
	var target := get_unit(shot.target_id)
	if target == null or not target.alive or target.team == shot.team:
		return
	if target.position.distance_to(shot.position) > shot.splash_radius:
		return
	_shove_from_shot(target, shot, shot.splash_knockback)


func _resolve_ground_impact(shot: Projectile) -> void:
	if shot.arrived and result == Result.ONGOING and shot.poison_radius > 0.0 and shot.poison_damage > 0 and shot.poison_duration > 0.0:
		var cloud := add_poison_cloud(shot.position, shot.poison_radius, shot.poison_duration, shot.poison_damage, shot.poison_interval)
		cloud.owner_team = shot.team
		cloud.skips_poison_immune = true
		cloud.show_visual = false
		shot.impact_lifetime = cloud.duration
		shot.hit = false
		projectile_resolved.emit(shot.id, shot.target_id, false)
		_check_result()
		return
	var landed := false
	if shot.arrived and result == Result.ONGOING:
		shot.impact_elapsed = elapsed
		for unit in units:
			if not unit.alive or unit.team == shot.team:
				continue
			if unit.position.distance_to(shot.position) > shot.impact_radius:
				continue
			landed = true
			shot.hit = true
			if shot.damage > 0:
				inflict_damage(unit, shot.damage, shot.source_id)
		if shot.impact_radius > 0.0:
			_add_sludge_patch(shot.position, shot.impact_radius, shot.impact_lifetime, shot.team)
	projectile_resolved.emit(shot.id, shot.target_id, landed)
	_check_result()


func _expire_projectiles() -> void:
	for shot in projectiles:
		if not shot.active:
			continue
		shot.active = false
		shot.hit = false
		projectile_resolved.emit(shot.id, shot.target_id, false)


func _advance_bombs() -> void:
	for bomb in bombs:
		if bomb.phase == FireBomb.Phase.EXPLODED:
			continue
		if bomb.advance(TICK_SECONDS):
			bomb.exploded_at = elapsed
			_explode(bomb)


func _explode(bomb: FireBomb) -> void:
	var radius := bomb.profile.explosion_radius
	for unit in units:
		if not unit.alive:
			continue
		if unit.position.distance_to(bomb.impact) > radius:
			continue
		inflict_damage(unit, bomb.profile.explosion_damage, BattleUnit.NO_TARGET, Impact.SIGNIFICANT)
	if not bomb.persistent_fire:
		return
	var effect := EnvironmentalEffect.new()
	effect.id = effects.size()
	effect.type = EnvironmentalEffect.Type.BURNING_GROUND
	effect.position = bomb.impact
	effect.radius = bomb.profile.burn_radius
	effect.remaining = bomb.profile.burn_duration
	effect.damage_per_tick = bomb.profile.burn_damage
	effect.active = true
	effect.duration = effect.remaining
	effect.born_tick = tick_count
	effects.append(effect)


## A Poison Cloud. Terrain shortens it. It is not a telegraphed attack, so soldiers
## do not dodge it. Returns the effect.
func add_poison_cloud(at: Vector2, cloud_radius: float, cloud_duration: float, damage: int, interval: float) -> EnvironmentalEffect:
	var effect := EnvironmentalEffect.new()
	effect.id = effects.size()
	effect.type = EnvironmentalEffect.Type.POISON_CLOUD
	effect.position = at
	effect.radius = maxf(1.0, cloud_radius)
	var scaled := maxf(0.0, cloud_duration) * terrain.duration_scale(EnvironmentalEffect.Type.POISON_CLOUD)
	effect.remaining = scaled
	effect.duration = scaled
	effect.damage_per_tick = maxi(0, damage)
	effect.damage_interval = maxf(TICK_SECONDS, interval)
	effect.active = scaled > 0.0
	effect.born_tick = tick_count
	effects.append(effect)
	return effect


## A dead Scumqueen's Slaves die with her. The pool is already down. This does
## not deal damage, so there is no hit, no number, and no further pool. A Slave
## death never calls this.
func _quiet_kill_slaves(queen: BattleUnit) -> void:
	if queen == null or queen.data == null or queen.data.id != &"scumqueen":
		return
	for slave_id in slaves_of(queen.id):
		_quiet_kill(get_unit(slave_id))


func _quiet_kill(unit: BattleUnit) -> void:
	if unit == null or not unit.alive:
		return
	unit.health = 0
	_release_attacker(unit)
	unit.clear_charm()
	unit.alive = false
	unit.cancel_invocation()
	_abandon_ritual(unit)
	unit.set_attack_speed_bonus(0.0)
	unit.flee_remaining = 0.0
	unit.flee_panic_remaining = 0.0
	unit.clear_poison()
	_release_slime_trail(unit.id)
	_retarget(unit, BattleUnit.NO_TARGET)
	_slave_chase.erase(unit.id)
	_alive_counts[unit.team] -= 1
	_forget_target(unit.id)
	unit_died.emit(unit.id)


## Stationary toxic pool at a Scumqueen's death position. Terrain does not
## shorten it. The radius starts small and eases out to the full radius.
func _spill_toxic_pool(unit: BattleUnit) -> void:
	if unit == null or unit.data == null or unit.data.id != &"scumqueen":
		return
	if _toxic_spilled.has(unit.id):
		return
	_toxic_spilled[unit.id] = true
	var effect := EnvironmentalEffect.new()
	effect.id = effects.size()
	effect.type = EnvironmentalEffect.Type.TOXIC_POOL
	effect.position = unit.position
	effect.full_radius = TOXIC_POOL_RADIUS
	effect.age = 0.0
	effect.radius = TOXIC_POOL_RADIUS * ToxicPool.expansion_ratio(0.0)
	effect.remaining = TOXIC_POOL_DURATION
	effect.duration = TOXIC_POOL_DURATION
	effect.damage_per_tick = TOXIC_POOL_DAMAGE
	effect.damage_interval = TOXIC_POOL_INTERVAL
	effect.active = true
	effect.born_tick = tick_count
	effects.append(effect)


## A slime patch left by a fleeing Slimebug. It slows the other team only.
## The patch stays where it was dropped and does not follow the soldier.
func add_slime_patch(at: Vector2, owner_team: BattleUnit.Team) -> EnvironmentalEffect:
	var effect := EnvironmentalEffect.new()
	effect.id = effects.size()
	effect.type = EnvironmentalEffect.Type.SLIME
	effect.position = at
	effect.radius = SLIME_PATCH_RADIUS
	effect.remaining = SLIME_PATCH_SECONDS
	effect.duration = SLIME_PATCH_SECONDS
	effect.damage_per_tick = 0
	effect.move_scale = SLIME_SLOW_SCALE
	effect.owner_team = owner_team
	effect.active = true
	effect.born_tick = tick_count
	effects.append(effect)
	return effect


func _add_sludge_patch(at: Vector2, patch_radius: float, lifetime: float, owner_team: BattleUnit.Team) -> EnvironmentalEffect:
	var effect := EnvironmentalEffect.new()
	effect.id = effects.size()
	effect.type = EnvironmentalEffect.Type.SLIME
	effect.position = at
	effect.radius = patch_radius
	effect.remaining = lifetime
	effect.duration = lifetime
	effect.damage_per_tick = 0
	effect.move_scale = SLIME_SLOW_SCALE
	effect.owner_team = owner_team
	effect.active = lifetime > 0.0
	# The bone rag is the missed-shot picture. This patch only carries the slow.
	effect.show_visual = false
	effect.born_tick = tick_count
	effects.append(effect)
	return effect


func _advance_armed_throws() -> void:
	if result != Result.ONGOING:
		return
	for armed in _armed_throws:
		if armed.released:
			continue
		armed.remaining = maxf(0.0, armed.remaining - TICK_SECONDS)
		if armed.remaining <= 0.0:
			_release_throw(armed)


func _release_throw(armed: ArmedThrow) -> void:
	if armed.released or result != Result.ONGOING:
		return
	armed.released = true
	var unit := get_unit(armed.unit_id)
	if unit == null or not unit.alive:
		return
	var destination := armed.destination
	if armed.target_id >= 0 and armed.target_id < units.size():
		var target := units[armed.target_id]
		if target.alive and target.team != armed.team:
			destination = target.position
	var profile := _ammunition(unit, armed.profile)
	var shot := launch_projectile(unit.position, destination, armed.team, armed.unit_id, armed.target_id, profile, armed.damage)
	if profile != null and profile.recoil > 0.0:
		# Same slide as knockback, on the firer's own duration. No signal, so the
		# firing clip is not cancelled. Formation walks back after the slide.
		var recoil_time := profile.recoil_seconds
		if recoil_time <= 0.0:
			recoil_time = SHOVE_SECONDS
		begin_displacement(unit, -shot.direction, profile.recoil, false, recoil_time)


## The armed profile, or the special bolt when this launch is one of the counted shots.
## The count advances here, after the soldier is still alive to loose it.
func _ammunition(unit: BattleUnit, armed_profile: ProjectileProfile) -> ProjectileProfile:
	if unit.special_every <= 0 or unit.special_profiles.is_empty():
		return armed_profile
	unit.shots_launched += 1
	if unit.shots_launched % unit.special_every != 0:
		return armed_profile
	var nth := int(unit.shots_launched / float(unit.special_every)) - 1
	return unit.special_profiles[posmod(nth, unit.special_profiles.size())]


func _apply_effects() -> void:
	for effect in effects:
		effect.apply(self)


## Anyone inside a telegraphed burst steps away from it. The side step is fixed
## per soldier, so a line does not stack on one ray or swap direction each tick.
## A soldier who has started keeps walking to the clearance point. Dropping the
## threat the instant they cross the warning ring sent them back toward home or
## a fight, which put them inside again on the next tick.
## Effects already on the ground, and ordinary attacks, are not threats.
func _evade_clearance(bomb: FireBomb, unit: BattleUnit) -> float:
	return bomb.profile.explosion_radius + bomb.profile.evade_margin + unit.radius + 4.0


func _evade_bomb(unit: BattleUnit) -> FireBomb:
	var entered: FireBomb = null
	var entered_distance := INF
	var held: FireBomb = null
	for bomb in bombs:
		if not bomb.telegraphed() or bomb.profile == null:
			continue
		var distance := unit.position.distance_to(bomb.impact)
		if distance <= bomb.danger_radius() and distance < entered_distance:
			entered_distance = distance
			entered = bomb
		if bomb.id == unit.evade_bomb_id and distance <= _evade_clearance(bomb, unit):
			held = bomb
	if entered != null:
		return entered
	return held


func _evade_destination(unit: BattleUnit) -> Vector2:
	_has_evade = false
	var best := _evade_bomb(unit)
	if best == null:
		unit.evade_bomb_id = -1
		return Vector2.ZERO
	unit.evade_bomb_id = best.id
	var away := unit.position - best.impact
	if away.length_squared() < 1.0:
		away = Vector2.from_angle(float(unit.id) * 2.399963)
	else:
		away = away.normalized()
		var side := 1.0 if unit.id % 2 == 0 else -1.0
		away = (away + away.orthogonal() * side * 0.35).normalized()
	_has_evade = true
	return _clamp_to_arena(best.impact + away * _evade_clearance(best, unit), unit.radius)


func _group_member_evading(group: FormationGroup) -> bool:
	for member_id in group.member_ids:
		var member := get_unit(member_id)
		if member == null or not member.alive:
			continue
		_evade_destination(member)
		if _has_evade:
			return true
	return false


func _incoming_damage_scale(unit: BattleUnit) -> float:
	if unit.group_id == BattleUnit.NO_GROUP or unit.group_id >= groups.size():
		return 1.0
	var formation := groups[unit.group_id].formation
	if formation != null and formation.shape == FormationData.Shape.PHALANX:
		return PHALANX_INCOMING_SCALE
	return 1.0


## Snaps to a discrete speed. Zero uses the existing pause, so durations stay put.
func set_speed(value: float) -> void:
	var chosen := SPEED_STEPS[0]
	var nearest := absf(value - chosen)
	for option in SPEED_STEPS:
		var gap := absf(value - option)
		if gap < nearest:
			nearest = gap
			chosen = option
	speed = chosen
	paused = speed == 0.0


## Feed frame time in. The speed scales how fast the accumulator fills.
## Each tick is still TICK_SECONDS, and tick() itself ignores the speed.
func advance(delta: float) -> void:
	steps_this_frame = 0
	if paused or result != Result.ONGOING:
		return
	_accumulator += delta * speed
	var ticks := 0
	while _accumulator >= TICK_SECONDS and result == Result.ONGOING:
		if ticks >= MAX_TICKS_PER_ADVANCE:
			_accumulator = 0.0
			break
		tick()
		_accumulator -= TICK_SECONDS
		ticks += 1
	steps_this_frame = ticks


## Runs exactly one fixed step. Public so tests can run battles without real time.
func tick() -> void:
	if paused or result != Result.ONGOING:
		return
	tick_count += 1
	elapsed += TICK_SECONDS
	for unit in units:
		unit.travel = unit.position - unit.travel_origin
		unit.travel_origin = unit.position

	_pending_attacks.clear()
	release_due_waves()
	release_counter_reinforcement()
	_advance_bombs()
	_advance_projectiles()
	_advance_armed_throws()
	_complete_expired_attack_orders()
	_update_groups(TICK_SECONDS)
	_rebuild_threat_grid()
	_rebuild_attacker_counts()
	for unit in units:
		if unit.alive:
			_update_unit(unit, TICK_SECONDS)
	_advance_melee_strikes()
	_apply_attacks()
	_advance_invocations()
	_advance_ritual_orbs()
	_advance_ritual_roots()
	_refresh_blood_rains()
	_apply_effects()
	_separate_units()
	_advance_slime_trails()
	_pin_impaled()
	_update_stuck_state(TICK_SECONDS)
	_check_result()
	if result != Result.ONGOING and not _result_emitted:
		_result_emitted = true
		battle_ended.emit(result)


func _begin_invocation(unit: BattleUnit) -> bool:
	if unit == null or not unit.alive or unit.invoking or unit.channeling or unit.ritual_holding:
		return false
	if unit.attack_motion_remaining > 0.0 or unit.data == null:
		return false
	var rain_ready := unit.has_blood_rain and unit.blood_rain_cooldown <= 0.0
	var ritual_ready := unit.has_blood_ritual and unit.ritual_cooldown <= 0.0 and not _ritual_targets(unit).is_empty()
	if not rain_ready and not ritual_ready:
		return false
	var length := UnitBattleSprite.invocation_clip_seconds(unit.data.id)
	var release := UnitBattleSprite.invocation_release_seconds(unit.data.id)
	if length <= 0.0 or release < 0.0:
		return false
	unit.invoking = true
	unit.ritual_pending = ritual_ready
	unit.ritual_orbs_checked = false
	if ritual_ready:
		unit.ritual_holding = true
	unit.invocation_elapsed = 0.0
	unit.invocation_length = length
	unit.invocation_release = minf(release, length)
	unit.invocation_released = false
	unit_invoked.emit(unit.id)
	return true


func _advance_invocations() -> void:
	for unit in units:
		if not unit.invoking:
			continue
		if not unit.alive:
			unit.cancel_invocation()
			continue
		unit.invocation_elapsed += TICK_SECONDS
		if unit.ritual_pending and not unit.ritual_orbs_checked and unit.invocation_elapsed + 0.0000001 >= RitualVolley.LAUNCH_SECONDS:
			unit.ritual_orbs_checked = true
			_launch_ritual_orbs(unit)
		if not unit.invocation_released and unit.invocation_elapsed + 0.0000001 >= unit.invocation_release:
			unit.invocation_released = true
			if unit.has_blood_rain and unit.blood_rain_cooldown <= 0.0:
				_activate_blood_rain(unit)
		if unit.invocation_elapsed + 0.0000001 >= unit.invocation_length:
			unit.invoking = false
			if unit.ritual_pending and unit.alive:
				_commit_ritual_cast(unit)
			else:
				unit.ritual_pending = false
				unit.ritual_holding = false


## Invocation finished. The cooldown starts now. An orb that has not landed yet still opens its own root on arrival.
func _commit_ritual_cast(unit: BattleUnit) -> void:
	unit.ritual_pending = false
	unit.ritual_holding = false
	unit.channeling = false
	unit.ritual_cooldown = unit.ritual_cooldown_time
	if unit == null or not unit.has_blood_ritual:
		return
	var volley := _volley_for(unit.id)
	if volley == null:
		return
	volley.committed = true
	_release_volley(volley)


func _launch_ritual_orbs(unit: BattleUnit) -> void:
	if unit == null or _volley_for(unit.id) != null:
		return
	var targets := _ritual_targets(unit)
	if targets.is_empty():
		return
	var volley := RitualVolley.new()
	volley.caster_id = unit.id
	var index := 0
	for target in targets:
		var orb := RitualOrb.new()
		orb.target_id = target.id
		orb.slot = index
		orb.origin = unit.position
		orb.aim = target.position
		orb.duration = RitualVolley.flight_seconds(unit.position.distance_to(target.position), index)
		orb.phase = float(RitualVolley.PHASES[posmod(index, RitualVolley.PHASES.size())])
		orb.frequency = float(RitualVolley.FREQUENCIES[posmod(index, RitualVolley.FREQUENCIES.size())])
		orb.amplitude = float(RitualVolley.AMPLITUDES[posmod(index, RitualVolley.AMPLITUDES.size())])
		volley.orbs.append(orb)
		index += 1
	ritual_volleys.append(volley)


func _volley_for(caster_id: int) -> RitualVolley:
	for volley in ritual_volleys:
		if volley.caster_id == caster_id:
			return volley
	return null


func _advance_ritual_orbs() -> void:
	var index := ritual_volleys.size() - 1
	while index >= 0:
		var volley := ritual_volleys[index]
		var caster := get_unit(volley.caster_id)
		if not volley.committed:
			var stale := caster == null or not caster.alive or not caster.invoking or caster.invocation_elapsed + 0.0000001 < RitualVolley.LAUNCH_SECONDS
			if stale:
				ritual_volleys.remove_at(index)
				index -= 1
				continue
		for orb in volley.orbs:
			var target := get_unit(orb.target_id)
			if target != null and target.alive:
				orb.aim = target.position
			if orb.ending:
				orb.end_elapsed += TICK_SECONDS
				continue
			if target == null or not target.alive:
				orb.ending = true
				orb.arrived = false
				continue
			orb.elapsed = minf(orb.duration, orb.elapsed + TICK_SECONDS)
			if orb.elapsed + 0.0000001 >= orb.duration:
				orb.ending = true
				orb.arrived = true
		_release_volley(volley)
		if _volley_finished(volley):
			ritual_volleys.remove_at(index)
		index -= 1


func _release_volley(volley: RitualVolley) -> void:
	if volley == null:
		return
	var caster := get_unit(volley.caster_id)
	for orb in volley.orbs:
		if orb.released or not orb.ending:
			continue
		orb.released = true
		if not orb.arrived or caster == null:
			continue
		var target := get_unit(orb.target_id)
		if target == null or not target.alive:
			continue
		var root := BloodRoot.new()
		root.id = _next_root_id
		_next_root_id += 1
		root.caster_id = caster.id
		root.target_id = target.id
		_bind_root_movement(target)
		root.position = target.position
		root.burst_power = caster.ritual_burst_power
		root.tick_power = caster.ritual_tick_power
		root.interval = caster.ritual_interval
		root.duration = caster.ritual_duration
		blood_roots.append(root)


func _volley_finished(volley: RitualVolley) -> bool:
	if volley == null:
		return false
	for orb in volley.orbs:
		if not orb.ending or not orb.released:
			return false
		if orb.end_elapsed + 0.0000001 < RitualVolley.FADE_SECONDS:
			return false
	return true


## Drops an Invocation that has not triggered roots yet. Roots already in the
## ground keep their damage and their pins.
func _abandon_ritual(unit: BattleUnit) -> void:
	if unit == null:
		return
	unit.cancel_invocation()
	unit.ritual_holding = false


## Holds a soldier on the spot where the orb arrived. Later roots do not move that spot.
func _bind_root_movement(target: BattleUnit) -> void:
	if target == null or not target.alive:
		return
	if not target.root_bound:
		target.root_anchor = target.position
	target.root_bound = true
	target.position = target.root_anchor


func _release_root_movement(target: BattleUnit) -> void:
	if target == null:
		return
	for other in blood_roots:
		if other.target_id == target.id:
			return
	target.root_bound = false


func _impale_target(target: BattleUnit, anchor: Vector2) -> void:
	if target == null or not target.alive:
		return
	if target.ritual_holding or target.channeling or target.invoking or target.ritual_pending:
		_abandon_ritual(target)
	else:
		target.cancel_invocation()
	target.impaled = true
	target.impale_anchor = anchor
	target.position = anchor
	target.attack_motion_remaining = 0.0
	target.shove_active = false
	_cancel_melee_strikes(target.id)
	_release_charge_run(target)


func _release_impale(root: BloodRoot) -> void:
	if root == null:
		return
	var target := get_unit(root.target_id)
	if target == null:
		return
	target.impaled = false
	_release_root_movement(target)


func _pin_impaled() -> void:
	for unit in units:
		if not unit.alive:
			unit.impaled = false
			unit.root_bound = false
			continue
		if unit.impaled:
			unit.position = unit.impale_anchor
		elif unit.root_bound:
			unit.position = unit.root_anchor


func _ritual_targets(unit: BattleUnit) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	if unit == null or unit.ritual_target_count <= 0 or unit.ritual_range <= 0.0:
		return found
	for other in units:
		if other == null or other == unit or not other.alive or other.team == unit.team:
			continue
		if other.position.distance_squared_to(unit.position) > unit.ritual_range * unit.ritual_range:
			continue
		found.append(other)
	found.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		var left := a.position.distance_squared_to(unit.position)
		var right := b.position.distance_squared_to(unit.position)
		if is_equal_approx(left, right):
			return a.id < b.id
		return left < right
	)
	var chosen: Array[BattleUnit] = []
	var seen := {}
	for other in found:
		if seen.has(other.id):
			continue
		seen[other.id] = true
		chosen.append(other)
		if chosen.size() >= unit.ritual_target_count:
			break
	return chosen


func _advance_ritual_roots() -> void:
	var index := blood_roots.size() - 1
	while index >= 0:
		if index >= blood_roots.size():
			index -= 1
			continue
		var root := blood_roots[index]
		if _advance_root(root):
			if blood_roots.find(root) == index:
				blood_roots.remove_at(index)
				_release_impale(root)
		index -= 1


func _advance_root(root: BloodRoot) -> bool:
	if root.cancelled:
		return true
	root.elapsed += TICK_SECONDS
	if not root.burst_done:
		var target := get_unit(root.target_id)
		if target == null or not target.alive:
			return true
		if target.root_bound:
			target.position = target.root_anchor
		root.position = target.position
		if root.elapsed + 0.0000001 < BloodRoot.ERUPT_SECONDS:
			return false
		root.burst_done = true
		var caster := get_unit(root.caster_id)
		if _direct_hit_stopped(caster, target):
			return true
		_impale_target(target, target.position)
		root.position = target.impale_anchor
		root.connected = true
		root.remaining = root.duration
		root.since = 0.0
		_note_root_damage(root, target, ritual_hit(target, root.burst_power), Impact.SIGNIFICANT)
	if not root.connected:
		return false
	var victim := get_unit(root.target_id)
	if victim == null or not victim.alive:
		return true
	root.since += TICK_SECONDS
	root.remaining = maxf(0.0, root.remaining - TICK_SECONDS)
	if root.remaining <= 0.0000001:
		root.remaining = 0.0
	var pulse := root.since + 0.0000001 >= root.interval
	if pulse:
		root.since = 0.0
	if pulse and victim.alive:
		_note_root_damage(root, victim, ritual_hit(victim, root.tick_power), Impact.ORDINARY)
	if not victim.alive or root.remaining <= 0.0:
		return true
	return false


func _note_root_damage(root: BloodRoot, target: BattleUnit, amount: int, impact: int) -> void:
	if root == null or target == null or not target.alive or amount <= 0:
		return
	var before := target.health
	inflict_damage(target, amount, root.caster_id, impact)
	if target.health < before:
		root.damage_hits += 1
		ritual_damaged.emit(target.id)


## Highest Blood Frenzy touching this ally. The caster is excluded. Two Shamans
## do not add. The application records the Shaman who supplied that fraction.
func _frenzy_for(unit: BattleUnit) -> float:
	if unit == null or not unit.alive:
		return 0.0
	var best := 0.0
	var chosen: BattleUnit = null
	for caster in units:
		if caster == null or caster == unit or not caster.alive or caster.frenzy_bonus <= 0.0:
			continue
		if caster.ritual_holding:
			continue
		if caster.team != unit.team or caster.position.distance_to(unit.position) > caster.frenzy_radius:
			continue
		var distance := caster.position.distance_to(unit.position)
		var chosen_distance := chosen.position.distance_to(unit.position) if chosen != null else 0.0
		var better := chosen == null or caster.frenzy_bonus > best or (is_equal_approx(caster.frenzy_bonus, best) and (distance < chosen_distance or (is_equal_approx(distance, chosen_distance) and caster.id < chosen.id)))
		if better:
			best = caster.frenzy_bonus
			chosen = caster
	if chosen == null:
		unit.frenzy_application = null
		return 0.0
	var caster_name := chosen.data.display_name if chosen.data != null else ""
	unit.frenzy_application = StatusApplication.make_frenzy(best, &"blood_frenzy", "Blood Frenzy", chosen.id, caster_name)
	return best


func _bribe_application(attacker: BattleUnit) -> StatusApplication:
	var caster_id := BattleUnit.NO_TARGET
	var caster_name := ""
	if attacker != null:
		caster_id = attacker.id
		if attacker.data != null:
			caster_name = attacker.data.display_name
	return StatusApplication.make_bribe(&"bribe", "Bribe", caster_id, caster_name)


func _activate_blood_rain(unit: BattleUnit) -> void:
	if unit == null or not unit.alive or not unit.has_blood_rain:
		return
	var rain := BloodRain.new()
	rain.id = blood_rains.size()
	rain.caster_id = unit.id
	rain.position = unit.position
	rain.radius = unit.blood_rain_radius
	rain.duration = unit.blood_rain_duration
	rain.remaining = unit.blood_rain_duration
	rain.family_id = unit.blood_rain_family
	rain.attack_speed_bonus = unit.blood_rain_bonus
	rain.active = true
	rain.born_tick = tick_count
	blood_rains.append(rain)
	unit.blood_rain_cooldown = unit.blood_rain_cooldown_time
	blood_rain_started.emit(rain.id, unit.id)


func _refresh_blood_rains() -> void:
	for rain in blood_rains:
		if not rain.active:
			continue
		var caster := get_unit(rain.caster_id)
		if caster != null and caster.alive:
			rain.position = caster.position
		if tick_count == rain.born_tick:
			continue
		rain.remaining -= TICK_SECONDS
		if rain.remaining <= 0.0000001:
			rain.active = false
			rain.remaining = 0.0
	for unit in units:
		var bonus := 0.0
		if unit.alive and unit.data != null:
			for rain in blood_rains:
				if rain.covers(unit):
					bonus = maxf(bonus, rain.attack_speed_bonus)
			bonus = maxf(bonus, _frenzy_for(unit))
		else:
			unit.frenzy_application = null
		unit.set_attack_speed_bonus(bonus)


func _update_unit(unit: BattleUnit, dt: float) -> void:
	if unit.group_id != BattleUnit.NO_GROUP:
		_update_grouped_unit(unit, dt)
		return
	_advance_poison(unit, dt)
	_advance_status_stacks(unit, dt)
	_advance_charm(unit, dt)
	_advance_blind(unit, dt)
	_advance_testament(unit, dt)
	var origin := unit.position
	unit.cooldown_remaining = maxf(0.0, unit.cooldown_remaining - dt)
	_tick_charge_cooldown(unit, dt)
	unit.attack_motion_remaining = maxf(0.0, unit.attack_motion_remaining - dt)
	_finish_sand_throw_pose(unit)
	unit.blood_rain_cooldown = maxf(0.0, unit.blood_rain_cooldown - dt)
	unit.ritual_cooldown = maxf(0.0, unit.ritual_cooldown - dt)
	if _hold_for_testament(unit):
		return
	if unit.root_bound and unit.alive:
		unit.position = unit.root_anchor
	if unit.impaled and unit.alive:
		unit.position = unit.impale_anchor
		unit.attack_motion_remaining = 0.0
		return
	if unit.shove_active:
		_advance_shove(unit, dt)
		return
	_note_approach(unit)
	_refresh_slime_slow(unit, dt)
	# Flee is the existing defensive reaction. It still starts on the same
	# health tick and replaces a planted attack. Anything else waits the clip out.
	var panicking := _tick_flee(unit, dt) and not unit.ritual_holding
	var lost_target := false
	if panicking:
		unit.attack_motion_remaining = 0.0
		_cancel_melee_strikes(unit.id)
		_release_charge_run(unit)
		unit.cancel_invocation()
	else:
		# A dead target is dropped at once. The swing still finishes, and the
		# next choice waits until that commitment ends.
		lost_target = _lost_hostile_target(unit)
		_drop_invalid_target(unit)
		if unit.invoking or unit.channeling or unit.ritual_holding or _attack_motion_blocks(unit):
			return
	var flee := _evade_destination(unit)
	unit.evading = _has_evade
	if unit.evading:
		_move_toward(unit, flee, dt, 1.0, 1.0)
		return
	if panicking:
		_step_flee(unit, dt)
		return
	if _begin_invocation(unit):
		return
	if unit.order_override != null and unit.leader_id == BattleUnit.NO_TARGET:
		_update_overridden_member(unit, null, dt)
		return
	if unit.leader_id != BattleUnit.NO_TARGET:
		_refresh_slave_target(unit)
		if unit.target_id == BattleUnit.NO_TARGET:
			_update_escort(unit, dt)
			return
	elif unit.team == BattleUnit.Team.FRIENDLY and _objective_for(unit.team):
		_refresh_objective_target(unit)
	elif _is_ranged(unit):
		var ranged_choice := _ranged_weapon_choice(unit, lost_target)
		if ranged_choice != BattleUnit.NO_TARGET:
			if unit.target_id != ranged_choice:
				_retarget(unit, ranged_choice)
				unit.stuck_time = 0.0
				unit.sidestep_remaining = 0.0
		elif not _has_valid_target(unit):
			_retarget(unit, _find_nearest_enemy(unit))
			unit.stuck_time = 0.0
			unit.sidestep_remaining = 0.0
	elif not _has_valid_target(unit):
		_retarget(unit, _find_nearest_enemy(unit))
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
	if unit.target_id == BattleUnit.NO_TARGET:
		return

	var target_position := _hostile_position(unit.target_id)
	var target_radius := _hostile_radius(unit.target_id)
	var offset := target_position - unit.position
	var distance := offset.length()
	var direction := offset / distance if distance > 0.0001 else _fallback_direction(unit.id)
	unit.facing = direction
	var edge_distance := distance - unit.radius - target_radius
	var hold := _hold_edge(unit)
	edge_distance = _arrive_at_hold(unit, direction, edge_distance, hold)
	if _is_ranged(unit):
		_update_ranged_soldier(unit, null, direction, edge_distance, dt)
		return

	# At the hold gap: stand and attack. Committing stops the soldier for the
	# whole attack clip, including a swing that starts before the hold gap.
	# A charge is the exception: she keeps riding until the lance arrives.
	_tick_charge_anticipation(unit, dt)
	_advance_charge_pace(unit, edge_distance)
	_maybe_start_charge(unit, unit.target_id, target_position, edge_distance)
	if unit.leader_id != BattleUnit.NO_TARGET and _slave_holds_ground(unit):
		if edge_distance <= hold:
			unit.stuck_time = 0.0
			unit.sidestep_remaining = 0.0
			_commit_melee(unit, unit.target_id, target_position, edge_distance)
		else:
			_retarget(unit, BattleUnit.NO_TARGET)
			_update_escort(unit, dt)
		return
	if unit.charge_closing and edge_distance <= 0.0:
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
		return
	if edge_distance <= hold and not unit.charge_closing:
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
		_ease_out_to_weapon_reach(unit, direction, edge_distance, hold, dt)
		_commit_melee(unit, unit.target_id, target_position, edge_distance)
		return
	if _commit_melee(unit, unit.target_id, target_position, edge_distance):
		return
	if edge_distance > _attack_reach(unit) and _opportunistic_melee(unit) and not _attack_pursuit_keeps_moving(unit):
		return

	# Strafing out of a jam. Progress is not measured while doing this.
	if unit.sidestep_remaining > 0.0:
		unit.sidestep_remaining -= dt
		var side := 1.0 if unit.id % 2 == 0 else -1.0
		var strafe := direction.orthogonal() * side * _travel_speed(unit) * SIDESTEP_SPEED_RATIO * dt
		_relocate(unit, unit.position + strafe)
		return

	# Walk toward the hold gap, never toward the target's centre.
	# The hold is weapon reach past both bodies, so a larger footprint stops
	# the attacker farther from the target's centre without a longer weapon.
	var ride_limit := 0.0 if unit.charge_closing else hold
	var step := minf(_travel_speed(unit) * dt, maxf(0.0, edge_distance - ride_limit))
	if unit.leader_id != BattleUnit.NO_TARGET:
		var queen := get_unit(unit.leader_id)
		if queen != null:
			var room := _step_inside_leash(unit.position, direction, queen.position)
			if unit.position.distance_to(queen.position) >= SLAVE_LEASH or room <= 0.01:
				_retarget(unit, BattleUnit.NO_TARGET)
				_update_escort(unit, dt)
				return
			step = minf(step, room)
	var stand := target_position - direction * (unit.radius + target_radius + ride_limit)
	var moved := _ride_charge(unit, direction, step) if _gallop_active(unit) else _mount_trot_step(unit, _steer_past_friendly(unit, stand, direction * step))
	_relocate(unit, unit.position + moved)
	unit.move_step_requested = step
	unit.edge_distance_before_move = edge_distance


## All attacks of a tick are decided first and applied together, so two units
## can kill each other on the same tick.
func _apply_attacks() -> void:
	if result != Result.ONGOING:
		return
	for pair in _pending_attacks:
		var attacker := units[pair.x]
		if pair.y == BattleUnit.OBJECTIVE_TARGET:
			attacker.begin_attack_cooldown()
			unit_attacked.emit(attacker.id, BattleUnit.OBJECTIVE_TARGET)
			_damage_objective(attacker)
			continue
		var target := units[pair.y]
		if not target.alive:
			continue
		attacker.begin_attack_cooldown()
		var damage := calculate_damage(attacker, target, _incoming_damage_scale(target))
		unit_attacked.emit(attacker.id, target.id)
		if _direct_hit_stopped(attacker, target):
			continue
		var health_before := target.health
		inflict_damage(target, damage, attacker.id)
		_heal_from_hit(attacker, target, health_before)


## Points target_id at new_id and keeps the per-tick attacker counts in step.
## A repeat write changes nothing. A dead soldier is not counted.
func _retarget(unit: BattleUnit, new_id: int) -> void:
	var old_id := unit.target_id
	if old_id == new_id:
		return
	if _attacker_cache_tick == tick_count and unit.alive:
		var share := _melee_capacity_radius(unit)
		_bump_attackers(unit.team, old_id, -1, share)
		_bump_attackers(unit.team, new_id, 1, share)
	unit.target_id = new_id
	if unit.flank_target_id != BattleUnit.NO_TARGET and unit.flank_target_id != new_id:
		_clear_melee_flank(unit)


## Removes a soldier who is about to die from the attacker counts. Call this
## while the soldier is still marked alive and still holds the old target.
func _release_attacker(unit: BattleUnit) -> void:
	if unit == null or _attacker_cache_tick != tick_count or not unit.alive:
		return
	_bump_attackers(unit.team, unit.target_id, -1, _melee_capacity_radius(unit))


## Ranged soldiers do not take a melee place. Everyone else pays their body radius.
func _melee_capacity_radius(unit: BattleUnit) -> float:
	if unit == null or _is_ranged(unit):
		return 0.0
	return maxf(unit.radius, 0.0)


func _bump_attackers(team: BattleUnit.Team, target_id: int, delta: int, radius: float) -> void:
	if target_id == BattleUnit.NO_TARGET or delta == 0:
		return
	var key := Vector2i(int(team), target_id)
	var next := int(_attacker_counts.get(key, 0)) + delta
	var load_next := float(_attacker_load.get(key, 0.0)) + float(delta) * radius
	if next <= 0:
		_attacker_counts.erase(key)
		_attacker_load.erase(key)
		return
	_attacker_counts[key] = next
	if load_next <= 0.0001:
		_attacker_load.erase(key)
	else:
		_attacker_load[key] = load_next


func _rebuild_attacker_counts() -> void:
	_attacker_counts.clear()
	_attacker_load.clear()
	for other in units:
		if not other.alive or other.target_id == BattleUnit.NO_TARGET:
			continue
		_bump_attackers(other.team, other.target_id, 1, _melee_capacity_radius(other))
	_attacker_cache_tick = tick_count


## Indexes living soldiers so a threat query reads nearby cells only.
## Separation clears this index when it reuses _grid.
func _rebuild_threat_grid() -> void:
	_threat_cell = THREAT_CELL_SIZE
	_grid.clear()
	_threat_cells.clear()
	_threat_ready = true
	for unit in units:
		if unit.alive:
			_shift_threat_cell(unit)


func _shift_threat_cell(unit: BattleUnit) -> void:
	if not _threat_ready or unit == null or not unit.alive:
		return
	var next := _cell_of(unit.position, _threat_cell)
	if _threat_cells.has(unit.id) and (_threat_cells[unit.id] as Vector2i) == next:
		return
	if _threat_cells.has(unit.id):
		var prev: Vector2i = _threat_cells[unit.id]
		var previous: Array = _grid.get(prev, [])
		previous.erase(unit.id)
	var placed: Array = _grid.get(next, [])
	placed.append(unit.id)
	_grid[next] = placed
	_threat_cells[unit.id] = next


## Living soldier ids whose cell can intersect a circle of the given radius.
## The radius check itself stays with the caller. An unbuilt index returns
## every living id, which is the same scan the query used to do.
func _ids_within(origin: Vector2, radius: float) -> Array:
	if not _threat_ready:
		var everyone: Array = []
		for unit in units:
			if unit.alive:
				everyone.append(unit.id)
		return everyone
	var found: Array = []
	if radius < 0.0:
		return found
	var rings := int(ceil((radius + 0.01) / _threat_cell))
	var centre := _cell_of(origin, _threat_cell)
	for dx in range(-rings, rings + 1):
		for dy in range(-rings, rings + 1):
			var bucket: Array = _grid.get(centre + Vector2i(dx, dy), [])
			for other_id in bucket:
				found.append(other_id)
	return found


## A previous search already found nobody. Repeat it on this soldier's slot,
## or at once when a body has entered the threat or engage radius.
func _can_hold_empty_target(unit: BattleUnit, group: FormationGroup, personal: int) -> bool:
	if not _empty_search_tick.has(unit.id) or _reassess_due(unit):
		return false
	if personal != BattleUnit.NO_TARGET:
		return false
	if _is_ranged(unit) and _ranged_contact_threat(unit):
		return false
	if _uses_flexible(group) and _flexible_needs_search(unit, group):
		return false
	return true


func _reassess_due(unit: BattleUnit) -> bool:
	return posmod(unit.id, TARGET_REASSESS_TICKS) == posmod(tick_count, TARGET_REASSESS_TICKS)


func _living_selected_target(unit: BattleUnit) -> bool:
	var target_id := unit.target_id
	if target_id == BattleUnit.OBJECTIVE_TARGET:
		return _objective_alive()
	if target_id < 0 or target_id >= units.size():
		return false
	var other := units[target_id]
	return other.alive and other.team != unit.team


## True when the soldier may keep target_id without another whole-army search.
## Personal threat is the caller's already-resolved local result.
func _hold_grouped_target(unit: BattleUnit, group: FormationGroup, personal: int) -> bool:
	if not _living_selected_target(unit):
		return _can_hold_empty_target(unit, group, personal)
	if _reassess_due(unit):
		return false
	if personal != BattleUnit.NO_TARGET and personal != unit.target_id:
		if _significantly_closer(unit, personal, unit.target_id) or _blocks_approach(unit, personal, unit.target_id) or _outside_immediate(unit, group, unit.target_id):
			return false
	if _is_ranged(unit) and _ranged_contact_threat(unit):
		return false
	if _uses_flexible(group):
		return not _flexible_needs_search(unit, group)
	return _target_remains_legal(unit, group, unit.target_id)


## A hostile already inside the short contact range. Ranged soldiers search
## immediately so they can step away, instead of waiting for the next slot.
func _ranged_contact_threat(unit: BattleUnit) -> bool:
	var reach := _contact_range(unit) + unit.radius + _max_radius
	for other_id in _ids_within(unit.position, reach):
		var other: BattleUnit = units[other_id]
		if not other.alive or other.team == unit.team or other.id == unit.target_id:
			continue
		var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
		if edge <= _contact_range(unit):
			return true
	return false


## The kept march target is no longer legal once a nearby fight exists.
## Soldiers already in that fight wait for their normal reassessment.
func _flexible_needs_search(unit: BattleUnit, group: FormationGroup) -> bool:
	if _flexible_fight(unit, group):
		return false
	if _hostile_near(group.anchor, EngagementDoctrine.ENGAGE_RADIUS, unit.team):
		return true
	if _objective_for(unit.team) and group.anchor.distance_to(objective.position) <= EngagementDoctrine.ENGAGE_RADIUS:
		return true
	for member_id in group.member_ids:
		var member := units[member_id]
		if member == null or not member.alive or member.id == unit.id:
			continue
		if member.target_id == BattleUnit.NO_TARGET or member.target_id == unit.target_id:
			continue
		if member.flexible_commit or _in_melee_with_current_target(member):
			return true
	return false


func _hostile_near(origin: Vector2, radius: float, team: BattleUnit.Team) -> bool:
	for other_id in _ids_within(origin, radius):
		var other: BattleUnit = units[other_id]
		if other.alive and other.team != team:
			return true
	return false


## Drops a corpse, a missing id, or a friendly. A living target is left for the
## normal priority rules. Called when a swing is still playing, so the soldier
## does not keep the dead id, and again implicitly by not selecting until the
## commitment ends.
func _drop_invalid_target(unit: BattleUnit) -> void:
	var target_id := unit.target_id
	if target_id == BattleUnit.NO_TARGET:
		return
	if target_id == BattleUnit.OBJECTIVE_TARGET:
		if not _objective_alive():
			_retarget(unit, BattleUnit.NO_TARGET)
		return
	if target_id < 0 or target_id >= units.size() or not units[target_id].alive or units[target_id].team == unit.team:
		var charging := unit.charge_moving or unit.charge_closing
		if unit.charge_closing:
			_cancel_melee_strikes(unit.id)
			unit.attack_motion_remaining = 0.0
			unit.strike_animation = &"attack"
		if charging:
			_release_charge_run(unit)
		_retarget(unit, BattleUnit.NO_TARGET)


func _forget_target(dead_id: int) -> void:
	for other in units:
		if other.charge_target == dead_id and (other.charge_moving or other.charge_closing or other.charge_hold > 0.0 or other.charge_trot_left > 0.0):
			if other.charge_closing:
				_cancel_melee_strikes(other.id)
				other.attack_motion_remaining = 0.0
				other.strike_animation = &"attack"
			_release_charge_run(other)
		if other.target_id == dead_id:
			_retarget(other, BattleUnit.NO_TARGET)


func _has_valid_target(unit: BattleUnit) -> bool:
	if unit.target_id == BattleUnit.OBJECTIVE_TARGET:
		return _objective_alive() and _flexible_reaches(unit, true)
	if unit.target_id == BattleUnit.NO_TARGET or unit.target_id >= units.size() or not units[unit.target_id].alive:
		return false
	if units[unit.target_id].team == unit.team:
		return false
	return _flexible_reaches(unit, true)


## Nearest living enemy, ties broken by lowest id so results are deterministic.
## Linear scan: only called when a unit needs a new target, not every tick.
func _find_nearest_enemy(unit: BattleUnit, exclude_id: int = BattleUnit.NO_TARGET) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := INF
	for other in units:
		if not other.alive or other.team == unit.team or other.id == exclude_id:
			continue
		var distance_sq := unit.position.distance_squared_to(other.position)
		if distance_sq < best_distance_sq:
			best_distance_sq = distance_sq
			best_id = other.id
	return _consider_objective(unit.position, best_id, best_distance_sq, unit.team, Vector2.ZERO, Vector2.INF, Vector2.ZERO, -1.0, -1.0, exclude_id)


## Pushes overlapping units apart using a spatial hash, so the cost grows with
## the number of units, not with the number of pairs.
func _separate_units() -> void:
	# A cell must be at least as wide as the largest interaction distance.
	# The threat index uses this same dictionary and must not be updated
	# while separation is filling it.
	_threat_ready = false
	_threat_cells.clear()
	var cell_size := maxf(_max_radius * 2.0 + PERSONAL_SPACE, 1.0)
	_grid.clear()
	_separation.resize(units.size())
	_separation.fill(Vector2.ZERO)

	for unit in units:
		if unit.alive:
			var key := _cell_of(unit.position, cell_size)
			var bucket: Array = _grid.get(key, [])
			bucket.append(unit.id)
			_grid[key] = bucket

	for unit in units:
		if not unit.alive:
			continue
		var cell := _cell_of(unit.position, cell_size)
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var neighbours: Array = _grid.get(cell + Vector2i(dx, dy), [])
				for other_id: int in neighbours:
					if other_id > unit.id:
						_push_apart(unit, units[other_id])

	for unit in units:
		if unit.alive and not unit.testament_posing() and not unit.impaled and not unit.root_bound and unit.attack_motion_remaining <= 0.0 and unit.charge_hold <= 0.0:
			var correction := _separation[unit.id].limit_length(MAX_SEPARATION_PER_TICK)
			_relocate(unit, unit.position + correction)


## A Slave standing on her target must be allowed inside personal space.
## Her attack range is shorter than that gap, and the push would hold her out of reach.
func _slave_weapon_gap(a: BattleUnit, b: BattleUnit) -> float:
	var gap := INF
	if a.leader_id != BattleUnit.NO_TARGET and a.target_id == b.id:
		gap = a.radius + b.radius + _attack_reach(a) - 0.5
	if b.leader_id != BattleUnit.NO_TARGET and b.target_id == a.id:
		gap = minf(gap, b.radius + a.radius + _attack_reach(b) - 0.5)
	return gap


func _push_apart(a: BattleUnit, b: BattleUnit) -> void:
	var offset := b.position - a.position
	var min_distance := a.radius + b.radius + PERSONAL_SPACE
	if a.group_id != BattleUnit.NO_GROUP and a.group_id == b.group_id:
		var formation := groups[a.group_id].formation
		if formation != null:
			var relaxed := maxf(a.radius + b.radius, formation.front_spacing * 0.9)
			min_distance = minf(min_distance, relaxed)
	var reach_gap := _slave_weapon_gap(a, b)
	if reach_gap < min_distance:
		min_distance = reach_gap
	var distance_sq := offset.length_squared()
	if distance_sq >= min_distance * min_distance:
		return
	var distance := sqrt(distance_sq)
	var direction := offset / distance if distance > 0.0001 else _fallback_direction(a.id * 7919 + b.id)
	var push := direction * (min_distance - distance) * SEPARATION_STRENGTH * 0.5
	var rider := _passage_rider(a, b)
	if rider == null:
		_separation[a.id] -= push
		_separation[b.id] += push
		return
	# A trotting mount eases Small bodies sideways on her own step, so this
	# pair must not also drive them forward. Anything larger keeps its ground
	# and she is the one who gives way. A gallop still shares separation,
	# except against a Colossal body.
	var other := b if rider == a else a
	if not _gallop_active(rider) and other.size_class == UnitData.SizeClass.SMALL:
		return
	if rider == a:
		_separation[a.id] -= push * 2.0
	else:
		_separation[b.id] += push * 2.0


## Detects units that are walking but not getting any closer (blocked by a crowd).
func _update_stuck_state(dt: float) -> void:
	for unit in units:
		if not unit.alive or unit.move_step_requested <= 0.0:
			continue
		if unit.group_id != BattleUnit.NO_GROUP:
			continue
		if not _has_valid_target(unit):
			unit.stuck_time = 0.0
			continue
		if unit.steer_blocker_id != BattleUnit.NO_TARGET:
			unit.stuck_time = 0.0
			continue
		var target_position := _hostile_position(unit.target_id)
		var target_radius := _hostile_radius(unit.target_id)
		var edge_now := unit.position.distance_to(target_position) - unit.radius - target_radius
		var progress := unit.edge_distance_before_move - edge_now
		if progress >= unit.move_step_requested * STUCK_PROGRESS_RATIO:
			unit.stuck_time = 0.0
			continue
		unit.stuck_time += dt
		if unit.stuck_time >= STUCK_TIME_LIMIT:
			unit.stuck_time = 0.0
			unit.sidestep_remaining = SIDESTEP_DURATION
			if unit.leader_id == BattleUnit.NO_TARGET and not unit.charge_moving and not _attack_order_is_live(unit):
				var alternative := _find_nearest_enemy(unit, unit.target_id)
				if alternative != BattleUnit.NO_TARGET:
					_retarget(unit, alternative)


func _objective_alive() -> bool:
	return objective != null and not objective.destroyed


## Destroy is a friendly target. Protect is an enemy target. The other side
## never treats the entity as something to attack.
func _objective_for(team: BattleUnit.Team) -> bool:
	if not _objective_alive():
		return false
	if objective.kind == BattleObjectiveData.Kind.PROTECT:
		return team == BattleUnit.Team.ENEMY
	return team == BattleUnit.Team.FRIENDLY


func _hostile_position(target_id: int) -> Vector2:
	if target_id == BattleUnit.OBJECTIVE_TARGET and objective != null:
		return objective.position
	if target_id >= 0 and target_id < units.size():
		return units[target_id].position
	return Vector2.ZERO


func _hostile_radius(target_id: int) -> float:
	if target_id == BattleUnit.OBJECTIVE_TARGET and objective != null:
		return objective.radius
	if target_id >= 0 and target_id < units.size():
		return units[target_id].radius
	return 0.0


## The objective wins only when it is strictly closer, so a distance tie keeps
## the lowest soldier id and ungrouped fights without an objective stay identical.
## max_sq rejects a target past a threat radius. exclude_id skips it when a stuck
## soldier is looking for someone else.
func _consider_objective(origin: Vector2, best_id: int, best_sq: float, team: BattleUnit.Team, facing: Vector2, slot: Vector2 = Vector2.INF, across: Vector2 = Vector2.ZERO, lane: float = -1.0, max_sq: float = -1.0, exclude_id: int = BattleUnit.NO_TARGET) -> int:
	if not _objective_for(team):
		return best_id
	if exclude_id == BattleUnit.OBJECTIVE_TARGET:
		return best_id
	if facing != Vector2.ZERO and (objective.position - origin).dot(facing) <= 0.0:
		return best_id
	if lane > 0.0 and slot != Vector2.INF:
		var from_slot := objective.position - slot
		if from_slot.dot(facing) < -14.0:
			return best_id
		if absf(from_slot.dot(across)) > lane:
			return best_id
	var distance_sq := origin.distance_squared_to(objective.position)
	if max_sq >= 0.0 and distance_sq > max_sq:
		return best_id
	if distance_sq < best_sq:
		return BattleUnit.OBJECTIVE_TARGET
	return best_id


## Centre distance at which this enemy counts as an immediate fight.
## A formation threat radius stays a centre-distance rule. The body term uses
## both radii, so a larger enemy is reached when the gap closes, not at 14.
func _engagement_limit(unit: BattleUnit, other_radius: float) -> float:
	var melee := _contact_range(unit) + unit.radius + other_radius
	if unit.group_id == BattleUnit.NO_GROUP or unit.group_id >= groups.size():
		return melee
	var formation := groups[unit.group_id].formation
	if formation == null:
		return melee
	return maxf(formation.threat_radius, melee)


func _sticky_enemy(unit: BattleUnit) -> bool:
	if unit.target_id < 0 or unit.target_id >= units.size():
		return false
	var current := units[unit.target_id]
	if not current.alive or current.team == unit.team:
		return false
	return unit.position.distance_to(current.position) <= _engagement_limit(unit, current.radius) + 12.0


func _nearest_engaged_enemy(unit: BattleUnit) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_distance := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var distance := unit.position.distance_to(other.position)
		if distance > _engagement_limit(unit, other.radius):
			continue
		if best_id == BattleUnit.NO_TARGET or distance < best_distance:
			best_distance = distance
			best_id = other.id
	return best_id


## The objective is the march. A living enemy inside engagement range replaces it
## until that enemy is gone or steps back past the release limit.
func _refresh_objective_target(unit: BattleUnit) -> void:
	if _sticky_enemy(unit):
		return
	var engaged := _nearest_engaged_enemy(unit)
	if engaged != BattleUnit.NO_TARGET:
		_retarget(unit, engaged)
		return
	_retarget(unit, BattleUnit.OBJECTIVE_TARGET)


func _damage_objective(attacker: BattleUnit) -> void:
	if not _objective_alive():
		return
	var raw := attacker.attack + attacker.ability_power - objective.defense
	var amount := maxi(MIN_DAMAGE, raw)
	objective.health = maxi(0, objective.health - amount)
	objective_damaged.emit(objective.id, amount, objective.health)
	if objective.health == 0:
		objective.destroyed = true
		objective_destroyed.emit(objective.id)


## The player's army dying is a defeat. A destroyed Protect objective is also a
## defeat, and that beats the survival timer on the same tick. A destroyed
## Destroy objective is a victory. Protect victory is the timer while the
## entity still stands. Elimination still waits out reinforcement waves.
## Charm also waits while a counter reserve is unspent. A kill does not.
func _check_result(from_charm: bool = false) -> void:
	if result != Result.ONGOING:
		return
	if _alive_counts[BattleUnit.Team.FRIENDLY] == 0:
		result = Result.DEFEAT
	elif objective != null and objective.destroyed:
		result = Result.DEFEAT if objective.kind == BattleObjectiveData.Kind.PROTECT else Result.VICTORY
	elif _objective_for(BattleUnit.Team.ENEMY) and elapsed + 0.000001 >= objective.survival_duration:
		result = Result.VICTORY
	elif objective == null and _alive_counts[BattleUnit.Team.ENEMY] == 0 and not _enemy_waves_pending() and not (from_charm and _next_enemy_reserve() != null):
		result = Result.VICTORY
	else:
		return
	_expire_projectiles()


func add_enemy_wave(wave: PendingEnemyWave) -> void:
	if wave != null:
		_enemy_waves.append(wave)


func configure_enemy_reserves(response_delay: float, formations: Dictionary) -> void:
	_counter_delay = maxf(0.0, response_delay)
	_next_counter_time = _counter_delay
	_counter_formations = formations


func add_enemy_reserve(reserve: PendingEnemyReserve) -> void:
	if reserve != null and reserve.count > 0:
		_enemy_reserves.append(reserve)


## Spawns every wave whose arrival time has been reached, in list order.
## Does nothing once the battle is over, and does not touch soldiers already fielded.
## Returns how many soldiers were added.
func release_due_waves() -> int:
	if result != Result.ONGOING:
		return 0
	var added := 0
	for wave in _enemy_waves:
		if wave.spawned or elapsed + 0.000001 < wave.arrival_time:
			continue
		wave.spawned = true
		if wave.positions.is_empty():
			continue
		var start := units.size()
		var ids: Array[int] = []
		for index in wave.positions.size():
			var unit := add_unit(wave.unit_data[index], wave.abilities[index], BattleUnit.Team.ENEMY, wave.positions[index], wave.multipliers[index])
			ids.append(unit.id)
			added += 1
		if wave.formation != null and not ids.is_empty():
			add_group(wave.formation, Vector2.LEFT, ids, wave.doctrine)
		enemy_wave_arrived.emit(start)
	return added


func _enemy_waves_pending() -> bool:
	for wave in _enemy_waves:
		if not wave.spawned:
			return true
	return false


## Sends at most one reserve stack. The matchup table picks the formation;
## the largest living friendly group picks the lane. A miss does not spend a stack.
func release_counter_reinforcement() -> int:
	if result != Result.ONGOING:
		return 0
	var reserve := _next_enemy_reserve()
	if reserve == null or elapsed + 0.000001 < _next_counter_time:
		return 0
	var target_id := _preferred_friendly_group()
	if target_id < 0:
		return 0
	var player_formation := groups[target_id].formation
	if player_formation == null:
		return 0
	var counter_id := FormationMatchups.counter_for(player_formation.id)
	var formation: FormationData = _counter_formations.get(counter_id)
	if formation == null:
		return 0
	var lane_y: float = _living_centroid(groups[target_id]).y
	var offset := Vector2(0.0, lane_y - arena.get_center().y)
	var positions := BattleSetup.enemy_entry_positions(formation, reserve.count, offset)
	if positions.size() != reserve.count:
		return 0
	reserve.spent = true
	_next_counter_time = elapsed + _counter_delay
	var start := units.size()
	var ids: Array[int] = []
	for point in positions:
		ids.append(add_unit(reserve.unit_data, reserve.ability, BattleUnit.Team.ENEMY, point, reserve.multiplier).id)
	var group := add_group(formation, Vector2.LEFT, ids, reserve.doctrine)
	if group != null:
		group.objective_group_id = target_id
	enemy_wave_arrived.emit(start)
	return ids.size()


class PendingEnemyWave extends RefCounted:
	var arrival_time := 0.0
	var formation: FormationData
	var positions := PackedVector2Array()
	var unit_data: Array[UnitData] = []
	var abilities: Array[AbilityData] = []
	var multipliers: Array[float] = []
	var doctrine := EngagementDoctrine.Kind.DISCIPLINED
	var spawned := false


func _next_enemy_reserve() -> PendingEnemyReserve:
	for reserve in _enemy_reserves:
		if not reserve.spent:
			return reserve
	return null


## Largest living friendly formation. Equal sizes keep the lower group id.
func _preferred_friendly_group() -> int:
	var best_id := -1
	var best_count := 0
	for group in groups:
		if group.member_ids.is_empty():
			continue
		if units[group.member_ids[0]].team != BattleUnit.Team.FRIENDLY:
			continue
		var living := _living_count(group)
		if living > best_count or (living == best_count and living > 0 and (best_id < 0 or group.id < best_id)):
			best_count = living
			best_id = group.id
	return best_id


func _living_count(group: FormationGroup) -> int:
	var count := 0
	for member_id in group.member_ids:
		if units[member_id].alive:
			count += 1
	return count


func _living_centroid(group: FormationGroup) -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive:
			continue
		total += member.position
		count += 1
	if count == 0:
		return group.anchor
	return total / float(count)


func _clear_strategic_lock(group: FormationGroup) -> void:
	group.strategic_group_id = -1
	group.strategic_unit_id = -1
	group.strategic_objective = false
	group.strategic_defend = false
	group.strategic_active = false


## The body's destination for this tick. An assigned counter target, then a
## battle objective, then the enemy formation already chosen. A nearer soldier
## does not replace a destination that is still there.
func _strategic_focus(group: FormationGroup) -> void:
	var sample := _living_member(group)
	if sample == null:
		_clear_strategic_lock(group)
		return
	if group.objective_group_id >= 0 and group.objective_group_id < groups.size():
		var assigned := groups[group.objective_group_id]
		if _living_count(assigned) > 0:
			_clear_strategic_lock(group)
			group.strategic_group_id = assigned.id
			group.strategic_active = true
			group.strategic_point = _living_centroid(assigned)
			return
		group.objective_group_id = -1
	if _objective_for(sample.team):
		_clear_strategic_lock(group)
		group.strategic_objective = true
		group.strategic_active = true
		group.strategic_point = objective.position
		return
	if sample.team == BattleUnit.Team.FRIENDLY and _objective_alive() and objective.kind == BattleObjectiveData.Kind.PROTECT:
		_clear_strategic_lock(group)
		group.strategic_defend = true
		group.strategic_active = true
		group.strategic_point = objective.position
		return
	if _strategic_group_alive(group, sample.team):
		group.strategic_unit_id = -1
		group.strategic_objective = false
		group.strategic_defend = false
		group.strategic_active = true
		group.strategic_point = _living_centroid(groups[group.strategic_group_id])
		return
	group.strategic_group_id = -1
	if _strategic_unit_alive(group, sample.team):
		group.strategic_objective = false
		group.strategic_defend = false
		group.strategic_active = true
		group.strategic_point = units[group.strategic_unit_id].position
		return
	group.strategic_unit_id = -1
	_choose_strategic_enemy(group, sample.team)


func _strategic_group_alive(group: FormationGroup, team: BattleUnit.Team) -> bool:
	if group.strategic_group_id < 0 or group.strategic_group_id >= groups.size():
		return false
	var target := groups[group.strategic_group_id]
	var member := _living_member(target)
	return member != null and member.team != team


func _strategic_unit_alive(group: FormationGroup, team: BattleUnit.Team) -> bool:
	if group.strategic_unit_id < 0 or group.strategic_unit_id >= units.size():
		return false
	var target := units[group.strategic_unit_id]
	return target.alive and target.team != team and target.group_id == BattleUnit.NO_GROUP


func _choose_strategic_enemy(group: FormationGroup, team: BattleUnit.Team) -> void:
	var best_group := -1
	var best_group_distance := INF
	var best_group_point := Vector2.ZERO
	for other in groups:
		if other.id == group.id:
			continue
		var member := _living_member(other)
		if member == null or member.team == team:
			continue
		var centre := _living_centroid(other)
		var distance := group.anchor.distance_to(centre)
		if best_group < 0 or distance < best_group_distance - 0.5 or (absf(distance - best_group_distance) <= 0.5 and other.id < best_group):
			best_group = other.id
			best_group_distance = distance
			best_group_point = centre
	var best_unit := BattleUnit.NO_TARGET
	var best_unit_distance := INF
	for other in units:
		if not other.alive or other.team == team or other.group_id != BattleUnit.NO_GROUP:
			continue
		var distance := group.anchor.distance_to(other.position)
		if best_unit == BattleUnit.NO_TARGET or distance < best_unit_distance - 0.5 or (absf(distance - best_unit_distance) <= 0.5 and other.id < best_unit):
			best_unit = other.id
			best_unit_distance = distance
	group.strategic_objective = false
	group.strategic_defend = false
	if best_group >= 0 and (best_unit == BattleUnit.NO_TARGET or best_group_distance <= best_unit_distance):
		group.strategic_group_id = best_group
		group.strategic_unit_id = -1
		group.strategic_active = true
		group.strategic_point = best_group_point
		return
	if best_unit != BattleUnit.NO_TARGET:
		group.strategic_group_id = -1
		group.strategic_unit_id = best_unit
		group.strategic_active = true
		group.strategic_point = units[best_unit].position
		return
	group.strategic_active = false


func _rank_extent(group: FormationGroup) -> float:
	var extent := 0.0
	for member_id in group.member_ids:
		extent = maxf(extent, absf(units[member_id].home_offset.y))
	return extent


## Outer ranks must be able to walk with a turn. Only a wide rank is slowed;
## a short file keeps the normal wheel speed.
func _orientation_rate(group: FormationGroup) -> float:
	var extent := _rank_extent(group)
	var walk := _slowest_speed(group) * group.formation.move_speed_scale * clampf(group.formation.cohesion, 0.2, 1.0)
	if extent <= 140.0 or walk <= 0.0:
		return GROUP_TURN_RATE
	return minf(GROUP_TURN_RATE, walk * 0.45 / extent)


class PendingEnemyReserve extends RefCounted:
	var unit_data: UnitData
	var ability: AbilityData
	var count := 0
	var multiplier := 1.0
	var doctrine := EngagementDoctrine.Kind.DISCIPLINED
	var spent := false


## True while the horse is actually galloping. The trot finish and the
## stationary lance intro are still a commitment, but they do not sweep a path.
func _gallop_active(unit: BattleUnit) -> bool:
	return unit.charge_pace > 0.0 and unit.charge_hold <= 0.0 and unit.charge_trot_left <= 0.0 and (unit.charge_moving or unit.charge_closing)


## The mounted soldier whose ordinary passage owns this pair, or null when both
## bodies use the shared separation. Only a galloping mount treats the pair as
## special, and then only against a Colossal body.
func _passage_rider(a: BattleUnit, b: BattleUnit) -> BattleUnit:
	var a_rides := _claims_passage(a, b)
	var b_rides := _claims_passage(b, a)
	if a_rides and not b_rides:
		return a
	if b_rides and not a_rides:
		return b
	return null


func _claims_passage(rider: BattleUnit, other: BattleUnit) -> bool:
	if rider.charge_knockback <= 0.0:
		return false
	if _gallop_active(rider):
		return other.size_class == UnitData.SizeClass.COLOSSAL
	return true


## A trotting mount eases Small bodies off her step and stops against every
## larger body. This is not a charge shove: nobody is signalled, damaged, or
## played as a hit. Her own step is what remains after that contact.
func _mount_trot_step(unit: BattleUnit, step: Vector2) -> Vector2:
	if unit.charge_knockback <= 0.0 or _gallop_active(unit):
		return step
	if step.length_squared() <= 0.000001:
		return step
	_yield_small_bodies(unit, step)
	return _limit_trot_step(unit, step)


## Slides each Small body just far enough to leave her step, at no more than
## one trot-length per tick, and only into ground that is actually open.
func _yield_small_bodies(unit: BattleUnit, step: Vector2) -> void:
	var travel := step.length()
	var dir := step / travel
	var cap := _travel_speed(unit) * TICK_SECONDS
	if cap <= 0.05:
		return
	for other in units:
		if other == null or other == unit or not other.alive:
			continue
		if other.size_class != UnitData.SizeClass.SMALL or other.shove_active:
			continue
		if other.id == unit.target_id or other.id == unit.charge_target:
			continue
		var offset := other.position - unit.position
		var along := offset.dot(dir)
		if along < -other.radius or along > travel + unit.radius + other.radius:
			continue
		var lateral := offset - dir * along
		var clear := unit.radius + other.radius
		var lat := lateral.length()
		if lat >= clear - 0.01:
			continue
		var side := dir.orthogonal()
		if lateral.length_squared() > 0.25:
			side = lateral.normalized()
		var need := clear - lat
		var probe := maxf(need, cap)
		if _slide_limit(other, -side, probe) > _slide_limit(other, side, probe) + 0.5:
			side = -side
		var give := minf(need, minf(cap, _slide_limit(other, side, cap)))
		if give <= 0.05:
			continue
		_relocate(other, other.position + side * give)


## Keeps a trot step out of every living body. Larger bodies are never moved
## to make room; a Small body that could not ease aside is treated the same.
func _limit_trot_step(unit: BattleUnit, step: Vector2) -> Vector2:
	var result := step
	var length := step.length()
	for _pass in 2:
		for other in units:
			if other == null or other == unit or not other.alive:
				continue
			var clear := unit.radius + other.radius
			if (unit.position + result).distance_to(other.position) >= clear:
				continue
			var radial := unit.position - other.position
			if radial.length_squared() < 0.0001:
				radial = step.orthogonal()
			radial = radial.normalized()
			var tangent := radial.orthogonal()
			if tangent.dot(step) < 0.0:
				tangent = -tangent
			result = tangent * length
	return result


## Pushes bodies out of this gallop step, once each. A body the shove cannot
## clear is slid along instead of entered. The primary target is left for the
## lance. The shove deals no damage. A Colossal body is not a shove target.
func _ride_charge(unit: BattleUnit, direction: Vector2, step: float) -> Vector2:
	if step <= 0.0 or direction.length_squared() < 0.0001:
		return Vector2.ZERO
	_displace_charge_path(unit, direction.normalized(), step)
	return _limit_charge_step(unit, direction.normalized(), step)


func _displace_charge_path(unit: BattleUnit, direction: Vector2, step: float) -> void:
	if unit.charge_knockback <= 0.0:
		return
	var caught: Array[BattleUnit] = []
	for other in units:
		if other == null or other == unit or not other.alive or other.id == unit.charge_target:
			continue
		if unit.charge_path_ids.has(other.id):
			continue
		if other.size_class == UnitData.SizeClass.COLOSSAL:
			continue
		var offset := other.position - unit.position
		var along := offset.dot(direction)
		if along < 0.0:
			continue
		if along > step + unit.radius + other.radius:
			continue
		var lateral := offset - direction * along
		if lateral.length() > unit.radius + other.radius:
			continue
		caught.append(other)
	for other in caught:
		unit.charge_path_ids[other.id] = true
		begin_displacement(other, _charge_path_side(unit, other, direction), Knockback.distance(unit.charge_knockback, other))


## Further to the side they already stand on, unless the other side has room
## and this one does not. An exact centre line uses one perpendicular.
func _charge_path_side(unit: BattleUnit, other: BattleUnit, direction: Vector2) -> Vector2:
	var offset := other.position - unit.position
	var along := offset.dot(direction)
	var lateral := offset - direction * along
	var preferred := direction.orthogonal()
	if lateral.length_squared() > 0.25:
		preferred = lateral.normalized()
	var base := Knockback.distance(unit.charge_knockback, other)
	if _slide_limit(other, -preferred, base) > _slide_limit(other, preferred, base) + 0.5:
		return -preferred
	return preferred


## Keeps this gallop step out of any living body except the lance's target.
## The step slides along a body that the shove could not fully clear.
func _limit_charge_step(unit: BattleUnit, direction: Vector2, step: float) -> Vector2:
	var result := direction * step
	for _pass in 2:
		for other in units:
			if other == null or other == unit or not other.alive or other.id == unit.charge_target:
				continue
			var clear := unit.radius + other.radius
			if (unit.position + result).distance_to(other.position) >= clear:
				continue
			var radial := unit.position - other.position
			if radial.length_squared() < 0.0001:
				radial = direction.orthogonal()
			radial = radial.normalized()
			var tangent := radial.orthogonal()
			if tangent.dot(direction) < 0.0:
				tangent = -tangent
			result = tangent * step
	return result


## Share of a displacement reaction covered by time t in 0..1.
## Most of the distance is in the opening, then the body settles.
static func shove_fraction(t: float) -> float:
	var remain := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - remain * remain * remain


## Starts a collision-aware slide. An active reaction is left alone.
## The whole distance is not applied here; each tick spends the next slice.
## Firing recoil passes announce false so the attack clip keeps playing, and
## passes its own duration so knockback stays on SHOVE_SECONDS.
func begin_displacement(unit: BattleUnit, direction: Vector2, distance: float, announce: bool = true, seconds: float = SHOVE_SECONDS) -> bool:
	if unit == null or not unit.alive or unit.testament_warded() or distance <= 0.0 or direction.length_squared() < 0.0001:
		return false
	if unit.shove_active:
		return false
	unit.shove_active = true
	unit.shove_direction = direction.normalized()
	unit.shove_distance = distance
	unit.shove_elapsed = 0.0
	unit.shove_moved = 0.0
	unit.shove_seconds = SHOVE_SECONDS if seconds <= 0.0 else seconds
	if announce:
		unit_shoved.emit(unit.id, unit.shove_direction)
	return true


func _advance_shove(unit: BattleUnit, dt: float) -> void:
	if not unit.alive or unit.testament_warded():
		unit.shove_active = false
		return
	var span := unit.shove_seconds if unit.shove_seconds > 0.0 else SHOVE_SECONDS
	var before := shove_fraction(unit.shove_elapsed / span)
	unit.shove_elapsed += dt
	var after := shove_fraction(minf(unit.shove_elapsed, span) / span)
	var slice := unit.shove_distance * maxf(0.0, after - before)
	if slice > 0.0:
		var moved := displace_unit(unit, unit.shove_direction, slice)
		unit.shove_moved += moved
		if moved + 0.05 < slice:
			unit.shove_active = false
			return
	if unit.shove_elapsed >= span - 0.0001:
		unit.shove_active = false


## Slides a living unit along a direction and stops at the first body or the
## battlefield edge. Returns the distance actually moved. Dead units stay put.
## Other effects supply the distance; this does not choose one.
func displace_unit(unit: BattleUnit, direction: Vector2, distance: float) -> float:
	if unit == null or not unit.alive or unit.testament_warded() or distance <= 0.0 or direction.length_squared() < 0.0001:
		return 0.0
	var dir := direction.normalized()
	var room := _slide_limit(unit, dir, distance)
	if room <= 0.05:
		return 0.0
	var before := unit.position
	_relocate(unit, unit.position + dir * room)
	return unit.position.distance_to(before)


func _slide_limit(unit: BattleUnit, dir: Vector2, distance: float) -> float:
	var limit := distance
	var min_x := arena.position.x + unit.radius
	var max_x := arena.end.x - unit.radius
	var min_y := arena.position.y + unit.radius
	var max_y := arena.end.y - unit.radius
	if dir.x > 0.0001:
		limit = minf(limit, maxf(0.0, (max_x - unit.position.x) / dir.x))
	elif dir.x < -0.0001:
		limit = minf(limit, maxf(0.0, (min_x - unit.position.x) / dir.x))
	if dir.y > 0.0001:
		limit = minf(limit, maxf(0.0, (max_y - unit.position.y) / dir.y))
	elif dir.y < -0.0001:
		limit = minf(limit, maxf(0.0, (min_y - unit.position.y) / dir.y))
	var reach := 0.0
	for other in units:
		if other == null or other == unit or not other.alive:
			continue
		reach = unit.radius + other.radius
		limit = minf(limit, _slide_room(unit.position, dir, reach, other.position))
	return maxf(0.0, limit)


## How far a point can travel along dir before it comes within radius of centre.
## A body already touching, and a body behind the traveller, do not shorten the slide.
func _slide_room(start: Vector2, dir: Vector2, radius: float, centre: Vector2) -> float:
	var offset := centre - start
	var along := offset.dot(dir)
	var gap_sq := offset.length_squared()
	var radius_sq := radius * radius
	if gap_sq <= radius_sq:
		return 0.0 if along > 0.0 else INF
	var disc := along * along - (gap_sq - radius_sq)
	if disc <= 0.0 or along <= 0.0:
		return INF
	return maxf(0.0, along - sqrt(disc))


func _clamp_to_arena(point: Vector2, radius: float) -> Vector2:
	return Vector2(
		clampf(point.x, arena.position.x + radius, arena.end.x - radius),
		clampf(point.y, arena.position.y + radius, arena.end.y - radius)
	)


## The centre is inside the rect that keeps this body on the logical battlefield.
## Camera zoom and the window size are not part of this test.
func _body_inside(point: Vector2, radius: float) -> bool:
	var limit := maxf(radius, 0.0)
	return point.x >= arena.position.x + limit - 0.01 \
		and point.x <= arena.end.x - limit + 0.01 \
		and point.y >= arena.position.y + limit - 0.01 \
		and point.y <= arena.end.y - limit + 0.01


## A soldier who has not yet crossed into the arena keeps an outside position.
## The first step that lands inside marks them entered, and every later step stays in.
func _relocate(unit: BattleUnit, point: Vector2) -> void:
	if unit.root_bound or unit.impaled:
		return
	var before := unit.position
	if unit.bounds_entered:
		unit.position = _clamp_to_arena(point, unit.radius)
	else:
		unit.position = point
		if _body_inside(point, unit.radius):
			unit.bounds_entered = true
			unit.position = _clamp_to_arena(point, unit.radius)
	_shift_threat_cell(unit)
	_note_charge_stride(unit, before)


## Slides the anchor so entered soldiers' slots stay on the battlefield.
## A block that is wider than the arena is centred on that axis instead of
## crushed one soldier at a time. Soldiers still outside are not pulled in.
func _contain_group(group: FormationGroup) -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var any := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or not member.bounds_entered:
			continue
		var slot := group.slot_position(member.home_offset)
		var radius := member.radius
		low.x = minf(low.x, slot.x - radius)
		low.y = minf(low.y, slot.y - radius)
		high.x = maxf(high.x, slot.x + radius)
		high.y = maxf(high.y, slot.y + radius)
		any = true
	if not any:
		return
	var shift := Vector2.ZERO
	if high.x - low.x >= arena.size.x:
		shift.x = arena.get_center().x - (low.x + high.x) * 0.5
	elif low.x < arena.position.x:
		shift.x = arena.position.x - low.x
	elif high.x > arena.end.x:
		shift.x = arena.end.x - high.x
	if high.y - low.y >= arena.size.y:
		shift.y = arena.get_center().y - (low.y + high.y) * 0.5
	elif low.y < arena.position.y:
		shift.y = arena.position.y - low.y
	elif high.y > arena.end.y:
		shift.y = arena.end.y - high.y
	group.anchor += shift


static func _cell_of(point: Vector2, cell_size: float) -> Vector2i:
	return Vector2i(floori(point.x / cell_size), floori(point.y / cell_size))


## Deterministic direction for the rare case of two units on the exact same point.
static func _fallback_direction(seed_value: int) -> Vector2:
	return Vector2.from_angle(float(seed_value) * 2.399963)


func _update_groups(dt: float) -> void:
	for group in groups:
		if group.formation == null or group.member_ids.is_empty():
			continue
		var sample := _living_member(group)
		if sample == null:
			continue
		if _disciplined_holds(group):
			# No order and no living reinforcement assignment. Drop a dead
			# assignment instead of searching for another enemy.
			if group.objective_group_id >= 0:
				group.objective_group_id = -1
			_clear_strategic_lock(group)
			_contain_group(group)
			continue
		if _disciplined_attacking(group):
			var marked := _living_attack_target(group)
			# A dead or missing target is cleared before this runs. This only
			# catches an order that went stale during the same step.
			if marked == BattleUnit.NO_TARGET:
				clear_formation_order(group.id)
				_clear_strategic_lock(group)
				_contain_group(group)
				continue
			_aim_anchor_at_unit(group, marked)
		elif _disciplined_moving(group) or _disciplined_defending(group):
			# The destination stays on the order. This only names where to step.
			_aim_anchor_at_point(group, group.order.destination)
		else:
			# Every living soldier was ordered onto the same enemy. The anchor
			# follows that enemy instead of the autonomous search.
			var shared := _shared_attack_override(group)
			if shared != BattleUnit.NO_TARGET:
				_aim_anchor_at_unit(group, shared)
			else:
				_strategic_focus(group)
		if _group_member_evading(group):
			continue
		# A ranged formation keeps its distance as a group. Flexible's "anyone
		# within 180 of the anchor is a fight" and Disciplined front-contact both
		# treat weapon range as a melee, which would freeze archers the moment
		# they can shoot and stop them backing away. Those holds stay in force
		# for any group that still has a living melee soldier.
		if _living_are_ranged(group) and not _disciplined_moving(group) and not _disciplined_defending(group):
			var only_id := BattleUnit.NO_TARGET
			if _disciplined_attacking(group):
				only_id = group.strategic_unit_id
			_update_ranged_anchor(group, dt, only_id)
			_contain_group(group)
			continue
		if not group.strategic_active:
			_contain_group(group)
			continue
		var offset := group.strategic_point - group.anchor
		var distance := offset.length()
		var direction := offset / distance if distance > 0.0001 else group.facing
		var on_station := group.strategic_defend and objective != null and (distance <= objective.radius + DEFEND_STANDOFF or group.facing.dot(direction) <= 0.2)
		var marching := group.strategic_objective and _objective_for(sample.team)
		# One soldier reaching the enemy is not the formation arriving. The
		# anchor keeps the living target until it is itself in contact, so a
		# ranged line cannot freeze the pursuit by touching a single pursuer.
		# An objective march and a defend order still hold for their own reasons.
		var ordered_attack := _disciplined_attacking(group) and group.strategic_active
		var ordered_move := (_disciplined_moving(group) or _disciplined_defending(group)) and group.strategic_active
		var arrived := _anchor_reached(group, sample, distance)
		if ordered_move:
			arrived = distance <= ORDER_ARRIVE
		var keep_pursuit := not group.strategic_objective and not group.strategic_defend and not arrived
		# A named Attack target, or a Move point, is the only thing that may stop this anchor.
		var tactical_hold := false
		if not keep_pursuit and not ordered_attack and not ordered_move:
			if _uses_flexible(group) and group.objective_group_id < 0 and _flexible_group_holding(group):
				tactical_hold = true
			elif _front_in_contact(group) and (not marching or _objective_blocks_front(group)):
				tactical_hold = true
		if not on_station and not tactical_hold:
			var heading := 0.0
			if distance > ORDER_ARRIVE:
				heading = absf(group.facing.angle_to(direction))
				_turn_group(group, direction, _orientation_rate(group) * dt)
			var pace := 1.0
			if _rank_extent(group) > 140.0 and (heading > 0.2 or _member_outside_leash(group)):
				# A wide rank swings its outer slots forward as it turns. Stay slower
				# than the soldiers' walk home until those slots are caught up.
				pace = clampf(group.formation.cohesion, 0.2, 1.0) * 0.5
			elif _front_is_trailing(group):
				pace = clampf(group.formation.cohesion, 0.2, 1.0)
			# An objective march slows while a soldier is still out of their slot.
			if marching and _member_outside_leash(group):
				pace = minf(pace, 0.35)
			var speed := _slowest_speed(group) * group.formation.move_speed_scale * pace
			# A soldier already behind the slots slows the anchor so the slot can
			# be caught. Someone ahead of a trailing slot does not.
			if keep_pursuit and not ordered_attack and not ordered_move and (_front_in_contact(group) or _member_returning(group)):
				pace = minf(pace, clampf(group.formation.cohesion, 0.2, 1.0) * 0.5)
				speed = _slowest_speed(group) * group.formation.move_speed_scale * pace
			# A large turn keeps the anchor put. Stepping along the old facing
			# walks the block away from its destination and then back.
			# A facing that still points into the destination half keeps marching.
			# Arrival is the anchor's own contact distance, not a soldier's.
			if group.facing.dot(direction) > 0.0 and not arrived:
				var travel := speed * dt
				if ordered_move and travel >= distance:
					group.anchor = group.strategic_point
				elif ordered_move:
					var step := minf(travel, distance)
					var candidate := group.anchor + group.facing * step
					if candidate.distance_to(group.strategic_point) <= distance:
						group.anchor = candidate
				else:
					group.anchor += group.facing * travel
		_contain_group(group)


func _update_grouped_unit(unit: BattleUnit, dt: float) -> void:
	_advance_poison(unit, dt)
	_advance_status_stacks(unit, dt)
	_advance_charm(unit, dt)
	_advance_blind(unit, dt)
	_advance_testament(unit, dt)
	var origin := unit.position
	unit.cooldown_remaining = maxf(0.0, unit.cooldown_remaining - dt)
	_tick_charge_cooldown(unit, dt)
	unit.attack_motion_remaining = maxf(0.0, unit.attack_motion_remaining - dt)
	_finish_sand_throw_pose(unit)
	unit.blood_rain_cooldown = maxf(0.0, unit.blood_rain_cooldown - dt)
	unit.ritual_cooldown = maxf(0.0, unit.ritual_cooldown - dt)
	if _hold_for_testament(unit):
		return
	if unit.root_bound and unit.alive:
		unit.position = unit.root_anchor
	if unit.impaled and unit.alive:
		unit.position = unit.impale_anchor
		unit.attack_motion_remaining = 0.0
		return
	if unit.shove_active:
		_advance_shove(unit, dt)
		return
	_note_approach(unit)
	unit.stuck_time = 0.0
	unit.sidestep_remaining = 0.0
	_refresh_slime_slow(unit, dt)
	var panicking := _tick_flee(unit, dt) and not unit.ritual_holding
	var lost_target := false
	if panicking:
		unit.attack_motion_remaining = 0.0
		_cancel_melee_strikes(unit.id)
		_release_charge_run(unit)
		unit.cancel_invocation()
	else:
		lost_target = _lost_hostile_target(unit)
		_drop_invalid_target(unit)
		if unit.invoking or unit.channeling or unit.ritual_holding or _attack_motion_blocks(unit):
			return
	var flee := _evade_destination(unit)
	unit.evading = _has_evade
	if unit.evading:
		_move_toward(unit, flee, dt, 1.0, 1.0)
		return
	if panicking:
		_step_flee(unit, dt)
		return
	if _begin_invocation(unit):
		return
	var group := groups[unit.group_id]
	var formation := group.formation
	if formation == null:
		return
	var slot := group.slot_position(unit.home_offset)
	if unit.order_override != null:
		_update_overridden_member(unit, group, dt)
		return
	var flexible := _uses_flexible(group)
	# Flexible ignores the formation's engaging-rank limit. Disciplined does not.
	var may_chase := flexible or (unit.rank < formation.engage_ranks and formation.engage != FormationData.EngageMode.LOCAL)
	var target_id := BattleUnit.NO_TARGET
	var defending := false
	if _disciplined_holds(group):
		target_id = BattleUnit.NO_TARGET
	elif _disciplined_moving(group):
		target_id = BattleUnit.NO_TARGET
	elif _disciplined_defending(group):
		target_id = _defensive_assignment(unit, group)
	elif _disciplined_attacking(group):
		var marked := _living_attack_target(group)
		# Engaging ranks and every ranged soldier take the named enemy.
		# Ranks behind the formation's engage limit stay on their slots.
		if marked != BattleUnit.NO_TARGET and (_is_ranged(unit) or may_chase or formation.engage == FormationData.EngageMode.LOCAL):
			target_id = marked
		else:
			target_id = BattleUnit.NO_TARGET
	elif unit.team == BattleUnit.Team.FRIENDLY and _objective_for(unit.team):
		_refresh_objective_target(unit)
		target_id = unit.target_id
		defending = target_id != BattleUnit.OBJECTIVE_TARGET
	else:
		var ranged_choice := BattleUnit.NO_TARGET
		if _is_ranged(unit):
			ranged_choice = _ranged_weapon_choice(unit, lost_target)
		var personal := _personal_threat(unit, group)
		var proposal := BattleUnit.NO_TARGET
		var local_contact := false
		if ranged_choice != BattleUnit.NO_TARGET:
			# In-range choice, including a siege engine leaving a farther shot.
			# An empty result falls through to the lane search below.
			proposal = ranged_choice
			_empty_search_tick.erase(unit.id)
		# A legal target, and a search that already found nobody, is kept until
		# this soldier's reassessment slot. A dead target and a nearer threat
		# inside the threat radius still search on this tick. Ranged soldiers
		# have already taken a weapon-reach target above, when one exists.
		elif not _hold_grouped_target(unit, group, personal):
			if may_chase:
				proposal = _grouped_target(unit, group)
				if flexible and proposal == BattleUnit.NO_TARGET:
					proposal = _melee_target(unit)
					local_contact = proposal != BattleUnit.NO_TARGET
				elif not flexible and proposal == BattleUnit.NO_TARGET:
					# Support names a shared fight. It does not drop the slot leash.
					proposal = _support_target(unit, group)
			elif personal != BattleUnit.NO_TARGET:
				proposal = personal
			elif not flexible:
				proposal = _support_target(unit, group)
			if personal != BattleUnit.NO_TARGET and personal != proposal and (_significantly_closer(unit, personal, proposal) or _blocks_approach(unit, personal, proposal) or _outside_immediate(unit, group, proposal)):
				proposal = personal
				local_contact = false
			if _retain_target(unit, group, proposal, personal):
				proposal = unit.target_id
			if proposal == BattleUnit.NO_TARGET:
				_empty_search_tick[unit.id] = tick_count
			else:
				_empty_search_tick.erase(unit.id)
		else:
			proposal = unit.target_id
		target_id = proposal
		# A rear or local soldier may step out to an enemy who has reached them.
		# Joining someone else's fight stays on the leash.
		defending = local_contact or (not may_chase and personal != BattleUnit.NO_TARGET and target_id == personal)
	if target_id == BattleUnit.NO_TARGET:
		_retarget(unit, BattleUnit.NO_TARGET)
		unit.flexible_commit = false
		# A trailing slot is behind the chase. Walking back to it reverses a
		# soldier who is still with a living pursuit.
		if flexible and _pursuit_active(group) and not _slot_is_ahead(unit, group):
			unit.facing = group.facing
			return
		var home := slot - unit.position
		# After a flee, the slot can sit opposite the group's facing. Face the
		# step itself so the old flee direction does not play the walk backwards.
		if unit.flee_used and home.length_squared() > 0.01 and home.normalized().dot(group.facing) < 0.0:
			unit.facing = home.normalized()
			_move_toward(unit, slot, dt, formation.move_speed_scale, formation.cohesion)
			return
		_move_toward(unit, slot, dt, formation.move_speed_scale, formation.cohesion)
		unit.facing = group.facing
		return
	var previous_target := unit.target_id
	_retarget(unit, target_id)
	if flexible:
		if target_id != previous_target:
			unit.flexible_commit = false
		unit.flexible_commit = _flexible_fight(unit, group)
	var target_position := _hostile_position(target_id)
	var target_radius := _hostile_radius(target_id)
	var offset := target_position - unit.position
	var distance := offset.length()
	var direction := offset / distance if distance > 0.0001 else group.facing
	unit.facing = direction
	var edge_distance := distance - unit.radius - target_radius
	var hold := _hold_edge(unit)
	edge_distance = _arrive_at_hold(unit, direction, edge_distance, hold)
	if _is_ranged(unit):
		_update_ranged_soldier(unit, group, direction, edge_distance, dt)
		return
	_tick_charge_anticipation(unit, dt)
	_advance_charge_pace(unit, edge_distance)
	_maybe_start_charge(unit, target_id, target_position, edge_distance)
	if unit.charge_closing and edge_distance <= 0.0:
		return
	if not unit.charge_closing:
		edge_distance = _claim_designated_hold(unit, direction, edge_distance, hold, dt)
	if edge_distance <= hold and not unit.charge_closing:
		_ease_out_to_weapon_reach(unit, direction, edge_distance, hold, dt)
		_commit_melee(unit, target_id, target_position, edge_distance)
		return
	if _commit_melee(unit, target_id, target_position, edge_distance):
		return
	if edge_distance > _attack_reach(unit) and _opportunistic_melee(unit) and not _attack_pursuit_keeps_moving(unit):
		return
	var ride_limit := 0.0 if unit.charge_closing else hold
	var desired := unit.position + direction * maxf(0.0, edge_distance - ride_limit)
	if not unit.charge_closing:
		desired = _melee_attack_destination(unit, target_id, direction, hold)
	# A committed Flexible soldier may cross the old per-slot radius to reach
	# the formation's fight. A Disciplined soldier may take one spacing step
	# past the leash when that is enough to reach the assigned target.
	if not defending and not unit.flexible_commit:
		var leash := _slot_leash(unit, group)
		var from_slot := desired - slot
		var limit := leash
		if not flexible and from_slot.length() <= leash + formation.front_spacing:
			limit = leash + formation.front_spacing
		if from_slot.length() > limit:
			desired = slot + from_slot.limit_length(limit)
	_move_melee_attack(unit, desired, dt, formation.move_speed_scale, target_id)


## An override replaces the formation order for this soldier only. The group's
## anchor and the other soldiers are left on the formation order. While the
## override lasts, this body is not pulled back to its slot.
func _update_overridden_member(unit: BattleUnit, group: FormationGroup, dt: float) -> void:
	var order := unit.order_override
	if order == null:
		return
	unit.flexible_commit = false
	var speed_scale := 1.0
	if group != null and group.formation != null:
		speed_scale = group.formation.move_speed_scale
	if order.kind == BattleOrder.Kind.NONE:
		_retarget(unit, BattleUnit.NO_TARGET)
		return
	if order.kind == BattleOrder.Kind.MOVE:
		_retarget(unit, BattleUnit.NO_TARGET)
		_step_to_point(unit, order.destination, dt, speed_scale)
		return
	if order.kind == BattleOrder.Kind.ATTACK:
		var marked := _ordered_hostile(unit, order.target_id)
		if marked == BattleUnit.NO_TARGET:
			if _attack_order_target_gone(order.target_id):
				clear_unit_order(unit.id)
			_retarget(unit, BattleUnit.NO_TARGET)
			return
		_press_free_target(unit, group, marked, dt, speed_scale)
		return
	if order.kind != BattleOrder.Kind.DEFEND:
		return
	if unit.position.distance_to(order.destination) > ORDER_ARRIVE:
		_retarget(unit, BattleUnit.NO_TARGET)
		_step_to_point(unit, order.destination, dt, speed_scale)
		return
	var chosen := unit.target_id if _zone_hostile(unit, unit.target_id, order.destination) else _nearest_zone_enemy(unit, order.destination)
	if chosen == BattleUnit.NO_TARGET:
		_retarget(unit, BattleUnit.NO_TARGET)
		_step_to_point(unit, order.destination, dt, speed_scale)
		return
	_press_free_target(unit, group, chosen, dt, speed_scale)


func _ordered_hostile(unit: BattleUnit, target_id: int) -> int:
	if target_id < 0 or target_id >= units.size():
		return BattleUnit.NO_TARGET
	var other := units[target_id]
	if other.alive and other.team != unit.team:
		return other.id
	return BattleUnit.NO_TARGET


func _zone_hostile(unit: BattleUnit, target_id: int, origin: Vector2) -> bool:
	if _ordered_hostile(unit, target_id) == BattleUnit.NO_TARGET:
		return false
	return units[target_id].position.distance_to(origin) <= DEFEND_ZONE


func _nearest_zone_enemy(unit: BattleUnit, origin: Vector2) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_dist := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var dist := other.position.distance_to(origin)
		if dist > DEFEND_ZONE:
			continue
		var nearer := best_id == BattleUnit.NO_TARGET or dist < best_dist - 0.001
		var tied := absf(dist - best_dist) <= 0.001 and other.id < best_id
		if nearer or tied:
			best_dist = dist
			best_id = other.id
	return best_id


func _step_to_point(unit: BattleUnit, point: Vector2, dt: float, speed_scale: float) -> void:
	var offset := point - unit.position
	var distance := offset.length()
	if distance <= ORDER_ARRIVE:
		return
	unit.facing = offset / distance
	_move_toward(unit, point, dt, speed_scale, 1.0)


## The same strike and shot path as a formation soldier, without the slot leash.
func _press_free_target(unit: BattleUnit, group: FormationGroup, target_id: int, dt: float, speed_scale: float) -> void:
	_retarget(unit, target_id)
	var target_position := _hostile_position(target_id)
	var target_radius := _hostile_radius(target_id)
	var offset := target_position - unit.position
	var distance := offset.length()
	var fallback := unit.facing if group == null else group.facing
	var direction := offset / distance if distance > 0.0001 else fallback
	unit.facing = direction
	var edge_distance := distance - unit.radius - target_radius
	var hold := _hold_edge(unit)
	edge_distance = _arrive_at_hold(unit, direction, edge_distance, hold)
	if _is_ranged(unit):
		_update_ranged_soldier(unit, null, direction, edge_distance, dt)
		return
	_tick_charge_anticipation(unit, dt)
	_advance_charge_pace(unit, edge_distance)
	_maybe_start_charge(unit, target_id, target_position, edge_distance)
	if unit.charge_closing and edge_distance <= 0.0:
		return
	if not unit.charge_closing:
		edge_distance = _claim_designated_hold(unit, direction, edge_distance, hold, dt)
	if edge_distance <= hold and not unit.charge_closing:
		_ease_out_to_weapon_reach(unit, direction, edge_distance, hold, dt)
		_commit_melee(unit, target_id, target_position, edge_distance)
		return
	if _commit_melee(unit, target_id, target_position, edge_distance):
		return
	if edge_distance > _attack_reach(unit) and _opportunistic_melee(unit) and not _attack_pursuit_keeps_moving(unit):
		return
	var ride_limit := 0.0 if unit.charge_closing else hold
	var desired := unit.position + direction * maxf(0.0, edge_distance - ride_limit)
	if not unit.charge_closing:
		desired = _melee_attack_destination(unit, target_id, direction, hold)
	_move_melee_attack(unit, desired, dt, speed_scale, target_id)


func _travel_speed(unit: BattleUnit) -> float:
	var speed := unit.move_speed
	if unit.charge_hold > 0.0:
		return 0.0
	if unit.charge_trot_left > 0.0:
		speed = unit.move_speed
	elif (unit.charge_moving or unit.charge_closing) and unit.charge_pace > 0.0:
		speed = unit.charge_pace
	# A sludge patch keeps its own slow. A Slimebug ribbon slows by a fifth.
	# Standing in both pays the stronger one once. They do not multiply.
	var ground := 1.0
	if unit.slime_slow_remaining > 0.0:
		ground = SLIME_SLOW_SCALE
	var ribbon := _ribbon_scale(unit)
	if ribbon < ground:
		ground = ribbon
	speed *= ground
	return speed * (1.0 - unit.status_slow())


## The ribbon under one living Slimebug, or null when that soldier has none.
func slime_ribbon(unit_id: int):
	return slime_trails.get(unit_id, null)


func _advance_slime_trails() -> void:
	var keep: Dictionary = {}
	for unit in units:
		if not unit.alive or unit.data == null or unit.data.id != SLIMEBUG_ID:
			continue
		var existing = slime_trails.get(unit.id, null)
		if unit.flee_remaining > 0.0:
			var moved := unit.position.distance_to(unit.travel_origin) > 0.35
			if existing == null and not moved:
				continue
			var trail = _slime_trail_for(unit)
			trail.follow(unit.position, TICK_SECONDS, moved)
			keep[unit.id] = true
		elif existing != null and is_instance_valid(existing):
			existing.age(TICK_SECONDS)
			if existing.station_count() == 0 and existing.bubble_count() == 0:
				_release_slime_trail(unit.id)
			else:
				keep[unit.id] = true
	var stale: Array = slime_trails.keys()
	for unit_id in stale:
		if not keep.has(unit_id):
			_release_slime_trail(unit_id)


func _slime_trail_for(unit: BattleUnit):
	var existing = slime_trails.get(unit.id, null)
	if existing != null and is_instance_valid(existing):
		existing.owner_team = unit.team
		return existing
	var trail = _SlimeTrail.new()
	trail.owner_team = unit.team
	slime_trails[unit.id] = trail
	return trail


func _release_slime_trail(unit_id: int) -> void:
	if not slime_trails.has(unit_id):
		return
	var trail = slime_trails[unit_id]
	slime_trails.erase(unit_id)
	if trail != null and is_instance_valid(trail):
		trail.clear()
		trail.queue_free()


## 1 off every ribbon, including a trail this soldier's own team laid.
## 0.8 when an enemy ribbon covers the point. Several ribbons do not stack.
func _ribbon_scale(unit: BattleUnit) -> float:
	if slime_trails.is_empty():
		return 1.0
	var scale := 1.0
	for unit_id in slime_trails:
		var trail = slime_trails[unit_id]
		if trail == null or not is_instance_valid(trail):
			continue
		scale = minf(scale, trail.travel_scale(unit.team, unit.position))
	return scale


func _refresh_slime_slow(unit: BattleUnit, dt: float) -> void:
	var inside := false
	for effect in effects:
		if effect.type != EnvironmentalEffect.Type.SLIME or not effect.active or effect.owner_team == unit.team:
			continue
		if effect.covers(unit.position):
			inside = true
			break
	if inside:
		unit.slime_slow_remaining = SLIME_SLOW_LINGER
	else:
		unit.slime_slow_remaining = maxf(0.0, unit.slime_slow_remaining - dt)


## Starts the once-per-combat panic and counts its timer. True while this tick is spent fleeing.
## The tick that spends the last of the timer returns false, so combat AI runs immediately.
func _tick_flee(unit: BattleUnit, dt: float) -> bool:
	if unit.flee_panic_remaining > 0.0:
		unit.flee_panic_remaining = maxf(0.0, unit.flee_panic_remaining - dt)
	if unit.data != null and unit.data.id == SLIMEBUG_ID and not unit.flee_used and unit.health > 0 and float(unit.health) <= float(unit.max_health) * SLIME_FLEE_HEALTH_RATIO:
		unit.flee_used = true
		unit.flee_remaining = SLIME_FLEE_SECONDS
		unit.flee_panic_remaining = SLIME_PANIC_SECONDS
		unit.slime_travel = 0.0
	if unit.flee_remaining <= 0.0001:
		unit.flee_remaining = 0.0
		return false
	unit.flee_remaining = maxf(0.0, unit.flee_remaining - dt)
	if unit.flee_remaining <= 0.0001:
		_end_flee(unit)
		return false
	_retarget(unit, BattleUnit.NO_TARGET)
	return true


## Drops the flee so the same tick can choose a target again. The one-shot flag stays set.
func _end_flee(unit: BattleUnit) -> void:
	unit.flee_remaining = 0.0
	unit.flee_panic_remaining = 0.0
	_retarget(unit, BattleUnit.NO_TARGET)
	unit.flexible_commit = false


func _step_flee(unit: BattleUnit, dt: float) -> void:
	if ScumbucketHop.applies(unit):
		unit.clear_hop()
	var before := unit.position
	var destination := _flee_destination(unit)
	_move_toward(unit, destination, dt, 1.0, 1.0)
	var step := unit.position - before
	if step.length_squared() > 0.0001:
		unit.facing = step.normalized()
		return
	var delta := destination - unit.position
	if delta.length_squared() > 0.01:
		unit.facing = delta.normalized()


## Away from nearby enemies, weighted so the closest threat counts most.
## A cancelled sum falls back to the nearest enemy, then off the field edge.
func _flee_pressure(unit: BattleUnit) -> Vector2:
	var pressure := Vector2.ZERO
	var nearest := Vector2.ZERO
	var nearest_distance := INF
	var found := false
	for other in units:
		if other == unit or not other.alive or other.team == unit.team:
			continue
		found = true
		var away := unit.position - other.position
		var distance := away.length()
		if distance < 1.0:
			away = Vector2.from_angle(float(unit.id) * 0.7)
			distance = 1.0
		away = away / distance
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = away
		if distance <= 320.0:
			pressure += away / maxf(distance, 24.0)
	if pressure.length_squared() > 0.0001:
		return pressure.normalized()
	if found and nearest.length_squared() > 0.0001:
		return nearest
	return Vector2.LEFT if unit.team == BattleUnit.Team.FRIENDLY else Vector2.RIGHT


func _flee_destination(unit: BattleUnit) -> Vector2:
	var direction := _flee_pressure(unit)
	var reach := maxf(unit.move_speed * SLIME_FLEE_SECONDS, 48.0)
	var goal := _clamp_to_arena(unit.position + direction * reach, unit.radius)
	if goal.distance_to(unit.position) >= 4.0:
		return goal
	var side := direction.orthogonal()
	var left := _clamp_to_arena(unit.position + side * reach, unit.radius)
	var right := _clamp_to_arena(unit.position - side * reach, unit.radius)
	return left if left.distance_to(unit.position) >= right.distance_to(unit.position) else right


## Kept so the old distance-spaced patches can still be built by hand.
## Living Slimebugs no longer call this. Their ribbon is `_advance_slime_trails`.
func _lay_slime(unit: BattleUnit, origin: Vector2) -> void:
	if unit.data == null or unit.data.id != SLIMEBUG_ID:
		return
	var travelled := origin.distance_to(unit.position)
	if travelled <= 0.01:
		return
	var direction := (unit.position - origin) / travelled
	unit.slime_travel += travelled
	while unit.slime_travel >= SLIME_PATCH_INTERVAL:
		var beyond := unit.slime_travel - SLIME_PATCH_INTERVAL
		_add_slime_patch(unit.position - direction * beyond, unit.team)
		unit.slime_travel = beyond


func _add_slime_patch(at: Vector2, owner_team: BattleUnit.Team) -> void:
	add_slime_patch(at, owner_team)


func _move_toward(unit: BattleUnit, destination: Vector2, dt: float, speed_scale: float, pace: float) -> void:
	if ScumbucketHop.applies(unit) and unit.alive and unit.flee_remaining <= 0.0:
		_move_scumbucket(unit, destination, dt, speed_scale, pace)
		return
	var delta := destination - unit.position
	var distance := delta.length()
	if distance <= 0.01:
		return
	var step := minf(_travel_speed(unit) * maxf(speed_scale, 0.0) * clampf(pace, 0.0, 1.0) * dt, distance)
	var heading := delta / distance
	var straight := heading * step
	if _gallop_active(unit):
		straight = _ride_charge(unit, heading, step)
	else:
		straight = _mount_trot_step(unit, _steer_past_friendly(unit, destination, straight))
	_relocate(unit, unit.position + straight)
	unit.move_step_requested = step


## Walks toward the destination. A friendly body on that whole route keeps one
## side and a waypoint on the outside of the blockage until the straight route
## is open again. Formation mates are left to their own spacing.
func _steer_past_friendly(unit: BattleUnit, destination: Vector2, step_vec: Vector2) -> Vector2:
	var length := step_vec.length()
	if length <= 0.001:
		return step_vec
	var blocker := _committed_blocker(unit, destination)
	if blocker == null:
		if unit.steer_side != 0:
			unit.steer_calm = 0.35
		_clear_steer(unit)
		return _smooth_step(unit, _slide_past_bodies(unit, step_vec, null))
	if unit.steer_side == 0 and unit.steer_calm > 0.0 and not _hard_block(unit, destination, blocker):
		unit.steer_calm = maxf(0.0, unit.steer_calm - TICK_SECONDS)
		return _smooth_step(unit, _slide_past_bodies(unit, step_vec, null))
	unit.steer_calm = 0.0
	if unit.steer_side == 0 and unit.steer_blocker_id == blocker.id and unit.steer_bias != 0:
		unit.steer_side = unit.steer_bias
	elif unit.steer_blocker_id != blocker.id or unit.steer_side == 0:
		_commit_steer_side(unit, blocker, destination)
	elif _blocker_turned(unit, blocker):
		unit.steer_turn_time += TICK_SECONDS
		if unit.steer_turn_time >= 0.25:
			unit.steer_bias = 0
			unit.steer_turn_time = 0.0
			_commit_steer_side(unit, blocker, destination)
	else:
		unit.steer_turn_time = 0.0
	var bearing := _steer_bearing(unit, blocker, destination)
	var remaining := unit.position.distance_to(destination)
	var closing := unit.leader_id != BattleUnit.NO_TARGET and unit.steer_anchor.x > 0.0 and remaining < unit.steer_anchor.x - 0.05
	if unit.steer_gap < 0.0 or bearing < unit.steer_gap - 0.002 or closing:
		unit.steer_stall = 0.0
		unit.steer_gap = bearing
	else:
		unit.steer_stall += TICK_SECONDS
	if unit.leader_id != BattleUnit.NO_TARGET:
		unit.steer_anchor = Vector2(remaining, 0.0)
	if unit.steer_stall >= STEER_STALL_LIMIT and not unit.steer_flipped:
		unit.steer_side = -unit.steer_side
		unit.steer_bias = unit.steer_side
		unit.steer_flipped = true
		unit.steer_stall = 0.0
		unit.steer_gap = -1.0
		unit.steer_anchor = Vector2.ZERO
	var centre := blocker.position
	if blocker.travel.length_squared() > 0.25:
		centre += _predict_offset(unit, blocker, destination).limit_length(12.0)
	var fresh := _detour_waypoint(unit, blocker, unit.steer_side, centre)
	if blocker.travel.length_squared() > 0.25 or (unit.leader_id != BattleUnit.NO_TARGET and blocker.radius <= unit.radius):
		fresh = _held_waypoint(unit, blocker, unit.steer_side, destination)
	var toward := fresh - unit.position
	if toward.length_squared() < 0.0001:
		var radial := unit.position - blocker.position
		if radial.length_squared() < 0.0001:
			radial = Vector2.RIGHT
		toward = radial.normalized().orthogonal() * float(unit.steer_side)
	return _smooth_step(unit, _slide_past_bodies(unit, toward.limit_length(length), blocker))


func _commit_steer_side(unit: BattleUnit, blocker: BattleUnit, destination: Vector2) -> void:
	var same_blocker := unit.steer_blocker_id == blocker.id
	unit.steer_blocker_id = blocker.id
	unit.steer_side = _steer_side_choice(unit, blocker, destination)
	unit.steer_bias = unit.steer_side
	if not same_blocker or unit.steer_flipped == false and unit.steer_stall <= 0.0:
		unit.steer_flipped = false
		unit.steer_stall = 0.0
		unit.steer_gap = -1.0
	unit.steer_anchor = Vector2.ZERO
	unit.steer_seen = blocker.travel


func _hard_block(unit: BattleUnit, destination: Vector2, other: BattleUnit) -> bool:
	var body := unit.radius + other.radius + STEER_SKIN
	return _segment_hits(unit.position, destination, other.position, body)


func _blocker_turned(unit: BattleUnit, blocker: BattleUnit) -> bool:
	if unit.steer_seen.length_squared() < 0.04 or blocker.travel.length_squared() < 0.04:
		return false
	return unit.steer_seen.normalized().dot(blocker.travel.normalized()) < STEER_TURN_DOT


## Where a moving friend will be when the follower can draw alongside.
## A teleport-sized jump is ignored. A standing friend stays where they are.
func _predict_offset(unit: BattleUnit, other: BattleUnit, destination: Vector2) -> Vector2:
	var step := other.travel.limit_length(8.0)
	if step.length_squared() < 0.04:
		return Vector2.ZERO
	var velocity := step / TICK_SECONDS
	var speed := maxf(_travel_speed(unit), 1.0)
	var gap := maxf(unit.position.distance_to(other.position) - unit.radius - other.radius, 0.0)
	var desired := destination - unit.position
	var desired_dir := desired.normalized() if desired.length_squared() > 0.01 else velocity.normalized()
	var closing := speed - velocity.dot(desired_dir)
	var horizon := STEER_PREDICT
	if closing > 8.0:
		horizon = minf(STEER_PREDICT, gap / closing)
	return velocity * maxf(horizon, 0.0)


func _smooth_step(unit: BattleUnit, desired: Vector2) -> Vector2:
	var length := desired.length()
	if length <= 0.001:
		return desired
	if unit.steer_heading.length_squared() < 0.0001:
		unit.steer_heading = desired
		return desired
	var blended := unit.steer_heading.normalized().lerp(desired / length, 0.62)
	if blended.length_squared() < 0.0001:
		blended = desired
	blended = blended.normalized() * length
	unit.steer_heading = blended
	return blended


func _clear_steer(unit: BattleUnit) -> void:
	unit.steer_side = 0
	unit.steer_stall = 0.0
	unit.steer_gap = -1.0
	unit.steer_anchor = Vector2.ZERO


## The blocker already being walked around, while it still cuts the route.
## Otherwise the nearest friendly body on the segment to the destination.
func _committed_blocker(unit: BattleUnit, destination: Vector2) -> BattleUnit:
	if unit.steer_blocker_id >= 0 and unit.steer_blocker_id < units.size():
		var current: BattleUnit = units[unit.steer_blocker_id]
		if _steer_candidate(unit, current) and _detour_unfinished(unit, unit.position, destination, current):
			return current
	return _route_blocker(unit, unit.position, destination)


func _route_blocker(unit: BattleUnit, start: Vector2, finish: Vector2) -> BattleUnit:
	var best: BattleUnit = null
	var best_along := INF
	var delta := finish - start
	var span := delta.length()
	for other in units:
		if not _steer_candidate(unit, other):
			continue
		if not _route_blocked(unit, start, finish, other):
			continue
		var along := 0.0
		if span > 0.001:
			along = clampf((other.position - start).dot(delta) / (span * span), 0.0, 1.0) * span
		if along < best_along:
			best_along = along
			best = other
	return best


func _steer_candidate(unit: BattleUnit, other: BattleUnit) -> bool:
	if other == null or not other.alive or other.id == unit.id:
		return false
	if unit.group_id != BattleUnit.NO_GROUP and other.group_id == unit.group_id:
		return false
	if other.team == unit.team:
		return true
	return unit.melee_pursuit_id != BattleUnit.NO_TARGET and other.id != unit.melee_pursuit_id


## True while the committed blocker still owns the route. A body starts the arc;
## the arc continues until the walk also clears that unit's personal space.
## Arriving beside the destination is allowed through the last few pixels.
func _detour_unfinished(unit: BattleUnit, start: Vector2, finish: Vector2, other: BattleUnit) -> bool:
	var padding := PERSONAL_SPACE if other.radius > unit.radius else STEER_SKIN
	var personal := unit.radius + other.radius + padding
	var body := unit.radius + other.radius + STEER_SKIN
	var delta := finish - start
	var length_sq := delta.length_squared()
	var closest := start
	var ahead := other.position + _predict_offset(unit, other, finish)
	if ahead.distance_squared_to(other.position) > 0.25 and _segment_hits(start, finish, ahead, body):
		var ahead_along := clampf((ahead - start).dot(delta) / maxf(length_sq, 0.0001), 0.0, 1.0)
		if ahead_along > 0.02:
			return true
	if length_sq > 0.0001:
		var along := clampf((other.position - start).dot(delta) / length_sq, 0.0, 1.0)
		closest = start + delta * along
		if along <= 0.02 and start.distance_to(other.position) >= body:
			return false
	var gap := closest.distance_to(other.position)
	if unit.leader_id == BattleUnit.NO_TARGET and other.travel.length_squared() > 0.25 and gap >= body:
		return false
	if gap >= personal:
		return false
	if gap >= body and closest.distance_to(finish) <= SLAVE_FOLLOW_DEAD_ZONE + 4.0:
		return false
	return true


## A friendly body on the segment blocks it. Spacing around that body is handled
## by the detour waypoint, so a mere personal-space graze does not start an arc.
func _route_blocked(unit: BattleUnit, start: Vector2, finish: Vector2, other: BattleUnit) -> bool:
	var body := unit.radius + other.radius + STEER_SKIN
	var delta := finish - start
	var length_sq := delta.length_squared()
	var closest := start
	if length_sq > 0.0001:
		var along := clampf((other.position - start).dot(delta) / length_sq, 0.0, 1.0)
		closest = start + delta * along
	return closest.distance_to(other.position) < body


## Smaller absolute bearing is closer to lining up with the destination.
func _steer_bearing(unit: BattleUnit, blocker: BattleUnit, destination: Vector2) -> float:
	var from_blocker := unit.position - blocker.position
	var to_dest := destination - blocker.position
	if from_blocker.length_squared() < 0.0001 or to_dest.length_squared() < 0.0001:
		return 0.0
	return absf(from_blocker.angle_to(to_dest))


func _steer_side_choice(unit: BattleUnit, blocker: BattleUnit, destination: Vector2) -> int:
	var centre := blocker.position + _predict_offset(unit, blocker, destination)
	var left := _detour_waypoint(unit, blocker, 1, centre)
	var right := _detour_waypoint(unit, blocker, -1, centre)
	if unit.leader_id != BattleUnit.NO_TARGET:
		left = _route_point(unit, blocker, 1, centre, destination)
		right = _route_point(unit, blocker, -1, centre, destination)
	var left_score := left.distance_squared_to(destination)
	var right_score := right.distance_squared_to(destination)
	if _route_blocker(unit, unit.position, left) != null:
		left_score += 1000000.0
	if _route_blocker(unit, unit.position, right) != null:
		right_score += 1000000.0
	var chosen := -1 if right_score < left_score else 1
	var bias_open := unit.steer_bias == 1 and left_score < 1000000.0 or unit.steer_bias == -1 and right_score < 1000000.0
	if unit.leader_id != BattleUnit.NO_TARGET and unit.steer_bias != 0 and bias_open:
		return unit.steer_bias
	if unit.steer_bias != 0 and absf(left_score - right_score) <= maxf(left_score, right_score) * 0.25:
		return unit.steer_bias
	return chosen


## A moving friend, or a neighbour no bigger than the follower, is steered by a
## point on the near side of the slot. A larger body at rest keeps the tangent,
## which is what carries a Slave around the Scumqueen.
func _route_point(unit: BattleUnit, blocker: BattleUnit, side: int, centre: Vector2, destination: Vector2) -> Vector2:
	if blocker.travel.length_squared() > 0.25 or (unit.leader_id != BattleUnit.NO_TARGET and blocker.radius <= unit.radius):
		return _held_waypoint(unit, blocker, side, destination)
	return _detour_waypoint(unit, blocker, side, centre)


## A short lead follows a moving friend without rebuilding the tangent every tick.
func _held_waypoint(unit: BattleUnit, blocker: BattleUnit, side: int, destination: Vector2) -> Vector2:
	var padding := PERSONAL_SPACE if blocker.radius > unit.radius else STEER_SKIN
	var clear := unit.radius + blocker.radius + padding
	var lead := _predict_offset(unit, blocker, destination).limit_length(12.0)
	var basis := blocker.position + lead
	var to_slot := destination - blocker.position
	if to_slot.length_squared() < 0.01:
		to_slot = -blocker.travel if blocker.travel.length_squared() > 0.01 else Vector2.LEFT
	to_slot = to_slot.normalized()
	var flank := to_slot.orthogonal() * float(side)
	var aim := (to_slot * 1.15 + flank).normalized()
	var point := basis + aim * (clear + 1.0)
	if point.distance_to(blocker.position) < clear:
		var away := point - blocker.position
		if away.length_squared() < 0.0001:
			away = flank
		point = blocker.position + away.normalized() * (clear + 1.0)
	return point


func _segment_hits(start: Vector2, finish: Vector2, centre: Vector2, radius: float) -> bool:
	var delta := finish - start
	var length_sq := delta.length_squared()
	var closest := start
	if length_sq > 0.0001:
		var along := clampf((centre - start).dot(delta) / length_sq, 0.0, 1.0)
		closest = start + delta * along
	return closest.distance_to(centre) < radius


## Tangent point on this side of the predicted centre, pushed outside any friend standing there.
func _detour_waypoint(unit: BattleUnit, blocker: BattleUnit, side: int, centre: Vector2) -> Vector2:
	var offset := unit.position - centre
	var dist := offset.length()
	var padding := PERSONAL_SPACE if blocker.radius > unit.radius else STEER_SKIN
	var clear := unit.radius + blocker.radius + padding
	var radial := offset / dist if dist > 0.01 else Vector2.RIGHT
	var tangent := radial.orthogonal() * float(side)
	var point := centre
	if dist <= clear + 0.5:
		point = centre + (radial + tangent).normalized() * (clear + 1.0)
	else:
		var scale := clampf(clear / dist, 0.0, 1.0)
		var lateral := sqrt(maxf(0.0, 1.0 - scale * scale))
		point = centre + radial * (clear * scale) + tangent * (clear * lateral)
	for _pass in 3:
		if point.distance_to(centre) < clear:
			var away := point - centre
			if away.length_squared() < 0.0001:
				away = tangent
			point = centre + away.normalized() * (clear + 1.0)
		for other in units:
			if not _steer_candidate(unit, other) or other.id == blocker.id:
				continue
			var other_clear := unit.radius + other.radius + PERSONAL_SPACE
			if point.distance_to(other.position) >= other_clear:
				continue
			var outward := other.position - blocker.position
			if outward.length_squared() < 0.0001:
				outward = tangent
			point = other.position + outward.normalized() * (other_clear + 1.0)
	return point


## Drops the part of a step that would enter a friendly body, and keeps the slide.
func _slide_past_bodies(unit: BattleUnit, step: Vector2, primary: BattleUnit) -> Vector2:
	var length := step.length()
	if length <= 0.001:
		return step
	var result := step
	for _pass in 2:
		for other in units:
			if not _steer_candidate(unit, other):
				continue
			var clear := unit.radius + other.radius + STEER_SKIN
			var next := unit.position + result
			if next.distance_to(other.position) >= clear:
				continue
			var radial := unit.position - other.position
			if radial.length_squared() < 0.0001:
				radial = Vector2.RIGHT if primary == null else unit.position - primary.position
			if radial.length_squared() < 0.0001:
				radial = Vector2.RIGHT
			radial = radial.normalized()
			var tangent := radial.orthogonal()
			if unit.steer_side != 0:
				tangent *= float(unit.steer_side)
			elif result.dot(tangent) < 0.0:
				tangent = -tangent
			result = tangent * length
	return result


## Scumbucket walks in hops. Grounded frames stay put. The airborne window
## carries the whole cycle's travel, still clamped to the destination and the arena.
func _move_scumbucket(unit: BattleUnit, destination: Vector2, dt: float, speed_scale: float, pace: float) -> void:
	var delta := destination - unit.position
	var distance := delta.length()
	if distance <= 0.01:
		unit.clear_hop()
		return
	var rate := _travel_speed(unit) * maxf(speed_scale, 0.0) * clampf(pace, 0.0, 1.0)
	if rate <= 0.01:
		unit.clear_hop()
		return
	if not unit.hop_active():
		unit.hop_elapsed = 0.0
	var air_rate := ScumbucketHop.air_speed(rate)
	var left := dt
	var moved := 0.0
	var guard := 0
	while left > 0.0000001 and guard < 8 and distance > 0.01:
		guard += 1
		var end := ScumbucketHop.phase_end(unit.hop_elapsed)
		var span := end - unit.hop_elapsed
		if span <= 0.0000001:
			unit.hop_elapsed = 0.0
			continue
		var slice := minf(left, span)
		if ScumbucketHop.in_air(unit.hop_elapsed):
			var step := minf(air_rate * slice, distance)
			var before := unit.position
			_relocate(unit, unit.position + delta / distance * step)
			moved += before.distance_to(unit.position)
			delta = destination - unit.position
			distance = delta.length()
		if slice >= span - 0.0000001:
			unit.hop_elapsed = end
		else:
			unit.hop_elapsed += slice
		left -= slice
		if unit.hop_elapsed >= ScumbucketHop.cycle_seconds() - 0.0000001:
			unit.hop_elapsed = 0.0
	if distance <= 0.01:
		unit.clear_hop()
	unit.move_step_requested = moved


func _slot_leash(unit: BattleUnit, group: FormationGroup) -> float:
	return unit.radius + _contact_range(unit) + float(unit.rank) * group.formation.depth_spacing


## Every living member shoots. An empty group is not a ranged group.
func _living_are_ranged(group: FormationGroup) -> bool:
	var any := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive:
			continue
		if not _is_ranged(member):
			return false
		any = true
	return any


func _group_preferred_distance(group: FormationGroup) -> float:
	var preferred := 0.0
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive:
			preferred = maxf(preferred, _hold_edge(member))
	return preferred


## Closest edge from a living member to a living hostile. INF when nobody is hostile.
func _closest_hostile_edge(group: FormationGroup) -> float:
	var best := INF
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null:
			continue
		for other in units:
			if not other.alive or other.team == member.team:
				continue
			var edge := member.position.distance_to(other.position) - member.radius - other.radius
			best = minf(best, edge)
	return best


## Face the strategic target, approach until the front is at the preferred
## distance, and step straight back along that facing when an enemy is closer.
## One archer stepping back does not hold the anchor; the whole block moves.
func _update_ranged_anchor(group: FormationGroup, dt: float, only_id: int = BattleUnit.NO_TARGET) -> void:
	var separation := _closest_hostile_edge(group)
	var threat_point := _nearest_hostile_point(group)
	if only_id >= 0 and only_id < units.size() and units[only_id].alive:
		separation = _edge_to_unit(group, units[only_id])
		threat_point = units[only_id].position
	var preferred := _group_preferred_distance(group)
	var offset := group.strategic_point - group.anchor
	var distance := offset.length()
	var toward := offset / distance if distance > 0.0001 else group.facing
	var on_station := group.strategic_defend and objective != null and (distance <= objective.radius + DEFEND_STANDOFF or group.facing.dot(toward) <= 0.2)
	var speed := _slowest_speed(group) * group.formation.move_speed_scale
	var retreating := separation < preferred - RANGED_HOLD_BAND
	if retreating and (_soldier_on_wall(group) or _member_outside_leash(group)):
		# A body on the wall cannot retreat further. A slot the soldier has not
		# reached must not keep moving: that swing is what walked the anchor
		# back into the field and then out again.
		return
	if group.strategic_active and distance > 8.0:
		_turn_group(group, toward, _orientation_rate(group) * dt)
	if retreating:
		var threat := threat_point
		var away := group.anchor - threat
		if away.length_squared() < 0.0001:
			away = -group.facing
		else:
			away = away.normalized()
		var step := _retreat_step(group, away * speed * dt)
		if step.length_squared() > 0.0001:
			group.anchor += step
		return
	# A siege engine holds once it can already fire, and closes only to weapon
	# reach. An objective march and a protect order keep the preferred-distance
	# rule. Other ranged blocks are unchanged.
	var stopping := preferred
	var hold_limit := preferred + RANGED_HOLD_BAND
	var siege_reach := _living_siege_reach(group)
	if siege_reach >= 0.0 and not group.strategic_objective and not group.strategic_defend:
		stopping = siege_reach
		hold_limit = siege_reach
	if on_station or not group.strategic_active or separation <= hold_limit:
		return
	if _approach_stays_on_wall(group):
		# Facing can sit parallel to a wall the line is already touching.
		# Stepping along that facing never closes on the enemy.
		return
	if group.facing.dot(toward) <= 0.0:
		return
	var step := speed * dt
	if separation < INF:
		step = minf(step, maxf(0.0, separation - stopping))
	group.anchor += group.facing * step


## Drops the part of a retreat that would cross a wall, and the part that would
## walk back into the field once that wall is already touching the slots.
## Turns only as far as the slots still fit on the battlefield. A line that wheels
## into a wall would otherwise be shoved back into the field on the next contain.
func _turn_group(group: FormationGroup, direction: Vector2, max_radians: float) -> void:
	var previous := group.facing
	group.facing = _rotate_toward(group.facing, direction, max_radians)
	if not _footprint_fits(group):
		group.facing = previous


func _footprint_fits(group: FormationGroup) -> bool:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var any := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or not member.bounds_entered:
			continue
		var slot := group.slot_position(member.home_offset)
		low.x = minf(low.x, slot.x - member.radius)
		low.y = minf(low.y, slot.y - member.radius)
		high.x = maxf(high.x, slot.x + member.radius)
		high.y = maxf(high.y, slot.y + member.radius)
		any = true
	if not any:
		return true
	if high.x - low.x >= arena.size.x or high.y - low.y >= arena.size.y:
		return true
	return low.x >= arena.position.x - 0.5 and high.x <= arena.end.x + 0.5 \
		and low.y >= arena.position.y - 0.5 and high.y <= arena.end.y + 0.5


func _soldier_on_wall(group: FormationGroup) -> bool:
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive and member.bounds_entered and _wall_sides(member) != Vector2.ZERO:
			return true
	return false


## The body is flush with an edge. x is -1 on the left and +1 on the right.
## y is -1 on the top and +1 on the bottom. A corner can set both.
func _wall_sides(unit: BattleUnit) -> Vector2:
	var sides := Vector2.ZERO
	if unit.position.x - (arena.position.x + unit.radius) <= 1.0:
		sides.x = -1.0
	elif arena.end.x - unit.radius - unit.position.x <= 1.0:
		sides.x = 1.0
	if unit.position.y - (arena.position.y + unit.radius) <= 1.0:
		sides.y = -1.0
	elif arena.end.y - unit.radius - unit.position.y <= 1.0:
		sides.y = 1.0
	return sides


## True when someone is already on a wall and facing does not lead off it.
func _approach_stays_on_wall(group: FormationGroup) -> bool:
	var touching := false
	var leaving := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or not member.bounds_entered:
			continue
		var sides := _wall_sides(member)
		if sides == Vector2.ZERO:
			continue
		touching = true
		if sides.x != 0.0 and group.facing.x * sides.x < -0.2:
			leaving = true
		if sides.y != 0.0 and group.facing.y * sides.y < -0.2:
			leaving = true
	return touching and not leaving


func _retreat_step(group: FormationGroup, step: Vector2) -> Vector2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var any := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or not member.bounds_entered:
			continue
		var slot := group.slot_position(member.home_offset)
		low.x = minf(low.x, slot.x - member.radius)
		low.y = minf(low.y, slot.y - member.radius)
		high.x = maxf(high.x, slot.x + member.radius)
		high.y = maxf(high.y, slot.y + member.radius)
		any = true
	if not any:
		return step
	var kept := step
	# A body already within two radii of a wall has nowhere useful to retreat.
	# Dropping the inward part stops a pursuer who slips past from dragging
	# the line back into the field.
	var touch := _widest_radius(group) * 2.0
	if low.x <= arena.position.x + touch and kept.x > 0.0:
		kept.x = 0.0
	elif high.x >= arena.end.x - touch and kept.x < 0.0:
		kept.x = 0.0
	if low.y <= arena.position.y + touch and kept.y > 0.0:
		kept.y = 0.0
	elif high.y >= arena.end.y - touch and kept.y < 0.0:
		kept.y = 0.0
	return kept


func _nearest_hostile_point(group: FormationGroup) -> Vector2:
	var best := INF
	var point := group.anchor
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null:
			continue
		for other in units:
			if not other.alive or other.team == member.team:
				continue
			var distance_sq := member.position.distance_squared_to(other.position)
			if distance_sq < best:
				best = distance_sq
				point = other.position
	return point


## Siege engines take the nearest hostile already inside weapon reach, including
## when their current target can still be shot. Other ranged soldiers keep a
## living target that is still in reach. A dead or missing target searches that
## same in-range set before the caller falls back to its lane. Nobody in reach
## keeps a living target so the soldier can still face them.
func _ranged_weapon_choice(unit: BattleUnit, lost_target: bool = false) -> int:
	if not _is_ranged(unit):
		return BattleUnit.NO_TARGET
	if unit.group_id != BattleUnit.NO_GROUP and unit.group_id < groups.size() and _disciplined_holds(groups[unit.group_id]):
		return BattleUnit.NO_TARGET
	if unit.group_id != BattleUnit.NO_GROUP and unit.group_id < groups.size() and _disciplined_attacking(groups[unit.group_id]):
		return _living_attack_target(groups[unit.group_id])
	if unit.group_id != BattleUnit.NO_GROUP and unit.group_id < groups.size() and _disciplined_moving(groups[unit.group_id]):
		return BattleUnit.NO_TARGET
	if unit.group_id != BattleUnit.NO_GROUP and unit.group_id < groups.size() and _disciplined_defending(groups[unit.group_id]):
		return _defensive_assignment(unit, groups[unit.group_id])
	var living := _is_living_hostile_target(unit, unit.target_id)
	if _is_siege(unit):
		var nearest := _nearest_in_weapon_reach(unit)
		if nearest != BattleUnit.NO_TARGET:
			return nearest
		if living:
			return unit.target_id
		return BattleUnit.NO_TARGET
	# A soldier who has not acquired anyone yet keeps the lane search. A target
	# that just died, or an id that no longer resolves, looks in weapon reach first.
	if not living:
		if lost_target:
			return _nearest_in_weapon_reach(unit)
		return BattleUnit.NO_TARGET
	if _hostile_in_weapon_reach(unit, unit.target_id):
		return unit.target_id
	var alternate := _nearest_in_weapon_reach(unit)
	if alternate != BattleUnit.NO_TARGET:
		return alternate
	return unit.target_id


func _lost_hostile_target(unit: BattleUnit) -> bool:
	var target_id := unit.target_id
	if target_id == BattleUnit.NO_TARGET or target_id == BattleUnit.OBJECTIVE_TARGET:
		return false
	if target_id < 0 or target_id >= units.size():
		return true
	var other := units[target_id]
	return not other.alive or other.team == unit.team


func _is_siege(unit: BattleUnit) -> bool:
	return unit.data != null and unit.data.classification_ids.has(&"siege")


## Weapon reach of a living siege member. Negative when this block has none.
func _living_siege_reach(group: FormationGroup) -> float:
	var reach := -1.0
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive and _is_siege(member):
			reach = maxf(reach, _attack_reach(member))
	return reach


func _is_living_hostile_target(unit: BattleUnit, target_id: int) -> bool:
	if target_id < 0 or target_id >= units.size():
		return false
	var other := units[target_id]
	return other.alive and other.team != unit.team


func _hostile_in_weapon_reach(unit: BattleUnit, target_id: int) -> bool:
	if target_id < 0 or target_id >= units.size():
		return false
	var other := units[target_id]
	if not other.alive or other.team == unit.team:
		return false
	return _gap_between(unit, other) <= _attack_reach(unit)


func _nearest_in_weapon_reach(unit: BattleUnit) -> int:
	var reach := _attack_reach(unit)
	var best_id := BattleUnit.NO_TARGET
	var best_gap := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var gap := _gap_between(unit, other)
		if gap > reach:
			continue
		if _prefers_engagement(unit, other.id, gap, best_id, best_gap):
			best_gap = gap
			best_id = other.id
	return best_id


## Shoot while in weapon range, and step toward the preferred distance without
## leaving the home slot by more than the normal formation leash.
func _update_ranged_soldier(unit: BattleUnit, group: FormationGroup, direction: Vector2, edge_distance: float, dt: float) -> void:
	if unit.attack_motion_remaining > 0.0:
		return
	var reach := _attack_reach(unit)
	if edge_distance <= reach and unit.cooldown_remaining <= 0.0:
		if _launch_ranged(unit, unit.target_id):
			return
	var hold := _hold_edge(unit)
	var desired := unit.position + direction * (edge_distance - hold)
	var speed_scale := 1.0
	if group != null and group.formation != null:
		speed_scale = group.formation.move_speed_scale
		var slot := group.slot_position(unit.home_offset)
		var from_slot := desired - slot
		var leash := _slot_leash(unit, group)
		if from_slot.length() > leash:
			desired = slot + from_slot.limit_length(leash)
	_move_toward(unit, desired, dt, speed_scale, 1.0)


func _uses_flexible(group: FormationGroup) -> bool:
	return group != null and group.doctrine == EngagementDoctrine.Kind.FLEXIBLE


## Disciplined, with no player order, and no living reinforcement assignment.
## The anchor and its soldiers stay on their slots. A reinforcement whose
## assigned group is still alive is not holding: that assignment is its destination.
## An opening campaign body is the exception. It still has no order, and it
## uses this formation's own engagement against the player's army.
func _disciplined_holds(group: FormationGroup) -> bool:
	return group != null and not _uses_flexible(group) and group.order.kind == BattleOrder.Kind.NONE and not _assigned_objective_alive(group) and not group.seeks_battle


## Disciplined Defend order, and no living reinforcement assignment.
## The anchor uses the same point march as Move. Soldiers fight only after
## arrival, and only inside the zone around the ordered point.
func _disciplined_defending(group: FormationGroup) -> bool:
	return group != null and not _uses_flexible(group) and group.order.kind == BattleOrder.Kind.DEFEND and not _assigned_objective_alive(group)


func _defend_on_station(group: FormationGroup) -> bool:
	return group != null and group.anchor.distance_to(group.order.destination) <= ORDER_ARRIVE


func _defensive_enemy_valid(group: FormationGroup, target_id: int) -> bool:
	var sample := _living_member(group)
	if sample == null or target_id < 0 or target_id >= units.size():
		return false
	var other := units[target_id]
	return other.alive and other.team != sample.team and other.position.distance_to(group.order.destination) <= DEFEND_ZONE


## Nearest hostile centre inside the defend zone. An equal distance keeps the lower id.
func _nearest_defensive_enemy(group: FormationGroup) -> int:
	var sample := _living_member(group)
	if sample == null:
		return BattleUnit.NO_TARGET
	var origin := group.order.destination
	var best_id := BattleUnit.NO_TARGET
	var best_dist := INF
	for other in units:
		if not other.alive or other.team == sample.team:
			continue
		var dist := other.position.distance_to(origin)
		if dist > DEFEND_ZONE:
			continue
		var nearer := best_id == BattleUnit.NO_TARGET or dist < best_dist - 0.001
		var tied := absf(dist - best_dist) <= 0.001 and other.id < best_id
		if nearer or tied:
			best_dist = dist
			best_id = other.id
	return best_id


## Front ranks, loose formations, and ranged soldiers take a zone target.
## A target already inside the zone is kept. Ranks behind the engage limit stay home.
func _defensive_assignment(unit: BattleUnit, group: FormationGroup) -> int:
	if group == null or group.formation == null or not _defend_on_station(group):
		return BattleUnit.NO_TARGET
	var formation := group.formation
	var may_chase := unit.rank < formation.engage_ranks and formation.engage != FormationData.EngageMode.LOCAL
	if not (_is_ranged(unit) or may_chase or formation.engage == FormationData.EngageMode.LOCAL):
		return BattleUnit.NO_TARGET
	if _defensive_enemy_valid(group, unit.target_id):
		return unit.target_id
	return _nearest_defensive_enemy(group)


## Disciplined Move order, and no living reinforcement assignment.
## The assignment still owns the anchor. Flexible groups ignore the order.
func _disciplined_moving(group: FormationGroup) -> bool:
	return group != null and not _uses_flexible(group) and group.order.kind == BattleOrder.Kind.MOVE and not _assigned_objective_alive(group)


## Formation Attack order on a living enemy, for either doctrine.
## A living reinforcement assignment still owns the anchor.
## A dead target is not an attack: the order is cleared separately.
func _disciplined_attacking(group: FormationGroup) -> bool:
	return group != null and group.order.kind == BattleOrder.Kind.ATTACK and not _assigned_objective_alive(group) and _living_attack_target(group) != BattleUnit.NO_TARGET


## The named enemy while it is alive and on the other team. A dead, missing,
## or friendly id is not a pursuit. Clearing a dead Attack order is separate.
func _living_attack_target(group: FormationGroup) -> int:
	if group == null or group.order.kind != BattleOrder.Kind.ATTACK:
		return BattleUnit.NO_TARGET
	var sample := _living_member(group)
	if sample == null:
		return BattleUnit.NO_TARGET
	var target_id := group.order.target_id
	if target_id < 0 or target_id >= units.size():
		return BattleUnit.NO_TARGET
	var other := units[target_id]
	if other.alive and other.team != sample.team:
		return other.id
	return BattleUnit.NO_TARGET


## This tick's destination only. The stored order stays on the group.
func _aim_anchor_at_point(group: FormationGroup, point: Vector2) -> void:
	group.strategic_group_id = -1
	group.strategic_unit_id = BattleUnit.NO_TARGET
	group.strategic_objective = false
	group.strategic_defend = false
	group.strategic_active = true
	group.strategic_point = point


## This tick's destination only. The stored order stays on the group.
func _aim_anchor_at_unit(group: FormationGroup, unit_id: int) -> void:
	var enemy := units[unit_id]
	group.strategic_group_id = -1
	group.strategic_objective = false
	group.strategic_defend = false
	group.strategic_unit_id = enemy.id
	group.strategic_active = true
	group.strategic_point = enemy.position


func _edge_to_unit(group: FormationGroup, enemy: BattleUnit) -> float:
	var best := INF
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null:
			continue
		best = minf(best, member.position.distance_to(enemy.position) - member.radius - enemy.radius)
	return best


func _assigned_objective_alive(group: FormationGroup) -> bool:
	if group == null or group.objective_group_id < 0 or group.objective_group_id >= groups.size():
		return false
	return _living_count(groups[group.objective_group_id]) > 0


## None and Move do not start a swing. A living Attack order never does either;
## that refusal is in _opportunistic_melee and covers every doctrine. Defend
## allows one only while that target is alive inside the defended zone.
## Flexible soldiers keep the existing swing when they have no Attack order.
func _disciplined_refuses_opportunistic(unit: BattleUnit) -> bool:
	if unit.group_id == BattleUnit.NO_GROUP or unit.group_id >= groups.size():
		return false
	var group := groups[unit.group_id]
	if _uses_flexible(group):
		return false
	var order := effective_order(unit.id)
	if order.kind == BattleOrder.Kind.ATTACK:
		return _ordered_hostile(unit, order.target_id) == BattleUnit.NO_TARGET or unit.target_id != order.target_id
	if order.kind == BattleOrder.Kind.DEFEND and _defend_engagement_active(unit):
		return false
	return true


func _defend_engagement_active(unit: BattleUnit) -> bool:
	if unit.target_id == BattleUnit.NO_TARGET or unit.target_id == BattleUnit.OBJECTIVE_TARGET:
		return false
	if unit.target_id < 0 or unit.target_id >= units.size():
		return false
	var other := units[unit.target_id]
	if not other.alive or other.team == unit.team:
		return false
	var order := effective_order(unit.id)
	return other.position.distance_to(order.destination) <= DEFEND_ZONE


## Hold the anchor for the whole local fight, including the walk in, and while
## a soldier is still more than a body-width past the slot leash. A neighbour's
## shove can leave someone a few pixels past that leash; that does not hold it.
func _flexible_group_holding(group: FormationGroup) -> bool:
	var coming_home := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null:
			continue
		if _flexible_fight(member, group):
			return true
		if _returning_to_slot(member, group):
			coming_home = true
	return coming_home


## The combat leash is unchanged. Waiting on a walk home starts only after the
## soldier is past that leash by their own body diameter, and only when the
## slot is still ahead of them. A soldier leading the slot is not walking home.
func _member_returning(group: FormationGroup) -> bool:
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive and member.order_override == null and _returning_to_slot(member, group):
			return true
	return false


func _pursuit_active(group: FormationGroup) -> bool:
	return group.strategic_active and not group.strategic_objective and not group.strategic_defend


func _slot_is_ahead(unit: BattleUnit, group: FormationGroup) -> bool:
	var slot := group.slot_position(unit.home_offset)
	return (slot - unit.position).dot(group.facing) > 0.0


func _returning_to_slot(unit: BattleUnit, group: FormationGroup) -> bool:
	if not _slot_is_ahead(unit, group):
		return false
	return unit.position.distance_to(group.slot_position(unit.home_offset)) > _slot_leash(unit, group) + unit.radius * 2.0


## Nearest hostile still inside attack range plus the Flexible release band.
func _nearest_released_hostile(unit: BattleUnit) -> int:
	var limit := unit.attack_range + FLEXIBLE_RELEASE
	var best_id := BattleUnit.NO_TARGET
	var best_edge := limit
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
		if edge > limit:
			continue
		if best_id == BattleUnit.NO_TARGET or edge < best_edge - 0.5 or (absf(edge - best_edge) <= 0.5 and other.id < best_id):
			best_id = other.id
			best_edge = edge
	if _objective_for(unit.team):
		var objective_edge := unit.position.distance_to(objective.position) - unit.radius - objective.radius
		if objective_edge <= best_edge:
			best_id = BattleUnit.OBJECTIVE_TARGET
	return best_id


func _in_melee_with_current_target(unit: BattleUnit) -> bool:
	if unit.target_id == BattleUnit.NO_TARGET:
		return false
	if unit.target_id != BattleUnit.OBJECTIVE_TARGET and (unit.target_id < 0 or unit.target_id >= units.size() or not units[unit.target_id].alive):
		return false
	var edge := unit.position.distance_to(_hostile_position(unit.target_id)) - unit.radius - _hostile_radius(unit.target_id)
	return edge <= _contact_range(unit)


## Enemies already inside a teammate's fight, a little past that teammate's own
## threat radius. This does not widen the radius used to start a fight.
func _support_reach(formation: FormationData) -> float:
	return formation.threat_radius + formation.front_spacing


func _support_eligible(unit: BattleUnit, formation: FormationData) -> bool:
	return unit.rank < formation.engage_ranks


## A fight the formation has already joined. Measured from members who are in
## contact, so a distant enemy elsewhere on the field is not included.
func _support_candidate(unit: BattleUnit, group: FormationGroup, enemy: BattleUnit) -> bool:
	var formation := group.formation
	if formation == null or not _support_eligible(unit, formation):
		return false
	if enemy == null or not enemy.alive or enemy.team == unit.team:
		return false
	if formation.engage == FormationData.EngageMode.LANE and not _in_engagement_lane(unit, group, enemy.position):
		return false
	var reach := _support_reach(formation)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.rank >= formation.engage_ranks:
			continue
		if not _enemy_in_attack_range(member):
			continue
		if member.position.distance_to(enemy.position) <= reach:
			return true
	return false


func _in_engagement_lane(unit: BattleUnit, group: FormationGroup, point: Vector2) -> bool:
	var lane := group.formation.lane_width
	if lane <= 0.0:
		return true
	var across := -group.facing.orthogonal()
	var to_slot := point - group.slot_position(unit.home_offset)
	if to_slot.dot(group.facing) < -unit.radius:
		return false
	return absf(to_slot.dot(across)) <= lane


func _support_attackers(group: FormationGroup, target_id: int, except_id: int) -> int:
	var count := 0
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive and member.id != except_id and member.target_id == target_id:
			count += 1
	return count


## Melee room left on this target for one soldier in the formation.
## Only this formation's melee bodies spend the budget, matching the old support count.
func _support_room(group: FormationGroup, target_id: int, except_id: int) -> float:
	var load := 0.0
	for member_id in group.member_ids:
		var member := units[member_id]
		if member == null or not member.alive or member.id == except_id or member.target_id != target_id:
			continue
		load += _melee_capacity_radius(member)
	return _engagement_budget(target_id) - load


## Join an enemy the formation is already fighting. Keeps the current target
## while it remains part of that fight, otherwise the one with more melee room.
func _support_target(unit: BattleUnit, group: FormationGroup) -> int:
	var formation := group.formation
	if formation == null or _uses_flexible(group) or not _support_eligible(unit, formation):
		return BattleUnit.NO_TARGET
	if _has_valid_target(unit) and unit.target_id != BattleUnit.OBJECTIVE_TARGET and _support_candidate(unit, group, units[unit.target_id]):
		return unit.target_id
	var best_id := BattleUnit.NO_TARGET
	var best_room := -INF
	var best_distance := INF
	for other in units:
		if not _support_candidate(unit, group, other):
			continue
		var distance := unit.position.distance_to(other.position)
		var room := _support_room(group, other.id, unit.id)
		var better := best_id == BattleUnit.NO_TARGET
		if not better and absf(room - best_room) > 0.001:
			better = room > best_room
		elif not better and absf(distance - best_distance) > 0.5:
			better = distance < best_distance
		elif not better:
			better = other.id < best_id
		if better:
			best_id = other.id
			best_room = room
			best_distance = distance
	return best_id


func _grouped_target(unit: BattleUnit, group: FormationGroup) -> int:
	if _uses_flexible(group):
		var nearby := _flexible_nearby(unit, group)
		if nearby != BattleUnit.NO_TARGET:
			return nearby
		# Taken or out-of-reach nearby fights are not a distant chase. A soldier
		# still walking home finishes that before picking up a far march target.
		if _flexible_candidate_count(unit, group) > 0 or group.formation.engage == FormationData.EngageMode.LOCAL:
			return BattleUnit.NO_TARGET
		if _outside_home(unit, group):
			# The slot leash blocks a far march. A hostile still inside the
			# release band is the current fight, including the tick a target dies.
			var close := _nearest_released_hostile(unit)
			if close != BattleUnit.NO_TARGET:
				return close
			return BattleUnit.NO_TARGET
	if group.formation.engage == FormationData.EngageMode.LANE:
		return _nearest_in_lane(unit, group)
	return _nearest_ahead_of(unit, group.facing)


## A kept nearby target may sit a little outside the acquire radius so a
## soldier on the boundary does not drop the fight and pick it up again.
const FLEXIBLE_RELEASE := 24.0
## A living target is kept when the alternative is not at least this much closer.
## Same width as the flexible release band, so two nearly equal fights do not swap.
const TARGET_RETAIN_MARGIN := 24.0
## How often a soldier with a legal target repeats the whole-army search.
## Soldiers are spread across the window by id, so one tick never searches the
## whole formation. A dead target, a missing target, and a nearer threat inside
## the threat radius still resolve on the current tick. Anything else waits.
const TARGET_REASSESS_TICKS := 6
## Wide enough that one ring of cells covers a formation threat radius and the
## flexible engage radius. A larger query adds rings rather than missing units.
const THREAT_CELL_SIZE := 192.0


func _flexible_reaches(unit: BattleUnit, _releasing: bool) -> bool:
	if unit.group_id == BattleUnit.NO_GROUP or unit.group_id >= groups.size():
		return true
	var group := groups[unit.group_id]
	if not _uses_flexible(group):
		return true
	var nearby := _flexible_candidate_count(unit, group)
	if _flexible_fight(unit, group):
		return true
	# A distant march target is kept only while nothing nearby needs them.
	return nearby == 0


## True when the current target is the group's fight, so the soldier may leave
## the slot. A far march marker keeps the short leash.
func _flexible_fight(unit: BattleUnit, group: FormationGroup) -> bool:
	if not _uses_flexible(group):
		return false
	if unit.target_id == BattleUnit.NO_TARGET:
		return false
	if unit.target_id != BattleUnit.OBJECTIVE_TARGET and (unit.target_id < 0 or unit.target_id >= units.size() or not units[unit.target_id].alive):
		return false
	var point := _hostile_position(unit.target_id)
	# Preferred distance sits on the Flexible engage radius. Treating that as a
	# joined fight would commit every archer and hold the anchor in place.
	# A ranged soldier only joins the Flexible fight once the enemy is in contact.
	if _is_ranged(unit):
		var ranged_edge := unit.position.distance_to(point) - unit.radius - _hostile_radius(unit.target_id)
		return ranged_edge <= _contact_range(unit)
	if group.anchor.distance_to(point) <= EngagementDoctrine.ENGAGE_RADIUS + FLEXIBLE_RELEASE:
		return true
	# Already joined: finish this target even after it leaves the anchor radius.
	if unit.flexible_commit:
		return true
	if _formation_already_fighting(group, unit.target_id):
		return true
	var edge := unit.position.distance_to(point) - unit.radius - _hostile_radius(unit.target_id)
	return edge <= unit.attack_range + FLEXIBLE_RELEASE


func _flexible_nearby(unit: BattleUnit, group: FormationGroup) -> int:
	if not _uses_flexible(group):
		return BattleUnit.NO_TARGET
	var origin := group.anchor
	var best_id := BattleUnit.NO_TARGET
	var best_distance := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		if not _flexible_candidate(group, other.position, other.id):
			continue
		var distance := origin.distance_to(other.position)
		if _flexible_prefers(unit, other.id, distance, best_id, best_distance):
			best_id = other.id
			best_distance = distance
	if _objective_for(unit.team) and _flexible_candidate(group, objective.position, BattleUnit.OBJECTIVE_TARGET):
		var objective_distance := origin.distance_to(objective.position)
		if _flexible_prefers(unit, BattleUnit.OBJECTIVE_TARGET, objective_distance, best_id, best_distance):
			best_id = BattleUnit.OBJECTIVE_TARGET
	return best_id


func _flexible_candidate_count(unit: BattleUnit, group: FormationGroup) -> int:
	if not _uses_flexible(group):
		return 0
	var count := 0
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		if _flexible_candidate(group, other.position, other.id):
			count += 1
	if _objective_for(unit.team) and _flexible_candidate(group, objective.position, BattleUnit.OBJECTIVE_TARGET):
		count += 1
	return count


## Nearby means near the group anchor, or already the group's current fight.
## A soldier's own home slot does not have to reach the enemy.
func _flexible_candidate(group: FormationGroup, point: Vector2, target_id: int) -> bool:
	if group.anchor.distance_to(point) <= EngagementDoctrine.ENGAGE_RADIUS:
		return true
	return _formation_already_fighting(group, target_id)


func _formation_already_fighting(group: FormationGroup, target_id: int) -> bool:
	if target_id == BattleUnit.NO_TARGET:
		return false
	for member_id in group.member_ids:
		var member := units[member_id]
		if member == null or not member.alive or member.target_id != target_id:
			continue
		if member.flexible_commit or _in_melee_with_current_target(member):
			return true
	return false


func _flexible_prefers(unit: BattleUnit, candidate_id: int, distance: float, best_id: int, best_distance: float) -> bool:
	if best_id == BattleUnit.NO_TARGET:
		return true
	# Melee room breaks ties between fights that are already similarly close.
	# Equal radii reproduce the old headcount order. A much nearer enemy stays
	# the fight even when the nearer body is already full.
	if absf(distance - best_distance) <= TARGET_RETAIN_MARGIN:
		var room := _engagement_room(unit, candidate_id)
		var best_room := _engagement_room(unit, best_id)
		if absf(room - best_room) > 0.001:
			return room > best_room
		if absf(distance - best_distance) > 0.5:
			return distance < best_distance
		return candidate_id < best_id
	return distance < best_distance


## Anyone already committed to this target, whether or not they are in range yet.
func _flexible_attackers(team: BattleUnit.Team, target_id: int, except_id: int) -> int:
	if _attacker_cache_tick != tick_count:
		_rebuild_attacker_counts()
	var count := int(_attacker_counts.get(Vector2i(int(team), target_id), 0))
	if except_id >= 0 and except_id < units.size():
		var excluded := units[except_id]
		if excluded.alive and excluded.team == team and excluded.target_id == target_id:
			count -= 1
	return count


func _melee_target(unit: BattleUnit) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_edge := _contact_range(unit)
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
		if edge <= best_edge:
			best_edge = edge
			best_id = other.id
	if _objective_for(unit.team):
		var objective_edge := unit.position.distance_to(objective.position) - unit.radius - objective.radius
		if objective_edge <= best_edge:
			best_id = BattleUnit.OBJECTIVE_TARGET
	return best_id


func _gap_between(unit: BattleUnit, other: BattleUnit) -> float:
	return unit.position.distance_to(other.position) - unit.radius - other.radius


func _gap_to_target(unit: BattleUnit, target_id: int) -> float:
	if target_id == BattleUnit.NO_TARGET:
		return INF
	return unit.position.distance_to(_hostile_position(target_id)) - unit.radius - _hostile_radius(target_id)


## Within the retain margin, the enemy with more melee room wins.
## Outside it, the nearer enemy wins. Equal gaps keep the lower id.
## A full enemy is never dropped from the choice. Equal attacker radii on
## equal-sized targets keep the old fewer-soldiers order.
func _prefers_engagement(unit: BattleUnit, other_id: int, gap: float, best_id: int, best_gap: float) -> bool:
	if best_id == BattleUnit.NO_TARGET:
		return true
	if absf(gap - best_gap) <= TARGET_RETAIN_MARGIN:
		var room := _engagement_room(unit, other_id)
		var best_room := _engagement_room(unit, best_id)
		if absf(room - best_room) > 0.001:
			return room > best_room
		if absf(gap - best_gap) > 0.5:
			return gap < best_gap
		return other_id < best_id
	return gap < best_gap


## Circumference budget for one body. The objective uses its own radius.
func _engagement_budget(target_id: int) -> float:
	return ENGAGEMENT_BUDGET_SCALE * maxf(_hostile_radius(target_id), 0.0)


## Melee radii already committed to this target, excluding one choosing soldier.
func _engagement_load(team: BattleUnit.Team, target_id: int, except_id: int) -> float:
	if _attacker_cache_tick != tick_count:
		_rebuild_attacker_counts()
	var load := float(_attacker_load.get(Vector2i(int(team), target_id), 0.0))
	if except_id >= 0 and except_id < units.size():
		var excluded := units[except_id]
		var share := _melee_capacity_radius(excluded)
		if share > 0.0 and excluded.alive and excluded.team == team and excluded.target_id == target_id:
			load -= share
	return maxf(load, 0.0)


func _engagement_room(unit: BattleUnit, target_id: int) -> float:
	return _engagement_budget(target_id) - _engagement_load(unit.team, target_id, unit.id)


func _significantly_closer(unit: BattleUnit, candidate_id: int, current_id: int) -> bool:
	if candidate_id == BattleUnit.NO_TARGET or candidate_id == current_id:
		return false
	return _gap_to_target(unit, candidate_id) + TARGET_RETAIN_MARGIN < _gap_to_target(unit, current_id)


## An Attack order names one enemy. It is finished when that enemy is dead or
## the id no longer exists. A living unit, including one briefly on this team,
## keeps the order. Formation orders and individual overrides are cleared apart,
## so one finishing does not erase the other.
func _complete_expired_attack_orders() -> void:
	for unit in units:
		if unit.order_override == null or unit.order_override.kind != BattleOrder.Kind.ATTACK:
			continue
		if _attack_order_target_gone(unit.order_override.target_id):
			clear_unit_order(unit.id)
	for group in groups:
		if group.order.kind != BattleOrder.Kind.ATTACK:
			continue
		if _attack_order_target_gone(group.order.target_id):
			clear_formation_order(group.id)


## True while this soldier's Attack order still names a living enemy.
## The lock is the order. It ends when that order is cleared.
func _attack_order_is_live(unit: BattleUnit) -> bool:
	if unit == null:
		return false
	var order := effective_order(unit.id)
	if order.kind != BattleOrder.Kind.ATTACK:
		return false
	return _ordered_hostile(unit, order.target_id) != BattleUnit.NO_TARGET


## A living Attack order whose enemy is still out of weapon reach. The soldier
## keeps walking toward that enemy.
func _attack_pursuit_keeps_moving(unit: BattleUnit) -> bool:
	if not _attack_order_is_live(unit):
		return false
	var order := effective_order(unit.id)
	var target := units[order.target_id]
	return _gap_between(unit, target) > _attack_reach(unit)


## The enemy this soldier's Attack order names, from the override or the formation.
func _commanded_attack_target(unit: BattleUnit) -> int:
	if unit == null:
		return BattleUnit.NO_TARGET
	if unit.order_override != null and unit.order_override.kind == BattleOrder.Kind.ATTACK:
		return _ordered_hostile(unit, unit.order_override.target_id)
	if unit.group_id < 0 or unit.group_id >= groups.size():
		return BattleUnit.NO_TARGET
	if not _disciplined_attacking(groups[unit.group_id]):
		return BattleUnit.NO_TARGET
	return _living_attack_target(groups[unit.group_id])


func _unresolved_strike_target(unit: BattleUnit) -> int:
	var found := BattleUnit.NO_TARGET
	for strike in _melee_strikes:
		if strike.attacker_id == unit.id and not strike.resolved:
			found = strike.target_id
	return found


## True when this swing should keep the soldier planted.
## A swing at someone else is dropped once the ordered enemy is in reach,
## so that enemy becomes the swing and the destination on this step.
func _attack_motion_blocks(unit: BattleUnit) -> bool:
	if unit.attack_motion_remaining <= 0.0 or unit.charge_closing:
		return false
	var ordered := _commanded_attack_target(unit)
	if ordered != BattleUnit.NO_TARGET and _gap_to_target(unit, ordered) <= _attack_reach(unit):
		var swinging := _unresolved_strike_target(unit)
		if swinging != BattleUnit.NO_TARGET and swinging != ordered:
			_cancel_melee_strikes(unit.id)
			unit.attack_motion_remaining = 0.0
			unit.cooldown_remaining = 0.0
		return unit.attack_motion_remaining > 0.0
	return not _attack_pursuit_keeps_moving(unit)


## The one enemy every living soldier in this group was individually ordered to attack.
## Mixed orders, or anyone without an Attack override, leave the anchor alone.
func _shared_attack_override(group: FormationGroup) -> int:
	if group == null:
		return BattleUnit.NO_TARGET
	var shared := BattleUnit.NO_TARGET
	var found := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive:
			continue
		if member.order_override == null or member.order_override.kind != BattleOrder.Kind.ATTACK:
			return BattleUnit.NO_TARGET
		var marked := _ordered_hostile(member, member.order_override.target_id)
		if marked == BattleUnit.NO_TARGET:
			return BattleUnit.NO_TARGET
		if found and marked != shared:
			return BattleUnit.NO_TARGET
		shared = marked
		found = true
	if not found:
		return BattleUnit.NO_TARGET
	return shared


func _attack_order_target_gone(target_id: int) -> bool:
	if target_id < 0 or target_id >= units.size():
		return true
	return not units[target_id].alive


## An enemy inside this soldier's threat radius who is also a legal fight for
## their formation. A lane enemy must be in the lane. A forward rank must be ahead.
## A rear or local soldier may answer anyone who has reached their own radius.
func _personal_threat(unit: BattleUnit, group: FormationGroup) -> int:
	var formation := group.formation
	if formation == null or _immediate_radius(unit, formation, 0.0) <= 0.0:
		return BattleUnit.NO_TARGET
	var best_id := BattleUnit.NO_TARGET
	var best_gap := INF
	var query := formation.threat_radius
	if formation.engage == FormationData.EngageMode.LOCAL:
		query = _contact_range(unit) + unit.radius + _max_radius + 12.0
	for other_id in _ids_within(unit.position, query):
		var other: BattleUnit = units[other_id]
		if not other.alive or other.team == unit.team:
			continue
		if unit.position.distance_to(other.position) > _immediate_radius(unit, formation, other.radius):
			continue
		if not _threat_allowed(unit, group, other):
			continue
		var gap := _gap_between(unit, other)
		if _prefers_engagement(unit, other.id, gap, best_id, best_gap):
			best_gap = gap
			best_id = other.id
	return best_id


func _threat_allowed(unit: BattleUnit, group: FormationGroup, enemy: BattleUnit) -> bool:
	var formation := group.formation
	if formation == null:
		return false
	# Someone already inside this weapon's reach is a threat even on a diagonal
	# the lane or the forward arc would otherwise ignore. That is what left a
	# soldier standing on a corpse while the next enemy was beside them.
	if _gap_between(unit, enemy) <= _contact_range(unit):
		return true
	var chasing := _uses_flexible(group) or (unit.rank < formation.engage_ranks and formation.engage != FormationData.EngageMode.LOCAL)
	if not chasing or formation.engage == FormationData.EngageMode.LOCAL:
		return true
	if formation.engage == FormationData.EngageMode.LANE:
		return _in_engagement_lane(unit, group, enemy.position)
	return (enemy.position - unit.position).dot(group.facing) > 0.0


func _retain_target(unit: BattleUnit, group: FormationGroup, proposal: int, personal: int) -> bool:
	if not _target_remains_legal(unit, group, unit.target_id):
		return false
	if personal != BattleUnit.NO_TARGET and personal != unit.target_id:
		if _blocks_approach(unit, personal, unit.target_id) or _outside_immediate(unit, group, unit.target_id):
			return false
	if _significantly_closer(unit, personal, unit.target_id):
		return false
	if _blocks_approach(unit, proposal, unit.target_id):
		return false
	if _significantly_closer(unit, proposal, unit.target_id):
		return false
	return true


## The other enemy stands in the corridor between this soldier and the target.
func _blocks_approach(unit: BattleUnit, blocker_id: int, target_id: int) -> bool:
	if blocker_id == BattleUnit.NO_TARGET or blocker_id == target_id or target_id == BattleUnit.NO_TARGET:
		return false
	var to_target := _hostile_position(target_id) - unit.position
	var span := to_target.length()
	if span <= 0.01:
		return false
	var forward := to_target / span
	var to_block := _hostile_position(blocker_id) - unit.position
	var along := to_block.dot(forward)
	if along <= unit.radius:
		return false
	var lateral := (to_block - forward * along).length()
	var corridor := unit.radius + _hostile_radius(blocker_id)
	if lateral > corridor:
		return false
	return along + _hostile_radius(blocker_id) < span - _hostile_radius(target_id)


func _outside_immediate(unit: BattleUnit, group: FormationGroup, target_id: int) -> bool:
	if target_id == BattleUnit.NO_TARGET or target_id == BattleUnit.OBJECTIVE_TARGET:
		return false
	var formation := group.formation
	if formation == null:
		return false
	var radius := _immediate_radius(unit, formation, _hostile_radius(target_id))
	if radius <= 0.0:
		return false
	return unit.position.distance_to(_hostile_position(target_id)) > radius


## Line and forward formations use their threat radius. Loose already searches that
## wide bubble through its own local and support rules, so an immediate threat
## there is contact plus the same 12px release used when a fight is dropped.
func _immediate_radius(unit: BattleUnit, formation: FormationData, other_radius: float) -> float:
	if formation == null:
		return 0.0
	if formation.engage == FormationData.EngageMode.LOCAL:
		return _contact_range(unit) + unit.radius + other_radius + 12.0
	return formation.threat_radius


func _target_remains_legal(unit: BattleUnit, group: FormationGroup, target_id: int) -> bool:
	if not _has_valid_target(unit) or unit.target_id != target_id:
		return false
	if target_id == BattleUnit.OBJECTIVE_TARGET:
		return true
	if target_id < 0 or target_id >= units.size():
		return false
	if _uses_flexible(group):
		return true
	var enemy: BattleUnit = units[target_id]
	var formation := group.formation
	if formation == null:
		return false
	if _support_candidate(unit, group, enemy):
		return true
	if formation.engage == FormationData.EngageMode.LANE and unit.rank < formation.engage_ranks:
		return _in_engagement_lane(unit, group, enemy.position)
	if formation.engage == FormationData.EngageMode.FRONT and unit.rank < formation.engage_ranks:
		return (enemy.position - unit.position).dot(group.facing) > 0.0
	return unit.position.distance_to(enemy.position) <= formation.threat_radius + TARGET_RETAIN_MARGIN


func _nearest_in_lane(unit: BattleUnit, group: FormationGroup) -> int:
	var lane := group.formation.lane_width
	if lane <= 0.0:
		return _nearest_ahead_of(unit, group.facing)
	var across := -group.facing.orthogonal()
	var slot := group.slot_position(unit.home_offset)
	var best_id := BattleUnit.NO_TARGET
	var best_gap := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var to_slot := other.position - slot
		if to_slot.dot(group.facing) < -unit.radius:
			continue
		if absf(to_slot.dot(across)) > lane:
			continue
		var gap := _gap_between(unit, other)
		if _prefers_engagement(unit, other.id, gap, best_id, best_gap):
			best_gap = gap
			best_id = other.id
	var best_distance_sq := INF if best_id == BattleUnit.NO_TARGET else unit.position.distance_squared_to(units[best_id].position)
	return _consider_objective(unit.position, best_id, best_distance_sq, unit.team, group.facing, slot, across, lane)


func _nearest_ahead_of(unit: BattleUnit, facing: Vector2) -> int:
	return _nearest_ahead_of_point(unit.position, facing, unit.team, unit)


func _nearest_ahead_of_point(origin: Vector2, facing: Vector2, team: BattleUnit.Team, seeker: BattleUnit = null) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := INF
	var best_gap := INF
	for other in units:
		if not other.alive or other.team == team:
			continue
		var to_other := other.position - origin
		if to_other.dot(facing) <= 0.0:
			continue
		var distance_sq := to_other.length_squared()
		if seeker != null:
			var gap := _gap_between(seeker, other)
			if _prefers_engagement(seeker, other.id, gap, best_id, best_gap):
				best_gap = gap
				best_distance_sq = distance_sq
				best_id = other.id
		elif distance_sq < best_distance_sq:
			best_distance_sq = distance_sq
			best_id = other.id
	return _consider_objective(origin, best_id, best_distance_sq, team, facing)


func _nearest_enemy_from_point(origin: Vector2, team: BattleUnit.Team) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := INF
	for other in units:
		if not other.alive or other.team == team:
			continue
		var distance_sq := origin.distance_squared_to(other.position)
		if distance_sq < best_distance_sq:
			best_distance_sq = distance_sq
			best_id = other.id
	return _consider_objective(origin, best_id, best_distance_sq, team, Vector2.ZERO)


func _enemy_in_attack_range(unit: BattleUnit) -> bool:
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
		if edge <= _contact_range(unit):
			return true
	if _objective_for(unit.team):
		var objective_edge := unit.position.distance_to(objective.position) - unit.radius - objective.radius
		if objective_edge <= _contact_range(unit):
			return true
	return false


func _outside_home(unit: BattleUnit, group: FormationGroup) -> bool:
	return unit.position.distance_to(group.slot_position(unit.home_offset)) > _slot_leash(unit, group) + 4.0


func _member_outside_leash(group: FormationGroup) -> bool:
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null:
			continue
		var slot := group.slot_position(member.home_offset)
		if member.position.distance_to(slot) > _slot_leash(member, group) + 4.0:
			return true
	return false


func _objective_blocks_front(group: FormationGroup) -> bool:
	if not _objective_alive() or group.formation == null:
		return false
	var ranks := maxi(1, group.formation.engage_ranks)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null or member.rank >= ranks:
			continue
		var edge := member.position.distance_to(objective.position) - member.radius - objective.radius
		if edge <= _contact_range(member):
			return true
	return false


## The formation has reached its strategic point when the anchor, not a
## single soldier, is within contact range of that point.
func _anchor_reached(group: FormationGroup, sample: BattleUnit, distance: float) -> bool:
	var edge := distance - sample.radius - _strategic_body_radius(group)
	return edge <= _contact_range(sample)


## Body used when the anchor decides it has reached its destination.
## A soldier, the widest body in a chased formation, or the objective itself.
func _strategic_body_radius(group: FormationGroup) -> float:
	if group.strategic_unit_id >= 0 and group.strategic_unit_id < units.size():
		return units[group.strategic_unit_id].radius
	if group.strategic_objective and objective != null:
		return objective.radius
	if group.strategic_group_id >= 0 and group.strategic_group_id < groups.size():
		return _widest_radius(groups[group.strategic_group_id])
	return BattleUnit.DEFAULT_RADIUS


func _widest_radius(group: FormationGroup) -> float:
	var widest := 0.0
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive:
			widest = maxf(widest, member.radius)
	if widest <= 0.0:
		return BattleUnit.DEFAULT_RADIUS
	return widest


func _front_in_contact(group: FormationGroup) -> bool:
	var ranks := maxi(1, group.formation.engage_ranks)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null or member.rank >= ranks:
			continue
		if _enemy_in_attack_range(member):
			return true
	return false


func _front_is_trailing(group: FormationGroup) -> bool:
	var limit := maxf(group.formation.depth_spacing, group.formation.front_spacing) * 0.75
	var ranks := maxi(1, group.formation.engage_ranks)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.order_override != null or member.rank >= ranks:
			continue
		var slot := group.slot_position(member.home_offset)
		if (slot - member.position).dot(group.facing) > limit:
			return true
	return false


func _slowest_speed(group: FormationGroup) -> float:
	var speed := INF
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive:
			speed = minf(speed, member.move_speed)
	if speed == INF:
		return 0.0
	return speed


func _living_member(group: FormationGroup) -> BattleUnit:
	for member_id in group.member_ids:
		var member := units[member_id]
		if member.alive:
			return member
	return null


static func _rotate_toward(current: Vector2, desired: Vector2, max_radians: float) -> Vector2:
	if desired.length_squared() < 0.0001:
		return current
	var angle := current.angle_to(desired)
	return current.rotated(clampf(angle, -max_radians, max_radians)).normalized()


class MeleeStrike:
	extends RefCounted
	var attacker_id := -1
	var target_id := -1
	var remaining := 0.0
	var resolved := false
	var charge := false
	var sand_throw := false
	## Contact frames and seconds at the moment the strike was armed.
	## Damage still waits on remaining. Nothing in combat reads these.
	var forecast_frames := 0.0
	var armed_seconds := 0.0


class ArmedThrow:
	extends RefCounted
	var unit_id := -1
	var team: BattleUnit.Team = BattleUnit.Team.FRIENDLY
	var destination := Vector2.ZERO
	var profile: ProjectileProfile
	var target_id := -1
	var damage := 0
	var remaining := 0.0
	var released := false
