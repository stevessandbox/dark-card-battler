extends Control
## Gameplay scene presentation. Hosts the battle view, a preparation roster and
## a small HUD.
##
## Display and input forwarding only. Dragging a roster entry onto the field
## selects that type and places its formation. Releasing the drag back on the
## roster holds the type in reserve. Dragging a formation back here deselects
## it. Once the fight is running, a selected type still in reserve can be
## called in from the edge. During combat every owned type that has not
## entered offers Call In. A finished battle asks GameManager to record
## survivors. This scene does not edit the army itself.
##
## The formation selector is UI state. Opening or closing it does not change
## the formation the encounter has stored.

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
@onready var _popover: PanelContainer = %FormationPopover
@onready var _popover_box: VBoxContainer = %FormationPopoverBox
@onready var _popover_title: Label = %FormationPopoverTitle

var _rows := {}
var _symbols := {}
var _count_labels := {}
var _status_labels := {}
var _reinforce_buttons := {}
var _formation_pickers := {}
var _selector_unit: StringName = &""
var _selector_pinned := false
var _roster_collapsed := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_restart_button.pressed.connect(_on_restart_pressed)
	_continue_button.pressed.connect(GameManager.open_map)
	_army_button.pressed.connect(GameManager.open_army_screen)
	_back_button.pressed.connect(GameManager.return_to_main_menu)
	_start_button.pressed.connect(_on_start_pressed)
	_battle_view.battle_ended.connect(_on_battle_ended)
	_battle_view.formation_hovered.connect(_on_formation_hovered)
	_battle_view.formation_clicked.connect(_on_formation_clicked)
	_battle_view.roster_clicked.connect(_on_roster_clicked)
	_battle_view.set_return_zone(%Roster)
	%RosterToggle.pressed.connect(_on_roster_toggle)
	_popover.mouse_exited.connect(_on_popover_unhover)
	_popover.gui_input.connect(_on_popover_input)
	_result_label.hide()
	_start_button.disabled = true
	_style_roster()
	_build_roster()
	if GameManager.development_trial != &"":
		_army_button.hide()
		%Roster.hide()
		_battle_view.begin_trial(GameManager.development_trial)
	get_viewport().size_changed.connect(_sync_battlefield_frame)
	_sync_battlefield_frame()


func _sync_battlefield_frame() -> void:
	var settings := _battle_view.viewport_settings
	if settings == null:
		return
	var insets := settings.insets()
	var bar := $Screen/TopBar as Control
	if bar != null and bar.get_global_rect().end.y > 1.0:
		insets.y = maxf(insets.y, bar.get_global_rect().end.y + settings.frame_margin)
	_battle_view.set_screen_insets(insets)
	_layout_roster_card()
	_paint_backdrop()


func _process(_delta: float) -> void:
	var preparing := _battle_view.is_preparing()
	_start_button.disabled = not preparing or not _battle_view.has_placements()
	if not preparing and _selector_unit != &"":
		close_formation_selector()
	_refresh_roster(preparing)
	_layout_roster_card()
	_paint_backdrop()
	var simulation := _battle_view.get_simulation()
	if simulation == null:
		_status_label.text = "Place your army, then start the battle"
		return
	_status_label.text = _status_text(simulation)


func _unhandled_input(event: InputEvent) -> void:
	if not _selector_pinned or not event is InputEventMouseButton:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _selector_unit != &"":
			close_formation_selector()
			get_viewport().set_input_as_handled()
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if _popover.get_global_rect().has_point(mouse.position):
		return
	close_formation_selector()


