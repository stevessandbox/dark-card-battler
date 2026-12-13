class_name BloodRainView
extends Node2D
## The blood pool, centred on each caster.
##
## One looping sprite per active rain. Frames advance with simulation time, so
## a tactical pause holds the picture, and the sprite is removed when the rain
## ends. It sits behind living soldiers.


const POOL_PATH := "res://assets/animation/blood_rain/blood_pool.png"
const FRAME_SIZE := 256
const COLUMNS := 5
## The sheet is 5×5. The last four cells are empty, so the loop uses the 21 painted frames.
const FRAME_COUNT := 21
## Idle rate. Each step of this swirl is a small change, so a faster clip would flicker.
const PLAYBACK_FPS := 8.0
## Distance, in texture pixels, from the centre of a frame to the furthest
## clearly opaque pixel. The empty margin is ignored, so the ragged edge of
## the pool meets the original 200px picture.
const POOL_REACH := 118.95
## Picture size. The buff radius is the painted edge and is smaller than this.
## The sprite stays fitted to 200px so the pool's appearance does not change.
const VISUAL_RADIUS := 200.0
const FIT_SCALE := 1.0
const OPACITY := 0.5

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


static func pool_frames() -> SpriteFrames:
	var built := SpriteFrames.new()
	built.add_animation(&"pool")
	built.set_animation_loop(&"pool", true)
	built.set_animation_speed(&"pool", PLAYBACK_FPS)
	var sheet := load(POOL_PATH) as Texture2D
	for index in FRAME_COUNT:
		var column := index % COLUMNS
		var row := int(index / float(COLUMNS))
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
		built.add_frame(&"pool", region)
	return built


func effect_for(rain_id: int) -> AnimatedSprite2D:
	if not _sprites.has(rain_id):
		return null
	return _sprites[rain_id]


## Shows one pool per active rain and removes the rest.
## A backwards clock, such as a rebuilt battle, clears the pools.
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
		if rain == null or not rain.active or rain.pool_hidden or float(rain.radius) <= 0.0:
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
	var span := _projection.project_radius(VISUAL_RADIUS)
	sprite.position = _projection.project(rain.position)
	sprite.scale = Vector2(span.x, span.y) / POOL_REACH * fit_scale
	sprite.modulate = Color(1.0, 1.0, 1.0, opacity)
	sprite.frame = frame_index(elapsed, playback_fps)


func _ensure(rain_id: int) -> AnimatedSprite2D:
	if _sprites.has(rain_id):
		return _sprites[rain_id]
	if _frames == null:
		_frames = pool_frames()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Pool%d" % rain_id
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = _frames
	sprite.animation = &"pool"
	sprite.stop()
	add_child(sprite)
	_sprites[rain_id] = sprite
	return sprite


func _clear_sprites() -> void:
	for rain_id in _sprites.keys():
		var sprite: AnimatedSprite2D = _sprites[rain_id]
		sprite.free()
	_sprites.clear()
