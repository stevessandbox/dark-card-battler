extends Control
## Gameplay scene presentation. Hosts the battle view, a preparation roster and
## a small HUD.
##
## Display and input forwarding only. The roster is a family browser: a family
## header expands to the visible unit types, and only a type with soldiers can
## be dragged onto the field. Releasing the drag back on the roster holds that
## type in reserve. Dragging a formation back here deselects it. Once the fight
## is running, a selected type still in reserve can be called in from the edge.
## During combat every owned type that has not entered offers Call In. A
## finished battle asks GameManager to record survivors. This scene does not
## edit the army itself.
##
## The formation selector is UI state. Opening or closing it does not change
## the formation the encounter has stored.

const VICTORY_COLOR := Color(0.55, 1.0, 0.55)
const DEFEAT_COLOR := Color(1.0, 0.45, 0.45)
const SPEED_MARK := Color(0.95, 0.76, 0.2)
const PLAY_SPEEDS: Array[float] = [0.5, 1.0, 1.5, 2.0]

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
var _name_labels := {}
var _count_labels := {}
var _status_labels := {}
var _reinforce_buttons := {}
var _formation_pickers := {}
var _family_headers := {}
var _family_meta := {}
var _family_members := {}
var _family_open := {}
var _empty_note: Label
var _roster_scroll: ScrollContainer
var _roster_signature := ""
var _selector_unit: StringName = &""
var _selector_pinned := false
var _roster_collapsed := false
var _time_controls: HBoxContainer
var _pause_button: Button
var _speed_buttons: Array[Button] = []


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
	_roster_scroll = %RosterScroll
	_style_roster()
	_build_time_controls()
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
	_refresh_time_controls(simulation, preparing)
	if simulation == null:
		_status_label.text = "Place your army, then start the battle"
		return
	_status_label.text = _status_text(simulation)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.keycode != KEY_SPACE:
		return
	if _battle_view.is_preparing() or _battle_view.get_simulation() == null:
		return
	_battle_view.set_battle_paused(not _battle_view.is_battle_paused())
	get_viewport().set_input_as_handled()


func _build_time_controls() -> void:
	var bar := $Screen/TopBar as HBoxContainer
	_time_controls = HBoxContainer.new()
	_time_controls.name = "TimeControls"
	_time_controls.add_theme_constant_override("separation", 4)
	_time_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_controls.visible = false
	_pause_button = Button.new()
	_pause_button.name = "PauseButton"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.custom_minimum_size = Vector2(76, 0)
	_pause_button.add_theme_font_size_override("font_size", 13)
	_pause_button.text = "Pause"
	_pause_button.pressed.connect(_on_pause_pressed)
	_time_controls.add_child(_pause_button)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for speed in PLAY_SPEEDS:
		var button := Button.new()
		button.name = "SpeedButton"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		button.text = _speed_label(speed)
		button.set_meta(&"speed", speed)
		button.toggled.connect(_on_speed_toggled.bind(speed))
		_time_controls.add_child(button)
		_speed_buttons.append(button)
	bar.add_child(_time_controls)
	bar.move_child(_time_controls, _army_button.get_index())


func _refresh_time_controls(simulation: BattleSimulation, preparing: bool) -> void:
	if _time_controls == null:
		return
	var show := simulation != null and not preparing
	_time_controls.visible = show
	if not show:
		return
	var paused := _battle_view.is_battle_paused()
	_pause_button.text = "Resume" if paused else "Pause"
	if paused:
		_pause_button.add_theme_color_override("font_color", SPEED_MARK)
	else:
		_pause_button.remove_theme_color_override("font_color")
	var chosen := _battle_view.battle_speed()
	for button in _speed_buttons:
		var speed := float(button.get_meta(&"speed"))
		var selected := is_equal_approx(speed, chosen)
		if button.button_pressed != selected:
			button.set_pressed_no_signal(selected)
		if selected:
			button.add_theme_color_override("font_color", SPEED_MARK)
			button.add_theme_color_override("font_pressed_color", SPEED_MARK)
			button.add_theme_color_override("font_hover_color", SPEED_MARK)
		else:
			button.remove_theme_color_override("font_color")
			button.remove_theme_color_override("font_pressed_color")
			button.remove_theme_color_override("font_hover_color")


func _speed_label(speed: float) -> String:
	if is_equal_approx(speed, 0.5):
		return "0.5×"
	if is_equal_approx(speed, 1.5):
		return "1.5×"
	return "%d×" % int(speed)


func _on_pause_pressed() -> void:
	_battle_view.set_battle_paused(not _battle_view.is_battle_paused())


