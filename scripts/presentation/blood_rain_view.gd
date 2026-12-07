class_name BloodRainView
extends Node2D
## The Blood Rain sprite sheet, centred on each caster.
##
## One looping AnimatedSprite2D per active rain. Frames advance with simulation
## time, so a tactical pause holds the picture. The sheet is fitted to the
## gameplay diameter and drawn behind living soldiers.


const SHEET_PATH := "res://assets/animation/blood_rain/blood_rain_spritesheet.png"
const FRAME_SIZE := 256
const COLUMNS := 5
const FRAME_COUNT := 25
## Same rate as the Chieftain's Invocation. A 25-frame weather loop at this
## speed stays readable; the hit clips in this project are quicker than that.
const PLAYBACK_FPS := 10.0
## The sheet's edges sit on the gameplay circle. It does not spill past it.
const FIT_SCALE := 1.0
const OPACITY := 0.7

## The battle view. Untyped so this script does not pull the battle scene into headless test compilation.
var view

## Tunable copies of the defaults. The battle view leaves these at the constants above.
@export var playback_fps := PLAYBACK_FPS
@export var fit_scale := FIT_SCALE
@export var opacity := OPACITY

var _elapsed := -1.0
var _projection: BattlefieldProjection
var _sprites: Dictionary = {}
var _frames: SpriteFrames


## Frame index for a simulation clock. The sheet loops in row-major order.
static func frame_index(elapsed: float, fps: float = PLAYBACK_FPS) -> int:
	var rate := fps if fps > 0.0 else PLAYBACK_FPS
	var index := int(floor(elapsed * rate)) % FRAME_COUNT
	if index < 0:
		index += FRAME_COUNT
	return index


static func sheet_frames() -> SpriteFrames:
	var built := SpriteFrames.new()
	built.add_animation(&"rain")
	built.set_animation_loop(&"rain", true)
	built.set_animation_speed(&"rain", PLAYBACK_FPS)
	var sheet := load(SHEET_PATH) as Texture2D
	for index in FRAME_COUNT:
		var column := index % COLUMNS
		var row := int(index / COLUMNS)
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
		built.add_frame(&"rain", region)
	return built


func effect_for(rain_id: int) -> AnimatedSprite2D:
	if not _sprites.has(rain_id):
		return null
	return _sprites[rain_id]


## Shows one sprite per active rain and removes the rest.
## A backwards clock, such as a rebuilt battle, clears the sprites.
func present(elapsed: float, rains: Array, ground: BattlefieldProjection = null) -> void:
	if ground != null:
		_projection = ground
	elif _projection == null:
		_projection = BattlefieldProjection.new()
	if _elapsed >= 0.0 and elapsed + 0.000001 < _elapsed:
		_clear_sprites()
	_elapsed = elapsed
	var living := {}
	for rain in rains:
		if rain == null or not rain.active or float(rain.radius) <= 0.0:
			continue
		living[rain.id] = rain
		_place(rain, elapsed)
	var stale: Array[int] = []
	for rain_id in _sprites.keys():
		if not living.has(rain_id):
			stale.append(int(rain_id))
	for rain_id in stale:
		var sprite: AnimatedSprite2D = _sprites[rain_id]
		_sprites.erase(rain_id)
		sprite.free()


func _place(rain, elapsed: float) -> void:
	var sprite := _ensure(int(rain.id))
	var radius := float(rain.radius)
	var span := _projection.project_radius(radius)
	sprite.position = _projection.project(rain.position)
	sprite.scale = Vector2(span.x * 2.0 / float(FRAME_SIZE), span.y * 2.0 / float(FRAME_SIZE)) * fit_scale
	sprite.modulate = Color(1.0, 1.0, 1.0, opacity)
	sprite.frame = frame_index(elapsed, playback_fps)


func _ensure(rain_id: int) -> AnimatedSprite2D:
	if _sprites.has(rain_id):
		return _sprites[rain_id]
	if _frames == null:
		_frames = sheet_frames()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Rain%d" % rain_id
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = _frames
	sprite.animation = &"rain"
	sprite.stop()
	add_child(sprite)
	_sprites[rain_id] = sprite
	return sprite


func _clear_sprites() -> void:
	for rain_id in _sprites.keys():
		var sprite: AnimatedSprite2D = _sprites[rain_id]
		sprite.free()
	_sprites.clear()
