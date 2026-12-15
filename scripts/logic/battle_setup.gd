class_name BattleSetup
extends RefCounted
## Builds a BattleSimulation from content definitions and lays units out.
##
## It never touches autoloads: the caller passes in the content registry (the
## GameData autoload), so this file compiles and runs anywhere, including tests.
## It is also the temporary home of the hard-coded first battle: later,
## encounters decide who fights, and create_first_battle() goes away.

## Baseline battlefield. Environments scale this; the centre stays put.
const ARENA := Rect2(-80.0, -5.0, 1440.0, 780.0)
## Distance between neighbouring soldiers in a formation.
const FORMATION_SPACING := 48.0
## Distance from the arena centre line to a team's first column.
const FORMATION_CENTER_GAP := 240.0

const FIRST_BATTLE_FOOTMEN := 3
const FIRST_BATTLE_GOBLINS := 5


## `content` is the GameData autoload (anything with get_unit / get_enemy /
## get_ability). Returns an empty simulation and logs an error if content is missing.
static func create_first_battle(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)

	var footman: UnitData = content.get_unit(&"footman")
	var goblin: EnemyData = content.get_enemy(&"goblin")
	if footman == null or goblin == null:
		push_error("BattleSetup: missing 'footman' unit or 'goblin' enemy definition.")
		return simulation
	var goblin_unit: UnitData = content.get_unit(goblin.unit_id)
	if goblin_unit == null:
		push_error("BattleSetup: goblin refers to unknown unit '%s'." % goblin.unit_id)
		return simulation

	spawn_group(simulation, footman, _basic_ability(content, footman), BattleUnit.Team.FRIENDLY, FIRST_BATTLE_FOOTMEN)
	spawn_group(simulation, goblin_unit, _basic_ability(content, goblin_unit), BattleUnit.Team.ENEMY, FIRST_BATTLE_GOBLINS, goblin.stat_multiplier)
	return simulation


## Builds a battle for the player's current army. It only READS the army and
## never changes it, so restarting a battle can never alter populations or
## deployment choices. Every deployed unit type brings its entire owned
## population. Each deployed type gets its own formation block: earlier slots
## stand closer to the enemy, and a later type starts behind the previous
## type's columns, so two types never share a column. A single deployed type
## uses the same coordinates as formation_positions().
## The enemy side defaults to the same fixed group of Goblins as the first battle;
## a campaign encounter passes its own enemy definition, count and extra stat
## multiplier (which stacks on the enemy definition's own multiplier).
## `formation_offsets` shifts a deployed type's whole block from its default
## spot. An empty dictionary (the default) keeps today's coordinates. Offsets are
## not read from the army.
static func create_battle(
	content: Object,
	army: ArmyState,
	preparation: BattlePreparation,
	enemy_id: StringName = &"goblin",
	enemy_count: int = FIRST_BATTLE_GOBLINS,
	enemy_stat_multiplier: float = 1.0,
	enemy_formation: FormationData = null,
	enemy_doctrine: String = "",
	arena: Rect2 = ARENA,
	enemy_seeks_battle: bool = false
) -> BattleSimulation:
	var simulation := BattleSimulation.new(arena)

	var layout := friendly_positions(content, army, preparation, {}, arena)
	if preparation != null:
		for entry in preparation.entries():
			if not layout.has(entry.unit_id):
				continue
			var unit_data: UnitData = content.get_unit(entry.unit_id)
			var ability := _basic_ability(content, unit_data)
			var points: PackedVector2Array = layout[entry.unit_id]
			for point in points:
				simulation.add_unit(unit_data, ability, BattleUnit.Team.FRIENDLY, point)

	var enemy: EnemyData = content.get_enemy(enemy_id)
	var enemy_unit: UnitData = null
	if enemy != null:
		enemy_unit = content.get_unit(enemy.unit_id)
	if enemy_unit == null:
		push_error("BattleSetup: missing '%s' enemy definition or its unit." % enemy_id)
		return simulation
	_spawn_enemies(simulation, enemy_unit, _basic_ability(content, enemy_unit), enemy_count, enemy.stat_multiplier * enemy_stat_multiplier, enemy_formation, EngagementDoctrine.parse(enemy_doctrine, EngagementDoctrine.Kind.DISCIPLINED), enemy_seeks_battle)
	return simulation


