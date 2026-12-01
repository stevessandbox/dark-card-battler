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
var _source_id: StringName = &""
var _recipe_id: StringName = &""
var _source_row: HBoxContainer
var _path_row: HBoxContainer
var _detail_label: Label
var _quantity: SpinBox
var _evolve_button: Button
var _evolve_all_button: Button
var _evolution_message: Label


func _ready() -> void:
	_army = GameManager.ensure_session().army
	for unit_id: StringName in ArmyState.AVAILABLE_UNIT_IDS:
		_build_unit_row(unit_id)
	_build_evolution()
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


func _build_evolution() -> void:
	var box := VBoxContainer.new()
	box.name = "EvolutionPanel"
	box.add_theme_constant_override("separation", 6)
	var parent := _summary_label.get_parent()
	parent.add_child(box)
	parent.move_child(box, _summary_label.get_index())

	var title := _make_label("Evolution", 0)
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var note := _make_label("Evolution changes the unit type. Doctrine on the row stays a separate choice and does not change stats.", 0)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	_source_row = HBoxContainer.new()
	_source_row.name = "EvolutionSources"
	_source_row.add_theme_constant_override("separation", 8)
	box.add_child(_source_row)
	_path_row = HBoxContainer.new()
	_path_row.name = "EvolutionPaths"
	_path_row.add_theme_constant_override("separation", 8)
	box.add_child(_path_row)
	_detail_label = _make_label("", 0)
	_detail_label.name = "EvolveDetail"
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_label)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	box.add_child(controls)
	var quantity_label := _make_label("Quantity", 70)
	controls.add_child(quantity_label)
	_quantity = SpinBox.new()
	_quantity.name = "EvolveQuantity"
	_quantity.min_value = 1
	_quantity.max_value = ArmyState.MAX_POPULATION
	_quantity.rounded = true
	_quantity.value_changed.connect(func(_value: float) -> void: _refresh_evolution_actions())
	controls.add_child(_quantity)
	_evolve_button = Button.new()
	_evolve_button.name = "EvolveButton"
	_evolve_button.text = "Evolve"
	_evolve_button.pressed.connect(_on_evolve_pressed.bind(false))
	controls.add_child(_evolve_button)
	_evolve_all_button = Button.new()
	_evolve_all_button.name = "EvolveAllButton"
	_evolve_all_button.text = "Evolve all eligible"
	_evolve_all_button.pressed.connect(_on_evolve_pressed.bind(true))
	controls.add_child(_evolve_all_button)
	_evolution_message = _make_label("", 0)
	_evolution_message.name = "EvolveMessage"
	_evolution_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_evolution_message)


func _clear_row(row: HBoxContainer) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.free()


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

	for unit_id: StringName in _army.known_ids():
		_ensure_row(unit_id)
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
			doctrine.tooltip_text = "Doctrine, not stats. Soldiers can leave their positions to engage nearby enemies, then return to formation. Evolving them does not change this."
		else:
			doctrine.tooltip_text = "Doctrine, not stats. Soldiers hold their positions and engage only within the formation's existing rules. Evolving them does not change this."

	_order_rows()
	var deployed := _army.get_total_deployed()
	if deployed == 0:
		_summary_label.text = "Nothing is deployed: deploy at least one unit type before choosing a battle."
	else:
		_summary_label.text = "%d of your soldiers will fight in the next battle." % deployed
	_refresh_evolution()


func _ensure_row(unit_id: StringName) -> void:
	if _rows.has(unit_id):
		return
	_build_unit_row(unit_id)


func _on_evolve_pressed(whole_population: bool) -> void:
	if _recipe_id == &"":
		return
	var recipe := GameData.get_evolution(_recipe_id)
	var result := _army_session().evolve_all(recipe) if whole_population else _army_session().evolve(recipe, int(_quantity.value))
	_evolution_message.text = UnitEvolution.explain(result)
	_refresh()


func _army_session() -> GameSession:
	return GameManager.ensure_session()


