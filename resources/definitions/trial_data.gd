class_name TrialData
extends GameDefinition
## A predefined battle. Blocks say who stands where. Terrain and an objective
## are optional combat data. environment_id is kept for the battle view and is
## not applied by the simulation.

const CATEGORY_FORMATION := &"formation"
const CATEGORY_UNIT := &"unit"
const CATEGORY_ENVIRONMENT := &"environment"
const CATEGORY_SPECIAL := &"special"

@export var sort_order: int = 0
@export var category_id: StringName = &""
@export var blocks: Array[TrialBlock] = []
@export var terrain_id: StringName = &""
## Presentation only until a battle view reads it. Empty means plain ground later.
@export var environment_id: StringName = &""
@export var objective: BattleObjectiveData


static func is_category(category_id: StringName) -> bool:
	return category_id == CATEGORY_FORMATION or category_id == CATEGORY_UNIT or category_id == CATEGORY_ENVIRONMENT or category_id == CATEGORY_SPECIAL


## Duplicate ids among a set of trials. The loader also skips a second file
## with an id that was already stored.
static func duplicate_id_errors(trials: Array) -> Array[String]:
	var errors: Array[String] = []
	var seen := {}
	for entry in trials:
		var trial := entry as TrialData
		if trial == null or trial.id == &"":
			continue
		if seen.has(trial.id):
			errors.append("duplicate trial id '%s'" % trial.id)
			continue
		seen[trial.id] = true
	return errors


## Problems that would make create_defined_trial build a partial battle.
## `content` is anything with get_unit, get_formation and get_terrain.
func validate(content: Object) -> Array[String]:
	var errors: Array[String] = []
	if id == &"":
		errors.append("trial id is empty")
	if not is_category(category_id):
		errors.append("unknown category '%s'" % category_id)
	if blocks.is_empty():
		errors.append("a trial has no blocks")
	var index := 0
	for block in blocks:
		index += 1
		if block == null:
			errors.append("block %d is missing" % index)
			continue
		if block.count < 1:
			errors.append("block %d has a unit count below 1" % index)
		if block.team != BattleUnit.Team.FRIENDLY and block.team != BattleUnit.Team.ENEMY:
			errors.append("block %d has an unknown team" % index)
		if block.doctrine != EngagementDoctrine.Kind.FLEXIBLE and block.doctrine != EngagementDoctrine.Kind.DISCIPLINED:
			errors.append("block %d has an unknown doctrine" % index)
		if block.facing.length_squared() <= 0.0001:
			errors.append("block %d has no facing" % index)
		if block.unit_id == &"":
			errors.append("block %d has no unit" % index)
		elif content == null or content.get_unit(block.unit_id) == null:
			errors.append("block %d references unknown unit '%s'" % [index, block.unit_id])
		if block.formation_id == &"":
			errors.append("block %d has no formation" % index)
		elif content == null or content.get_formation(block.formation_id) == null:
			errors.append("block %d references unknown formation '%s'" % [index, block.formation_id])
	if terrain_id != &"" and (content == null or content.get_terrain(terrain_id) == null):
		errors.append("unknown terrain '%s'" % terrain_id)
	if environment_id != &"" and BattlefieldEnvironments.get_environment(environment_id) == null:
		errors.append("unknown environment '%s'" % environment_id)
	if objective != null:
		if objective.id == &"":
			errors.append("objective has an empty id")
		if objective.kind != BattleObjectiveData.Kind.DESTROY and objective.kind != BattleObjectiveData.Kind.PROTECT:
			errors.append("objective is not a destroy or protect objective")
	return errors
