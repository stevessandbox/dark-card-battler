extends Sprite2D
## One overhead status picture with the shared compact / Alt tooltip.
##
## Frenzy and Bribery both use this. The node stays, and follow() shows or
## hides it from the application currently on the soldier. A second call
## updates that application instead of adding another sprite.


const TIP_GAP := 10.0

var _sheet := Vector2(1536.0, 1024.0)
var _drawn_scale := 1.0


func setup(path: String) -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture = load(path) as Texture2D
	if texture != null:
		_sheet = Vector2(texture.get_width(), texture.get_height())
	_drawn_scale = OverheadIndicator.uniform_scale(_sheet.y)
	scale = Vector2(_drawn_scale, _drawn_scale)
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	visible = false
	_build_tooltip()


## crown is the top of the body. slot shifts a second mark sideways.
## A null application fades the picture out. The node stays so the next application can reuse it.
func follow(application: StatusApplication, crown: float, slot: int, delta: float) -> void:
	var tip := _tooltip()
	if application == null:
		if tip != null:
			tip.note_hover(false)
			tip.visible = false
	else:
		var height := _sheet.y * _drawn_scale
		position = UnitView.status_mark_center(crown, height) + Vector2(float(slot) * 22.0, 0.0)
		if tip != null and tip.present(application) and tip.visible:
			_place_tooltip()
	OverheadIndicator.advance(self, application != null, delta)


func dismiss() -> void:
	var tip := _tooltip()
	if tip != null:
		tip.note_hover(false)
		tip.visible = false
	OverheadIndicator.dismiss(self)


func _build_tooltip() -> void:
	var hover := Control.new()
	hover.name = "Hover"
	hover.mouse_filter = Control.MOUSE_FILTER_STOP
	hover.z_index = 2
	var sheet := _sheet_rect()
	hover.position = sheet.position
	hover.size = sheet.size
	hover.mouse_entered.connect(_show_tooltip)
	hover.mouse_exited.connect(_hide_tooltip)
	add_child(hover)
	var panel := StatusTooltip.new()
	panel.name = "Tooltip"
	panel.visible = false
	panel.z_index = 1
	panel.mouse_exited.connect(_hide_tooltip)
	panel.scale = Vector2.ONE / _drawn_scale
	panel.layout_changed.connect(_on_tip_layout)
	add_child(panel)
	_place_tooltip()


func _show_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	OverheadIndicator.close_other_tooltips(tip)
	tip.visible = true
	tip.note_hover(true)
	_place_tooltip()


func _hide_tooltip() -> void:
	var tip := _tooltip()
	if tip == null or not tip.visible:
		return
	if OverheadIndicator.pointer_inside(tip):
		return
	tip.note_hover(false)
	tip.visible = false


func _on_tip_layout() -> void:
	var tip := _tooltip()
	if tip == null or not tip.visible:
		return
	_place_tooltip()


func _place_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	var minimum := tip.get_combined_minimum_size()
	tip.size = minimum
	var top := -_sheet.y * 0.5
	tip.position = Vector2(-minimum.x * 0.5 / _drawn_scale, top - (TIP_GAP + minimum.y) / _drawn_scale)


func drawn_width() -> float:
	return _sheet.x * _drawn_scale


func drawn_height() -> float:
	return _sheet.y * _drawn_scale


func _sheet_rect() -> Rect2:
	return Rect2(-_sheet * 0.5, _sheet)


func _tooltip() -> StatusTooltip:
	return get_node_or_null("Tooltip") as StatusTooltip
