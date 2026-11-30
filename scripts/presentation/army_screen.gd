extends Control
## Army Management screen. Shows the session's ArmyState and forwards clicks to it.
##
## Display and input forwarding only: every rule (the population cap, the slot
## limit, what can be deployed) lives in ArmyState. This screen never changes the
## army except through ArmyState's own methods.
##
## Soldiers are recruited from camp vendors, not here.

@onready var _slots_label: Label = %SlotsLabel
@onready var _unit_rows: VBoxContainer = %UnitRows
@onready var _summary_label: Label = %SummaryLabel
@onready var _map_button: Button = %BackToMapButton
@onready var _menu_button: Button = %MainMenuButton

var _army: ArmyState
## unit id -> the Label / Button for that unit's row.
var _rows := {}
var _owned_labels := {}
var _status_labels := {}
var _deploy_buttons := {}
var _forward_buttons := {}
var _back_buttons := {}
var _doctrine_buttons := {}


func _ready() -> void:
	_army = GameManager.ensure_session().army
	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		_build_unit_row(unit_id)
	_map_button.pressed.connect(GameManager.open_map)
	_menu_button.pressed.connect(GameManager.return_to_main_menu)
	_refresh()
	_map_button.grab_focus()


func _build_unit_row(unit_id: StringName) -> void:
	var row := HBoxContainer.new()
	row.name = "UnitRow_%s" % unit_id
	row.add_theme_constant_override("separation", 12)
	_unit_rows.add_child(row)
	_rows[unit_id] = row

	row.add_child(_make_label(_display_name(unit_id), 140))
	_owned_labels[unit_id] = _make_label("", 130)
	row.add_child(_owned_labels[unit_id])
	_status_labels[unit_id] = _make_label("", 0)
	_status_labels[unit_id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_labels[unit_id])

	var forward := Button.new()
	forward.name = "MoveForward_%s" % unit_id
	forward.text = "Move Forward"
	forward.custom_minimum_size = Vector2(130, 0)
	forward.pressed.connect(_on_move_pressed.bind(unit_id, -1))
	_forward_buttons[unit_id] = forward
	row.add_child(forward)

	var back := Button.new()
	back.name = "MoveBack_%s" % unit_id
	back.text = "Move Back"
	back.custom_minimum_size = Vector2(120, 0)
	back.pressed.connect(_on_move_pressed.bind(unit_id, 1))
	_back_buttons[unit_id] = back
	row.add_child(back)

	var doctrine := Button.new()
	doctrine.name = "DoctrineButton_%s" % unit_id
	doctrine.custom_minimum_size = Vector2(180, 0)
	doctrine.pressed.connect(_on_doctrine_pressed.bind(unit_id))
	_doctrine_buttons[unit_id] = doctrine
	row.add_child(doctrine)

	var button := Button.new()
	button.name = "DeployButton_%s" % unit_id
	button.custom_minimum_size = Vector2(110, 0)
	button.pressed.connect(_on_deploy_pressed.bind(unit_id))
	_deploy_buttons[unit_id] = button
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


func _on_doctrine_pressed(unit_id: StringName) -> void:
	var next := EngagementDoctrine.Kind.DISCIPLINED if _army.get_doctrine(unit_id) == EngagementDoctrine.Kind.FLEXIBLE else EngagementDoctrine.Kind.FLEXIBLE
	_army.set_doctrine(unit_id, next)
	_refresh()


func _on_move_pressed(unit_id: StringName, delta: int) -> void:
	_army.move_deployed(unit_id, delta)
	_refresh()


func _refresh() -> void:
	_slots_label.text = "Deployment slots: %d of %d used" % [_army.slot_count - _army.free_slots(), _army.slot_count]

	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		var owned := _army.get_owned(unit_id)
		_owned_labels[unit_id].text = "Owned: %d / %d" % [owned, ArmyState.MAX_POPULATION]

		var deployed_ids := _army.get_deployed_ids()
		var rank := deployed_ids.find(unit_id)
		var status: String
		if rank == 0:
			status = "DEPLOYED - front, all %d will fight" % owned
		elif rank > 0:
			status = "DEPLOYED - rank %d, all %d will fight" % [rank + 1, owned]
		elif owned > 0:
			status = "In reserve"
		else:
			status = "None owned"
		_status_labels[unit_id].text = status

		var button: Button = _deploy_buttons[unit_id]
		button.text = "Undeploy" if rank >= 0 else "Deploy"
		button.disabled = rank < 0 and not _army.can_deploy(unit_id)
		if button.disabled:
			button.tooltip_text = "Own at least one and keep a free slot to deploy."
		else:
			button.tooltip_text = ""

		var forward: Button = _forward_buttons[unit_id]
		forward.disabled = rank <= 0
		forward.tooltip_text = "" if not forward.disabled else "Already at the front, or not deployed."
		var back: Button = _back_buttons[unit_id]
		back.disabled = rank < 0 or rank >= deployed_ids.size() - 1
		back.tooltip_text = "" if not back.disabled else "Already at the back, or not deployed."

		var doctrine: Button = _doctrine_buttons[unit_id]
		var flexible := _army.get_doctrine(unit_id) == EngagementDoctrine.Kind.FLEXIBLE
		doctrine.text = "Doctrine: Flexible" if flexible else "Doctrine: Disciplined"
		doctrine.disabled = owned <= 0
		if flexible:
			doctrine.tooltip_text = "Soldiers can leave their positions to engage nearby enemies, then return to formation."
		else:
			doctrine.tooltip_text = "Soldiers hold their positions and engage only within the formation's existing rules."

	_order_rows()
	var deployed := _army.get_total_deployed()
	if deployed == 0:
		_summary_label.text = "Nothing is deployed: deploy at least one unit type before choosing a battle."
	else:
		_summary_label.text = "%d of your soldiers will fight in the next battle." % deployed


func _order_rows() -> void:
	var index := 0
	for unit_id in _army.get_deployed_ids():
		_unit_rows.move_child(_rows[unit_id], index)
		index += 1
	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		if not _army.is_deployed(unit_id):
			_unit_rows.move_child(_rows[unit_id], index)
			index += 1
