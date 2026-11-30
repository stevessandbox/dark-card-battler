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
signal unit_damaged(unit_id: int, amount: int)
signal unit_died(unit_id: int)
signal battle_ended(result: Result)
## Fired when an enemy wave has been added, before those soldiers act.
## start_index is the first new unit's id.
signal enemy_wave_arrived(start_index: int)
signal objective_damaged(objective_id: StringName, amount: int, health: int)
signal objective_destroyed(objective_id: StringName)

enum Result { ONGOING, VICTORY, DEFEAT }

## Simulation step. Fixed so results never depend on the frame rate.
const TICK_SECONDS := 1.0 / 60.0
## If the game stalls, drop the backlog instead of running a huge catch-up burst.
const MAX_TICKS_PER_ADVANCE := 10

## Every hit does at least this much, so a fight can never stall on high defense.
const MIN_DAMAGE := 1
## Incoming hits against a Phalanx member are reduced by 15 percent.
const PHALANX_INCOMING_SCALE := 0.85

# Separation: units closer than (radii + PERSONAL_SPACE) are pushed apart, so
# soldiers keep a small visible gap instead of touching. It never needs to be
# exact. PERSONAL_SPACE must stay smaller than any unit's attack_range, otherwise
# the push would fight a unit trying to stand in range of its target.
const PERSONAL_SPACE := 10.0
const SEPARATION_STRENGTH := 0.5
const MAX_SEPARATION_PER_TICK := 3.0

# Stuck safeguard. A unit that is trying to walk but is not getting closer to its
# target (blocked by a crowd) for STUCK_TIME_LIMIT seconds picks a different
# target if one exists and strafes sideways for SIDESTEP_DURATION seconds.
const STUCK_PROGRESS_RATIO := 0.25
const STUCK_TIME_LIMIT := 0.4
const SIDESTEP_DURATION := 0.35
const SIDESTEP_SPEED_RATIO := 0.6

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
var effects: Array[EnvironmentalEffect] = []
var _has_evade := false

var _accumulator := 0.0
var _alive_counts: Array[int] = [0, 0]
var _max_radius := BattleUnit.DEFAULT_RADIUS
## (attacker_id, target_id) pairs collected during a tick, applied together.
var _pending_attacks: Array[Vector2i] = []
var _separation := PackedVector2Array()
var _grid: Dictionary = {}
## Formed bodies. Empty for a battle that never assigned a formation.
## Index == FormationGroup.id.
var groups: Array[FormationGroup] = []
var _enemy_waves: Array[PendingEnemyWave] = []
var _enemy_reserves: Array[PendingEnemyReserve] = []
var _counter_formations: Dictionary = {}
var _counter_delay := 0.0
## Stays unreachable until an encounter actually configures reserves.
var _next_counter_time := INF

## How fast a formation may wheel toward an enemy, in radians per second.
const GROUP_TURN_RATE := 1.5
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
	units.append(unit)
	_alive_counts[team] += 1
	_max_radius = maxf(_max_radius, unit.radius)
	return unit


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


## Health, the damage signal, and death. Callers decide the amount.
func inflict_damage(unit: BattleUnit, amount: int) -> void:
	if unit == null or not unit.alive or amount <= 0:
		return
	unit.health = maxi(0, unit.health - amount)
	unit_damaged.emit(unit.id, amount)
	if unit.health == 0:
		unit.alive = false
		_alive_counts[unit.team] -= 1
		unit_died.emit(unit.id)


func terrain_at(point: Vector2) -> TerrainData.Kind:
	return terrain.terrain_at(point)


func launch_fire_bomb(from: Vector2, target: Vector2, profile: FireBombProfile) -> FireBomb:
	if profile == null:
		return null
	var bomb := FireBomb.launch(bombs.size(), from, target, profile, terrain_at(target))
	bombs.append(bomb)
	return bomb


func _attack_reach(unit: BattleUnit) -> float:
	if unit.ability_kind == AbilityData.Kind.FIRE_BOMB and unit.fire_bomb != null:
		return unit.fire_bomb.cast_range
	return unit.attack_range