func _on_speed_toggled(on: bool, speed: float) -> void:
	if on:
		_battle_view.set_battle_speed(speed)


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
	_clear_roster_widgets()
	_roster_signature = _roster_signature_for(session.army)
	_empty_note = Label.new()
	_empty_note.name = "RosterEmptyNote"
	_empty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_note.custom_minimum_size = Vector2(210, 0)
	_empty_note.add_theme_font_size_override("font_size", 12)
	_empty_note.add_theme_color_override("font_color", Color(0.95, 0.78, 0.45))
	_empty_note.visible = false
	_roster_rows.add_child(_empty_note)
	for family in UnitCatalog.visible_families(GameData, session.army):
		var block := VBoxContainer.new()
		block.name = "FamilyBlock_%s" % family.id
		block.add_theme_constant_override("separation", 2)
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_roster_rows.add_child(block)
		var header := Button.new()
		header.name = "FamilyRoster_%s" % family.id
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.focus_mode = Control.FOCUS_NONE
		header.add_theme_font_size_override("font_size", 13)
		header.pressed.connect(_on_family_toggled.bind(family.id))
		block.add_child(header)
		_family_headers[family.id] = header
		var meta := Label.new()
		meta.name = "FamilyRosterMeta_%s" % family.id
		meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta.custom_minimum_size = Vector2(210, 0)
		meta.add_theme_font_size_override("font_size", 11)
		block.add_child(meta)
		_family_meta[family.id] = meta
		var members := VBoxContainer.new()
		members.name = "FamilyMembers_%s" % family.id
		members.add_theme_constant_override("separation", 4)
		members.mouse_filter = Control.MOUSE_FILTER_IGNORE
		members.visible = bool(_family_open.get(family.id, true))
		block.add_child(members)
		_family_members[family.id] = members
		for unit in UnitCatalog.units_in(GameData, session.army, family.id):
			members.add_child(_make_unit_row(unit))
	_refresh_roster(_battle_view.is_preparing())


func _clear_roster_widgets() -> void:
	for child in _roster_rows.get_children():
		_roster_rows.remove_child(child)
		child.free()
	for picker: FormationPicker in _formation_pickers.values():
		if is_instance_valid(picker):
			var parent := picker.get_parent()
			if parent != null:
				parent.remove_child(picker)
			picker.free()
	_rows.clear()
	_symbols.clear()
	_name_labels.clear()
	_count_labels.clear()
	_status_labels.clear()
	_reinforce_buttons.clear()
	_formation_pickers.clear()
	_family_headers.clear()
	_family_meta.clear()
	_family_members.clear()
	_empty_note = null
	if _selector_unit != &"":
		close_formation_selector()


func _roster_signature_for(army: ArmyState) -> String:
	var parts: PackedStringArray = []
	for family in UnitCatalog.visible_families(GameData, army):
		parts.append(String(family.id))
		for unit in UnitCatalog.units_in(GameData, army, family.id):
			parts.append(String(unit.id))
	return "|".join(parts)


func _make_unit_row(unit: UnitData) -> Control:
	var unit_id := unit.id
	var row := PanelContainer.new()
	row.name = "RosterEntry_%s" % unit_id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(_on_roster_input.bind(unit_id))
	row.mouse_entered.connect(_on_row_hover.bind(unit_id))
	row.mouse_exited.connect(_on_row_unhover.bind(unit_id))
	_rows[unit_id] = row
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)
	var symbol := UnitSymbol.new()
	symbol.name = "UnitSymbol_%s" % unit_id
	symbol.setup(unit)
	_symbols[unit_id] = symbol
	box.add_child(symbol)
	var text_box := VBoxContainer.new()
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.add_theme_constant_override("separation", 0)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text_box)
	var name_label := Label.new()
	name_label.name = "RosterName_%s" % unit_id
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = unit.display_name
	name_label.add_theme_font_size_override("font_size", 13)
	_name_labels[unit_id] = name_label
	text_box.add_child(name_label)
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
	return row


