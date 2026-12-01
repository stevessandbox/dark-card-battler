extends Control
## Campaign map presentation. Draws the region's geography and forwards clicks
## to GameManager.
##
## Which nodes can be entered is decided by CampaignState from next_ids.
## Where a node is drawn comes from RegionGeography, never from those exits.
## The map is rebuilt from that state every time the scene opens.

const EDGE_COLOR := Color(0.55, 0.44, 0.28, 0.95)
const EDGE_DONE_COLOR := Color(0.93, 0.78, 0.32, 1.0)
const EDGE_WIDTH := 6.0
const PLAINS := Color(0.34, 0.46, 0.3)
const PLAINS_PATCH := Color(0.42, 0.52, 0.32, 0.55)
const FOREST := Color(0.16, 0.32, 0.18, 0.85)
const HILL := Color(0.4, 0.36, 0.28, 0.9)
const MOUNTAIN := Color(0.45, 0.48, 0.52)
const MOUNTAIN_SNOW := Color(0.82, 0.84, 0.86)
const RIVER := Color(0.28, 0.48, 0.66, 0.9)
const BRIDGE := Color(0.55, 0.52, 0.46)
const RUIN := Color(0.38, 0.36, 0.42)
const SETTLEMENT := Color(0.62, 0.5, 0.32)

const LABEL_OPEN := Color(0.96, 0.94, 0.88)
const LABEL_DIM := Color(0.62, 0.62, 0.58)

@onready var _status_label: Label = %StatusLabel
@onready var _provisions_label: Label = %ProvisionsLabel
@onready var _edges: Control = %Edges
@onready var _nodes_root: Control = %NodesRoot
@onready var _army_button: Button = %ArmyButton
@onready var _menu_button: Button = %MainMenuButton
@onready var _banner: Control = %RegionCompleteBanner
@onready var _banner_menu_button: Button = %BannerMenuButton

var _campaign: CampaignState
var _geography: RegionGeography
## node id -> its Button.
var _buttons := {}


## Keeps geography in the 1280×720 design space and spreads it across the
## viewport width. Vertical coordinates and drawn sizes stay as authored.
func _update_layout() -> void:
	var view := _view_size()
	_edges.position = Vector2.ZERO
	_nodes_root.position = Vector2.ZERO
	_edges.size = view
	_nodes_root.size = view
	_place_markers()
	_edges.queue_redraw()


func _view_size() -> Vector2:
	var view := get_viewport_rect().size
	if view.x < 2.0 or view.y < 2.0:
		return RegionGeography.DESIGN_SIZE
	return view


func _horizontal_scale() -> float:
	return _view_size().x / RegionGeography.DESIGN_SIZE.x


## Design point to the point drawn on screen. X uses the viewport width. Y does not.
func presentation_of(design: Vector2) -> Vector2:
	return Vector2(design.x * _horizontal_scale(), design.y)


func _design_centre(map_node: MapNodeData) -> Vector2:
	if _geography != null and _geography.node_ids.has(map_node.id):
		return _geography.position_of(map_node.id)
	return map_node.map_position


func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	_campaign = GameManager.ensure_campaign()
	_provisions_label.text = "Provisions: %d" % GameManager.ensure_session().provisions
	_army_button.pressed.connect(GameManager.open_army_screen)
	_menu_button.pressed.connect(GameManager.return_to_main_menu)
	_banner_menu_button.pressed.connect(GameManager.return_to_main_menu)
	_banner.hide()
	if _campaign.region == null:
		_status_label.text = "No region could be loaded."
		return
	_geography = load("res://resources/maps/%s_geography.tres" % _campaign.region.id) as RegionGeography
	_edges.draw.connect(_draw_map)
	for map_node in _campaign.region.nodes:
		_build_node_button(map_node)
	_refresh()
	for button: Button in _buttons.values():
		if not button.disabled:
			button.grab_focus()
			break