## Builds the battle for a campaign encounter (a Battle or Boss map node). The
## node decides the enemy side; the army is only read, as in create_battle().
## An empty enemy formation id deploys the Line. create_battle() without a
## formation, and the first battle, stay ungrouped.
static func create_encounter_battle(
	content: Object,
	army: ArmyState,
	encounter: MapNodeData,
	preparation: BattlePreparation,
	arena: Rect2 = ARENA
) -> BattleSimulation:
	var formation_id := &"" if encounter == null else encounter.enemy_formation_id
	var doctrine_text := "" if encounter == null else encounter.enemy_doctrine
	var doctrine := EngagementDoctrine.parse(doctrine_text, EngagementDoctrine.Kind.DISCIPLINED)
	var enemy_id: StringName = &"goblin" if encounter == null else encounter.enemy_id
	var enemy_count := FIRST_BATTLE_GOBLINS if encounter == null else encounter.enemy_count
	var enemy_scale := 1.0 if encounter == null else encounter.enemy_stat_multiplier
	var simulation := create_battle(content, army, preparation, enemy_id, enemy_count, enemy_scale, resolve_enemy_formation(content, formation_id), doctrine_text, arena, true)
	if encounter != null and encounter.type == MapNodeData.Type.BOSS:
		simulation.protect_enemies_from_charm()
	if encounter != null:
		schedule_enemy_waves(simulation, content, encounter.reinforcement_waves, encounter.enemy_stat_multiplier, doctrine)
		schedule_enemy_reserves(simulation, content, encounter.reserve_stacks, encounter.enemy_stat_multiplier, encounter.counter_response_delay, doctrine)
		attach_objective(simulation, encounter.objective)
		apply_terrain(simulation, content, encounter.terrain_id)
	return simulation


## Default friendly blocks plus any per-type offset. Keys are unit ids, values
## are the soldier positions. A zero offset reproduces formation_positions().
## Default blocks in the preparation's entry order. Each centre already includes
## its column shift. `offsets` moves a block further, for the older shift tests.
static func friendly_positions(content: Object, army: ArmyState, preparation: BattlePreparation, offsets: Dictionary = {}, arena: Rect2 = ARENA) -> Dictionary:
	var layout := {}
	if army == null or preparation == null:
		return layout
	for entry in preparation.entries():
		var unit_data: UnitData = content.get_unit(entry.unit_id)
		if unit_data == null:
			push_error("BattleSetup: prepared unit '%s' has no definition." % entry.unit_id)
			continue
		var count := army.get_owned(entry.unit_id)
		if count <= 0:
			continue
		var extra: Vector2 = offsets.get(entry.unit_id, Vector2.ZERO)
		layout[entry.unit_id] = positions_around(count, entry.center + extra, arena)
	return layout


## Centres for `unit_ids` in order, using the same column shifts as the old
## deployment list. An empty formation id keeps the default block.
static func preparation_from_order(army: ArmyState, unit_ids: Array, offsets: Dictionary = {}, arena: Rect2 = ARENA) -> BattlePreparation:
	var preparation := BattlePreparation.new(&"")
	if army == null:
		return preparation
	var column_offset := 0
	for raw in unit_ids:
		var unit_id := StringName(raw)
		var count := army.get_owned(unit_id)
		if count <= 0:
			continue
		var extra: Vector2 = offsets.get(unit_id, Vector2.ZERO)
		var shift := Vector2(-column_offset * FORMATION_SPACING, 0.0) + extra
		preparation.place(unit_id, block_center(count, arena) + shift, &"")
		column_offset += _columns_for(count, arena)
	return preparation


## Applies `proposed` to one deployed type when every soldier stays in the
## friendly half and the block does not overlap another type. Otherwise the
## offsets are returned unchanged.
static func try_shift_formation(
	content: Object,
	army: ArmyState,
	preparation: BattlePreparation,
	offsets: Dictionary,
	unit_id: StringName,
	proposed: Vector2,
	arena: Rect2 = ARENA
) -> Dictionary:
	if army == null or preparation == null or not preparation.has(unit_id):
		return offsets
	var trial := offsets.duplicate()
	trial[unit_id] = proposed
	var layout: Dictionary = friendly_positions(content, army, preparation, trial, arena)
	if not layout.has(unit_id):
		return offsets
	var moved: PackedVector2Array = layout[unit_id]
	for point in moved:
		if not _in_friendly_half(point, arena):
			return offsets
	if _blocks_overlap(layout):
		return offsets
	return trial


## Centre of the default friendly block for this many soldiers.
static func block_center(count: int, arena: Rect2 = ARENA) -> Vector2:
	var points := formation_positions(count, arena, BattleUnit.Team.FRIENDLY)
	if points.is_empty():
		return arena.get_center()
	var total := Vector2.ZERO
	for point in points:
		total += point
	return total / float(points.size())


## A friendly column shifted so its leftmost soldier stands on the left edge.
## Reinforcements spawn here and walk in. They are not moved to the centre.
## Passing no formation keeps this default block.
static func reinforcement_positions(count: int, arena: Rect2 = ARENA) -> PackedVector2Array:
	return _shift_to_friendly_edge(formation_positions(count, arena, BattleUnit.Team.FRIENDLY), arena)


