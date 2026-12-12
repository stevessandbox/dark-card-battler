extends Control
## Development battlefield for the Solace Archer.
##
## Open scenes/dev/archer_battle.tscn and run the current scene. It is not on
## the main menu, and it is not a campaign fight. Restart, or F5, rebuilds
## this same field. Catalog stats, combat rules, and the presentation clips
## stay as authored.
##
## She stands with a friendly Knight on the same ground line. Three catalog
## Slimebugs close from the right. The nearest Slimebug is a duplicate with
## the existing Colossal classification, so its strike uses the shared
## significant-hit path, and enough health to survive her opening shots.
## The catalog Slimebug is not edited.


const ARCHER_POS := Vector2(420.0, 400.0)
const KNIGHT_POS := Vector2(280.0, 400.0)
const BUGS: Array[Vector2] = [
	Vector2(1040.0, 340.0),
	Vector2(1100.0, 400.0),
	Vector2(1040.0, 460.0),
]
const HEAVY_POS := Vector2(900.0, 400.0)


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	var view: Node = %BattleView
	view.begin_simulation(build_simulation(get_node("/root/GameData")))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F5:
			_restart()
			get_viewport().set_input_as_handled()


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var strike: AbilityData = content.get_ability(&"strike")
	simulation.add_unit(content.get_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, ARCHER_POS)
	simulation.add_unit(content.get_unit(&"knight"), strike, BattleUnit.Team.FRIENDLY, KNIGHT_POS)
	for spot in BUGS:
		simulation.add_unit(content.get_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, spot)
	simulation.add_unit(_colossal_bug(content), strike, BattleUnit.Team.ENEMY, HEAVY_POS)
	return simulation


## Catalog attack and speed. Colossal is the existing reason a hit plays the clip.
static func _colossal_bug(content: Object) -> UnitData:
	var bug: UnitData = content.get_unit(&"slimebug").duplicate(true)
	var tags: Array[StringName] = []
	tags.append(&"colossal")
	bug.classification_ids = tags
	# Catalog health dies to her opening shots before this bug can swing.
	bug.max_health = 96
	return bug