func _throw_fire_bomb(unit: BattleUnit, target_position: Vector2) -> bool:
	if unit.ability_kind != AbilityData.Kind.FIRE_BOMB or unit.fire_bomb == null:
		return false
	launch_fire_bomb(unit.position, target_position, unit.fire_bomb)
	unit.cooldown_remaining = unit.attack_cooldown
	unit_attacked.emit(unit.id, unit.target_id)
	return true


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
		inflict_damage(unit, bomb.profile.explosion_damage)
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


func _apply_effects() -> void:
	for effect in effects:
		effect.apply(self)


## Anyone inside a telegraphed burst steps away from it. The side step is fixed
## per soldier, so a line does not stack on one ray or swap direction each tick.
## Effects already on the ground, and ordinary attacks, are not threats.
func _evade_destination(unit: BattleUnit) -> Vector2:
	_has_evade = false
	var best: FireBomb = null
	var best_distance := INF
	for bomb in bombs:
		if not bomb.telegraphed():
			continue
		var distance := unit.position.distance_to(bomb.impact)
		if distance <= bomb.danger_radius() and distance < best_distance:
			best_distance = distance
			best = bomb
	if best == null:
		return Vector2.ZERO
	var away := unit.position - best.impact
	if away.length_squared() < 1.0:
		away = Vector2.from_angle(float(unit.id) * 2.399963)
	else:
		away = away.normalized()
		var side := 1.0 if unit.id % 2 == 0 else -1.0
		away = (away + away.orthogonal() * side * 0.35).normalized()
	var clearance := best.profile.explosion_radius + best.profile.evade_margin + unit.radius + 4.0
	_has_evade = true
	return _clamp_to_arena(best.impact + away * clearance, unit.radius)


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


## Feed real elapsed time in; runs as many fixed ticks as that time covers.
func advance(delta: float) -> void:
	if result != Result.ONGOING:
		return
	_accumulator += delta
	var ticks := 0
	while _accumulator >= TICK_SECONDS and result == Result.ONGOING:
		if ticks >= MAX_TICKS_PER_ADVANCE:
			_accumulator = 0.0
			break
		tick()
		_accumulator -= TICK_SECONDS
		ticks += 1


## Runs exactly one fixed step. Public so tests can run battles without real time.
func tick() -> void:
	if result != Result.ONGOING:
		return
	tick_count += 1
	elapsed += TICK_SECONDS

	_pending_attacks.clear()
	release_due_waves()
	release_counter_reinforcement()
	_advance_bombs()
	_update_groups(TICK_SECONDS)
	for unit in units:
		if unit.alive:
			_update_unit(unit, TICK_SECONDS)
	_apply_attacks()
	_apply_effects()
	_separate_units()
	_update_stuck_state(TICK_SECONDS)
	_check_result()


func _update_unit(unit: BattleUnit, dt: float) -> void:
	if unit.group_id != BattleUnit.NO_GROUP:
		_update_grouped_unit(unit, dt)
		return
	unit.cooldown_remaining = maxf(0.0, unit.cooldown_remaining - dt)
	unit.move_step_requested = 0.0
	unit.evading = false
	var flee := _evade_destination(unit)
	if _has_evade:
		unit.evading = true
		_move_toward(unit, flee, dt, 1.0, 1.0)
		return

	if unit.team == BattleUnit.Team.FRIENDLY and _objective_for(unit.team):
		_refresh_objective_target(unit)
	elif not _has_valid_target(unit):
		unit.target_id = _find_nearest_enemy(unit)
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

	# In range: stand still and attack whenever the cooldown allows.
	var reach := _attack_reach(unit)
	if edge_distance <= reach:
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
		if unit.cooldown_remaining <= 0.0 and not _throw_fire_bomb(unit, target_position):
			_pending_attacks.append(Vector2i(unit.id, unit.target_id))
		return

	# Strafing out of a jam. Progress is not measured while doing this.
	if unit.sidestep_remaining > 0.0:
		unit.sidestep_remaining -= dt
		var side := 1.0 if unit.id % 2 == 0 else -1.0
		unit.position += direction.orthogonal() * side * unit.move_speed * SIDESTEP_SPEED_RATIO * dt
		return

	# Walk toward the target, never overshooting the point where it is in range.
	var step := minf(unit.move_speed * dt, edge_distance - reach)
	unit.position += direction * step
	unit.move_step_requested = step
	unit.edge_distance_before_move = edge_distance


