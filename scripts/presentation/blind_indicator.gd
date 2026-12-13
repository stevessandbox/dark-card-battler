class_name BlindIndicator
extends Sprite2D
## One eye above a blinded soldier.
##
## The sheet is six frames. Frame 0 is the open eye and stays on screen.
## Frames 1 through 5 play once as a blink, then the eye opens again.
## A fresh Blind fades in. Expiry fades out. A refresh keeps this node.


const SHEET := "res://assets/animation/blind_indicator/blind_indicator.png"
const CELL_SIZE := 362
const CELL_HEIGHT := 724
const FRAME_COUNT := 6
const OPEN_FRAME := 0
const BLINK_FIRST := 1
const BLINK_LAST := 5
const BLINK_FPS := 12.0
const FADE_SECONDS := 0.22
## First blink after the fade finishes, then one blink this often while Blind holds.
const FIRST_BLINK := 1.5
const BLINK_PERIOD := 3.0
const DRAWN_SCALE := 0.12
## Opaque eye inside the tall cell, in sheet pixels. The sprite stays centred on the cell.
const EYE_CENTER := Vector2(180.0, 344.0)


var _seen := false
var _fading_in := false
var _fading_out := false
var _hold := 0.0
var _blinks_done := 0
var _blinking := false
var _blink_time := 0.0
var _frame := 0


func _ready() -> void:
	centered = true
	texture = load(SHEET) as Texture2D
	region_enabled = true
	scale = Vector2(DRAWN_SCALE, DRAWN_SCALE)
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	_show_frame(OPEN_FRAME)
	_build_tooltip()


## About 30% under the previous 22 and 18, with the title still larger.
const TIP_TITLE_SIZE := 15
const TIP_BODY_SIZE := 13
const TIP_PAD := 8
const TIP_GAP := 10.0


func _build_tooltip() -> void:
	# The eye node is scaled down to draw the sheet. This control uses the
	# sheet's own pixels, so the pointer hits the whole cell, clear margins included.
	var hover := Control.new()
	hover.name = "Hover"
	hover.mouse_filter = Control.MOUSE_FILTER_STOP
	hover.position = -Vector2(CELL_SIZE, CELL_HEIGHT) * 0.5
	hover.size = Vector2(CELL_SIZE, CELL_HEIGHT)
	hover.mouse_entered.connect(_show_tooltip)
	hover.mouse_exited.connect(_hide_tooltip)
	add_child(hover)
	var tip := PanelContainer.new()
	tip.name = "Tooltip"
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.z_index = 20
	# Undo the eye's draw scale so the panel and type stay at a readable size.
	tip.scale = Vector2.ONE / DRAWN_SCALE
	_apply_tip_padding(tip)
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.name = "Title"
	title.text = "Blinded"
	title.add_theme_font_size_override("font_size", TIP_TITLE_SIZE)
	title.add_theme_color_override("font_color", Color(0.95, 0.94, 0.9))
	var body := Label.new()
	body.name = "Body"
	body.text = "Chance to hit reduced by 70%."
	body.add_theme_font_size_override("font_size", TIP_BODY_SIZE)
	body.add_theme_color_override("font_color", Color(0.78, 0.77, 0.74))
	lines.add_child(title)
	lines.add_child(body)
	tip.add_child(lines)
	add_child(tip)
	_place_tooltip()


## The panel style supplies the border and fill. Its content margin is the padding.
func _apply_tip_padding(tip: PanelContainer) -> void:
	var source := tip.get_theme_stylebox("panel")
	var style := source.duplicate() as StyleBoxFlat if source is StyleBoxFlat else StyleBoxFlat.new()
	if not (source is StyleBoxFlat):
		style.bg_color = Color(0.12, 0.14, 0.22, 1.0)
		style.border_color = Color(0.3, 0.38, 0.6, 1.0)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
	style.content_margin_left = TIP_PAD
	style.content_margin_top = TIP_PAD
	style.content_margin_right = TIP_PAD
	style.content_margin_bottom = TIP_PAD
	tip.add_theme_stylebox_override("panel", style)
	tip.add_theme_constant_override("margin_left", TIP_PAD)
	tip.add_theme_constant_override("margin_top", TIP_PAD)
	tip.add_theme_constant_override("margin_right", TIP_PAD)
	tip.add_theme_constant_override("margin_bottom", TIP_PAD)


## Sits just above the sheet so the panel stays with the eye and off the body.
func _place_tooltip() -> void:
	var tip := get_node_or_null("Tooltip") as Control
	if tip == null:
		return
	var minimum := tip.get_combined_minimum_size()
	if minimum.x > tip.size.x or minimum.y > tip.size.y:
		tip.size = minimum
	var height := maxf(tip.size.y, minimum.y)
	var width := maxf(tip.size.x, minimum.x)
	var top := -float(CELL_HEIGHT) * 0.5
	tip.position = Vector2(-width * 0.5 / DRAWN_SCALE, top - (TIP_GAP + height) / DRAWN_SCALE)


func _show_tooltip() -> void:
	var tip := get_node_or_null("Tooltip")
	if tip != null:
		tip.visible = true


func _hide_tooltip() -> void:
	var tip := get_node_or_null("Tooltip")
	if tip != null:
		tip.visible = false


## active is true while Blind still has time left. crown is the body's top, in local pixels.
func follow(active: bool, delta: float, crown: float) -> void:
	var eye_height := (487.0 - 202.0) * DRAWN_SCALE
	var mark := UnitView.overhead_mark_center(crown, eye_height)
	var cell_center := Vector2(float(CELL_SIZE) * 0.5, float(CELL_HEIGHT) * 0.5)
	position = mark + (cell_center - EYE_CENTER) * DRAWN_SCALE
	if active:
		_fading_out = false
		if not _seen:
			_seen = true
			_fading_in = true
		if modulate.a < 1.0:
			modulate.a = minf(1.0, modulate.a + delta / FADE_SECONDS)
		if _fading_in:
			_show_frame(OPEN_FRAME)
			if modulate.a >= 1.0:
				_fading_in = false
			else:
				return
		_advance_blink(delta)
		return
	if not _seen:
		return
	_fading_in = false
	_fading_out = true
	modulate.a = maxf(0.0, modulate.a - delta / FADE_SECONDS)


func retired() -> bool:
	return _fading_out and modulate.a <= 0.001


func shown_frame() -> int:
	return _frame


func _advance_blink(delta: float) -> void:
	if _blinking:
		_blink_time += delta
		var span := float(BLINK_LAST - BLINK_FIRST + 1) / BLINK_FPS
		if _blink_time >= span:
			_blinking = false
			_blink_time = 0.0
			_hold = 0.0
			_show_frame(OPEN_FRAME)
			return
		var index := BLINK_FIRST + int(_blink_time * BLINK_FPS)
		_show_frame(mini(index, BLINK_LAST))
		return
	_hold += delta
	var wait := FIRST_BLINK if _blinks_done == 0 else BLINK_PERIOD
	if _hold < wait:
		_show_frame(OPEN_FRAME)
		return
	_blinking = true
	_blinks_done += 1
	_blink_time = 0.0
	_hold = 0.0
	_show_frame(BLINK_FIRST)


func _show_frame(index: int) -> void:
	_frame = clampi(index, 0, FRAME_COUNT - 1)
	region_rect = Rect2(_frame * CELL_SIZE, 0, CELL_SIZE, CELL_HEIGHT)
