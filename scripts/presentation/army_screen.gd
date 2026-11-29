extends Control
## Army Management screen. Shows the session's ArmyState and forwards clicks to it.
##
## Display and input forwarding only: every rule (the population cap, the slot
## limit, what can be deployed) lives in ArmyState. This screen never changes the
## army except through ArmyState's own methods.
##
## The DEVELOPMENT / TESTING panel at the bottom is a temporary stand-in for
## recruitment so the population cap can be tried. It is not part of the intended
## game and should be deleted when real recruitment exists.

const DEBUG_STEPS := [-10, -1, 1, 10]

@onready var _slots_label: Label = %SlotsLabel
@onready var _unit_rows: VBoxContainer = %UnitRows
@onready var _debug_rows: VBoxContainer = %DebugRows
@onready var _summary_label: Label = %SummaryLabel
@onready var _start_button: Button = %StartBattleButton
@onready var _menu_button: Button = %MainMenuButton

var _army: ArmyState
## unit id -> the Label / Button for that unit's row.
var _owned_labels := {}
var _status_labels := {}
var _deploy_buttons := {}
var _debug_owned_labels := {}


func _ready() -> void:
	_army = GameManager.ensure_session().army
	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		_build_unit_row(unit_id)
		_build_debug_row(unit_id)
	_start_button.pressed.connect(GameManager.start_battle)
	_menu_button.pressed.connect(GameManager.return_to_main_menu)
	_refresh()
	_start_button.grab_focus()


func _build_unit_row(unit_id: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_unit_rows.add_child(row)

	row.add_child(_make_label(_display_name(unit_id), 150))
	_owned_labels[unit_id] = _make_label("", 150)
	row.add_child(_owned_labels[unit_id])
	_status_labels[unit_id] = _make_label("", 0)
	_status_labels[unit_id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_labels[unit_id])

	var button := Button.new()
	button.name = "DeployButton_%s" % unit_id
	button.custom_minimum_size = Vector2(130, 0)
	button.pressed.connect(_on_deploy_pressed.bind(unit_id))
	_deploy_buttons[unit_id] = button
	row.add_child(button)


func _build_debug_row(unit_id: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_debug_rows.add_child(row)

	row.add_child(_make_label(_display_name(unit_id), 150))
	_debug_owned_labels[unit_id] = _make_label("", 150)
	row.add_child(_debug_owned_labels[unit_id])
	for step: int in DEBUG_STEPS:
		var button := Button.new()
		button.name = "Debug%s%d_%s" % ["Up" if step > 0 else "Down", absi(step), unit_id]
		button.text = "%+d" % step
		button.custom_minimum_size = Vector2(70, 0)
		button.pressed.connect(_on_debug_change_pressed.bind(unit_id, step))
		row.add_child(button)


func _make_label(text: String, min_width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(min_width, 0)
	return label


func _display_name(unit_id: StringName) -> String:
	var unit_data := GameData.get_unit(unit_id)
	return unit_data.display_name if unit_data != null else String(unit_id)


func _on_deploy_pressed(unit_id: StringName) -> void:
	if _army.is_deployed(unit_id):
		_army.undeploy(unit_id)
	else:
		_army.deploy(unit_id)
	_refresh()


func _on_debug_change_pressed(unit_id: StringName, delta: int) -> void:
	_army.change_owned(unit_id, delta)
	_refresh()


func _refresh() -> void:
	_slots_label.text = "Deployment slots: %d of %d used" % [_army.slot_count - _army.free_slots(), _army.slot_count]

	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		var owned := _army.get_owned(unit_id)
		var owned_text := "Owned: %d / %d" % [owned, ArmyState.MAX_POPULATION]
		_owned_labels[unit_id].text = owned_text
		_debug_owned_labels[unit_id].text = owned_text

		var status: String
		if _army.is_deployed(unit_id):
			status = "DEPLOYED - all %d will fight" % owned
		elif owned > 0:
			status = "In reserve"
		else:
			status = "None owned"
		_status_labels[unit_id].text = status

		var button: Button = _deploy_buttons[unit_id]
		button.text = "Undeploy" if _army.is_deployed(unit_id) else "Deploy"
		button.disabled = not _army.is_deployed(unit_id) and not _army.can_deploy(unit_id)
		if button.disabled:
			button.tooltip_text = "Own at least one and keep a free slot to deploy."
		else:
			button.tooltip_text = ""

	var deployed := _army.get_total_deployed()
	_summary_label.text = "Battle: %d of your soldiers vs %d enemy Goblins" % [deployed, BattleSetup.FIRST_BATTLE_GOBLINS]
	_start_button.disabled = deployed == 0
	if deployed == 0:
		_summary_label.text = "Deploy at least one unit type to fight."
