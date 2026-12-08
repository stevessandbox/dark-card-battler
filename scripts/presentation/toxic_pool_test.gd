extends Control
## Dedicated toxic-pool sheet: a static pool beside one that grows in.
##
## Not used by battle or the campaign. Open this scene directly. Both sprites
## read assets/animation/toxic_pool/toxic_pool.png and nothing else. The colour
## remap shader is a separate experiment (toxic_pool_recolour_test).
##
## The expanding pool's size and frame both come from one clock. Holding that
## clock, the way a tactical pause holds simulation time, freezes the growth
## and the swirl together.

const STATIC_X := 400.0
const EXPAND_X := 880.0
const POOL_Y := 430.0
const EXPAND_SECONDS := 0.8
## 18% of the final scale. Inside the requested 15–20% start.
const START_RATIO := 0.18
## Picture size on the lab ground. Gameplay radius belongs to an ability.
const PICTURE_RADIUS := 200.0

@onready var _status: Label = %StatusLabel

var _static_pool: AnimatedSprite2D
var _expanding: AnimatedSprite2D
var _full_scale := Vector2.ONE
var _paused := false
var _elapsed := 0.0


## Share of the final scale at a clock time. The battle uses this same curve.
static func expansion_ratio(elapsed: float) -> float:
	return ToxicPool.expansion_ratio(elapsed)


func _ready() -> void:
	var frames := ToxicPool.frames()
	var span := BattlefieldProjection.new().project_radius(PICTURE_RADIUS)
	_full_scale = Vector2(span.x, span.y) / ToxicPool.POOL_REACH
	_static_pool = _pool(frames, Vector2(STATIC_X, POOL_Y))
	_expanding = _pool(frames, Vector2(EXPAND_X, POOL_Y))
	_apply_clock()
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			print("toxic pool lab: dedicated sheet, static pool beside an 0.8s ease-out expansion")
			get_tree().quit(0)
		else:
			push_error("toxic pool lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if not _paused:
		_elapsed += delta
	_apply_clock()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_paused = not _paused
			_refresh_status()
		KEY_R:
			_elapsed = 0.0
			_paused = false
			_apply_clock()
			_refresh_status()


func _pool(frames: SpriteFrames, point: Vector2) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = frames
	sprite.animation = &"pool"
	sprite.position = point
	sprite.modulate = Color.WHITE
	sprite.stop()
	add_child(sprite)
	return sprite


func _apply_clock() -> void:
	var frame := ToxicPool.frame_index(_elapsed, ToxicPool.PLAYBACK_FPS)
	_static_pool.frame = frame
	_static_pool.scale = _full_scale
	_expanding.frame = frame
	_expanding.scale = _full_scale * expansion_ratio(_elapsed)


func _refresh_status() -> void:
	var motion := "paused" if _paused else "running"
	_status.text = "Toxic pool    Static    Expanding    %s    Space pause    R replay" % motion


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.43, 0.35, 0.24))
	var font := get_theme_default_font()
	draw_string(font, Vector2(STATIC_X - 90, 250), "Static toxic pool", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.93, 0.91, 0.86))
	draw_string(font, Vector2(EXPAND_X - 110, 250), "Expanding toxic pool", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.93, 0.91, 0.86))


func _lab_problem() -> String:
	if _static_pool.material != null or _expanding.material != null:
		return "the dedicated sheet is still being recoloured"
	if _static_pool.modulate != Color.WHITE or _expanding.modulate != Color.WHITE:
		return "the dedicated sheet is being tinted"
	if _static_pool.sprite_frames != _expanding.sprite_frames:
		return "the pools do not share one frame set"
	var frames := _static_pool.sprite_frames
	if frames.get_frame_count(&"pool") != ToxicPool.FRAME_COUNT or not frames.get_animation_loop(&"pool") or not is_equal_approx(frames.get_animation_speed(&"pool"), ToxicPool.PLAYBACK_FPS):
		return "pool timing changed"
	var first := frames.get_frame_texture(&"pool", 0) as AtlasTexture
	if first == null or first.atlas.resource_path != ToxicPool.SHEET_PATH:
		return "the frames are not the toxic pool sheet"
	var last := frames.get_frame_texture(&"pool", ToxicPool.FRAME_COUNT - 1) as AtlasTexture
	if last == null or last.region.position != Vector2(0, (ToxicPool.FRAME_COUNT - 1) / ToxicPool.COLUMNS * ToxicPool.FRAME_SIZE):
		return "the last frame is not the bottom-left cell"
	if not is_equal_approx(START_RATIO, ToxicPool.START_RATIO) or not is_equal_approx(EXPAND_SECONDS, ToxicPool.EXPAND_SECONDS):
		return "the lab expansion no longer matches the shared toxic pool curve"
	if not is_equal_approx(expansion_ratio(0.0), START_RATIO) or not is_equal_approx(expansion_ratio(EXPAND_SECONDS), 1.0) or not is_equal_approx(expansion_ratio(2.0), 1.0):
		return "the expansion does not start small and finish at full size"
	var midway := expansion_ratio(EXPAND_SECONDS * 0.5)
	var linear_midway := lerpf(START_RATIO, 1.0, 0.5)
	if midway <= linear_midway or midway >= 1.0:
		return "the expansion is linear or already finished at the halfway mark"
	_elapsed = 0.0
	_apply_clock()
	if not is_equal_approx(_expanding.scale.x, _full_scale.x * START_RATIO) or _static_pool.scale != _full_scale:
		return "the pools did not start at their intended sizes"
	if _expanding.position != Vector2(EXPAND_X, POOL_Y) or _static_pool.position != Vector2(STATIC_X, POOL_Y):
		return "a pool left its centre"
	if _expanding.frame != 0 or _static_pool.frame != 0:
		return "the swirl did not start with the expansion"
	_elapsed = 0.4
	_apply_clock()
	var growing := _expanding.scale
	if not is_equal_approx(growing.x / _full_scale.x, expansion_ratio(0.4)) or _expanding.frame != ToxicPool.frame_index(0.4) or _static_pool.frame != _expanding.frame or _static_pool.scale != _full_scale:
		return "the swirl stopped, or the static pool changed size, during the expansion"
	if _expanding.position != Vector2(EXPAND_X, POOL_Y):
		return "the expansion drifted off centre"
	_elapsed = EXPAND_SECONDS
	_apply_clock()
	if _expanding.scale != _full_scale or _expanding.frame != ToxicPool.frame_index(EXPAND_SECONDS):
		return "the pool did not arrive at full size while the swirl kept playing"
	var held_scale := _expanding.scale
	var held_frame := _expanding.frame
	_paused = true
	_process(1.0)
	if _expanding.scale != held_scale or _expanding.frame != held_frame or _static_pool.frame != held_frame:
		return "a pause moved the pool or advanced the swirl"
	return ""