## All attacks of a tick are decided first and applied together, so two units
## can kill each other on the same tick.
func _apply_attacks() -> void:
	for pair in _pending_attacks:
		var attacker := units[pair.x]
		if pair.y == BattleUnit.OBJECTIVE_TARGET:
			attacker.cooldown_remaining = attacker.attack_cooldown
			unit_attacked.emit(attacker.id, BattleUnit.OBJECTIVE_TARGET)
			_damage_objective(attacker)
			continue
		var target := units[pair.y]
		if not target.alive:
			continue
		attacker.cooldown_remaining = attacker.attack_cooldown
		var damage := calculate_damage(attacker, target, _incoming_damage_scale(target))
		unit_attacked.emit(attacker.id, target.id)
		inflict_damage(target, damage)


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
		if unit.alive:
			var correction := _separation[unit.id].limit_length(MAX_SEPARATION_PER_TICK)
			unit.position = _clamp_to_arena(unit.position + correction, unit.radius)


func _push_apart(a: BattleUnit, b: BattleUnit) -> void:
	var offset := b.position - a.position
	var min_distance := a.radius + b.radius + PERSONAL_SPACE
	if a.group_id != BattleUnit.NO_GROUP and a.group_id == b.group_id:
		var formation := groups[a.group_id].formation
		if formation != null:
			var relaxed := maxf(a.radius + b.radius, formation.front_spacing * 0.9)
			min_distance = minf(min_distance, relaxed)
	var distance_sq := offset.length_squared()
	if distance_sq >= min_distance * min_distance:
		return
	var distance := sqrt(distance_sq)
	var direction := offset / distance if distance > 0.0001 else _fallback_direction(a.id * 7919 + b.id)
	var push := direction * (min_distance - distance) * SEPARATION_STRENGTH * 0.5
	_separation[a.id] -= push
	_separation[b.id] += push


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
			var alternative := _find_nearest_enemy(unit, unit.target_id)
			if alternative != BattleUnit.NO_TARGET:
				unit.target_id = alternative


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


## Centre distance at which a nearby soldier counts as an immediate fight.
## Formations use their threat radius. Ungrouped soldiers use attack reach.
func _engagement_limit(unit: BattleUnit) -> float:
	var melee := unit.attack_range + unit.radius + BattleUnit.DEFAULT_RADIUS
	if unit.group_id == BattleUnit.NO_GROUP or unit.group_id >= groups.size():
		return melee
	var formation := groups[unit.group_id].formation
	if formation == null:
		return melee
	return maxf(formation.threat_radius, melee)


## A little past the engagement limit, so a soldier on the boundary does not
## swap between the objective and the same enemy every tick.
func _release_limit(unit: BattleUnit) -> float:
	return _engagement_limit(unit) + 12.0


func _sticky_enemy(unit: BattleUnit) -> bool:
	if unit.target_id < 0 or unit.target_id >= units.size():
		return false
	var current := units[unit.target_id]
	if not current.alive or current.team == unit.team:
		return false
	return unit.position.distance_to(current.position) <= _release_limit(unit)


