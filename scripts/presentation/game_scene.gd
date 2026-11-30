extends Control
## Gameplay scene presentation. Hosts the battle view, a preparation roster and
## a small HUD.
##
## Display and input forwarding only. A roster row is selected for this
## encounter first; dragging it then shows a formation under the cursor, and
## releasing on a valid spot places it. Once the fight is running, a selected
## type still in reserve can be called in from the edge. Nothing here changes
## how many soldiers are owned.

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
var _select_buttons := {}
var _reinforce_buttons := {}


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
		var select_button := Button.new()
		select_button.name = "SelectButton_%s" % unit_id
		select_button.text = "Select"
		select_button.pressed.connect(_on_select_pressed.bind(unit_id))
		_select_buttons[unit_id] = select_button
		box.add_child(select_button)
		var reinforce_button := Button.new()
		reinforce_button.name = "ReinforceButton_%s" % unit_id
		reinforce_button.text = "Call in"
		reinforce_button.visible = false
		reinforce_button.pressed.connect(_on_reinforce_pressed.bind(unit_id))
		_reinforce_buttons[unit_id] = reinforce_button
		box.add_child(reinforce_button)


func _on_roster_input(event: InputEvent, unit_id: StringName) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _battle_view.begin_roster_drag(unit_id):
			get_viewport().set_input_as_handled()


func _on_select_pressed(unit_id: StringName) -> void:
	if _battle_view.is_type_selected(unit_id):
		_battle_view.deselect_type(unit_id)
	else:
		_battle_view.select_type(unit_id)
	_refresh_roster(_battle_view.is_preparing())


func _on_reinforce_pressed(unit_id: StringName) -> void:
	_battle_view.reinforce(unit_id)
	_refresh_roster(_battle_view.is_preparing())


func _refresh_roster(preparing: bool) -> void:
	var session := GameManager.session
	if session == null:
		return
	for unit_id: StringName in _status_labels:
		var status: Label = _status_labels[unit_id]
		var selected := _battle_view.is_type_selected(unit_id)
		var on_field := _battle_view.is_placed(unit_id) or _battle_view.has_type_entered(unit_id)
		if on_field:
			status.text = "On the field"
		elif selected:
			status.text = "In reserve"
		else:
			status.text = "Owned %d" % session.army.get_owned(unit_id)
		var select_button: Button = _select_buttons[unit_id]
		select_button.visible = preparing
		select_button.text = "Deselect" if selected else "Select"
		select_button.disabled = not selected and not _battle_view.can_select_type(unit_id)
		var reinforce_button: Button = _reinforce_buttons[unit_id]
		reinforce_button.visible = not preparing and selected and not _battle_view.has_type_entered(unit_id)
		reinforce_button.disabled = not _battle_view.can_reinforce(unit_id)
		var row := status.get_parent().get_parent() as Control
		row.modulate = Color(1, 1, 1, 0.45) if on_field or not preparing else Color.WHITE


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
