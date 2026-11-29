class_name BattleSetup
extends RefCounted
## Builds a BattleSimulation from content definitions and lays units out.
##
## It never touches autoloads: the caller passes in the content registry (the
## GameData autoload), so this file compiles and runs anywhere, including tests.
## It is also the temporary home of the hard-coded first battle: later,
## encounters decide who fights, and create_first_battle() goes away.

const ARENA := Rect2(40.0, 90.0, 1200.0, 590.0)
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