## The same edge entry, using a chosen formation's shape. Null keeps the default block.
## The shape is the normal layout, facing the enemy, centred on the arena's
## vertical middle, then shifted so the rearmost soldier stands on the left edge.
static func reinforcement_positions_for(formation: FormationData, count: int, arena: Rect2 = ARENA) -> PackedVector2Array:
	if formation == null:
		return reinforcement_positions(count, arena)
	var centre := Vector2(arena.get_center().x, arena.get_center().y)
	return _shift_to_friendly_edge(FormationLayout.positions(formation, count, Vector2.RIGHT, centre), arena)


static func _shift_to_friendly_edge(placed: PackedVector2Array, arena: Rect2 = ARENA) -> PackedVector2Array:
	if placed.is_empty():
		return placed
	var min_x := placed[0].x
	for point in placed:
		min_x = minf(min_x, point.x)
	var shift := (arena.position.x + BattleUnit.DEFAULT_RADIUS) - min_x
	var shifted := PackedVector2Array()
	for point in placed:
		shifted.append(point + Vector2(shift, 0.0))
	return shifted


## Appends every owned soldier of one type along the friendly edge. Returns how
## many were added. Does nothing when the type has no definition or no soldiers.
## A null formation keeps the default block.
static func add_reinforcements(simulation: BattleSimulation, content: Object, army: ArmyState, unit_id: StringName, formation: FormationData = null) -> int:
	if simulation == null or army == null or content == null:
		return 0
	var count := army.get_owned(unit_id)
	if count <= 0:
		return 0
	var unit_data: UnitData = content.get_unit(unit_id)
	if unit_data == null:
		return 0
	var ability := _basic_ability(content, unit_data)
	var before := simulation.units.size()
	var ids: Array[int] = []
	for point in reinforcement_positions_for(formation, count, simulation.arena):
		var unit := simulation.add_unit(unit_data, ability, BattleUnit.Team.FRIENDLY, point)
		ids.append(unit.id)
	if formation != null and not ids.is_empty():
		simulation.add_group(formation, Vector2.RIGHT, ids, army.get_doctrine(unit_id))
	return simulation.units.size() - before


## The default block translated so its centre sits on `center`.
static func positions_around(count: int, center: Vector2, arena: Rect2 = ARENA) -> PackedVector2Array:
	var delta := center - block_center(count, arena)
	var placed := PackedVector2Array()
	for point in formation_positions(count, arena, BattleUnit.Team.FRIENDLY):
		placed.append(point + delta)
	return placed


## Moves or adds one type's formation centre. Rejects anything that leaves the
## friendly half or overlaps another placed type. Does not read or change which
## types ArmyState has marked deployed.
static func try_place_center(army: ArmyState, centers: Dictionary, unit_id: StringName, center: Vector2, formations: Dictionary = {}, arena: Rect2 = ARENA) -> Dictionary:
	if army == null or army.get_owned(unit_id) <= 0:
		return centers
	var trial := centers.duplicate()
	trial[unit_id] = center
	if not layout_fits(army, trial, formations, arena):
		return centers
	return trial


## True when every soldier of these centres, drawn with the given formations,
## stays in the friendly half and the groups do not overlap. A type with no
## formation entry keeps the default block.
static func layout_fits(army: ArmyState, centers: Dictionary, formations: Dictionary = {}, arena: Rect2 = ARENA) -> bool:
	if army == null:
		return false
	var layout := _layout_from_centers(army, centers, formations, arena)
	for unit_id in centers:
		if army.get_owned(unit_id) <= 0:
			continue
		if not layout.has(unit_id):
			return false
		var points: PackedVector2Array = layout[unit_id]
		for point in points:
			if not _in_friendly_half(point, arena):
				return false
	return not _blocks_overlap(layout)


static func _layout_from_centers(army: ArmyState, centers: Dictionary, formations: Dictionary = {}, arena: Rect2 = ARENA) -> Dictionary:
	var layout := {}
	for unit_id in centers:
		var count := army.get_owned(unit_id)
		if count <= 0:
			continue
		var formation: FormationData = formations.get(unit_id)
		if formation == null:
			layout[unit_id] = positions_around(count, centers[unit_id], arena)
		else:
			layout[unit_id] = FormationLayout.positions(formation, count, Vector2.RIGHT, centers[unit_id])
	return layout


