class_name OverheadIndicator
extends RefCounted
## Shared size and fade for overhead status pictures.
##
## Every indicator is drawn 32 pixels tall and keeps its own aspect ratio.
## A refresh of an indicator that is already fully shown does not restart the fade.
## A fade-out that is interrupted continues from the current opacity.


const HEIGHT := 32.0
const FADE_SECONDS := 0.18


static func uniform_scale(pixel_height: float) -> float:
	return HEIGHT / maxf(pixel_height, 1.0)


## Moves opacity toward fully shown or fully hidden. True once a fade-out has finished.
static func advance(item: CanvasItem, active: bool, delta: float) -> bool:
	if item == null:
		return false
	var seen := bool(item.get_meta(&"overhead_seen", false))
	if active:
		item.set_meta(&"overhead_out", false)
		if not seen:
			item.set_meta(&"overhead_seen", true)
		item.visible = true
		if item.modulate.a < 1.0:
			var shown := item.modulate
			shown.a = minf(1.0, shown.a + maxf(delta, 0.0) / FADE_SECONDS)
			item.modulate = shown
		return false
	if not seen:
		item.visible = false
		return false
	item.set_meta(&"overhead_out", true)
	var fading := item.modulate
	fading.a = maxf(0.0, fading.a - maxf(delta, 0.0) / FADE_SECONDS)
	item.modulate = fading
	if fading.a <= 0.001:
		dismiss(item)
		return true
	item.visible = true
	return false


## Drops the picture immediately. Used when the soldier dies, so the node does not linger on the corpse.
static func dismiss(item: CanvasItem) -> void:
	if item == null:
		return
	var hidden := item.modulate
	hidden.a = 0.0
	item.modulate = hidden
	item.visible = false
	item.set_meta(&"overhead_seen", false)
	item.set_meta(&"overhead_out", false)


## True when the pointer is still on this indicator: its tooltip, or its own picture.
## mouse_exited runs before the hovered control changes, so this uses the pointer position.
## Another indicator's picture wins where the two overlap, because those hit areas sit above the panels.
static func pointer_inside(panel: CanvasItem) -> bool:
	if panel == null or not is_instance_valid(panel) or not panel.visible:
		return false
	var viewport := panel.get_viewport()
	if viewport == null:
		return false
	var point: Vector2 = viewport.get_canvas_transform().affine_inverse() * viewport.get_mouse_position()
	var owner := panel.get_parent()
	var own_hover := owner.get_node_or_null("Hover") as Control if owner != null else null
	if own_hover != null and own_hover.get_global_rect().has_point(point):
		return true
	if not panel.get_global_rect().has_point(point):
		return false
	return not _foreign_hover(panel.get_tree().root, point, owner)


## Opening one indicator drops any other open status panel.
static func close_other_tooltips(keep: CanvasItem) -> void:
	if keep == null:
		return
	_close_other(keep.get_tree().root, keep)


static func _close_other(node: Node, keep: CanvasItem) -> void:
	if node is StatusTooltip and node != keep and node.visible:
		var tip := node as StatusTooltip
		tip.note_hover(false)
		tip.visible = false
	for child in node.get_children():
		_close_other(child, keep)


static func _foreign_hover(node: Node, point: Vector2, owner: Node) -> bool:
	if node != null and node.name == "Hover" and node is Control and node.get_parent() != owner:
		var hover := node as Control
		if hover.is_visible_in_tree() and hover.get_global_rect().has_point(point):
			return true
	if node == null:
		return false
	for child in node.get_children():
		if _foreign_hover(child, point, owner):
			return true
	return false
