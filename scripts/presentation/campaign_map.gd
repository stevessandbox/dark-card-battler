extends Control
## Campaign map presentation. Draws the region's nodes and connections and
## forwards clicks to GameManager.
##
## Display and input forwarding only: which nodes can be entered, what counts as
## completed and when the region is finished are all decided by CampaignState.
## The map is rebuilt from that state every time the scene opens.

const NODE_SIZE := Vector2(150.0, 56.0)

const EDGE_COLOR := Color(0.45, 0.5, 0.6, 0.45)
const EDGE_DONE_COLOR := Color(0.95, 0.76, 0.2, 0.8)
const EDGE_WIDTH := 3.0

const TYPE_NAMES := {
	MapNodeData.Type.BATTLE: "BATTLE",
	MapNodeData.Type.CAMP: "CAMP",
	MapNodeData.Type.BOSS: "BOSS",
}
const TYPE_COLORS := {
	MapNodeData.Type.BATTLE: Color(1.0, 0.7, 0.7),
	MapNodeData.Type.CAMP: Color(0.7, 1.0, 0.75),
	MapNodeData.Type.BOSS: Color(0.9, 0.7, 1.0),
}
const COMPLETED_TINT := Color(0.45, 0.45, 0.5)
const LOCKED_TINT := Color(0.3, 0.3, 0.33)

@onready var _status_label: Label = %StatusLabel
@onready var _provisions_label: Label = %ProvisionsLabel
@onready var _edges: Control = %Edges
@onready var _nodes_root: Control = %NodesRoot
@onready var _army_button: Button = %ArmyButton
@onready var _menu_button: Button = %MainMenuButton
@onready var _banner: Control = %RegionCompleteBanner
@onready var _banner_menu_button: Button = %BannerMenuButton

var _campaign: CampaignState
## node id -> its Button.
var _buttons := {}


## Keeps the absolutely positioned map graph centred when the window is wider or
## taller than 16:9 (see DisplaySettings.design_offset). Node positions in the
## region data never change; only the two layers that hold them move.
func _update_layout() -> void:
	var offset := DisplaySettings.design_offset(get_viewport_rect().size)
	_edges.position = offset
	_nodes_root.position = offset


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
	_edges.draw.connect(_draw_edges)
	for map_node in _campaign.region.nodes:
		_build_node_button(map_node)
	_refresh()
	for button: Button in _buttons.values():
		if not button.disabled:
			button.grab_focus()
			break


func _build_node_button(map_node: MapNodeData) -> void:
	var button := Button.new()
	button.name = "Node_%s" % map_node.id
	button.custom_minimum_size = NODE_SIZE
	button.size = NODE_SIZE
	button.position = map_node.map_position - NODE_SIZE * 0.5
	button.pressed.connect(GameManager.select_node.bind(map_node.id))
	_nodes_root.add_child(button)
	_buttons[map_node.id] = button


func _refresh() -> void:
	for map_node in _campaign.region.nodes:
		var status := _campaign.get_node_status(map_node.id)
		var button: Button = _buttons[map_node.id]
		button.disabled = not _campaign.can_select(map_node.id)
		button.text = "%s\n%s" % [map_node.display_name, TYPE_NAMES[map_node.type]]
		match status:
			CampaignState.NodeStatus.COMPLETED:
				button.self_modulate = COMPLETED_TINT
				button.text += " - done"
			CampaignState.NodeStatus.LOCKED:
				button.self_modulate = LOCKED_TINT
			CampaignState.NodeStatus.CURRENT:
				button.self_modulate = TYPE_COLORS[map_node.type]
				button.text += " - here"
			_:
				button.self_modulate = TYPE_COLORS[map_node.type]

	_banner.visible = _campaign.region_complete
	_status_label.text = _describe_progress()
	_edges.queue_redraw()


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


func _draw_edges() -> void:
	for map_node in _campaign.region.nodes:
		var from_done := _campaign.get_node_status(map_node.id) == CampaignState.NodeStatus.COMPLETED
		for next_id in map_node.next_ids:
			var next_node := _campaign.region.find_node(next_id)
			if next_node == null:
				continue
			# Highlight the route actually travelled: from a completed node into
			# the node that was entered next.
			var to_status := _campaign.get_node_status(next_id)
			var travelled := from_done and (to_status == CampaignState.NodeStatus.COMPLETED or to_status == CampaignState.NodeStatus.CURRENT)
			_edges.draw_line(map_node.map_position, next_node.map_position, EDGE_DONE_COLOR if travelled else EDGE_COLOR, EDGE_WIDTH, true)