## Builds a battle from preparation centres (unit id -> formation centre). Counts
## come from ownership. ArmyState's deployed list is not consulted.
static func create_prepared_battle(
	content: Object,
	army: ArmyState,
	centers: Dictionary,
	enemy_id: StringName = &"goblin",
	enemy_count: int = FIRST_BATTLE_GOBLINS,
	enemy_stat_multiplier: float = 1.0,
	formations: Dictionary = {},
	enemy_formation_id: StringName = &"",
	reinforcement_waves: Array = [],
	reserve_stacks: Array = [],
	counter_response_delay: float = 8.0,
	objective: BattleObjectiveData = null,
	terrain_id: StringName = &"",
	enemy_doctrine: String = "",
	arena: Rect2 = ARENA
) -> BattleSimulation:
	var simulation := BattleSimulation.new(arena)
	var layout := _layout_from_centers(army, centers, formations, arena)
	for unit_id in centers:
		if not layout.has(unit_id):
			continue
		var unit_data: UnitData = content.get_unit(unit_id)
		if unit_data == null:
			push_error("BattleSetup: prepared unit '%s' has no definition." % unit_id)
			continue
		var ability := _basic_ability(content, unit_data)
		var points: PackedVector2Array = layout[unit_id]
		var ids: Array[int] = []
		for point in points:
			var unit := simulation.add_unit(unit_data, ability, BattleUnit.Team.FRIENDLY, point)
			ids.append(unit.id)
		var formation: FormationData = formations.get(unit_id)
		if formation != null and not ids.is_empty():
			simulation.add_group(formation, Vector2.RIGHT, ids, army.get_doctrine(unit_id))

	var enemy: EnemyData = content.get_enemy(enemy_id)
	var enemy_unit: UnitData = null
	if enemy != null:
		enemy_unit = content.get_unit(enemy.unit_id)
	if enemy_unit == null:
		push_error("BattleSetup: missing '%s' enemy definition or its unit." % enemy_id)
		return simulation
	var doctrine := EngagementDoctrine.parse(enemy_doctrine, EngagementDoctrine.Kind.DISCIPLINED)
	_spawn_enemies(simulation, enemy_unit, _basic_ability(content, enemy_unit), enemy_count, enemy.stat_multiplier * enemy_stat_multiplier, resolve_enemy_formation(content, enemy_formation_id), doctrine, true)
	schedule_enemy_waves(simulation, content, reinforcement_waves, enemy_stat_multiplier, doctrine)
	schedule_enemy_reserves(simulation, content, reserve_stacks, enemy_stat_multiplier, counter_response_delay, doctrine)
	attach_objective(simulation, objective)
	apply_terrain(simulation, content, terrain_id)
	return simulation


## True when a soldier centre sits in the friendly half, inset by a body radius.
static func in_friendly_half(point: Vector2, arena: Rect2 = ARENA) -> bool:
	return _in_friendly_half(point, arena)


static func _in_friendly_half(point: Vector2, arena: Rect2 = ARENA) -> bool:
	var radius := BattleUnit.DEFAULT_RADIUS
	var center_x := arena.get_center().x
	return point.x >= arena.position.x + radius \
		and point.x <= center_x - radius \
		and point.y >= arena.position.y + radius \
		and point.y <= arena.end.y - radius


static func _blocks_overlap(layout: Dictionary) -> bool:
	var min_distance_sq := (BattleUnit.DEFAULT_RADIUS * 2.0) * (BattleUnit.DEFAULT_RADIUS * 2.0) - 0.01
	var ids: Array = layout.keys()
	for a in ids.size():
		for b in range(a + 1, ids.size()):
			var first: PackedVector2Array = layout[ids[a]]
			var second: PackedVector2Array = layout[ids[b]]
			for pa in first:
				for pb in second:
					if pa.distance_squared_to(pb) < min_distance_sq:
						return true
	return false


## Empty, or an unknown id, resolves to the Line. A missing Line resource
## returns null and the caller keeps the ungrouped column.
static func resolve_enemy_formation(content: Object, formation_id: StringName) -> FormationData:
	if content == null:
		return null
	var id := formation_id if formation_id != &"" else &"line"
	var formation: FormationData = content.get_formation(id)
	if formation == null and id != &"line":
		formation = content.get_formation(&"line")
	return formation


## Enemy soldiers in `formation`, facing the player. A Line is centred on the
## old enemy column, so its slots match that column. Other shapes use the same
## centre, then shift inward if they would leave the enemy half or the arena.
static func enemy_formation_positions(formation: FormationData, count: int, arena: Rect2 = ARENA) -> PackedVector2Array:
	if formation == null or count <= 0:
		return PackedVector2Array()
	var legacy := formation_positions(count, arena, BattleUnit.Team.ENEMY)
	return _fit_enemy_half(FormationLayout.positions(formation, count, Vector2.LEFT, _centroid(legacy, arena)), arena)