func _style_roster() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.12, 0.13, 0.16, 0.94)
	panel.set_content_margin_all(6)
	panel.set_corner_radius_all(4)
	%Roster.add_theme_stylebox_override("panel", panel)
	var pop := StyleBoxFlat.new()
	pop.bg_color = Color(0.14, 0.15, 0.18, 0.98)
	pop.border_color = Color(0.75, 0.78, 0.7, 0.7)
	pop.set_border_width_all(1)
	pop.set_content_margin_all(4)
	pop.set_corner_radius_all(4)
	_popover.add_theme_stylebox_override("panel", pop)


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
		row.mouse_entered.connect(_on_row_hover.bind(unit_id))
		row.mouse_exited.connect(_on_row_unhover.bind(unit_id))
		_roster_rows.add_child(row)
		_rows[unit_id] = row
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 4)
		row.add_child(box)
		var symbol := UnitSymbol.new()
		symbol.name = "UnitSymbol_%s" % unit_id
		var unit_data := GameData.get_unit(unit_id)
		symbol.setup(unit_data)
		_symbols[unit_id] = symbol
		box.add_child(symbol)
		var text_box := VBoxContainer.new()
		text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_box.add_theme_constant_override("separation", 0)
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(text_box)
		var count := Label.new()
		count.name = "RosterCount_%s" % unit_id
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.add_theme_font_size_override("font_size", 12)
		_count_labels[unit_id] = count
		text_box.add_child(count)
		var status := Label.new()
		status.name = "RosterStatus_%s" % unit_id
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.add_theme_font_size_override("font_size", 11)
		_status_labels[unit_id] = status
		text_box.add_child(status)
		var reinforce_button := Button.new()
		reinforce_button.name = "ReinforceButton_%s" % unit_id
		reinforce_button.text = "Call in"
		reinforce_button.visible = false
		reinforce_button.add_theme_font_size_override("font_size", 12)
		reinforce_button.pressed.connect(_on_reinforce_pressed.bind(unit_id))
		_reinforce_buttons[unit_id] = reinforce_button
		box.add_child(reinforce_button)
		var picker := FormationPicker.new()
		picker.name = "FormationPicker_%s" % unit_id
		picker.setup()
		picker.visible = false
		picker.formation_chosen.connect(_on_formation_chosen.bind(unit_id))
		_formation_pickers[unit_id] = picker
		_popover_box.add_child(picker)


## Shows the formation symbols for a selected type. Pin keeps the panel open
## after the pointer leaves. Does nothing for a type that is not selected, and
## does not change the formation.
func open_formation_selector(unit_id: StringName, pin := true) -> void:
	if not _battle_view.is_type_selected(unit_id) or not _formation_pickers.has(unit_id):
		return
	_selector_unit = unit_id
	_selector_pinned = pin
	_popover.show()
	for other_id: StringName in _formation_pickers:
		var picker: FormationPicker = _formation_pickers[other_id]
		picker.visible = other_id == unit_id
		if other_id == unit_id:
			picker.set_highlighted(_battle_view.formation_of(unit_id))
	var unit_data := GameData.get_unit(unit_id)
	_popover_title.text = unit_data.display_name if unit_data != null else String(unit_id)
	_position_popover(unit_id)


## Hides the formation panel. The selected formation stays as it was.
func close_formation_selector() -> void:
	_selector_unit = &""
	_selector_pinned = false
	_popover.hide()
	for picker: FormationPicker in _formation_pickers.values():
		picker.visible = false


func _on_roster_input(event: InputEvent, unit_id: StringName) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _battle_view.begin_roster_drag(unit_id):
			get_viewport().set_input_as_handled()


func _on_row_hover(unit_id: StringName) -> void:
	if _selector_pinned or not _battle_view.is_type_selected(unit_id):
		return
	open_formation_selector(unit_id, false)


func _on_row_unhover(unit_id: StringName) -> void:
	if _selector_pinned or _selector_unit != unit_id:
		return
	call_deferred("_close_if_left", unit_id)


func _on_popover_unhover() -> void:
	if _selector_pinned or _selector_unit == &"":
		return
	call_deferred("_close_if_left", _selector_unit)