func _nearest_engaged_enemy(unit: BattleUnit) -> int:
	var limit := _engagement_limit(unit)
	var best_id := BattleUnit.NO_TARGET
	var best_distance := limit
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var distance := unit.position.distance_to(other.position)
		if distance <= limit and (best_id == BattleUnit.NO_TARGET or distance < best_distance):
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
		unit.target_id = engaged
		return
	unit.target_id = BattleUnit.OBJECTIVE_TARGET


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
func _check_result() -> void:
	if _alive_counts[BattleUnit.Team.FRIENDLY] == 0:
		result = Result.DEFEAT
	elif objective != null and objective.destroyed:
		result = Result.DEFEAT if objective.kind == BattleObjectiveData.Kind.PROTECT else Result.VICTORY
	elif _objective_for(BattleUnit.Team.ENEMY) and elapsed + 0.000001 >= objective.survival_duration:
		result = Result.VICTORY
	elif objective == null and _alive_counts[BattleUnit.Team.ENEMY] == 0 and not _enemy_waves_pending():
		result = Result.VICTORY
	else:
		return
	battle_ended.emit(result)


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


var _counter_focus_valid := false


func _counter_focus(group: FormationGroup) -> Vector2:
	_counter_focus_valid = false
	if group.objective_group_id < 0 or group.objective_group_id >= groups.size():
		return Vector2.ZERO
	var target := groups[group.objective_group_id]
	if _living_count(target) <= 0:
		group.objective_group_id = -1
		return Vector2.ZERO
	_counter_focus_valid = true
	return _living_centroid(target)


class PendingEnemyReserve extends RefCounted:
	var unit_data: UnitData
	var ability: AbilityData
	var count := 0
	var multiplier := 1.0
	var doctrine := EngagementDoctrine.Kind.DISCIPLINED
	var spent := false


func _clamp_to_arena(point: Vector2, radius: float) -> Vector2:
	return Vector2(
		clampf(point.x, arena.position.x + radius, arena.end.x - radius),
		clampf(point.y, arena.position.y + radius, arena.end.y - radius)
	)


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
		if _group_member_evading(group):
			continue
		var focus := _counter_focus(group)
		var ahead := BattleUnit.NO_TARGET
		var marching := sample.team == BattleUnit.Team.FRIENDLY and _objective_for(sample.team) and not _counter_focus_valid
		if not _counter_focus_valid:
			if marching:
				focus = objective.position
			else:
				ahead = _nearest_ahead_of_point(group.anchor, group.facing, sample.team)
				if ahead == BattleUnit.NO_TARGET:
					ahead = _nearest_enemy_from_point(group.anchor, sample.team)
				if ahead == BattleUnit.NO_TARGET:
					continue
				focus = _hostile_position(ahead)
		# Nearby fighting is the whole formation's business. Hold the slots
		# while that fight lasts, and until soldiers have walked home, then
		# march on. A distant enemy does not keep the group waiting.
		if _uses_flexible(group) and not _counter_focus_valid and not marching and _flexible_group_holding(group):
			continue
		var desired := focus - group.anchor
		if desired.length_squared() > 0.0001:
			group.facing = _rotate_toward(group.facing, desired.normalized(), GROUP_TURN_RATE * dt)
		if _front_in_contact(group) and (not marching or _objective_blocks_front(group)):
			continue
		var pace := 1.0
		if _front_is_trailing(group):
			pace = clampf(group.formation.cohesion, 0.2, 1.0)
		# A line's cohesion does not wait, so an objective march slows while a
		# soldier is still out of their slot. Elimination marches are unchanged.
		if marching and _member_outside_leash(group):
			pace = minf(pace, 0.35)
		var speed := _slowest_speed(group) * group.formation.move_speed_scale * pace
		group.anchor = _clamp_to_arena(group.anchor + group.facing * speed * dt, BattleUnit.DEFAULT_RADIUS)