## A reinforcement block on the enemy edge, facing the player.
## entry_offset.y moves it off the vertical centre. entry_offset.x pulls it
## in from the edge (negative) or toward it (positive) before the half is fitted.
static func enemy_entry_positions(formation: FormationData, count: int, entry_offset: Vector2 = Vector2.ZERO, arena: Rect2 = ARENA) -> PackedVector2Array:
	if formation == null or count <= 0:
		return PackedVector2Array()
	var centre := Vector2(0.0, arena.get_center().y + entry_offset.y)
	var placed := FormationLayout.positions(formation, count, Vector2.LEFT, centre)
	var high_x := placed[0].x
	for point in placed:
		high_x = maxf(high_x, point.x)
	var edge_x := arena.end.x - BattleUnit.DEFAULT_RADIUS + entry_offset.x
	var shift := Vector2(edge_x - high_x, 0.0)
	var shifted := PackedVector2Array()
	for point in placed:
		shifted.append(point + shift)
	return _fit_enemy_half(shifted, arena)


## Copies wave data onto the simulation. Spawning happens later, from ticks.
## An empty list leaves the battle unchanged.
static func schedule_enemy_waves(simulation: BattleSimulation, content: Object, waves: Array, encounter_multiplier: float, doctrine: int = EngagementDoctrine.Kind.DISCIPLINED) -> void:
	if simulation == null or content == null:
		return
	for wave in waves:
		if wave == null or wave.entry_side != ReinforcementWaveData.EntrySide.ENEMY_EDGE:
			continue
		var formation := resolve_enemy_formation(content, wave.formation_id)
		var pending := BattleSimulation.PendingEnemyWave.new()
		pending.arrival_time = wave.arrival_time
		pending.formation = formation
		pending.doctrine = EngagementDoctrine.parse(wave.doctrine, doctrine)
		for stack in wave.stacks:
			if stack == null or stack.count <= 0:
				continue
			var enemy: EnemyData = content.get_enemy(stack.enemy_id)
			if enemy == null:
				push_error("BattleSetup: reinforcement enemy '%s' has no definition." % stack.enemy_id)
				continue
			var unit_data: UnitData = content.get_unit(enemy.unit_id)
			if unit_data == null:
				push_error("BattleSetup: reinforcement enemy '%s' has no unit." % stack.enemy_id)
				continue
			var ability := _basic_ability(content, unit_data)
			var multiplier := enemy.stat_multiplier * encounter_multiplier
			for _i in stack.count:
				pending.unit_data.append(unit_data)
				pending.abilities.append(ability)
				pending.multipliers.append(multiplier)
		if pending.unit_data.is_empty():
			continue
		pending.positions = enemy_entry_positions(formation, pending.unit_data.size(), wave.entry_offset, simulation.arena)
		simulation.add_enemy_wave(pending)


## Loads the finite reserve pool and the formations the matchup table can ask for.
## Dispatch itself happens later, from simulation ticks. An empty pool does nothing.
static func apply_terrain(simulation: BattleSimulation, content: Object, terrain_id: StringName) -> void:
	if simulation == null or content == null or terrain_id == &"":
		return
	var data: TerrainData = content.get_terrain(terrain_id)
	if data != null:
		simulation.terrain.data = data


## The eight hand-built development fields. A data trial is not one of these.
static func is_scripted_development_trial(trial_id: StringName) -> bool:
	return trial_id == &"hazard" or trial_id == &"environment" or trial_id == &"snow" or trial_id == &"formation_hazard" or trial_id == &"village_outskirts" or trial_id == &"archer_support" or trial_id == &"ranged_formation" or trial_id == &"enemy_wedge"


## Builds one of the eight development fields. Any other id returns null.
static func create_scripted_development_trial(content: Object, trial_id: StringName, impact: Vector2) -> BattleSimulation:
	var profile: FireBombProfile = null
	if content != null:
		var bomb: AbilityData = content.get_ability(&"fire_bomb")
		if bomb != null:
			profile = bomb.fire_bomb
	if trial_id == &"environment":
		return create_environment_trial(content, &"dry", profile, impact)
	if trial_id == &"snow":
		return create_hazard_trial(content, &"snow", profile, impact)
	if trial_id == &"formation_hazard":
		return create_formation_hazard_trial(content, profile)
	if trial_id == &"village_outskirts":
		return create_first_battle(content)
	if trial_id == &"archer_support":
		return create_archer_support_trial(content)
	if trial_id == &"ranged_formation":
		return create_ranged_formation_trial(content)
	if trial_id == &"enemy_wedge":
		return create_enemy_wedge_trial(content)
	if trial_id == &"hazard":
		return create_hazard_trial(content, &"dry", profile, impact)
	return null


## A small field with one friendly, one enemy in the burst, and one enemy in a
## formation who can see the warning. Not a campaign node.
static func create_hazard_trial(content: Object, terrain_id: StringName, profile: FireBombProfile, impact: Vector2) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, terrain_id)
	var footman: UnitData = content.get_unit(&"footman")
	var goblin: UnitData = content.get_unit(&"slimebug")
	var strike: AbilityData = content.get_ability(&"strike")
	simulation.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, impact)
	var defender := simulation.add_unit(goblin, strike, BattleUnit.Team.ENEMY, impact + Vector2(8.0, 0.0))
	simulation.add_unit(goblin, strike, BattleUnit.Team.ENEMY, Vector2(220.0, 180.0))
	var line: FormationData = content.get_formation(&"line")
	simulation.add_group(line, Vector2.LEFT, [defender.id])
	simulation.launch_fire_bomb(impact + Vector2(-180.0, 0.0), impact, profile)
	return simulation