func _refresh_evolution() -> void:
	var sources: Array[StringName] = []
	for unit_id: StringName in _army.known_ids():
		if _army.get_owned(unit_id) > 0 and not UnitEvolution.recipes_for(GameData, unit_id).is_empty():
			sources.append(unit_id)
	if sources.is_empty():
		_source_id = &""
		_recipe_id = &""
		_clear_row(_source_row)
		_clear_row(_path_row)
		_detail_label.text = "No owned soldiers have an evolution path."
		_refresh_evolution_actions()
		return
	if not sources.has(_source_id):
		_source_id = sources[0]
	_clear_row(_source_row)
	for unit_id in sources:
		var button := Button.new()
		button.name = "EvolveSource_%s" % unit_id
		button.text = _display_name(unit_id)
		button.toggle_mode = true
		button.button_pressed = unit_id == _source_id
		button.pressed.connect(_on_source_pressed.bind(unit_id))
		_source_row.add_child(button)
	var recipes := UnitEvolution.recipes_for(GameData, _source_id)
	var recipe: EvolutionRecipe = null
	if _recipe_id != &"":
		recipe = GameData.get_evolution(_recipe_id)
	if recipe == null or recipe.source_id != _source_id:
		recipe = recipes[0]
		_recipe_id = recipe.id
	_clear_row(_path_row)
	for choice in recipes:
		var path := Button.new()
		path.name = "EvolveTo_%s" % choice.destination_id
		path.text = choice.display_name if choice.display_name != "" else _display_name(choice.destination_id)
		path.toggle_mode = true
		path.button_pressed = choice.id == _recipe_id
		path.pressed.connect(_on_path_pressed.bind(choice.id))
		_path_row.add_child(path)
	_detail_label.text = _describe_recipe(recipe)
	_refresh_evolution_actions()


func _on_source_pressed(unit_id: StringName) -> void:
	_source_id = unit_id
	_recipe_id = &""
	_evolution_message.text = ""
	_refresh.call_deferred()


func _on_path_pressed(recipe_id: StringName) -> void:
	_recipe_id = recipe_id
	_evolution_message.text = ""
	_refresh.call_deferred()


func _refresh_evolution_actions() -> void:
	var recipe: EvolutionRecipe = null
	if _recipe_id != &"":
		recipe = GameData.get_evolution(_recipe_id)
	var room := 0 if recipe == null else UnitEvolution.max_quantity(_army_session(), recipe)
	if _quantity.value > room:
		_quantity.value = maxi(room, 1)
	_quantity.max_value = maxi(room, 1)
	_quantity.editable = room > 0
	var exact := UnitEvolution.Result.UNKNOWN_RECIPE if recipe == null else UnitEvolution.check(_army_session(), recipe, int(_quantity.value))
	_evolve_button.disabled = room <= 0 or exact != UnitEvolution.Result.OK
	_evolve_all_button.disabled = room <= 0
	_evolve_button.tooltip_text = "" if not _evolve_button.disabled else UnitEvolution.explain(exact)
	_evolve_all_button.tooltip_text = "" if not _evolve_all_button.disabled else UnitEvolution.explain(exact)


func _describe_recipe(recipe: EvolutionRecipe) -> String:
	var session := _army_session()
	var owned := session.army.get_owned(recipe.destination_id)
	var room := ArmyState.MAX_POPULATION if not session.army.is_tracked(recipe.destination_id) else session.army.room_for(recipe.destination_id)
	var fit := UnitEvolution.max_quantity(session, recipe)
	var cost := "Free." if recipe.provisions_each == 0 else "%d Provisions per %d." % [recipe.provisions_each, recipe.source_count]
	return "%s %s becomes %d %s. %s Destination %d / %d, room for %d, eligible now: %d. Provisions: %d. %s" % [
		recipe.source_count,
		_display_name(recipe.source_id),
		recipe.yield_count,
		_display_name(recipe.destination_id),
		cost,
		owned,
		ArmyState.MAX_POPULATION,
		room,
		fit,
		session.provisions,
		recipe.description,
	]


func _order_rows() -> void:
	var index := 0
	for unit_id in _army.get_deployed_ids():
		if _rows.has(unit_id):
			_unit_rows.move_child(_rows[unit_id], index)
			index += 1
	for unit_id: StringName in _army.known_ids():
		if not _army.is_deployed(unit_id) and _rows.has(unit_id):
			_unit_rows.move_child(_rows[unit_id], index)
			index += 1