func _build_node_button(map_node: MapNodeData) -> void:
	var marker := MapMarker.new()
	marker.name = "Node_%s" % map_node.id
	marker.map_node = map_node
	marker.role = _geography.role_of(map_node) if _geography != null else RegionGeography.ROLE_BATTLE
	var radius := _geography.marker_radius(map_node) if _geography != null else 16.0
	var extents := Vector2(radius, radius) * 2.0 + Vector2(8.0, 8.0)
	var centre := _design_centre(map_node)
	marker.custom_minimum_size = extents
	marker.size = extents
	marker.position = presentation_of(centre) - extents * 0.5
	marker.tooltip_text = map_node.display_name
	marker.pressed.connect(GameManager.select_node.bind(map_node.id))
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		marker.add_theme_stylebox_override(style, empty)
	var label := Label.new()
	label.name = "Label"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size = RegionGeography.LABEL_SIZE
	label.position = _geography.label_offset_of(map_node.id) + extents * 0.5 if _geography != null else Vector2(-84.0, 22.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	marker.add_child(label)
	_nodes_root.add_child(marker)
	_buttons[map_node.id] = marker


func _refresh() -> void:
	for map_node in _campaign.region.nodes:
		var status := _campaign.get_node_status(map_node.id)
		var button: MapMarker = _buttons[map_node.id]
		button.disabled = not _campaign.can_select(map_node.id)
		button.node_status = status
		var label: Label = button.get_node("Label")
		label.text = map_node.display_name
		match status:
			CampaignState.NodeStatus.COMPLETED:
				label.text += "\ndone"
				label.add_theme_color_override("font_color", LABEL_DIM)
			CampaignState.NodeStatus.LOCKED:
				label.add_theme_color_override("font_color", LABEL_DIM)
			CampaignState.NodeStatus.CURRENT:
				label.text += "\nhere"
				label.add_theme_color_override("font_color", MapMarker.CURRENT_RING)
			_:
				label.add_theme_color_override("font_color", LABEL_OPEN)
		button.queue_redraw()

	_banner.visible = _campaign.region_complete
	_status_label.text = _describe_progress()
	_edges.queue_redraw()


func _place_markers() -> void:
	if _campaign == null or _campaign.region == null:
		return
	for map_node in _campaign.region.nodes:
		var marker: MapMarker = _buttons.get(map_node.id)
		if marker == null:
			continue
		marker.position = presentation_of(_design_centre(map_node)) - marker.size * 0.5


func _describe_progress() -> String:
	var region := _campaign.region
	if _campaign.region_complete:
		return "%s - region complete." % region.display_name
	if _campaign.current_node_id == &"":
		return "%s - choose where to begin." % region.display_name
	var current := _campaign.get_current_node()
	if not _campaign.resolved:
		return "%s - '%s' is not finished yet." % [region.display_name, current.display_name]
	return "%s - choose your next encounter." % region.display_name


func _draw_map() -> void:
	_edges.draw_rect(Rect2(Vector2.ZERO, _edges.size), PLAINS)
	_edges.draw_circle(presentation_of(Vector2(560.0, 400.0)), 220.0, PLAINS_PATCH)
	if _geography == null or _campaign == null or _campaign.region == null:
		return
	for index in _geography.forest_points.size():
		var radius := 64.0 if index >= _geography.forest_radii.size() else _geography.forest_radii[index]
		_edges.draw_circle(presentation_of(_geography.forest_points[index]), radius, FOREST)
	for peak in _geography.hill_points:
		_edges.draw_circle(presentation_of(peak), 54.0, HILL)
	for peak in _geography.mountain_peaks:
		_draw_peak(presentation_of(peak))
	if _geography.river.size() >= 2:
		var river := PackedVector2Array()
		for point in _geography.river:
			river.append(presentation_of(point))
		_edges.draw_polyline(river, RIVER, 12.0, true)
	_draw_roads()
	_draw_bridge()
	_draw_places()


func _draw_peak(peak: Vector2) -> void:
	var foot := 46.0
	var height := 58.0
	_edges.draw_colored_polygon(PackedVector2Array([
		peak + Vector2(-foot, height * 0.35),
		peak + Vector2(0.0, -height),
		peak + Vector2(foot, height * 0.35),
	]), MOUNTAIN)
	_edges.draw_colored_polygon(PackedVector2Array([
		peak + Vector2(-12.0, -height + 18.0),
		peak + Vector2(0.0, -height),
		peak + Vector2(14.0, -height + 16.0),
	]), MOUNTAIN_SNOW)


func _draw_roads() -> void:
	for map_node in _campaign.region.nodes:
		var from_done := _campaign.get_node_status(map_node.id) == CampaignState.NodeStatus.COMPLETED
		for next_id in map_node.next_ids:
			var ends := presentation_road(map_node.id, next_id)
			if ends.size() != 2:
				continue
			var to_status := _campaign.get_node_status(next_id)
			var travelled := from_done and (to_status == CampaignState.NodeStatus.COMPLETED or to_status == CampaignState.NodeStatus.CURRENT)
			_edges.draw_line(ends[0], ends[1], EDGE_DONE_COLOR if travelled else EDGE_COLOR, EDGE_WIDTH, true)


## Road rims in presentation space. Radii stay in design pixels so markers stay round.
func presentation_road(from_id: StringName, to_id: StringName) -> PackedVector2Array:
	if _geography == null or _campaign == null or _campaign.region == null:
		return PackedVector2Array()
	if _geography.node_ids.find(from_id) < 0 or _geography.node_ids.find(to_id) < 0:
		return PackedVector2Array()
	var from_node := _campaign.region.find_node(from_id)
	var to_node := _campaign.region.find_node(to_id)
	if from_node == null or to_node == null:
		return PackedVector2Array()
	var start := presentation_of(_geography.position_of(from_id))
	var finish := presentation_of(_geography.position_of(to_id))
	var delta := finish - start
	if delta.length() < 1.0:
		return PackedVector2Array([start, finish])
	var direction := delta.normalized()
	return PackedVector2Array([
		start + direction * _geography.marker_radius(from_node),
		finish - direction * _geography.marker_radius(to_node),
	])


func _draw_bridge() -> void:
	var crossing := presentation_of(Vector2(415.0, 370.0))
	_edges.draw_rect(Rect2(crossing + Vector2(-16.0, -8.0), Vector2(32.0, 16.0)), BRIDGE)


func _draw_places() -> void:
	var lich := _campaign.region.find_node(&"lich")
	if lich != null:
		var at := presentation_of(_geography.position_of(lich.id))
		_edges.draw_rect(Rect2(at + Vector2(28.0, 8.0), Vector2(18.0, 14.0)), RUIN)
		_edges.draw_rect(Rect2(at + Vector2(34.0, -16.0), Vector2(8.0, 24.0)), RUIN)
	for map_node in _campaign.region.nodes:
		if map_node.type != MapNodeData.Type.CAMP:
			continue
		var at := presentation_of(_geography.position_of(map_node.id))
		_edges.draw_rect(Rect2(at + Vector2(22.0, 8.0), Vector2(14.0, 10.0)), SETTLEMENT)


class MapMarker extends Button:
	const ROLE_INK := {
		RegionGeography.ROLE_BATTLE: Color(0.72, 0.28, 0.22),
		RegionGeography.ROLE_ELITE: Color(0.8, 0.46, 0.16),
		RegionGeography.ROLE_CAMP: Color(0.34, 0.58, 0.32),
		RegionGeography.ROLE_CARAVAN: Color(0.62, 0.42, 0.2),
		RegionGeography.ROLE_LICH: Color(0.46, 0.3, 0.7),
		RegionGeography.ROLE_BOSS: Color(0.62, 0.1, 0.14),
	}
	const AVAILABLE_RING := Color(0.95, 0.84, 0.38)
	const CURRENT_RING := Color(1.0, 0.95, 0.62)

	var map_node: MapNodeData
	var role: StringName = RegionGeography.ROLE_BATTLE
	var node_status: CampaignState.NodeStatus = CampaignState.NodeStatus.LOCKED

	func _draw() -> void:
		var centre := size * 0.5
		var radius := size.x * 0.5 - 4.0
		var ink: Color = ROLE_INK.get(role, ROLE_INK[RegionGeography.ROLE_BATTLE])
		if node_status == CampaignState.NodeStatus.LOCKED:
			ink = ink.lerp(Color(0.16, 0.16, 0.18), 0.72)
		elif node_status == CampaignState.NodeStatus.COMPLETED:
			ink = ink.lerp(Color(0.4, 0.4, 0.42), 0.55)
		_draw_role(centre, radius, ink)
		var ring := AVAILABLE_RING
		var width := 2.0
		if node_status == CampaignState.NodeStatus.CURRENT or has_focus():
			ring = CURRENT_RING
			width = 3.5
		elif node_status == CampaignState.NodeStatus.LOCKED:
			ring = Color(0.28, 0.28, 0.3)
		elif node_status == CampaignState.NodeStatus.COMPLETED:
			ring = Color(0.55, 0.55, 0.5)
		if node_status == CampaignState.NodeStatus.AVAILABLE or node_status == CampaignState.NodeStatus.CURRENT or has_focus():
			draw_arc(centre, radius + 3.0, 0.0, TAU, 24, ring, width)
		if node_status == CampaignState.NodeStatus.COMPLETED:
			draw_line(centre + Vector2(-6.0, 0.0), centre + Vector2(-2.0, 5.0), Color(0.85, 0.85, 0.8), 2.0)
			draw_line(centre + Vector2(-2.0, 5.0), centre + Vector2(7.0, -5.0), Color(0.85, 0.85, 0.8), 2.0)


	func _draw_role(centre: Vector2, radius: float, ink: Color) -> void:
		match role:
			RegionGeography.ROLE_CAMP:
				draw_colored_polygon(PackedVector2Array([
					centre + Vector2(0.0, -radius),
					centre + Vector2(radius * 0.85, radius * 0.15),
					centre + Vector2(-radius * 0.85, radius * 0.15),
				]), ink)
				draw_rect(Rect2(centre + Vector2(-radius * 0.7, radius * 0.15), Vector2(radius * 1.4, radius * 0.45)), ink.darkened(0.15))
				draw_circle(centre + Vector2(radius * 0.55, radius * 0.55), 4.0, Color(0.9, 0.75, 0.28))
			RegionGeography.ROLE_CARAVAN:
				draw_colored_polygon(PackedVector2Array([
					centre + Vector2(-radius * 0.7, -radius * 0.15),
					centre + Vector2(0.0, -radius * 0.85),
					centre + Vector2(radius * 0.7, -radius * 0.15),
				]), ink.lightened(0.12))
				draw_rect(Rect2(centre + Vector2(-radius, -radius * 0.2), Vector2(radius * 2.0, radius * 0.55)), ink)
				draw_circle(centre + Vector2(-radius * 0.5, radius * 0.5), radius * 0.28, Color(0.22, 0.16, 0.12))
				draw_circle(centre + Vector2(radius * 0.5, radius * 0.5), radius * 0.28, Color(0.22, 0.16, 0.12))
			RegionGeography.ROLE_LICH:
				draw_circle(centre, radius * 0.85, ink)
				_diamond(centre, radius * 0.45, Color(0.85, 0.75, 0.45))
			RegionGeography.ROLE_BOSS:
				draw_colored_polygon(PackedVector2Array([
					centre + Vector2(0.0, -radius),
					centre + Vector2(radius * 0.85, -radius * 0.2),
					centre + Vector2(radius * 0.7, radius * 0.85),
					centre + Vector2(-radius * 0.7, radius * 0.85),
					centre + Vector2(-radius * 0.85, -radius * 0.2),
				]), ink)
				draw_arc(centre, radius + 2.0, 0.0, TAU, 24, Color(0.9, 0.72, 0.22), 3.0)
			RegionGeography.ROLE_ELITE:
				_diamond(centre, radius, ink)
				for spoke in [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]:
					draw_line(centre + spoke * radius * 0.2, centre + spoke * (radius + 5.0), ink.lightened(0.2), 2.0)
			_:
				_diamond(centre, radius, ink)


	func _diamond(centre: Vector2, radius: float, ink: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			centre + Vector2(0.0, -radius),
			centre + Vector2(radius, 0.0),
			centre + Vector2(0.0, radius),
			centre + Vector2(-radius, 0.0),
		]), ink)
