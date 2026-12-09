extends Control
class_name HitReactionField
## Development field for the three hit reactions.
##
## Open scenes/dev/hit_reaction_field.tscn and run the current scene.
## It is not on the main menu, and it is not a campaign or recruitment battle.
## Restart Battle builds this same field again.
##
## The Fire Bomb copy only shortens the flight. Damage and the 94px danger
## radius are copied from the catalog resource, which this scene does not edit.

const FLIGHT_SPEED := 2400.0
const APPROACH := 36.0

const MELEE_KNIGHT := Vector2(280.0, 200.0)
const MELEE_HOB := Vector2(316.0, 200.0)
const ARCHER_POS := Vector2(280.0, 480.0)
const RANGED_KNIGHT := Vector2(480.0, 480.0)
const BOMB_IMPACT := Vector2(1060.0, 340.0)
const FOOTMAN_POS := Vector2(1060.0, 324.0)
const SLIME_POS := Vector2(1060.0, 356.0)


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	get_viewport().size_changed.connect(_fit_panel)
	_fit_panel()
	call_deferred("_fit_panel")
	_restart()


## The bar spans the viewport and grows only as tall as its wrapped lines.
## Label widths are set from that span, so the copy cannot draw past the window.
func _fit_panel() -> void:
	var panel := $UI/Panel as PanelContainer
	var rows := $UI/Panel/Rows as HBoxContainer
	var width := get_viewport().get_visible_rect().size.x
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	var content := panel.get_theme_stylebox("panel")
	var inner := width - panel.offset_left + panel.offset_right
	inner -= content.content_margin_left + content.content_margin_right
	var separation := rows.get_theme_constant("separation")
	var title := rows.get_node("Title") as Label
	var button := %Restart as Button
	var fixed := title.get_combined_minimum_size().x + button.get_combined_minimum_size().x
	fixed += separation * 4.0
	var column := maxf(64.0, (inner - fixed) / 3.0)
	for node_name in ["Melee", "Ranged", "Bomb"]:
		var label := rows.get_node(node_name) as Label
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(column, 0.0)
	panel.offset_bottom = panel.offset_top + panel.get_combined_minimum_size().y


func _restart() -> void:
	%BattleView.begin_simulation(build_simulation(get_node("/root/GameData")))


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var strike: AbilityData = content.get_ability(&"strike")
	var shoot: AbilityData = content.get_ability(&"shoot")
	simulation.add_unit(content.get_unit(&"knight"), strike, BattleUnit.Team.FRIENDLY, MELEE_KNIGHT)
	simulation.add_unit(content.get_unit(&"hobgoblin"), strike, BattleUnit.Team.ENEMY, MELEE_HOB)
	simulation.add_unit(content.get_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, ARCHER_POS)
	var held := simulation.add_unit(content.get_unit(&"knight"), strike, BattleUnit.Team.ENEMY, RANGED_KNIGHT)
	held.move_speed = 0.0
	var footman := simulation.add_unit(content.get_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, FOOTMAN_POS)
	var slime := simulation.add_unit(content.get_unit(&"slimebug"), strike, BattleUnit.Team.FRIENDLY, SLIME_POS)
	# Enough health to stand through the blast and the full burn. Catalog health
	# would kill them, and the Slimebug would flee, before the reactions finished.
	footman.max_health = 640
	footman.health = 640
	slime.max_health = 640
	slime.health = 640
	footman.move_speed = 0.0
	slime.move_speed = 0.0
	var flight := shortened_flight(content.get_ability(&"fire_bomb").fire_bomb)
	var roll := flight.roll_distance
	var landing := BOMB_IMPACT - Vector2(roll, 0.0)
	simulation.launch_fire_bomb(landing - Vector2(APPROACH, 0.0), landing, flight)
	return simulation


## A second profile so the burst lands before anyone can leave it.
## The catalog resource is not this object and is not written.
static func shortened_flight(source: FireBombProfile) -> FireBombProfile:
	var flight: FireBombProfile = source.duplicate()
	flight.travel_speed = FLIGHT_SPEED
	flight.roll_speed = FLIGHT_SPEED
	return flight
