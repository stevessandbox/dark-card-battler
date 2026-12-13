class_name GentleHeal
extends Sprite2D
## A short restorative flash on a soldier who just received healing.
##
## The sheet is 1280×1024, five columns of 256. The first ten cells are the
## glow. The rest of the sheet is empty and is not played. One node per soldier
## restarts instead of stacking, so a shared heal stays quiet.


const SHEET_PATH := "res://assets/animation/gentle_heal/gentle_heal.png"
const CELL := 256
const COLUMNS := 5
const FRAME_COUNT := 10
const PLAYBACK_FPS := 12.0
const FADE_IN := 0.1
const FADE_OUT := 0.18
const PEAK_ALPHA := 0.62
const DRAWN_SCALE := 0.4

var _age := 0.0
var _atlas: AtlasTexture


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	_atlas = AtlasTexture.new()
	_atlas.atlas = load(SHEET_PATH) as Texture2D
	_atlas.filter_clip = true
	texture = _atlas
	position = Vector2(0.0, -78.0)
	scale = Vector2(DRAWN_SCALE, DRAWN_SCALE)
	restart()


func restart() -> void:
	_age = 0.0
	visible = true
	_show_frame(0)


func age() -> float:
	return _age


func showing() -> bool:
	return visible


func _process(delta: float) -> void:
	_age += delta
	var length := float(FRAME_COUNT) / PLAYBACK_FPS
	var frame := mini(FRAME_COUNT - 1, int(floor(_age * PLAYBACK_FPS)))
	_show_frame(frame)
	var alpha := PEAK_ALPHA
	if _age < FADE_IN:
		alpha = PEAK_ALPHA * (_age / FADE_IN)
	elif length - _age < FADE_OUT:
		alpha = PEAK_ALPHA * clampf((length - _age) / FADE_OUT, 0.0, 1.0)
	modulate = Color(1.0, 0.96, 0.82, alpha)
	if _age >= length:
		visible = false


func _show_frame(frame: int) -> void:
	var column := frame % COLUMNS
	var row := int(frame / float(COLUMNS))
	_atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
