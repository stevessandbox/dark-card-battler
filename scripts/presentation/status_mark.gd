extends Sprite2D
## One overhead status picture with the shared compact / Alt tooltip.
##
## Frenzy and Bribery both use this. The node stays, and follow() shows or
## hides it from the application currently on the soldier. A second call
## updates that application instead of adding another sprite.


const DRAWN_SCALE := 0.03
const TIP_GAP := 10.0

var _sheet := Vector2(1536.0, 1024.0)
var _drawn_scale := DRAWN_SCALE


func setup(path: String, drawn_scale: float = DRAWN_SCALE) -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture = load(path) as Texture2D
	if texture != null:
		_sheet = Vector2(texture.get_width(), texture.get_height())
	_drawn_scale = drawn_scale if drawn_scale > 0.0 else DRAWN_SCALE
	scale = Vector2(_drawn_scale, _drawn_scale)
	_build_tooltip()


## crown is the top of the body. slot shifts a second mark sideways.
func follow(application: StatusApplication, crown: float, slot: int) -> void:
	var tip := _tooltip()
	if application == null:
		visible = false
		if tip != null:
			tip.note_hover(false)
			tip.visible = false
			_restore_hover()
		return
	visible = true
	var height := _sheet.y * _drawn_scale
	position = UnitView.status_mark_center(crown, height) + Vector2(float(slot) * 22.0, 0.0)
	if tip != null and tip.present(application) and tip.visible:
		_place_tooltip()
		_fit_hover()


func _build_tooltip() -> void:
	var hover := Control.new()
	hover.name = "Hover"
	hover.mouse_filter = Control.MOUSE_FILTER_STOP
	var sheet := _sheet_rect()
	hover.position = sheet.position
	hover.size = sheet.size
	hover.mouse_entered.connect(_show_tooltip)
	hover.mouse_exited.connect(_hide_tooltip)
	add_child(hover)
	var panel := StatusTooltip.new()
	panel.name = "Tooltip"
	panel.visible = false
	panel.z_index = 20
	panel.scale = Vector2.ONE / _drawn_scale
	panel.layout_changed.connect(_on_tip_layout)
	add_child(panel)
	_place_tooltip()


func _show_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	tip.visible = true
	tip.note_hover(true)
	_place_tooltip()
	_fit_hover()


func _hide_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	tip.note_hover(false)
	tip.visible = false
	_restore_hover()


func _on_tip_layout() -> void:
	var tip := _tooltip()
	if tip == null or not tip.visible:
		return
	_place_tooltip()
	_fit_hover()


func _place_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	var minimum := tip.get_combined_minimum_size()
	tip.size = minimum
	var top := -_sheet.y * 0.5
	tip.position = Vector2(-minimum.x * 0.5 / _drawn_scale, top - (TIP_GAP + minimum.y) / _drawn_scale)


func _fit_hover() -> void:
	var hover := get_node_or_null("Hover") as Control
	var tip := _tooltip()
	if hover == null or tip == null:
		return
	var area := _sheet_rect().merge(Rect2(tip.position, tip.size * tip.scale))
	hover.position = area.position
	hover.size = area.size


func _restore_hover() -> void:
	var hover := get_node_or_null("Hover") as Control
	if hover == null:
		return
	var sheet := _sheet_rect()
	hover.position = sheet.position
	hover.size = sheet.size


func drawn_width() -> float:
	return _sheet.x * _drawn_scale


func drawn_height() -> float:
	return _sheet.y * _drawn_scale


func _sheet_rect() -> Rect2:
	return Rect2(-_sheet * 0.5, _sheet)


func _tooltip() -> StatusTooltip:
	return get_node_or_null("Tooltip") as StatusTooltip
