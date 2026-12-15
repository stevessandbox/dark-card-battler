class_name GentleHeal
extends Sprite2D
## A short restorative flash on a soldier inside a Divine Healing pulse.
## The view's origin is that soldier's feet. The glow sits above that point
## and scales with the recipient, using the Knight's visual size as the reference.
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
## Knight visual_scale. Every other recipient is a fraction of this.
const KNIGHT_VISUAL := 0.5
## Ten percent larger than the previous 0.4, at the Knight's size.
const REFERENCE_SCALE := 0.44
## Another 10 screen pixels above the previous -9, at the Knight's size.
const GROUND_SHIFT := -19.0
## Standing Knight sprite height, (ground_offset + half a 256 frame) times his scale.
const KNIGHT_BODY_HEIGHT := 126.0

var _age := 0.0
var _atlas: AtlasTexture


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	_atlas = AtlasTexture.new()
	_atlas.atlas = load(SHEET_PATH) as Texture2D
	_atlas.filter_clip = true
	texture = _atlas
	fit_to(KNIGHT_VISUAL)
	restart()


## visual_scale is the recipient's presentation scale. The shift scales with
## the glow so the same part of the art stays on the feet.
func fit_to(visual_scale: float) -> void:
	var visual := visual_scale if visual_scale > 0.01 else KNIGHT_VISUAL
	var shown := REFERENCE_SCALE * visual / KNIGHT_VISUAL
	scale = Vector2(shown, shown)
	position = Vector2(0.0, GROUND_SHIFT * shown / REFERENCE_SCALE)


func restart() -> void:
	_age = 0.0
	visible = true
	_show_frame(0)


func age() -> float:
	return _age


func showing() -> bool:
	return visible


func _process(delta: float) -> void:
	var motion := delta
	var battle := BattleHost.find(self)
	if battle != null:
		motion = battle.combat_delta(delta)
	_age += motion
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
