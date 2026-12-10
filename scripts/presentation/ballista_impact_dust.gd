class_name BallistaImpactDust
extends AnimatedSprite2D
## One-shot Ballista impact dust. The sheet's first cell is the glitched
## export and the last cell is empty. Playback keeps the opening burst and
## skips the repeated billow. The clip ends with its last frame. A separate
## remnant keeps the ground rocks. Every frame uses the same ground pixel.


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
## Texture pixel that sits on the ground for every frame. The frame centre is (128, 128).
const SOURCE_ANCHOR := Vector2(128, 226)
## Presentation-only drop. The combat impact and the lodged bolt stay put.
const VISUAL_DROP := Vector2(0.0, 7.0)
## Sheet cell 21's ground rocks. Its upper wisps stay in the cloud animation.
## The crop starts 160 pixels into the cell, so the ground pixel is local (128, 66).
const REMNANT_REGION := Rect2(256, 1184, 256, 96)
const REMNANT_ANCHOR := Vector2(128, 66)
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
	var duration := FRAME_COUNT / PLAYBACK_FPS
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
	var duration := FRAME_COUNT / PLAYBACK_FPS
	if duration <= 0.0:
		return 0.0
	return clampf(_elapsed / duration, 0.0, 1.0)


func playing() -> bool:
	return _playing


func apply_pose() -> void:
	if projection == null:
		return
	scale = Vector2(preview_scale, preview_scale)
	position = projection.project(anchor + VISUAL_DROP, anchor_height) + anchor_shift(preview_scale)


## Local shift that puts SOURCE_ANCHOR on the sprite origin at the given scale.
static func anchor_shift(sprite_scale: float) -> Vector2:
	return _anchor_shift(SOURCE_ANCHOR, sprite_scale)


## Puts REMNANT_ANCHOR on the sprite origin for a centred crop of REMNANT_REGION.
static func remnant_shift(sprite_scale: float) -> Vector2:
	var centre := REMNANT_REGION.size * 0.5
	var delta := REMNANT_ANCHOR - centre
	return Vector2(-delta.x * sprite_scale, -delta.y * sprite_scale)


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
