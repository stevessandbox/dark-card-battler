extends Control
## Army Management. The session owns populations, doctrines, and evolution.
## This screen only displays them and forwards clicks. It does not field units.
## Navigation between Families, a family overview, and Manage Family stays here.

enum Level { FAMILIES, OVERVIEW, MANAGE }
enum Tab { ROSTER, EVOLUTION, DOCTRINE }

const READING_WIDTH := 1180.0
const BROWSER_WIDTH := 320.0

const GOLD := Color(0.95, 0.76, 0.2)
const INK := Color(0.75, 0.73, 0.68)
const PANEL := Color(0.11, 0.12, 0.16, 1)
const EDGE := Color(0.55, 0.42, 0.22, 1)

@onready var _center: CenterContainer = $Center

var _army: ArmyState
var _level := Level.FAMILIES
var _family_id: StringName = &""
var _tab := Tab.ROSTER
var _selected_id: StringName = &""
var _recipe_id: StringName = &""
var _quantity: SpinBox
var _updating_quantity := false
var _evolve_button: Button
var _evolve_all_button: Button
var _evolution_message: Label
var _sheet: MarginContainer
var _title: Label
var _back_level: Button
var _summary_label: Label
var _content: VBoxContainer
var _unit_rows: VBoxContainer
var _detail: VBoxContainer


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
	_sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sheet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sheet.add_theme_constant_override("margin_left", 16)
	_sheet.add_theme_constant_override("margin_right", 16)
	_sheet.add_theme_constant_override("margin_top", 12)
	_sheet.add_theme_constant_override("margin_bottom", 12)
	_center.add_child(_sheet)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	_sheet.add_child(column)
	column.add_child(_build_header())
	_content = VBoxContainer.new()
	_content.name = "LevelContent"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	column.add_child(_content)
	_own_unique(_sheet)


func _build_header() -> HBoxContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_back_level = _nav_button("LevelBackButton", "Families", _on_level_back)
	_back_level.unique_name_in_owner = false
	_back_level.visible = false
	header.add_child(_back_level)
	_title = Label.new()
	_title.name = "ScreenTitle"
	_title.text = "Army"
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", GOLD)
	header.add_child(_title)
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


func _fit_sheet() -> void:
	if _sheet == null:
		return
	var viewport := get_viewport_rect().size
	_sheet.custom_minimum_size = Vector2(minf(viewport.x, READING_WIDTH), viewport.y)


func _on_level_back() -> void:
	if _level == Level.MANAGE:
		_level = Level.OVERVIEW
	elif _level == Level.OVERVIEW:
		_level = Level.FAMILIES
	_refresh.call_deferred()


func _on_family_pressed(family_id: StringName) -> void:
	_family_id = family_id
	_level = Level.OVERVIEW
	_refresh.call_deferred()


func _on_manage_pressed() -> void:
	_level = Level.MANAGE
	_ensure_family_selection()
	_refresh.call_deferred()


func _on_tab_pressed(tab: Tab) -> void:
	_tab = tab
	_refresh.call_deferred()


func _on_unit_pressed(unit_id: StringName) -> void:
	if _selected_id != unit_id:
		_recipe_id = &""
	_selected_id = unit_id
	_refresh.call_deferred()


func _refresh() -> void:
	_army = GameManager.ensure_session().army
	var session := GameManager.ensure_session()
	_summary_label.text = "Provisions: %d" % session.provisions
	_back_level.visible = _level != Level.FAMILIES
	_back_level.text = "Overview" if _level == Level.MANAGE else "Families"
	_clear(_content)
	_unit_rows = null
	_detail = null
	match _level:
		Level.FAMILIES:
			_title.text = "Army"
			_build_families()
		Level.OVERVIEW:
			_build_overview()
		Level.MANAGE:
			_build_manage()
	_own_unique(_content)


func _build_families() -> void:
	var intro := _wrapping("Choose a family. Each family keeps its own soldiers, evolutions, and doctrines.")
	intro.add_theme_color_override("font_color", INK)
	_content.add_child(intro)
	var grid := GridContainer.new()
	grid.name = "FamilyGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(grid)
	var families := UnitCatalog.visible_families(GameData, _army)
	if families.is_empty():
		grid.add_child(_wrapping("No families are available yet."))
		return
	for family in families:
		grid.add_child(_family_card(family))


