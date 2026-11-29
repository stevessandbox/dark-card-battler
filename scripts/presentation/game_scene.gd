extends Control
## Gameplay scene presentation. Hosts the battle view and a small HUD.
## Future systems (map, army screen, shop) attach as child scenes and read state
## from GameManager.session.
##
## Display and input forwarding only: every number shown here is read from the
## battle simulation, and the buttons just call BattleView / GameManager.

const VICTORY_COLOR := Color(0.55, 1.0, 0.55)
const DEFEAT_COLOR := Color(1.0, 0.45, 0.45)

@onready var _battle_view: BattleView = %BattleView
@onready var _restart_button: Button = %RestartButton
@onready var _continue_button: Button = %ContinueButton
@onready var _army_button: Button = %ArmyButton
@onready var _back_button: Button = %BackButton
@onready var _status_label: Label = %StatusLabel
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	_restart_button.pressed.connect(_on_restart_pressed)
	_continue_button.pressed.connect(GameManager.open_map)
	_army_button.pressed.connect(GameManager.open_army_screen)
	_back_button.pressed.connect(GameManager.return_to_main_menu)
	_battle_view.battle_ended.connect(_on_battle_ended)
	_result_label.hide()


func _process(_delta: float) -> void:
	var simulation := _battle_view.get_simulation()
	if simulation == null:
		return
	_status_label.text = "Your army: %d    Enemies: %d" % [
		simulation.alive_count(BattleUnit.Team.FRIENDLY),
		simulation.alive_count(BattleUnit.Team.ENEMY),
	]


func _on_restart_pressed() -> void:
	_result_label.hide()
	_continue_button.hide()
	_battle_view.restart()


func _on_battle_ended(result: BattleSimulation.Result) -> void:
	if result == BattleSimulation.Result.VICTORY:
		_result_label.text = "VICTORY"
		_result_label.add_theme_color_override("font_color", VICTORY_COLOR)
		# A won campaign encounter is finished: GameSession records it and pays its
		# reward (once only), and we offer the way back to the map. (Defeat records
		# nothing and pays nothing, so Restart / Army retry the same node.)
		if _battle_view.get_encounter() != null:
			var reward := GameManager.resolve_current_node()
			if reward > 0:
				_result_label.text = "VICTORY  +%d Provisions" % reward
			_continue_button.show()
			_restart_button.hide()
	else:
		_result_label.text = "DEFEAT"
		_result_label.add_theme_color_override("font_color", DEFEAT_COLOR)
	_result_label.show()
