extends Control
## Army Management. The session owns populations, doctrines, and evolution.
## This screen only displays them and forwards clicks. It does not field units.

enum Tab { ROSTER, EVOLUTION, DOCTRINE }

const READING_WIDTH := 1180.0
const BROWSER_WIDTH := 380.0

@onready var _center: CenterContainer = $Center

var _army: ArmyState
var _tab := Tab.ROSTER
var _selected_id: StringName = &""
var _recipe_id: StringName = &""
var _collapsed := {}
var _quantity: SpinBox
var _evolve_button: Button
var _evolve_all_button: Button
var _evolution_message: Label
var _sheet: MarginContainer
var _unit_rows: VBoxContainer
var _detail: VBoxContainer
var _summary_label: Label


func _ready() -> void:
	_army = GameManager.ensure_session().army
	_build_sheet()
	get_viewport().size_changed.connect(_fit_sheet)
	_fit_sheet()
	_refresh()
	_summary_label.get_parent().get_node("BackToMapButton").grab_focus()


func _build_sheet() -> void:
	_sheet = MarginContainer.new()
	_sheet.name = "Sheet"
	_sheet.add_theme_constant_override("margin_left", 16)
	_sheet.add_theme_constant_override("margin_right", 16)
	_sheet.add_theme_constant_override("margin_top", 12)
	_sheet.add_theme_constant_override("margin_bottom", 12)
	_center.add_child(_sheet)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	_sheet.add_child(column)

	column.add_child(_build_header())
	column.add_child(_build_tabs())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)

	_unit_rows = _mount_column(body, "BrowserScroll", BROWSER_WIDTH, 0.0)
	_unit_rows.name = "UnitRows"
	_unit_rows.unique_name_in_owner = true
	_detail = _mount_column(body, "DetailScroll", 0.0, 1.4)
	_detail.name = "DetailColumn"
	_own_unique(_sheet)


func _build_header() -> HBoxContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Army"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.95, 0.76, 0.2))
	header.add_child(title)
	_summary_label = Label.new()
	_summary_label.name = "SummaryLabel"
	_summary_label.unique_name_in_owner = true
	_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_summary_label)
	header.add_child(_nav_button("BackToMapButton", "Back to Map", GameManager.open_map))
	header.add_child(_nav_button("MainMenuButton", "Main Menu", GameManager.return_to_main_menu))
	return header