func _family_card(family: UnitFamily) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "FamilyCard_%s" % family.id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", _plate())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	box.add_child(heading)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(18, 64)
	swatch.color = _family_tint(family.id)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(swatch)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(names)
	var title := _label(family.display_name, 22)
	title.add_theme_color_override("font_color", GOLD)
	names.add_child(title)
	var count := _label(str(UnitCatalog.population(GameData, _army, family.id)), 0)
	count.name = "FamilyCount_%s" % family.id
	count.add_theme_font_size_override("font_size", 20)
	names.add_child(count)
	var description := _wrapping(family.description if family.description != "" else "A company of soldiers.")
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(description)
	var open := Button.new()
	open.name = "FamilyHeader_%s" % family.id
	open.text = "Open %s" % family.display_name
	open.custom_minimum_size = Vector2(0, 40)
	open.pressed.connect(_on_family_pressed.bind(family.id))
	box.add_child(open)
	return card


func _build_overview() -> void:
	var family := GameData.get_family(_family_id)
	if family == null:
		_level = Level.FAMILIES
		_build_families()
		return
	_title.text = family.display_name
	var identity := PanelContainer.new()
	identity.add_theme_stylebox_override("panel", _plate())
	var identity_box := VBoxContainer.new()
	identity_box.add_theme_constant_override("separation", 6)
	identity.add_child(identity_box)
	var banner := HBoxContainer.new()
	banner.add_theme_constant_override("separation", 12)
	identity_box.add_child(banner)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(18, 48)
	swatch.color = _family_tint(family.id)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(swatch)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_child(words)
	var heading := _label(family.display_name, 26)
	heading.name = "OverviewTitle"
	heading.add_theme_color_override("font_color", GOLD)
	words.add_child(heading)
	var owned := UnitCatalog.population(GameData, _army, family.id)
	var total := _label("%d soldiers" % owned, 18)
	total.name = "OverviewPopulation"
	words.add_child(total)
	identity_box.add_child(_wrapping(family.description))
	var manage := Button.new()
	manage.name = "ManageFamilyButton"
	manage.text = "Manage %s" % family.display_name
	manage.custom_minimum_size = Vector2(280, 44)
	manage.pressed.connect(_on_manage_pressed)
	identity_box.add_child(manage)
	_content.add_child(identity)

	var scroll := _scroll("OverviewScroll")
	_content.add_child(scroll)
	var list := scroll.get_child(0) as VBoxContainer
	for unit in UnitCatalog.units_in(GameData, _army, family.id):
		list.add_child(_overview_unit(unit))
	list.add_child(_evolution_map(family.id))


func _overview_unit(unit: UnitData) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "OverviewUnit_%s" % unit.id
	card.add_theme_stylebox_override("panel", _plate())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var heading := HBoxContainer.new()
	box.add_child(heading)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(14, 22)
	swatch.color = unit.placeholder_color
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(swatch)
	var name_label := _label(unit.display_name, 18)
	name_label.add_theme_color_override("font_color", GOLD)
	heading.add_child(name_label)
	var count := _label("%d / %d" % [_army.get_owned(unit.id), ArmyState.MAX_POPULATION], 0)
	count.name = "OverviewCount_%s" % unit.id
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(count)
	if unit.description != "":
		box.add_child(_wrapping(unit.description))
	var role := _label(String(unit.combat_role).capitalize(), 0)
	role.add_theme_color_override("font_color", INK)
	box.add_child(role)
	return card


func _evolution_map(family_id: StringName) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _plate())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var heading := _label("Evolution", 18)
	heading.add_theme_color_override("font_color", GOLD)
	box.add_child(heading)
	var lines: PackedStringArray = []
	for unit in UnitCatalog.units_in(GameData, _army, family_id):
		for recipe in _recipes_in_order(unit.id):
			var line := "%s → %s" % [unit.display_name, recipe.display_name if recipe.display_name != "" else _display_name(recipe.destination_id)]
			lines.append(line)
			var link := _label(line, 0)
			link.name = "EvolutionLink_%s_%s" % [unit.id, recipe.destination_id]
			box.add_child(link)
	var summary := _label("\n".join(lines) if not lines.is_empty() else "No evolutions leave these soldiers.", 0)
	summary.name = "EvolutionMap"
	summary.visible = false
	box.add_child(summary)
	return card