## The hazard trial plus a Poison Cloud and a friendly line beside it.
## Still not a campaign node. The cloud is off the bomb so the two can be watched apart.
static func create_environment_trial(content: Object, terrain_id: StringName, profile: FireBombProfile, impact: Vector2) -> BattleSimulation:
	var simulation := create_hazard_trial(content, terrain_id, profile, impact)
	var footman: UnitData = content.get_unit(&"footman")
	var strike: AbilityData = content.get_ability(&"strike")
	var line: FormationData = content.get_formation(&"line")
	var cloud_at := Vector2(420.0, 220.0)
	var ids: Array[int] = []
	for index in 3:
		var unit := simulation.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, cloud_at + Vector2(0.0, (index - 1) * 36.0))
		ids.append(unit.id)
	simulation.add_group(line, Vector2.RIGHT, ids)
	simulation.add_poison_cloud(cloud_at, 48.0, 4.0, 4, 0.5)
	return simulation


## Forty soldiers, mixed formations and doctrines, on dry ground.
## One bomb arrives quickly and lights Burning Ground. A poison cloud sits
## between the armies. A second bomb is launched from far enough away that it
## arrives after the first burst, using the same flight rules.
## Not a campaign node. Only the two existing unit types are available.
static func create_formation_hazard_trial(content: Object, profile: FireBombProfile) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, &"dry")
	var footman: UnitData = content.get_unit(&"footman")
	var goblin: UnitData = content.get_unit(&"slimebug")
	var strike: AbilityData = content.get_ability(&"strike")
	var line: FormationData = content.get_formation(&"line")
	var phalanx: FormationData = content.get_formation(&"phalanx")
	var wedge: FormationData = content.get_formation(&"wedge")
	var column: FormationData = content.get_formation(&"column")
	var loose: FormationData = content.get_formation(&"loose")
	_add_formed_block(simulation, footman, strike, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(280.0, 230.0), 6, EngagementDoctrine.Kind.FLEXIBLE)
	_add_formed_block(simulation, footman, strike, BattleUnit.Team.FRIENDLY, phalanx, Vector2.RIGHT, Vector2(280.0, 540.0), 6, EngagementDoctrine.Kind.DISCIPLINED)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.FRIENDLY, wedge, Vector2.RIGHT, Vector2(460.0, 370.0), 8, EngagementDoctrine.Kind.FLEXIBLE)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.ENEMY, line, Vector2.LEFT, Vector2(1000.0, 230.0), 6, EngagementDoctrine.Kind.DISCIPLINED)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.ENEMY, column, Vector2.LEFT, Vector2(1000.0, 540.0), 6, EngagementDoctrine.Kind.FLEXIBLE)
	_add_formed_block(simulation, footman, strike, BattleUnit.Team.ENEMY, loose, Vector2.LEFT, Vector2(760.0, 390.0), 8, EngagementDoctrine.Kind.DISCIPLINED)
	var cloud_at := Vector2(640.0, 390.0)
	simulation.add_poison_cloud(cloud_at, 130.0, 8.0, 4, 0.5)
	simulation.launch_fire_bomb(Vector2(460.0, 230.0), Vector2(640.0, 230.0), profile)
	simulation.launch_fire_bomb(Vector2(-760.0, 540.0), Vector2(640.0, 540.0), profile)
	return simulation


## Friendly footmen in front, archers behind them, and an enemy line walking in.
## Not a campaign node.
static func create_archer_support_trial(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, &"dry")
	var footman: UnitData = content.get_unit(&"footman")
	var archer: UnitData = content.get_unit(&"archer")
	var goblin: UnitData = content.get_unit(&"slimebug")
	var strike: AbilityData = content.get_ability(&"strike")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var line: FormationData = content.get_formation(&"line")
	_add_formed_block(simulation, footman, strike, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(360.0, 390.0), 6, EngagementDoctrine.Kind.DISCIPLINED)
	_add_formed_block(simulation, archer, shoot, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(180.0, 390.0), 4, EngagementDoctrine.Kind.FLEXIBLE)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.ENEMY, line, Vector2.LEFT, Vector2(1040.0, 390.0), 6, EngagementDoctrine.Kind.DISCIPLINED)
	return simulation


