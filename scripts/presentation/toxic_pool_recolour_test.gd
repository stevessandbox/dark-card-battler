extends Control
## Retired experiment. Recolours the Chieftain's blood-pool sheet with the
## palette shader. This is not the toxic pool. The pool that should be reused
## is assets/animation/toxic_pool/toxic_pool.png, shown by toxic_pool_test.
##
## Nothing here writes the blood texture, the shader file, or Blood Rain.
## M switches between the palette shader and a flat green multiply so the two
## treatments can be compared. The multiply cannot turn pure red into sludge.

const POOL_X := 640.0
const POOL_Y := 430.0
const MODULATE_TINT := Color(0.25, 1.0, 0.2, 0.5)

@onready var _status: Label = %StatusLabel

var _pool: AnimatedSprite2D
var _shader: ShaderMaterial
var _use_shader := true
var _elapsed := 0.0


func _ready() -> void:
	var frames := BloodRainView.pool_frames()
	var span := BattlefieldProjection.new().project_radius(BloodRainView.VISUAL_RADIUS)
	var scale := Vector2(span.x, span.y) / BloodRainView.POOL_REACH * BloodRainView.FIT_SCALE
	_shader = ShaderMaterial.new()
	_shader.shader = load("res://scripts/presentation/toxic_pool.gdshader")
	_pool = AnimatedSprite2D.new()
	_pool.centered = true
	_pool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pool.sprite_frames = frames
	_pool.animation = &"pool"
	_pool.position = Vector2(POOL_X, POOL_Y)
	_pool.scale = scale
	_pool.stop()
	add_child(_pool)
	_show_shader()
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			print("toxic recolour lab: retired blood-sheet experiment, palette shader kept")
			get_tree().quit(0)
		else:
			push_error("toxic recolour lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	_elapsed += delta
	_pool.frame = BloodRainView.frame_index(_elapsed, BloodRainView.PLAYBACK_FPS)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_M:
		_use_shader = not _use_shader
		if _use_shader:
			_show_shader()
		else:
			_pool.material = null
			_pool.modulate = MODULATE_TINT
		_refresh_status()


func _show_shader() -> void:
	_pool.material = _shader
	_pool.self_modulate = Color.WHITE
	_pool.modulate = Color(1.0, 1.0, 1.0, BloodRainView.OPACITY)


func _refresh_status() -> void:
	var treatment := "palette shader" if _use_shader else "green modulate"
	_status.text = "Retired recolour experiment    blood sheet    %s    M treatment" % treatment


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.43, 0.35, 0.24))
	var font := get_theme_default_font()
	draw_string(font, Vector2(POOL_X - 280, 250), "Retired experiment: blood sheet, not the toxic pool", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.93, 0.91, 0.86))


func _lab_problem() -> String:
	if not _pool.material is ShaderMaterial:
		return "the palette shader is not on the recolour sprite"
	if _pool.modulate != Color(1.0, 1.0, 1.0, BloodRainView.OPACITY):
		return "recolour opacity drifted"
	var frames := _pool.sprite_frames
	if frames.get_frame_count(&"pool") != BloodRainView.FRAME_COUNT or not frames.get_animation_loop(&"pool"):
		return "the recolour sheet timing changed"
	var first := frames.get_frame_texture(&"pool", 0) as AtlasTexture
	if first == null or first.atlas.resource_path != BloodRainView.POOL_PATH:
		return "the recolour experiment left the blood sheet"
	if first.atlas.resource_path == ToxicPool.SHEET_PATH:
		return "the recolour experiment is using the toxic pool sheet"
	if ToxicPool.SHEET_PATH == BloodRainView.POOL_PATH:
		return "the toxic pool sheet aliases the blood pool"
	return ""