func _close_if_left(unit_id: StringName) -> void:
	if _selector_pinned or _selector_unit != unit_id:
		return
	var mouse := get_viewport().get_mouse_position()
	if _popover.visible and _popover.get_global_rect().grow(6.0).has_point(mouse):
		return
	var row: Control = _rows.get(unit_id)
	if row != null and row.get_global_rect().has_point(mouse):
		return
	close_formation_selector()


func _on_popover_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_popover.accept_event()


func _on_formation_hovered(unit_id: StringName) -> void:
	if _selector_pinned or not _battle_view.is_preparing():
		return
	if unit_id == &"":
		if _selector_unit != &"":
			call_deferred("_close_if_left", _selector_unit)
		return
	open_formation_selector(unit_id, false)


func _on_formation_clicked(unit_id: StringName) -> void:
	if _battle_view.is_type_selected(unit_id):
		open_formation_selector(unit_id, true)


func _on_roster_clicked(unit_id: StringName) -> void:
	if _battle_view.is_type_selected(unit_id):
		open_formation_selector(unit_id, true)


func _on_reinforce_pressed(unit_id: StringName) -> void:
	_battle_view.reinforce(unit_id)
	_refresh_roster(_battle_view.is_preparing())


func _on_formation_chosen(formation_id: StringName, unit_id: StringName) -> void:
	_battle_view.set_formation(unit_id, formation_id)
	_refresh_roster(_battle_view.is_preparing())


func _refresh_roster(preparing: bool) -> void:
	var session := GameManager.session
	if session == null:
		return
	if _selector_unit != &"" and not _battle_view.is_type_selected(_selector_unit):
		close_formation_selector()
	for unit_id: StringName in _status_labels:
		var status: Label = _status_labels[unit_id]
		var selected := _battle_view.is_type_selected(unit_id)
		var on_field := _battle_view.is_placed(unit_id) or _battle_view.has_type_entered(unit_id)
		var owned: int = session.army.get_owned(unit_id)
		var unit_data := GameData.get_unit(unit_id)
		var unit_name := unit_data.display_name if unit_data != null else String(unit_id)
		var count_label: Label = _count_labels[unit_id]
		count_label.text = "×%d" % owned
		var fighting := false
		var simulation := _battle_view.get_simulation()
		if not preparing and simulation != null:
			fighting = simulation.result == BattleSimulation.Result.ONGOING
		var entered := _battle_view.has_type_entered(unit_id)
		if on_field:
			status.text = "Field"
		elif fighting and not entered:
			status.text = "Available"
		elif selected:
			status.text = "Reserve"
		else:
			status.text = "Drag out"
		var state := "On the field" if on_field else ("Available to call in" if fighting and not entered else ("In reserve" if selected else "Not selected"))
		var row: Control = _rows[unit_id]
		row.tooltip_text = "%s\nOwned %d\n%s\nDrag onto the battlefield" % [unit_name, owned, state]
		var symbol: UnitSymbol = _symbols[unit_id]
		symbol.set_status(on_field, selected and not on_field)
		var reinforce_button: Button = _reinforce_buttons[unit_id]
		reinforce_button.visible = fighting and owned > 0 and not entered
		reinforce_button.disabled = not _battle_view.can_reinforce(unit_id)
		var picker: FormationPicker = _formation_pickers[unit_id]
		var show_picker := _selector_unit == unit_id and selected
		picker.visible = show_picker
		if show_picker:
			picker.set_highlighted(_battle_view.formation_of(unit_id))
		if on_field:
			row.modulate = Color(0.9, 1.0, 0.92)
		elif selected:
			row.modulate = Color(1.0, 0.98, 0.9)
		elif preparing or fighting:
			row.modulate = Color.WHITE
		else:
			row.modulate = Color(1, 1, 1, 0.45)
	_refresh_summary()
	if _selector_unit != &"":
		_position_popover(_selector_unit)