func _on_family_toggled(family_id: StringName) -> void:
	var open := not bool(_family_open.get(family_id, true))
	_family_open[family_id] = open
	var members: Control = _family_members.get(family_id)
	if members != null:
		members.visible = open
	_refresh_roster(_battle_view.is_preparing())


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
		var session := GameManager.session
		if session == null or session.army.get_owned(unit_id) <= 0:
			return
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
	if _roster_signature_for(session.army) != _roster_signature:
		_build_roster()
		return
	if _selector_unit != &"" and not _battle_view.is_type_selected(_selector_unit):
		close_formation_selector()
	var deployable := 0
	for unit_id: StringName in _status_labels:
		var status: Label = _status_labels[unit_id]
		var selected := _battle_view.is_type_selected(unit_id)
		var on_field := _battle_view.is_placed(unit_id) or _battle_view.has_type_entered(unit_id)
		var owned: int = session.army.get_owned(unit_id)
		if owned > 0:
			deployable += 1
		var unit_data := GameData.get_unit(unit_id)
		var unit_name := unit_data.display_name if unit_data != null else String(unit_id)
		var name_label: Label = _name_labels[unit_id]
		name_label.text = unit_name
		var count_label: Label = _count_labels[unit_id]
		count_label.text = "×%d" % owned
		var fighting := false
		var simulation := _battle_view.get_simulation()
		if not preparing and simulation != null:
			fighting = simulation.result == BattleSimulation.Result.ONGOING
		var entered := _battle_view.has_type_entered(unit_id)
		var unavailable := owned <= 0
		if unavailable:
			status.text = "Unavailable"
		elif on_field:
			status.text = "Field"
		elif fighting and not entered:
			status.text = "Available"
		elif selected:
			status.text = "Reserve"
		else:
			status.text = "Drag out"
		var state := "No soldiers to deploy" if unavailable else ("On the field" if on_field else ("Available to call in" if fighting and not entered else ("In reserve" if selected else "Not selected")))
		var hint := "Cannot be deployed" if unavailable else "Drag onto the battlefield"
		var row: Control = _rows[unit_id]
		row.tooltip_text = "%s\nOwned %d\n%s\n%s" % [unit_name, owned, state, hint]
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
		if unavailable:
			row.modulate = Color(1, 1, 1, 0.4)
		elif on_field:
			row.modulate = Color(0.9, 1.0, 0.92)
		elif selected:
			row.modulate = Color(1.0, 0.98, 0.9)
		elif preparing or fighting:
			row.modulate = Color.WHITE
		else:
			row.modulate = Color(1, 1, 1, 0.45)
	_refresh_families(session.army)
	if _empty_note != null:
		var any_visible := not _family_headers.is_empty()
		_empty_note.visible = deployable == 0
		if not any_visible:
			_empty_note.text = "No unit types are available to deploy."
		elif deployable == 0:
			_empty_note.text = "No soldiers are available to deploy. A visible type with no soldiers stays listed and cannot be placed."
	_refresh_summary()
	if _selector_unit != &"":
		_position_popover(_selector_unit)


func _refresh_families(army: ArmyState) -> void:
	for family_id: StringName in _family_headers:
		var family := GameData.get_family(family_id)
		var family_name := family.display_name if family != null else String(family_id)
		var open := bool(_family_open.get(family_id, true))
		var header: Button = _family_headers[family_id]
		header.text = "%s  %s" % ["▾" if open else "▸", family_name]
		var members: Control = _family_members.get(family_id)
		if members != null:
			members.visible = open
		var placed: PackedStringArray = []
		for unit in UnitCatalog.units_in(GameData, army, family_id):
			if _battle_view.is_placed(unit.id) or _battle_view.has_type_entered(unit.id):
				placed.append(unit.display_name)
		var meta: Label = _family_meta[family_id]
		var owned := UnitCatalog.population(GameData, army, family_id)
		if placed.is_empty():
			meta.text = "%d owned" % owned
		else:
			meta.text = "%d owned · %s on the field" % [owned, ", ".join(placed)]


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
	if _roster_scroll != null and _roster_collapsed:
		_roster_scroll.custom_minimum_size.y = 0
	_layout_roster_card()


func _layout_roster_card() -> void:
	var card: Control = %Roster
	if not card.visible:
		return
	card.position = Vector2(16.0, 84.0)
	if _roster_scroll != null and not _roster_collapsed:
		var rows_h := _roster_rows.get_combined_minimum_size().y
		var limit := minf(260.0, get_viewport_rect().size.y - card.position.y - 120.0)
		_roster_scroll.custom_minimum_size.y = minf(rows_h, maxf(48.0, limit))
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
	var trial := _battle_view.running_trial() != &""
	if not trial:
		GameManager.commit_finished_battle(_battle_view.get_simulation())
	if result == BattleSimulation.Result.VICTORY:
		_result_label.text = "VICTORY"
		_result_label.add_theme_color_override("font_color", VICTORY_COLOR)
		# A won campaign encounter is finished and paid once. A trial never pays
		# and never resolves a node. Defeat pays nothing either.
		if not trial and _battle_view.get_encounter() != null:
			var reward := GameManager.resolve_current_node()
			if reward > 0:
				_result_label.text = "VICTORY  +%d Provisions" % reward
			_continue_button.show()
			_restart_button.hide()
	else:
		_result_label.text = "DEFEAT"
		_result_label.add_theme_color_override("font_color", DEFEAT_COLOR)
	_result_label.show()