## Archers alone, with enemy melee starting far enough away to watch the approach.
## Not a campaign node.
static func create_ranged_formation_trial(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, &"dry")
	var archer: UnitData = content.get_unit(&"archer")
	var goblin: UnitData = content.get_unit(&"slimebug")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var strike: AbilityData = content.get_ability(&"strike")
	var line: FormationData = content.get_formation(&"line")
	_add_formed_block(simulation, archer, shoot, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(300.0, 390.0), 6, EngagementDoctrine.Kind.DISCIPLINED)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.ENEMY, line, Vector2.LEFT, Vector2(1080.0, 390.0), 6, EngagementDoctrine.Kind.FLEXIBLE)
	return simulation


## Archers behind a melee line, with an enemy wedge coming straight at them.
## Not a campaign node.
static func create_enemy_wedge_trial(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, &"dry")
	var footman: UnitData = content.get_unit(&"footman")
	var archer: UnitData = content.get_unit(&"archer")
	var goblin: UnitData = content.get_unit(&"slimebug")
	var strike: AbilityData = content.get_ability(&"strike")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var line: FormationData = content.get_formation(&"line")
	var wedge: FormationData = content.get_formation(&"wedge")
	_add_formed_block(simulation, footman, strike, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(420.0, 390.0), 4, EngagementDoctrine.Kind.DISCIPLINED)
	_add_formed_block(simulation, archer, shoot, BattleUnit.Team.FRIENDLY, line, Vector2.RIGHT, Vector2(220.0, 390.0), 4, EngagementDoctrine.Kind.FLEXIBLE)
	_add_formed_block(simulation, goblin, strike, BattleUnit.Team.ENEMY, wedge, Vector2.LEFT, Vector2(1000.0, 390.0), 6, EngagementDoctrine.Kind.FLEXIBLE)
	return simulation


## Builds a battle from a trial definition. Returns null when the definition
## is missing or invalid, so a bad trial never spawns a partial army.
## environment_id stays on the definition for the view. Counts come from the
## blocks, not from an army or an encounter.
static func create_defined_trial(content: Object, trial: TrialData) -> BattleSimulation:
	if content == null or trial == null or not trial.validate(content).is_empty():
		return null
	var simulation := BattleSimulation.new(ARENA)
	apply_terrain(simulation, content, trial.terrain_id)
	for block in trial.blocks:
		var unit_data: UnitData = content.get_unit(block.unit_id)
		var formation: FormationData = content.get_formation(block.formation_id)
		_add_formed_block(simulation, unit_data, _basic_ability(content, unit_data), block.team, formation, block.facing, block.centre, block.count, block.doctrine, block.grouped, block.health_override)
	attach_objective(simulation, trial.objective)
	return simulation


static func _add_formed_block(simulation: BattleSimulation, unit_data: UnitData, ability: AbilityData, team: BattleUnit.Team, formation: FormationData, facing: Vector2, centre: Vector2, count: int, doctrine: int, grouped: bool = true, health_override: int = 0) -> void:
	var ids: Array[int] = []
	for point in FormationLayout.positions(formation, count, facing, centre):
		var spawned := simulation.add_unit(unit_data, ability, team, point)
		if health_override > 0:
			spawned.max_health = health_override
			spawned.health = health_override
		ids.append(spawned.id)
	if grouped and formation != null and not ids.is_empty():
		simulation.add_group(formation, facing, ids, doctrine)


static func attach_objective(simulation: BattleSimulation, data: BattleObjectiveData) -> void:
	if simulation == null or data == null:
		return
	if data.kind != BattleObjectiveData.Kind.DESTROY and data.kind != BattleObjectiveData.Kind.PROTECT:
		return
	simulation.objective = BattleObjective.from_data(data)


static func schedule_enemy_reserves(simulation: BattleSimulation, content: Object, stacks: Array, encounter_multiplier: float, response_delay: float, doctrine: int = EngagementDoctrine.Kind.DISCIPLINED) -> void:
	if simulation == null or content == null or stacks.is_empty():
		return
	var table := {}
	for player_id in FormationMatchups.player_ids():
		var counter_id := FormationMatchups.counter_for(player_id)
		table[counter_id] = resolve_enemy_formation(content, counter_id)
	simulation.configure_enemy_reserves(response_delay, table)
	for stack in stacks:
		if stack == null or stack.count <= 0:
			continue
		var enemy: EnemyData = content.get_enemy(stack.enemy_id)
		if enemy == null:
			push_error("BattleSetup: reserve enemy '%s' has no definition." % stack.enemy_id)
			continue
		var unit_data: UnitData = content.get_unit(enemy.unit_id)
		if unit_data == null:
			push_error("BattleSetup: reserve enemy '%s' has no unit." % stack.enemy_id)
			continue
		var reserve := BattleSimulation.PendingEnemyReserve.new()
		reserve.unit_data = unit_data
		reserve.ability = _basic_ability(content, unit_data)
		reserve.count = stack.count
		reserve.multiplier = enemy.stat_multiplier * encounter_multiplier
		reserve.doctrine = doctrine
		simulation.add_enemy_reserve(reserve)


