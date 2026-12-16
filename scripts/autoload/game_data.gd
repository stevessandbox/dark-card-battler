extends Node
## Content registry (autoload: GameData).
##
## Loads every .tres definition found under res://data/<category>/ at startup
## and exposes lookup by id. Adding content = dropping a new .tres file into the
## right folder; no code changes needed.

const CATEGORY_UNITS := &"units"
const CATEGORY_ABILITIES := &"abilities"
const CATEGORY_ITEMS := &"items"
const CATEGORY_ENEMIES := &"enemies"
const CATEGORY_REGIONS := &"regions"
const CATEGORY_VENDORS := &"vendors"
const CATEGORY_REEL_SYMBOLS := &"reel_symbols"
const CATEGORY_RELIQUARIES := &"reliquaries"
const CATEGORY_FORMATIONS := &"formations"
const CATEGORY_TERRAIN := &"terrain"
const CATEGORY_EVOLUTIONS := &"evolutions"
const CATEGORY_FAMILIES := &"families"
const CATEGORY_CLASSIFICATIONS := &"classifications"
const CATEGORY_TRIALS := &"trials"
const CATEGORY_CARDS := &"cards"

const DATA_ROOT := "res://data/"

## { category: StringName -> { id: StringName -> GameDefinition } }
var _definitions: Dictionary = {}


func _ready() -> void:
	for category: StringName in [CATEGORY_UNITS, CATEGORY_ABILITIES, CATEGORY_ITEMS, CATEGORY_ENEMIES, CATEGORY_REGIONS, CATEGORY_VENDORS, CATEGORY_REEL_SYMBOLS, CATEGORY_RELIQUARIES, CATEGORY_FORMATIONS, CATEGORY_TERRAIN, CATEGORY_EVOLUTIONS, CATEGORY_FAMILIES, CATEGORY_CLASSIFICATIONS, CATEGORY_TRIALS, CATEGORY_CARDS]:
		_load_category(category)
	for region: RegionData in get_all(CATEGORY_REGIONS):
		for problem in region.validate():
			push_error("GameData: region '%s' is invalid: %s." % [region.id, problem])
	for unit: UnitData in get_all(CATEGORY_UNITS):
		for problem in unit.classification_errors(self):
			push_error("GameData: unit '%s' is invalid: %s." % [unit.id, problem])
		for problem in unit.body_errors():
			push_error("GameData: unit '%s' is invalid: %s." % [unit.id, problem])
	var trials: Array[TrialData] = []
	for definition in get_all(CATEGORY_TRIALS):
		var trial := definition as TrialData
		if trial == null:
			continue
		trials.append(trial)
		for problem in trial.validate(self):
			push_error("GameData: trial '%s' is invalid: %s." % [trial.id, problem])
	for problem in TrialData.duplicate_id_errors(trials):
		push_error("GameData: %s." % problem)


func get_definition(category: StringName, id: StringName) -> GameDefinition:
	var entries: Dictionary = _definitions.get(category, {})
	if not entries.has(id):
		push_warning("GameData: no '%s' definition with id '%s'." % [category, id])
		return null
	return entries[id]


func get_all(category: StringName) -> Array[GameDefinition]:
	var result: Array[GameDefinition] = []
	var entries: Dictionary = _definitions.get(category, {})
	for definition: GameDefinition in entries.values():
		result.append(definition)
	return result


func get_unit(id: StringName) -> UnitData:
	return get_definition(CATEGORY_UNITS, id) as UnitData


func get_ability(id: StringName) -> AbilityData:
	return get_definition(CATEGORY_ABILITIES, id) as AbilityData


func get_item(id: StringName) -> ItemData:
	return get_definition(CATEGORY_ITEMS, id) as ItemData


func get_enemy(id: StringName) -> EnemyData:
	return get_definition(CATEGORY_ENEMIES, id) as EnemyData


func get_region(id: StringName) -> RegionData:
	return get_definition(CATEGORY_REGIONS, id) as RegionData


func get_vendor(id: StringName) -> VendorData:
	return get_definition(CATEGORY_VENDORS, id) as VendorData


func get_reel_symbol(id: StringName) -> ReelSymbolData:
	return get_definition(CATEGORY_REEL_SYMBOLS, id) as ReelSymbolData


func get_reliquary(id: StringName) -> ReliquaryData:
	return get_definition(CATEGORY_RELIQUARIES, id) as ReliquaryData


func get_formation(id: StringName) -> FormationData:
	return get_definition(CATEGORY_FORMATIONS, id) as FormationData


func get_terrain(id: StringName) -> TerrainData:
	return get_definition(CATEGORY_TERRAIN, id) as TerrainData


func get_evolution(id: StringName) -> EvolutionRecipe:
	return get_definition(CATEGORY_EVOLUTIONS, id) as EvolutionRecipe


func get_family(id: StringName) -> UnitFamily:
	return get_definition(CATEGORY_FAMILIES, id) as UnitFamily


func get_classification(id: StringName) -> UnitClassification:
	return get_definition(CATEGORY_CLASSIFICATIONS, id) as UnitClassification


func get_trial(id: StringName) -> TrialData:
	return get_definition(CATEGORY_TRIALS, id) as TrialData


func get_card(id: StringName) -> CardData:
	return get_definition(CATEGORY_CARDS, id) as CardData


func _load_category(category: StringName) -> void:
	var entries := {}
	_definitions[category] = entries

	var dir_path := DATA_ROOT + String(category)
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("GameData: cannot open '%s'." % dir_path)
		return

	for file_name in dir.get_files():
		# Exported projects list resources as '<name>.tres.remap'.
		var clean_name := file_name.trim_suffix(".remap")
		if not clean_name.ends_with(".tres"):
			continue
		var definition := load("%s/%s" % [dir_path, clean_name]) as GameDefinition
		if definition == null:
			push_warning("GameData: '%s' is not a GameDefinition." % clean_name)
			continue
		if definition.id == &"":
			push_warning("GameData: '%s' has an empty id." % clean_name)
			continue
		if entries.has(definition.id):
			push_warning("GameData: duplicate id '%s' in '%s'." % [definition.id, category])
			continue
		entries[definition.id] = definition
