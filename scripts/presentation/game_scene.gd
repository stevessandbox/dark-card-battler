extends Control
## Gameplay scene presentation. Hosts the battle view, a preparation roster and
## a small HUD.
##
## Display and input forwarding only. Dragging a roster entry shows a formation
## under the cursor; releasing on a valid spot is what places it. Nothing about
## the drag changes how many soldiers are owned. Start Battle is what lets the
## simulation run.

const VICTORY_COLOR := Color(0.55, 1.0, 0.55)
const DEFEAT_COLOR := Color(1.0, 0.45, 0.45)

@onready var _battle_view: BattleView = %BattleView
@onready var _restart_button: Button = %RestartButton
@onready var _continue_button: Button = %ContinueButton
@onready var _army_button: Button = %ArmyButton
@onready var _back_button: Button = %BackButton
@onready var _status_label: Label = %StatusLabel
@onready var _result_label: Label = %ResultLabel
@onready var _start_button: Button = %StartBattleButton
@onready var _roster_rows: VBoxContainer = %RosterRows

var _status_labels := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_restart_button.pressed.connect(_on_restart_pressed)
	_continue_button.pressed.connect(GameManager.open_map)
	_army_button.pressed.connect(GameManager.open_army_screen)
	_back_button.pressed.connect(GameManager.return_to_main_menu)
	_start_button.pressed.connect(_on_start_pressed)
	_battle_view.battle_ended.connect(_on_battle_ended)
	_battle_view.set_return_zone($Roster)
	_result_label.hide()
	_start_button.disabled = true
	_build_roster()


func _process(_delta: float) -> void:
	var preparing := _battle_view.is_preparing()
	_start_button.disabled = not preparing or not _battle_view.has_placements()
	_refresh_roster(preparing)
	var simulation := _battle_view.get_simulation()
	if simulation == null:
		_status_label.text = "Place your army, then start the battle"
		return
	_status_label.text = "Your army: %d    Enemies: %d" % [
		simulation.alive_count(BattleUnit.Team.FRIENDLY),
		simulation.alive_count(BattleUnit.Team.ENEMY),
	]


func _build_roster() -> void:
	var session := GameManager.session
	if session == null:
		return
	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		if session.army.get_owned(unit_id) <= 0:
			continue
		var row := PanelContainer.new()
		row.name = "RosterEntry_%s" % unit_id
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(_on_roster_input.bind(unit_id))
		_roster_rows.add_child(row)
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 8)
		row.add_child(box)
		var name_label := Label.new()
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var unit_data := GameData.get_unit(unit_id)
		name_label.text = unit_data.display_name if unit_data != null else String(unit_id)
		name_label.custom_minimum_size = Vector2(100, 0)
		box.add_child(name_label)
		var status := Label.new()
		status.name = "RosterStatus_%s" % unit_id
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_status_labels[unit_id] = status
		box.add_child(status)


func _on_roster_input(event: InputEvent, unit_id: StringName) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _battle_view.begin_roster_drag(unit_id):
			get_viewport().set_input_as_handled()


func _refresh_roster(preparing: bool) -> void:
	var session := GameManager.session
	if session == null:
		return
	for unit_id: StringName in _status_labels:
		var status: Label = _status_labels[unit_id]
		var placed := _battle_view.is_placed(unit_id)
		status.text = "On the field" if placed else "Owned %d" % session.army.get_owned(unit_id)
		var row := status.get_parent().get_parent() as Control
		row.modulate = Color(1, 1, 1, 0.45) if placed or not preparing else Color.WHITE


func _on_start_pressed() -> void:
	_battle_view.start_battle()


func _on_restart_pressed() -> void:
	_result_label.hide()
	_continue_button.hide()
	_restart_button.show()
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