static func _spawn_enemies(simulation: BattleSimulation, unit_data: UnitData, ability: AbilityData, count: int, stat_multiplier: float, formation: FormationData, doctrine: int = EngagementDoctrine.Kind.DISCIPLINED, seeks_battle: bool = false) -> void:
	if formation == null:
		spawn_group(simulation, unit_data, ability, BattleUnit.Team.ENEMY, count, stat_multiplier)
		return
	var ids: Array[int] = []
	for point in enemy_formation_positions(formation, count, simulation.arena):
		ids.append(simulation.add_unit(unit_data, ability, BattleUnit.Team.ENEMY, point, stat_multiplier).id)
	if ids.is_empty():
		return
	var group := simulation.add_group(formation, Vector2.LEFT, ids, doctrine)
	if group != null:
		group.seeks_battle = seeks_battle


static func _centroid(points: PackedVector2Array, arena: Rect2 = ARENA) -> Vector2:
	if points.is_empty():
		return arena.get_center()
	var total := Vector2.ZERO
	for point in points:
		total += point
	return total / float(points.size())


## Slides a block into the enemy half. Points that still stick out of a block
## larger than that half are pulled to the boundary.
static func _fit_enemy_half(placed: PackedVector2Array, arena: Rect2 = ARENA) -> PackedVector2Array:
	if placed.is_empty():
		return placed
	var radius := BattleUnit.DEFAULT_RADIUS
	var min_x := arena.get_center().x + radius
	var max_x := arena.end.x - radius
	var min_y := arena.position.y + radius
	var max_y := arena.end.y - radius
	var low_x := placed[0].x
	var high_x := placed[0].x
	var low_y := placed[0].y
	var high_y := placed[0].y
	for point in placed:
		low_x = minf(low_x, point.x)
		high_x = maxf(high_x, point.x)
		low_y = minf(low_y, point.y)
		high_y = maxf(high_y, point.y)
	var shift := Vector2.ZERO
	if low_x < min_x:
		shift.x = min_x - low_x
	elif high_x > max_x:
		shift.x = max_x - high_x
	if low_y < min_y:
		shift.y = min_y - low_y
	elif high_y > max_y:
		shift.y = max_y - high_y
	var fitted := PackedVector2Array()
	for point in placed:
		var moved := point + shift
		fitted.append(Vector2(clampf(moved.x, min_x, max_x), clampf(moved.y, min_y, max_y)))
	return fitted


## Adds `count` copies of a unit in a formation. Any count is accepted and extra
## columns are added as needed. Very large groups (roughly 100+ per side with the
## current spacing) would extend past the arena; those units are then clamped to
## the arena edge and spread out by separation. Fine for tests, but real armies
## will need a layout that adapts spacing to the arena.
static func spawn_group(
	simulation: BattleSimulation,
	unit_data: UnitData,
	ability: AbilityData,
	team: BattleUnit.Team,
	count: int,
	stat_multiplier: float = 1.0
) -> void:
	var positions := formation_positions(count, simulation.arena, team)
	for position in positions:
		simulation.add_unit(unit_data, ability, team, position, stat_multiplier)


## How many columns formation_positions() uses for this many soldiers.
static func _columns_for(count: int, arena: Rect2) -> int:
	if count <= 0:
		return 0
	var rows_per_column := maxi(1, int(arena.size.y / FORMATION_SPACING))
	return ceili(float(count) / float(rows_per_column))


## Friendly units form up left of centre, enemies right of centre. Units fill a
## column top to bottom; further columns extend away from the centre line.
static func formation_positions(count: int, arena: Rect2, team: BattleUnit.Team) -> PackedVector2Array:
	var positions := PackedVector2Array()
	var side := -1.0 if team == BattleUnit.Team.FRIENDLY else 1.0
	var rows_per_column := maxi(1, int(arena.size.y / FORMATION_SPACING))
	var first_x := arena.get_center().x + side * FORMATION_CENTER_GAP

	for index in count:
		var column := floori(float(index) / rows_per_column)
		var row := index - column * rows_per_column
		var rows_in_column := mini(rows_per_column, count - column * rows_per_column)
		var x := first_x + side * column * FORMATION_SPACING
		var y := arena.get_center().y + (row - (rows_in_column - 1) * 0.5) * FORMATION_SPACING
		positions.append(Vector2(x, y))
	return positions


## A unit's first ability is its basic attack.
static func _basic_ability(content: Object, unit_data: UnitData) -> AbilityData:
	if unit_data.ability_ids.is_empty():
		return null
	return content.get_ability(unit_data.ability_ids[0])