func _build_manage() -> void:
	var family := GameData.get_family(_family_id)
	_title.text = "Manage %s" % (family.display_name if family != null else String(_family_id))
	_ensure_family_selection()
	_content.add_child(_build_tabs())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	_content.add_child(body)
	_unit_rows = _mount_column(body, "BrowserScroll", BROWSER_WIDTH, 0.0)
	_unit_rows.name = "UnitRows"
	_unit_rows.unique_name_in_owner = true
	_detail = _mount_column(body, "DetailScroll", 0.0, 1.4)
	_detail.name = "DetailColumn"
	_rebuild_browser()
	_rebuild_detail()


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
	button.button_pressed = tab == _tab
	button.custom_minimum_size = Vector2(140, 36)
	button.pressed.connect(_on_tab_pressed.bind(tab))
	return button


func _mount_column(parent: Node, node_name: String, min_width: float, stretch: float) -> VBoxContainer:
	var scroll := _scroll(node_name)
	if min_width > 0.0:
		scroll.custom_minimum_size = Vector2(min_width, 0)
	else:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_stretch_ratio = stretch
	parent.add_child(scroll)
	return scroll.get_child(0) as VBoxContainer


func _scroll(node_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	return scroll


func _ensure_family_selection() -> void:
	var units := UnitCatalog.units_in(GameData, _army, _family_id)
	var ids: Array[StringName] = []
	for unit in units:
		ids.append(unit.id)
	if ids.has(_selected_id):
		return
	_selected_id = ids[0] if not ids.is_empty() else &""
	_recipe_id = &""


func _rebuild_browser() -> void:
	_clear(_unit_rows)
	for unit in UnitCatalog.units_in(GameData, _army, _family_id):
		var row := Button.new()
		row.name = "UnitRow_%s" % unit.id
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_pressed = unit.id == _selected_id
		row.text = "%s    %d / %d" % [unit.display_name, _army.get_owned(unit.id), ArmyState.MAX_POPULATION]
		row.pressed.connect(_on_unit_pressed.bind(unit.id))
		_unit_rows.add_child(row)


func _rebuild_detail() -> void:
	_clear(_detail)
	_quantity = null
	_evolve_button = null
	_evolve_all_button = null
	_evolution_message = null
	var unit := GameData.get_unit(_selected_id)
	if unit == null or unit.family_id != _family_id:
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
	name_label.add_theme_color_override("font_color", GOLD)
	_detail.add_child(name_label)
	var family := GameData.get_family(unit.family_id)
	_detail.add_child(_label(family.display_name if family != null else String(unit.family_id), 0))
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
	var recipes := _recipes_in_order(unit.id)
	if recipes.is_empty():
		return "Evolution: none from this unit."
	var names: Array[String] = []
	for recipe in recipes:
		names.append(_display_name(recipe.destination_id))
	return "Evolution: " + ", ".join(names) + "."


func _build_evolution_detail(unit: UnitData) -> void:
	_detail.add_child(_label("Evolution — %s" % unit.display_name, 22))
	_detail.add_child(_wrapping("Evolution changes the unit type. It does not change doctrine or statistics on its own."))
	var recipes := _recipes_in_order(unit.id)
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
		var unlocked := _army.is_available(choice.destination_id) or _army.is_tracked(choice.destination_id)
		var path_name := choice.display_name if choice.display_name != "" else _display_name(choice.destination_id)
		path.text = path_name if unlocked else "%s (locked)" % path_name
		path.tooltip_text = "Already in the roster." if unlocked else "A possible evolution. This unit stays off the roster until you evolve into it."
		if not unlocked:
			path.add_theme_color_override("font_color", Color(0.78, 0.74, 0.62))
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
	controls.add_child(_label("Operations", 0))
	_quantity = SpinBox.new()
	_quantity.name = "EvolveQuantity"
	_quantity.min_value = 1
	_quantity.step = 1
	_quantity.max_value = ArmyState.MAX_POPULATION
	_quantity.rounded = true
	_quantity.allow_greater = false
	_quantity.allow_lesser = false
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
	var totals := _wrapping("")
	totals.name = "EvolveTotals"
	_detail.add_child(totals)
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
	var operations := 0 if _quantity == null else int(_quantity.value)
	var result := _army_session().evolve_all(recipe) if whole_population else _army_session().evolve(recipe, operations * recipe.source_count)
	if _evolution_message != null:
		_evolution_message.text = UnitEvolution.explain(result)
	_refresh.call_deferred()


func _refresh_evolution_actions() -> void:
	if _updating_quantity or _quantity == null or _evolve_button == null:
		return
	_updating_quantity = true
	var recipe: EvolutionRecipe = null
	if _recipe_id != &"":
		recipe = GameData.get_evolution(_recipe_id)
	var maximum := 0
	if recipe != null and recipe.source_count > 0:
		maximum = int(UnitEvolution.max_quantity(_army_session(), recipe) / float(recipe.source_count))
	_quantity.min_value = 0
	_quantity.max_value = maximum
	_quantity.step = 1
	if _quantity.value > maximum:
		_quantity.value = maximum
	if maximum > 0 and _quantity.value < 1:
		_quantity.value = 1
	_quantity.editable = maximum > 0
	var selected := int(_quantity.value)
	var exact := UnitEvolution.Result.UNKNOWN_RECIPE
	if recipe != null:
		exact = UnitEvolution.check(_army_session(), recipe, selected * recipe.source_count if selected > 0 else recipe.source_count)
	_evolve_button.disabled = maximum <= 0 or selected <= 0 or exact != UnitEvolution.Result.OK
	_evolve_all_button.disabled = maximum <= 0
	_evolve_button.tooltip_text = "" if not _evolve_button.disabled else UnitEvolution.explain(exact)
	_evolve_all_button.tooltip_text = "" if not _evolve_all_button.disabled else UnitEvolution.explain(exact)
	var totals := find_child("EvolveTotals", true, false) as Label
	if totals != null and recipe != null:
		totals.text = _evolution_totals(recipe, selected, maximum, exact)
	_updating_quantity = false


func _recipes_in_order(source_id: StringName) -> Array[EvolutionRecipe]:
	var recipes := UnitEvolution.recipes_for(GameData, source_id)
	recipes.sort_custom(func(a: EvolutionRecipe, b: EvolutionRecipe) -> bool:
		var left := GameData.get_unit(a.destination_id)
		var right := GameData.get_unit(b.destination_id)
		var left_order := left.roster_order if left != null else 0
		var right_order := right.roster_order if right != null else 0
		if left_order == right_order:
			return String(a.destination_id) < String(b.destination_id)
		return left_order < right_order
	)
	return recipes


func _evolution_totals(recipe: EvolutionRecipe, operations: int, maximum: int, blocked: UnitEvolution.Result) -> String:
	var session := _army_session()
	var owned := session.army.get_owned(recipe.source_id)
	var destination_owned := session.army.get_owned(recipe.destination_id)
	var tracked := session.army.is_tracked(recipe.destination_id) or session.army.is_available(recipe.destination_id)
	var room := session.army.room_for(recipe.destination_id) if tracked else ArmyState.MAX_POPULATION
	var consumed := operations * recipe.source_count
	var produced := operations * recipe.yield_count
	var lines := "Each operation: %d %s become %d %s.\nStep %d %s per operation. Cost %d Provisions per operation.\nOperations selected: %d. Maximum operations: %d.\nConsumes %d %s. Produces %d %s.\n%s remaining: %d.\n%s %d / %d, room %d.\nProvisions %d, this selection costs %d." % [
		recipe.source_count,
		_display_name(recipe.source_id),
		recipe.yield_count,
		_display_name(recipe.destination_id),
		recipe.source_count,
		_display_name(recipe.source_id),
		recipe.provisions_each,
		operations,
		maximum,
		consumed,
		_display_name(recipe.source_id),
		produced,
		_display_name(recipe.destination_id),
		_display_name(recipe.source_id),
		owned - consumed,
		_display_name(recipe.destination_id),
		destination_owned,
		ArmyState.MAX_POPULATION,
		room,
		session.provisions,
		operations * recipe.provisions_each,
	]
	if maximum <= 0:
		lines += "\nNo operations are possible. %s" % UnitEvolution.explain(blocked)
	return lines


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


func _plate() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


func _family_tint(family_id: StringName) -> Color:
	var units := UnitCatalog.units_in(GameData, _army, family_id)
	if units.is_empty():
		return EDGE
	return units[0].placeholder_color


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


func _clear(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		node.remove_child(child)
		child.free()