func _update_grouped_unit(unit: BattleUnit, dt: float) -> void:
	unit.cooldown_remaining = maxf(0.0, unit.cooldown_remaining - dt)
	unit.move_step_requested = 0.0
	unit.stuck_time = 0.0
	unit.sidestep_remaining = 0.0
	unit.evading = false
	var flee := _evade_destination(unit)
	if _has_evade:
		unit.evading = true
		_move_toward(unit, flee, dt, 1.0, 1.0)
		return
	var group := groups[unit.group_id]
	var formation := group.formation
	if formation == null:
		return
	var slot := group.slot_position(unit.home_offset)
	var threat_id := _nearest_enemy_within(unit, formation.threat_radius)
	var flexible := _uses_flexible(group)
	# Flexible ignores the formation's engaging-rank limit. Disciplined does not.
	var may_chase := flexible or (unit.rank < formation.engage_ranks and formation.engage != FormationData.EngageMode.LOCAL)
	var target_id := BattleUnit.NO_TARGET
	var defending := false
	if unit.team == BattleUnit.Team.FRIENDLY and _objective_for(unit.team):
		_refresh_objective_target(unit)
		target_id = unit.target_id
		defending = target_id != BattleUnit.OBJECTIVE_TARGET
	elif may_chase and _has_valid_target(unit):
		target_id = unit.target_id
	elif may_chase:
		target_id = _grouped_target(unit, group)
		if flexible and target_id == BattleUnit.NO_TARGET:
			target_id = _melee_target(unit)
			defending = target_id != BattleUnit.NO_TARGET
	elif threat_id != BattleUnit.NO_TARGET:
		target_id = threat_id
		defending = unit.rank >= formation.engage_ranks or formation.engage == FormationData.EngageMode.LOCAL
	if target_id == BattleUnit.NO_TARGET:
		unit.target_id = BattleUnit.NO_TARGET
		_move_toward(unit, slot, dt, formation.move_speed_scale, formation.cohesion)
		unit.facing = group.facing
		return
	unit.target_id = target_id
	var target_position := _hostile_position(target_id)
	var target_radius := _hostile_radius(target_id)
	var offset := target_position - unit.position
	var distance := offset.length()
	var direction := offset / distance if distance > 0.0001 else group.facing
	unit.facing = direction
	var edge_distance := distance - unit.radius - target_radius
	var reach := _attack_reach(unit)
	if edge_distance <= reach:
		if unit.cooldown_remaining <= 0.0 and not _throw_fire_bomb(unit, target_position):
			_pending_attacks.append(Vector2i(unit.id, target_id))
		return
	var desired := unit.position + direction * maxf(0.0, edge_distance - reach)
	if not defending:
		var leash := _engage_leash(unit, group)
		var from_slot := desired - slot
		if from_slot.length() > leash:
			desired = slot + from_slot.limit_length(leash)
	_move_toward(unit, desired, dt, formation.move_speed_scale, 1.0)


func _move_toward(unit: BattleUnit, destination: Vector2, dt: float, speed_scale: float, pace: float) -> void:
	var delta := destination - unit.position
	var distance := delta.length()
	if distance <= 0.01:
		return
	var step := minf(unit.move_speed * maxf(speed_scale, 0.0) * clampf(pace, 0.0, 1.0) * dt, distance)
	unit.position = _clamp_to_arena(unit.position + delta / distance * step, unit.radius)
	unit.move_step_requested = step


func _slot_leash(unit: BattleUnit, group: FormationGroup) -> float:
	return unit.radius + unit.attack_range + float(unit.rank) * group.formation.depth_spacing


func _engage_leash(unit: BattleUnit, group: FormationGroup) -> float:
	if _flexible_fight(unit, group):
		return EngagementDoctrine.ENGAGE_RADIUS
	return _slot_leash(unit, group)


func _uses_flexible(group: FormationGroup) -> bool:
	return group != null and group.doctrine == EngagementDoctrine.Kind.FLEXIBLE


## True while a nearby fight is in melee, or soldiers are still walking home
## and are not committed to another nearby fight. An approach toward a fight
## does not hold the anchor, so deeper ranks can come into range.
func _flexible_group_holding(group: FormationGroup) -> bool:
	var in_melee := false
	var coming_home := false
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive:
			continue
		var fighting := _flexible_fight(member, group)
		if fighting and _in_melee_with_current_target(member):
			in_melee = true
		elif not fighting and _outside_home(member, group):
			coming_home = true
	return in_melee or coming_home