func _nav_button(node_name: String, text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.unique_name_in_owner = true
	button.text = text
	button.custom_minimum_size = Vector2(140, 36)
	button.pressed.connect(handler)
	return button


func _own_unique(node: Node) -> void:
	if node.unique_name_in_owner:
		node.owner = self
	for child in node.get_children():
		_own_unique(child)


func _build_tabs() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	row.add_child(_tab_button("TabRoster", "Roster", Tab.ROSTER, group))
	row.add_child(_tab_button("TabEvolution", "Evolution", Tab.EVOLUTION, group))
	row.add_child(_tab_button("TabDoctrine", "Doctrine", Tab.DOCTRINE, group))
	return row


func _tab_button(node_name: String, text: String, tab: Tab, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.button_pressed = tab == Tab.ROSTER
	button.custom_minimum_size = Vector2(140, 36)
	button.pressed.connect(_on_tab_pressed.bind(tab))
	return button


func _mount_column(parent: Node, node_name: String, min_width: float, stretch: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if min_width > 0.0:
		scroll.custom_minimum_size = Vector2(min_width, 0)
	else:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_stretch_ratio = stretch
	parent.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	return column


func _fit_sheet() -> void:
	if _sheet == null:
		return
	var viewport := get_viewport_rect().size
	_sheet.custom_minimum_size = Vector2(minf(viewport.x, READING_WIDTH), viewport.y)


func _on_tab_pressed(tab: Tab) -> void:
	_tab = tab
	_refresh.call_deferred()


func _refresh() -> void:
	_army = GameManager.ensure_session().army
	var session := GameManager.ensure_session()
	_summary_label.text = "Provisions: %d" % session.provisions
	_ensure_selection()
	_rebuild_browser()
	_rebuild_detail()


func _ensure_selection() -> void:
	var visible := UnitCatalog.visible_units(GameData, _army)
	var ids: Array[StringName] = []
	for unit in visible:
		ids.append(unit.id)
	if ids.has(_selected_id):
		return
	_selected_id = ids[0] if not ids.is_empty() else &""
	_recipe_id = &""


func _rebuild_browser() -> void:
	for child in _unit_rows.get_children():
		_unit_rows.remove_child(child)
		child.free()
	for family in UnitCatalog.visible_families(GameData, _army):
		var header := Button.new()
		header.name = "FamilyHeader_%s" % family.id
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.text = "%s    %d" % [family.display_name, UnitCatalog.population(GameData, _army, family.id)]
		header.pressed.connect(_on_family_pressed.bind(family.id))
		_unit_rows.add_child(header)
		var count := Label.new()
		count.name = "FamilyCount_%s" % family.id
		count.text = str(UnitCatalog.population(GameData, _army, family.id))
		count.visible = false
		header.add_child(count)
		if bool(_collapsed.get(family.id, false)):
			continue
		for unit in UnitCatalog.units_in(GameData, _army, family.id):
			var row := Button.new()
			row.name = "UnitRow_%s" % unit.id
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.toggle_mode = true
			row.button_pressed = unit.id == _selected_id
			row.text = "    %s    %d / %d" % [unit.display_name, _army.get_owned(unit.id), ArmyState.MAX_POPULATION]
			row.pressed.connect(_on_unit_pressed.bind(unit.id))
			_unit_rows.add_child(row)


func _on_family_pressed(family_id: StringName) -> void:
	_collapsed[family_id] = not bool(_collapsed.get(family_id, false))
	_refresh.call_deferred()


func _on_unit_pressed(unit_id: StringName) -> void:
	if _selected_id != unit_id:
		_recipe_id = &""
	_selected_id = unit_id
	_refresh.call_deferred()


func _rebuild_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.free()
	_quantity = null
	_evolve_button = null
	_evolve_all_button = null
	_evolution_message = null
	var unit := GameData.get_unit(_selected_id)
	if unit == null:
		_detail.add_child(_label("No soldiers are available yet.", 0))
		return
	match _tab:
		Tab.ROSTER:
			_build_roster_detail(unit)
		Tab.EVOLUTION:
			_build_evolution_detail(unit)
		Tab.DOCTRINE:
			_build_doctrine_detail(unit)


func _build_roster_detail(unit: UnitData) -> void:
	var name_label := _label(unit.display_name, 26)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.76, 0.2))
	_detail.add_child(name_label)
	var family := GameData.get_family(unit.family_id)
	var family_name := family.display_name if family != null else String(unit.family_id)
	_detail.add_child(_label(family_name, 0))
	var owned := _label("Owned: %d / %d" % [_army.get_owned(unit.id), ArmyState.MAX_POPULATION], 0)
	owned.name = "OwnedLine"
	_detail.add_child(owned)
	_detail.add_child(_wrapping(_stat_block(unit)))
	_detail.add_child(_wrapping("Doctrine: %s. Change it on the Doctrine tab. It changes how soldiers move, not these statistics." % _doctrine_name(unit.id)))
	_detail.add_child(_wrapping(_path_summary(unit)))
	_detail.add_child(_placeholder("EquipmentPlaceholder", "Equipment", "Equipment is not available yet."))
	_detail.add_child(_placeholder("RelicPlaceholder", "Relics", "Relics are not available yet."))


func _stat_block(unit: UnitData) -> String:
	var lines := "Health %d\nAttack %d\nDefense %d\nMove %.0f\nReach %.0f\nAttack speed %.2f" % [unit.max_health, unit.attack, unit.defense, unit.move_speed, unit.attack_range, unit.attack_speed]
	if unit.evasion > 0.0:
		lines += "\nEvasion %.0f%%" % (unit.evasion * 100.0)
	if unit.description != "":
		lines += "\n\n" + unit.description
	return lines


func _path_summary(unit: UnitData) -> String:
	var recipes := UnitEvolution.recipes_for(GameData, unit.id)
	if recipes.is_empty():
		return "Evolution: none from this unit."
	var names: Array[String] = []
	for recipe in recipes:
		names.append(_display_name(recipe.destination_id))
	return "Evolution: " + ", ".join(names) + "."


func _build_evolution_detail(unit: UnitData) -> void:
	_detail.add_child(_label("Evolution — %s" % unit.display_name, 22))
	_detail.add_child(_wrapping("Evolution changes the unit type. It does not change doctrine or statistics on its own."))
	var recipes := UnitEvolution.recipes_for(GameData, unit.id)
	if recipes.is_empty():
		var empty := _label("No owned path leaves this unit.", 0)
		empty.name = "EvolveDetail"
		_detail.add_child(empty)
		return
	var recipe := _selected_recipe(recipes)
	var paths := HBoxContainer.new()
	paths.name = "EvolutionPaths"
	paths.add_theme_constant_override("separation", 8)
	_detail.add_child(paths)
	for choice in recipes:
		var path := Button.new()
		path.name = "EvolveTo_%s" % choice.destination_id
		path.text = choice.display_name if choice.display_name != "" else _display_name(choice.destination_id)
		path.toggle_mode = true
		path.button_pressed = choice.id == recipe.id
		path.pressed.connect(_on_path_pressed.bind(choice.id))
		paths.add_child(path)
	var detail := _wrapping(_describe_recipe(recipe))
	detail.name = "EvolveDetail"
	_detail.add_child(detail)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	_detail.add_child(controls)
	controls.add_child(_label("Quantity", 0))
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
	_evolution_message = _label("", 0)
	_evolution_message.name = "EvolveMessage"
	_detail.add_child(_evolution_message)
	_refresh_evolution_actions()


func _selected_recipe(recipes: Array[EvolutionRecipe]) -> EvolutionRecipe:
	if _recipe_id != &"":
		var chosen := GameData.get_evolution(_recipe_id)
		if chosen != null and chosen.source_id == _selected_id:
			return chosen
	_recipe_id = recipes[0].id
	return recipes[0]


func _build_doctrine_detail(unit: UnitData) -> void:
	_detail.add_child(_label("Doctrine — %s" % unit.display_name, 22))
	_detail.add_child(_wrapping("Doctrine is a tactical choice. Flexible soldiers can leave their positions to engage nearby enemies, then return to formation. Disciplined soldiers hold their positions and engage only within the formation's existing rules. Neither choice changes health, attack, defense, or any other statistic."))
	var button := Button.new()
	button.name = "DoctrineButton_%s" % unit.id
	button.custom_minimum_size = Vector2(220, 36)
	var flexible := _army.get_doctrine(unit.id) == EngagementDoctrine.Kind.FLEXIBLE
	button.text = "Doctrine: Flexible" if flexible else "Doctrine: Disciplined"
	button.disabled = _army.get_owned(unit.id) <= 0
	if flexible:
		button.tooltip_text = "Doctrine, not stats. Soldiers can leave their positions to engage nearby enemies, then return to formation. Evolving them does not change this."
	else:
		button.tooltip_text = "Doctrine, not stats. Soldiers hold their positions and engage only within the formation's existing rules. Evolving them does not change this."
	button.pressed.connect(_on_doctrine_pressed.bind(unit.id))
	_detail.add_child(button)


func _on_doctrine_pressed(unit_id: StringName) -> void:
	var next := EngagementDoctrine.Kind.DISCIPLINED if _army.get_doctrine(unit_id) == EngagementDoctrine.Kind.FLEXIBLE else EngagementDoctrine.Kind.FLEXIBLE
	_army.set_doctrine(unit_id, next)
	var button := find_child("DoctrineButton_%s" % unit_id, true, false) as Button
	if button != null:
		var flexible := next == EngagementDoctrine.Kind.FLEXIBLE
		button.text = "Doctrine: Flexible" if flexible else "Doctrine: Disciplined"
		button.tooltip_text = "Doctrine, not stats. Soldiers can leave their positions to engage nearby enemies, then return to formation. Evolving them does not change this." if flexible else "Doctrine, not stats. Soldiers hold their positions and engage only within the formation's existing rules. Evolving them does not change this."
	_refresh.call_deferred()


func _on_path_pressed(recipe_id: StringName) -> void:
	_recipe_id = recipe_id
	if _evolution_message != null:
		_evolution_message.text = ""
	_refresh.call_deferred()


func _on_evolve_pressed(whole_population: bool) -> void:
	if _recipe_id == &"":
		return
	var recipe := GameData.get_evolution(_recipe_id)
	var result := _army_session().evolve_all(recipe) if whole_population else _army_session().evolve(recipe, int(_quantity.value))
	if _evolution_message != null:
		_evolution_message.text = UnitEvolution.explain(result)
	_refresh.call_deferred()


func _refresh_evolution_actions() -> void:
	if _quantity == null or _evolve_button == null:
		return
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
	var destination := GameData.get_unit(recipe.destination_id)
	var stats := ""
	if destination != null:
		stats = "Destination stats: health %d, attack %d, defense %d. " % [destination.max_health, destination.attack, destination.defense]
	var cost := "Free." if recipe.provisions_each == 0 else "%d Provisions per %d." % [recipe.provisions_each, recipe.source_count]
	return "%s %s becomes %d %s. %s %sDestination %d / %d, room for %d, eligible now: %d. Provisions: %d. %s" % [
		recipe.source_count,
		_display_name(recipe.source_id),
		recipe.yield_count,
		_display_name(recipe.destination_id),
		cost,
		stats,
		owned,
		ArmyState.MAX_POPULATION,
		room,
		fit,
		session.provisions,
		recipe.description,
	]


func _placeholder(node_name: String, title: String, body: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	var heading := _label(title, 18)
	heading.modulate = Color(0.75, 0.75, 0.78)
	box.add_child(heading)
	var note := _wrapping(body)
	note.modulate = Color(0.75, 0.75, 0.78)
	box.add_child(note)
	return box


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	return label


func _wrapping(text: String) -> Label:
	var label := _label(text, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _display_name(unit_id: StringName) -> String:
	var unit_data := GameData.get_unit(unit_id)
	return unit_data.display_name if unit_data != null else String(unit_id)


func _doctrine_name(unit_id: StringName) -> String:
	return "Flexible" if _army.get_doctrine(unit_id) == EngagementDoctrine.Kind.FLEXIBLE else "Disciplined"


func _army_session() -> GameSession:
	return GameManager.ensure_session()
