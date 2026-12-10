class_name BallistaImpactDust
extends AnimatedSprite2D
## One-shot Ballista impact dust. The sheet's first cell is the glitched
## export and the last cell is empty. Playback keeps the opening burst, skips
## the repeated billow, and holds the final rocks. Every frame uses the same
## ground pixel, so the sheet's baseline does not jump.


const SHEET_PATH := "res://assets/units/solace_human/ballista/source/ballista_impact_original.png"
const FRAME_SIZE := 256
const COLUMNS := 5
## Sheet cell 0 is the unusable first export. Cell 24 is empty.
const FIRST_CELL := 1
## Sheet cells 12–15 repeat the opening burst, so playback skips them.
const SKIPPED_PLAYBACK := 4
## First playback index that jumps ahead to the breakup.
const REPEAT_AT := 11
const SOURCE_FRAME_COUNT := 23
const FRAME_COUNT := SOURCE_FRAME_COUNT - SKIPPED_PLAYBACK
const PLAYBACK_FPS := 18.0
## The debris frame stays up after its normal slot so the rocks can be read.
const FINAL_HOLD := 0.45
## The last cell is a thin scatter. Half scale plus nearest filtering leaves
## only a few pixels, so that frame is drawn at full cell size on the same
## ground pixel. Earlier frames keep the caller's scale.
const FINAL_DRAW_SCALE := 1.0
## Texture pixel that sits on the ground for every frame. The frame centre is (128, 128).
const SOURCE_ANCHOR := Vector2(128, 226)
const DEFAULT_SCALE := 1.0

var anchor := Vector2.ZERO
## Height of the anchor above the ground. The sheet's ground pixel sits there.
var anchor_height := 0.0
var preview_scale := DEFAULT_SCALE
var projection: BattlefieldProjection

var _playing := false
var _elapsed := 0.0
static var _shared: SpriteFrames


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_frames = shared_frames()
	animation = &"impact"
	# This node advances itself. The engine player must not finish the clip early.
	speed_scale = 0.0
	pause()
	visible = false


## Starts the one-shot from its first frame.
func start() -> void:
	_playing = true
	_elapsed = 0.0
	_show_frame(0)


func advance(delta: float) -> void:
	if not _playing:
		return
	_elapsed += maxf(delta, 0.0)
	var duration := FRAME_COUNT / PLAYBACK_FPS + FINAL_HOLD
	if _elapsed >= duration:
		_playing = false
		_elapsed = duration
		visible = false
		return
	var index := mini(int(floor(_elapsed * PLAYBACK_FPS)), FRAME_COUNT - 1)
	_show_frame(index)


func clear() -> void:
	_playing = false
	_elapsed = 0.0
	visible = false


## 1-based frame while the dust is on screen. 0 before play and after it clears.
func playback_frame() -> int:
	if not visible:
		return 0
	return frame + 1


func playback_progress() -> float:
	var duration := FRAME_COUNT / PLAYBACK_FPS + FINAL_HOLD
	if duration <= 0.0:
		return 0.0
	return clampf(_elapsed / duration, 0.0, 1.0)


func playing() -> bool:
	return _playing


func drawn_scale() -> float:
	if visible and frame == FRAME_COUNT - 1:
		return maxf(preview_scale, FINAL_DRAW_SCALE)
	return preview_scale


func apply_pose() -> void:
	if projection == null:
		return
	var drawn := drawn_scale()
	scale = Vector2(drawn, drawn)
	position = projection.project(anchor, anchor_height) + anchor_shift(drawn)


## Local shift that puts SOURCE_ANCHOR on the sprite origin at the given scale.
static func anchor_shift(sprite_scale: float) -> Vector2:
	return _anchor_shift(SOURCE_ANCHOR, sprite_scale)


static func _anchor_shift(point: Vector2, sprite_scale: float) -> Vector2:
	var lift := point - Vector2(FRAME_SIZE, FRAME_SIZE) * 0.5
	return Vector2(-lift.x * sprite_scale, -lift.y * sprite_scale)


## Sheet rectangle for a 0-based playback frame. Frame 0 is sheet cell 1.
## The eleventh playback frame jumps from sheet cell 11 to cell 16.
static func frame_region(playback_index: int) -> Rect2:
	var cell := FIRST_CELL + playback_index
	if playback_index >= REPEAT_AT:
		cell += SKIPPED_PLAYBACK
	var column := cell % COLUMNS
	var row := int(float(cell) / float(COLUMNS))
	return Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)


static func shared_frames() -> SpriteFrames:
	if _shared != null:
		return _shared
	var built := SpriteFrames.new()
	built.add_animation(&"impact")
	built.set_animation_loop(&"impact", false)
	built.set_animation_speed(&"impact", PLAYBACK_FPS)
	var sheet := load(SHEET_PATH) as Texture2D
	for index in FRAME_COUNT:
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = frame_region(index)
		built.add_frame(&"impact", region)
	_shared = built
	return built


func _show_frame(index: int) -> void:
	visible = true
	frame = clampi(index, 0, FRAME_COUNT - 1)
	speed_scale = 0.0
	if is_playing():
		pause()
	apply_pose()