func _in_melee_with_current_target(unit: BattleUnit) -> bool:
	if unit.target_id == BattleUnit.NO_TARGET:
		return false
	if unit.target_id != BattleUnit.OBJECTIVE_TARGET and (unit.target_id < 0 or unit.target_id >= units.size() or not units[unit.target_id].alive):
		return false
	var edge := unit.position.distance_to(_hostile_position(unit.target_id)) - unit.radius - _hostile_radius(unit.target_id)
	return edge <= unit.attack_range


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
			return BattleUnit.NO_TARGET
	if group.formation.engage == FormationData.EngageMode.LANE:
		return _nearest_in_lane(unit, group)
	return _nearest_ahead_of(unit, group.facing)


## A kept nearby target may sit a little outside the acquire radius so a
## soldier on the boundary does not drop the fight and pick it up again.
const FLEXIBLE_RELEASE := 24.0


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


## True when the current target is a nearby fight, so the soldier may leave
## the slot. A far target is only a march marker and keeps the short leash.
func _flexible_fight(unit: BattleUnit, group: FormationGroup) -> bool:
	if not _uses_flexible(group):
		return false
	if unit.target_id == BattleUnit.NO_TARGET:
		return false
	if unit.target_id != BattleUnit.OBJECTIVE_TARGET and (unit.target_id < 0 or unit.target_id >= units.size() or not units[unit.target_id].alive):
		return false
	var point := _hostile_position(unit.target_id)
	var slot := group.slot_position(unit.home_offset)
	if slot.distance_to(point) <= EngagementDoctrine.ENGAGE_RADIUS + FLEXIBLE_RELEASE:
		return true
	var edge := unit.position.distance_to(point) - unit.radius - _hostile_radius(unit.target_id)
	return edge <= unit.attack_range


func _flexible_nearby(unit: BattleUnit, group: FormationGroup) -> int:
	if not _uses_flexible(group):
		return BattleUnit.NO_TARGET
	var radius := EngagementDoctrine.ENGAGE_RADIUS
	var slot := group.slot_position(unit.home_offset)
	var best_id := BattleUnit.NO_TARGET
	var best_attackers := 0
	var best_distance := INF
	var candidates := 0
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		if not _flexible_candidate(unit, slot, other.position, other.radius, radius):
			continue
		candidates += 1
		var distance := slot.distance_to(other.position)
		if _flexible_prefers(unit, other.id, distance, best_id, best_attackers, best_distance):
			best_id = other.id
			best_attackers = _flexible_attackers(unit.team, other.id, unit.id)
			best_distance = distance
	if _objective_for(unit.team) and _flexible_candidate(unit, slot, objective.position, objective.radius, radius):
		candidates += 1
		var objective_distance := slot.distance_to(objective.position)
		if _flexible_prefers(unit, BattleUnit.OBJECTIVE_TARGET, objective_distance, best_id, best_attackers, best_distance):
			best_id = BattleUnit.OBJECTIVE_TARGET
			best_attackers = _flexible_attackers(unit.team, BattleUnit.OBJECTIVE_TARGET, unit.id)
	return best_id


func _flexible_candidate_count(unit: BattleUnit, group: FormationGroup) -> int:
	if not _uses_flexible(group):
		return 0
	var radius := EngagementDoctrine.ENGAGE_RADIUS
	var slot := group.slot_position(unit.home_offset)
	var count := 0
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		if _flexible_candidate(unit, slot, other.position, other.radius, radius):
			count += 1
	if _objective_for(unit.team) and _flexible_candidate(unit, slot, objective.position, objective.radius, radius):
		count += 1
	return count


func _flexible_candidate(unit: BattleUnit, slot: Vector2, point: Vector2, point_radius: float, radius: float) -> bool:
	if slot.distance_to(point) <= radius:
		return true
	var edge := unit.position.distance_to(point) - unit.radius - point_radius
	return edge <= unit.attack_range


func _flexible_prefers(unit: BattleUnit, candidate_id: int, distance: float, best_id: int, best_attackers: int, best_distance: float) -> bool:
	if best_id == BattleUnit.NO_TARGET:
		return true
	var attackers := _flexible_attackers(unit.team, candidate_id, unit.id)
	if attackers != best_attackers:
		return attackers < best_attackers
	if absf(distance - best_distance) > 0.5:
		return distance < best_distance
	return candidate_id < best_id