func _refresh_summary() -> void:
	var summary: Label = %RosterSummary
	var session := GameManager.session
	if session == null:
		summary.text = ""
		return
	var field_parts: PackedStringArray = []
	var reserve_parts: PackedStringArray = []
	for unit_id: StringName in _status_labels:
		var owned: int = session.army.get_owned(unit_id)
		if owned <= 0:
			continue
		var unit_data := GameData.get_unit(unit_id)
		var unit_name := unit_data.display_name if unit_data != null else String(unit_id)
		var on_field := _battle_view.is_placed(unit_id) or _battle_view.has_type_entered(unit_id)
		var piece := "%d %s" % [owned, unit_name]
		if on_field:
			field_parts.append(piece)
		else:
			reserve_parts.append(piece)
	var field_text := "Nothing on the field" if field_parts.is_empty() else " · ".join(field_parts) + " on the field"
	var reserve_text := "Nothing in reserve" if reserve_parts.is_empty() else " · ".join(reserve_parts) + " in reserve"
	summary.text = "%s · %s" % [field_text, reserve_text]


func _on_roster_toggle() -> void:
	_roster_collapsed = not _roster_collapsed
	_apply_roster_collapse()


func _apply_roster_collapse() -> void:
	%RosterTitle.visible = not _roster_collapsed
	%RosterRows.visible = not _roster_collapsed
	%StartBattleButton.visible = not _roster_collapsed
	%RosterSummary.visible = _roster_collapsed
	%RosterToggle.text = "Show" if _roster_collapsed else "Hide"
	_layout_roster_card()


func _layout_roster_card() -> void:
	var card: Control = %Roster
	if not card.visible:
		return
	card.position = Vector2(16.0, 84.0)
	card.size = card.get_combined_minimum_size()


func _paint_backdrop() -> void:
	var backdrop := $Backdrop/Background as ColorRect
	if backdrop == null:
		return
	backdrop.color = _battle_view.ground_fill_color()


func _position_popover(unit_id: StringName) -> void:
	var row: Control = _rows.get(unit_id)
	if row == null:
		return
	_popover.reset_size()
	var pop_size := _popover.get_combined_minimum_size()
	var pos := row.global_position + Vector2(row.size.x - 8.0, 0.0)
	var view_size := get_viewport_rect().size
	if pos.x + pop_size.x > view_size.x:
		pos.x = maxf(0.0, row.global_position.x - pop_size.x + 8.0)
	if pos.y + pop_size.y > view_size.y:
		pos.y = maxf(0.0, view_size.y - pop_size.y)
	_popover.global_position = pos


func _on_start_pressed() -> void:
	_battle_view.start_battle()


func _status_text(simulation: BattleSimulation) -> String:
	var text := "Your army: %d    Enemies: %d" % [
		simulation.alive_count(BattleUnit.Team.FRIENDLY),
		simulation.alive_count(BattleUnit.Team.ENEMY),
	]
	var objective := simulation.objective
	if objective != null and objective.kind == BattleObjectiveData.Kind.PROTECT and simulation.result == BattleSimulation.Result.ONGOING and not objective.destroyed:
		var remaining := maxf(0.0, objective.survival_duration - simulation.elapsed)
		text += "    Hold: %ds" % int(ceilf(remaining))
	return text


func _on_restart_pressed() -> void:
	close_formation_selector()
	_result_label.hide()
	_continue_button.hide()
	_restart_button.show()
	_battle_view.restart()


func _on_battle_ended(result: BattleSimulation.Result) -> void:
	GameManager.commit_finished_battle(_battle_view.get_simulation())
	if result == BattleSimulation.Result.VICTORY:
		_result_label.text = "VICTORY"
		_result_label.add_theme_color_override("font_color", VICTORY_COLOR)
		# A won campaign encounter is finished and paid once. Defeat pays nothing
		# and leaves the node open, so Restart fights it again with the survivors.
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
