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


## Gap between the sheet and the panel, in screen pixels.
const TIP_GAP := 10.0


func _build_tooltip() -> void:
	# The eye node is scaled down to draw the sheet. This control uses the
	# sheet's own pixels, so the pointer hits the whole cell, clear margins included.
	var hover := Control.new()
	hover.name = "Hover"
	hover.mouse_filter = Control.MOUSE_FILTER_STOP
	var sheet := _sheet_rect()
	hover.position = sheet.position
	hover.size = sheet.size
	hover.mouse_entered.connect(_show_tooltip)
	hover.mouse_exited.connect(_hide_tooltip)
	add_child(hover)
	var tip := StatusTooltip.new()
	tip.name = "Tooltip"
	tip.visible = false
	tip.z_index = 20
	# Undo the eye's draw scale so the panel and type stay at a readable size.
	tip.scale = Vector2.ONE / DRAWN_SCALE
	tip.layout_changed.connect(_on_tip_layout)
	add_child(tip)
	_place_tooltip()


## Writes the current application into the panel. The eye calls this whenever
## Blind is showing, so a refresh that changes the source updates the words.
func show_application(application: StatusApplication) -> void:
	var tip := _tooltip()
	if tip == null:
		return
	if tip.present(application) and tip.visible:
		_place_tooltip()
		_fit_hover()


## Sits just above the sheet so the panel stays with the eye and off the body.
## The size follows the words, so the compact panel and the Alt panel both fit.
func _place_tooltip() -> void:
	var tip := _tooltip()
	if tip == null:
		return
	var minimum := tip.get_combined_minimum_size()
	tip.size = minimum
	var top := -float(CELL_HEIGHT) * 0.5
	tip.position = Vector2(-minimum.x * 0.5 / DRAWN_SCALE, top - (TIP_GAP + minimum.y) / DRAWN_SCALE)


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


func _tooltip() -> StatusTooltip:
	return get_node_or_null("Tooltip") as StatusTooltip


func _sheet_rect() -> Rect2:
	return Rect2(-Vector2(CELL_SIZE, CELL_HEIGHT) * 0.5, Vector2(CELL_SIZE, CELL_HEIGHT))


## While the panel is open, the pointer can rest on it as well as on the eye.
## The panel itself ignores the mouse, so this control keeps the hover.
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
