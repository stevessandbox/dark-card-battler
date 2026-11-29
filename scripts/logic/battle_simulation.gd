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

enum Result { ONGOING, VICTORY, DEFEAT }

## Simulation step. Fixed so results never depend on the frame rate.
const TICK_SECONDS := 1.0 / 60.0
## If the game stalls, drop the backlog instead of running a huge catch-up burst.
const MAX_TICKS_PER_ADVANCE := 10

## Every hit does at least this much, so a fight can never stall on high defense.
const MIN_DAMAGE := 1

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

var _accumulator := 0.0
var _alive_counts: Array[int] = [0, 0]
var _max_radius := BattleUnit.DEFAULT_RADIUS
## (attacker_id, target_id) pairs collected during a tick, applied together.
var _pending_attacks: Array[Vector2i] = []
var _separation := PackedVector2Array()
var _grid: Dictionary = {}


func _init(battle_arena: Rect2) -> void:
	arena = battle_arena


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


func get_unit(unit_id: int) -> BattleUnit:
	if unit_id < 0 or unit_id >= units.size():
		return null
	return units[unit_id]


func alive_count(team: BattleUnit.Team) -> int:
	return _alive_counts[team]


## The one place that decides how much damage a hit does. Rebalance here.
static func calculate_damage(attacker: BattleUnit, target: BattleUnit) -> int:
	return maxi(MIN_DAMAGE, attacker.attack + attacker.ability_power - target.defense)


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
	for unit in units:
		if unit.alive:
			_update_unit(unit, TICK_SECONDS)
	_apply_attacks()
	_separate_units()
	_update_stuck_state(TICK_SECONDS)
	_check_result()


func _update_unit(unit: BattleUnit, dt: float) -> void:
	unit.cooldown_remaining = maxf(0.0, unit.cooldown_remaining - dt)
	unit.move_step_requested = 0.0

	if not _has_valid_target(unit):
		unit.target_id = _find_nearest_enemy(unit)
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
		if unit.target_id == BattleUnit.NO_TARGET:
			return

	var target := units[unit.target_id]
	var offset := target.position - unit.position
	var distance := offset.length()
	var direction := offset / distance if distance > 0.0001 else _fallback_direction(unit.id)
	unit.facing = direction
	var edge_distance := distance - unit.radius - target.radius

	# In range: stand still and attack whenever the cooldown allows.
	if edge_distance <= unit.attack_range:
		unit.stuck_time = 0.0
		unit.sidestep_remaining = 0.0
		if unit.cooldown_remaining <= 0.0:
			_pending_attacks.append(Vector2i(unit.id, target.id))
		return

	# Strafing out of a jam. Progress is not measured while doing this.
	if unit.sidestep_remaining > 0.0:
		unit.sidestep_remaining -= dt
		var side := 1.0 if unit.id % 2 == 0 else -1.0
		unit.position += direction.orthogonal() * side * unit.move_speed * SIDESTEP_SPEED_RATIO * dt
		return

	# Walk toward the target, never overshooting the point where it is in range.
	var step := minf(unit.move_speed * dt, edge_distance - unit.attack_range)
	unit.position += direction * step
	unit.move_step_requested = step
	unit.edge_distance_before_move = edge_distance


## All attacks of a tick are decided first and applied together, so two units
## can kill each other on the same tick.
func _apply_attacks() -> void:
	for pair in _pending_attacks:
		var attacker := units[pair.x]
		var target := units[pair.y]
		if not target.alive:
			continue
		attacker.cooldown_remaining = attacker.attack_cooldown
		var damage := calculate_damage(attacker, target)
		target.health = maxi(0, target.health - damage)
		unit_attacked.emit(attacker.id, target.id)
		unit_damaged.emit(target.id, damage)
		if target.health == 0:
			target.alive = false
			_alive_counts[target.team] -= 1
			unit_died.emit(target.id)


func _has_valid_target(unit: BattleUnit) -> bool:
	return unit.target_id != BattleUnit.NO_TARGET and units[unit.target_id].alive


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
	return best_id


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
		if not _has_valid_target(unit):
			unit.stuck_time = 0.0
			continue
		var target := units[unit.target_id]
		var edge_now := unit.position.distance_to(target.position) - unit.radius - target.radius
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


## Defeat is checked first, so if both sides die on the same tick it is a defeat.
func _check_result() -> void:
	if _alive_counts[BattleUnit.Team.FRIENDLY] == 0:
		result = Result.DEFEAT
	elif _alive_counts[BattleUnit.Team.ENEMY] == 0:
		result = Result.VICTORY
	else:
		return
	battle_ended.emit(result)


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