## Anyone already committed to this target, whether or not they are in range yet.
func _flexible_attackers(team: BattleUnit.Team, target_id: int, except_id: int) -> int:
	var count := 0
	for other in units:
		if not other.alive or other.team != team or other.id == except_id:
			continue
		if other.target_id == target_id:
			count += 1
	return count


func _melee_target(unit: BattleUnit) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_edge := unit.attack_range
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


func _nearest_in_lane(unit: BattleUnit, group: FormationGroup) -> int:
	var lane := group.formation.lane_width
	if lane <= 0.0:
		return _nearest_ahead_of(unit, group.facing)
	var across := -group.facing.orthogonal()
	var slot := group.slot_position(unit.home_offset)
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := INF
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var to_slot := other.position - slot
		if to_slot.dot(group.facing) < -unit.radius:
			continue
		if absf(to_slot.dot(across)) > lane:
			continue
		var distance_sq := unit.position.distance_squared_to(other.position)
		if distance_sq < best_distance_sq:
			best_distance_sq = distance_sq
			best_id = other.id
	return _consider_objective(unit.position, best_id, best_distance_sq, unit.team, group.facing, slot, across, lane)


func _nearest_ahead_of(unit: BattleUnit, facing: Vector2) -> int:
	return _nearest_ahead_of_point(unit.position, facing, unit.team)


func _nearest_ahead_of_point(origin: Vector2, facing: Vector2, team: BattleUnit.Team) -> int:
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := INF
	for other in units:
		if not other.alive or other.team == team:
			continue
		var to_other := other.position - origin
		if to_other.dot(facing) <= 0.0:
			continue
		var distance_sq := to_other.length_squared()
		if distance_sq < best_distance_sq:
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


func _nearest_enemy_within(unit: BattleUnit, radius: float) -> int:
	if radius <= 0.0:
		return BattleUnit.NO_TARGET
	var limit_sq := radius * radius
	var best_id := BattleUnit.NO_TARGET
	var best_distance_sq := limit_sq
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var distance_sq := unit.position.distance_squared_to(other.position)
		if distance_sq <= limit_sq and (best_id == BattleUnit.NO_TARGET or distance_sq < best_distance_sq):
			best_distance_sq = distance_sq
			best_id = other.id
	return _consider_objective(unit.position, best_id, best_distance_sq, unit.team, Vector2.ZERO, Vector2.INF, Vector2.ZERO, -1.0, limit_sq)


func _enemy_in_attack_range(unit: BattleUnit) -> bool:
	for other in units:
		if not other.alive or other.team == unit.team:
			continue
		var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
		if edge <= unit.attack_range:
			return true
	if _objective_for(unit.team):
		var objective_edge := unit.position.distance_to(objective.position) - unit.radius - objective.radius
		if objective_edge <= unit.attack_range:
			return true
	return false


func _outside_home(unit: BattleUnit, group: FormationGroup) -> bool:
	return unit.position.distance_to(group.slot_position(unit.home_offset)) > _slot_leash(unit, group) + 4.0


func _member_outside_leash(group: FormationGroup) -> bool:
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive:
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
		if not member.alive or member.rank >= ranks:
			continue
		var edge := member.position.distance_to(objective.position) - member.radius - objective.radius
		if edge <= member.attack_range:
			return true
	return false


func _front_in_contact(group: FormationGroup) -> bool:
	var ranks := maxi(1, group.formation.engage_ranks)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.rank >= ranks:
			continue
		if _enemy_in_attack_range(member):
			return true
	return false


func _front_is_trailing(group: FormationGroup) -> bool:
	var limit := maxf(group.formation.depth_spacing, group.formation.front_spacing) * 0.75
	var ranks := maxi(1, group.formation.engage_ranks)
	for member_id in group.member_ids:
		var member := units[member_id]
		if not member.alive or member.rank >= ranks:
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
