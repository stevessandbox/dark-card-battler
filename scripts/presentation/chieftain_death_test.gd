extends Control
## Goblin Chieftain death lab.
##
## Not used by battle or the campaign. Open this scene directly.
## The Chieftain is a real unit view, so the death clip, the hold, and the
## opacity are the same ones the battlefield uses. Nothing here is killed
## through combat.

const STAND := Vector2(593.0, 583.0)
const ZOOM_BATTLE := 1.0
const ZOOM_CLOSE := 2.0

@onready var _status: Label = %StatusLabel

var _view: UnitView
var _unit: BattleUnit
var _zoom := ZOOM_BATTLE


func _ready() -> void:
	_spawn()
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			problem = await _playback_problem()
		if problem.is_empty():
			print("chieftain death lab: 25 frames at 12 fps, corpse held")
			get_tree().quit(0)
		else:
			push_error("chieftain death lab: %s" % problem)
			get_tree().quit(1)


func _process(_delta: float) -> void:
	if _view != null:
		_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_K, KEY_SPACE:
			begin_death()
		KEY_R:
			_restart()
		KEY_LEFT:
			_face(Vector2.LEFT)
		KEY_RIGHT:
			_face(Vector2.RIGHT)
		KEY_1, KEY_KP_1:
			set_view_zoom(ZOOM_BATTLE)
		KEY_2, KEY_KP_2:
			set_view_zoom(ZOOM_CLOSE)


func begin_death() -> void:
	if _view != null:
		_view.play_death()


func death_frame() -> int:
	var sprite := _sprite()
	if sprite == null or sprite.animation != &"death":
		return -1
	return sprite.frame


func corpse_alpha() -> float:
	var sprite := _sprite()
	if sprite == null:
		return 0.0
	return sprite.modulate.a


func corpse_visible() -> bool:
	return _view != null and _view.visible


func set_view_zoom(value: float) -> void:
	_zoom = value
	if _view != null:
		_view.scale = Vector2(_zoom, _zoom)


func _spawn() -> void:
	var sim := BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var data: UnitData = load("res://data/units/chieftain.tres")
	var strike: AbilityData = load("res://data/abilities/strike.tres")
	_unit = sim.add_unit(data, strike, BattleUnit.Team.FRIENDLY, STAND)
	_unit.facing = Vector2.RIGHT
	_view = UnitView.new()
	_view.name = "Chieftain"
	add_child(_view)
	_view.setup(_unit)
	_view.scale = Vector2(_zoom, _zoom)


func _restart() -> void:
	if _view != null:
		remove_child(_view)
		_view.queue_free()
		_view = null
	_unit = null
	_spawn()


func _face(facing: Vector2) -> void:
	var sprite := _sprite()
	if sprite == null or _unit == null:
		return
	_unit.facing = facing
	sprite.sync(_unit, 0.0)


func _sprite() -> UnitBattleSprite:
	if _view == null:
		return null
	return _view.get_node_or_null("UnitSprite") as UnitBattleSprite


func _refresh_status() -> void:
	var sprite := _sprite()
	if sprite == null or _status == null:
		return
	var facing := "right"
	if _unit != null and _unit.facing.x < 0.0:
		facing = "left"
	var frame_text := sprite.animation
	if sprite.animation == &"death":
		var death_count := sprite.sprite_frames.get_frame_count(&"death") if sprite.sprite_frames != null else 0
		frame_text = "death %d / %d" % [sprite.frame + 1, death_count]
	var zoom_text := "battle size"
	if _zoom > 1.5:
		zoom_text = "closer"
	_status.text = "Goblin Chieftain    %s    Facing: %s    Alpha: %.2f    %s" % [
		frame_text, facing, sprite.modulate.a, zoom_text
	]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 300), Color(0.62, 0.64, 0.60))
	draw_rect(Rect2(0, 300, 1280, 180), Color(0.55, 0.48, 0.36))
	draw_rect(Rect2(0, 480, 1280, 240), Color(0.43, 0.35, 0.24))
	draw_rect(Rect2(0, 560, 1280, 2), Color(0.28, 0.22, 0.15, 0.9))
	draw_rect(Rect2(0, 0, 1280, 78), Color(0.93, 0.91, 0.86, 0.82))
	var font := get_theme_default_font()
	var help := "K or Space  play death     R  restart     Left / Right  face     1  battle size     2  closer"
	draw_string(font, Vector2(24, 68), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.28, 0.24, 0.18))


func _lab_problem() -> String:
	var sprite := _sprite()
	if sprite == null or sprite.sprite_frames == null or sprite.presentation == null:
		return "the Chieftain sprite did not load"
	if sprite.sprite_frames.get_frame_count(&"death") != 25:
		return "death is not 25 frames"
	if not is_equal_approx(sprite.sprite_frames.get_animation_speed(&"death"), 12.0):
		return "death is not 12 fps"
	if sprite.sprite_frames.get_animation_loop(&"death"):
		return "death loops"
	if not sprite.presentation.death_holds_frame:
		return "death does not hold the corpse"
	if not is_equal_approx(sprite.presentation.visual_scale, 0.5):
		return "presentation scale is not the battle scale"
	var first := sprite.sprite_frames.get_frame_texture(&"death", 0)
	var last := sprite.sprite_frames.get_frame_texture(&"death", 24)
	if first == null or last == null:
		return "death frames are missing"
	if not first.resource_path.ends_with("goblin_chieftain_death_01.png"):
		return "death does not start on frame 1"
	if not last.resource_path.ends_with("goblin_chieftain_death_25.png"):
		return "death does not end on frame 25"
	return ""


func _playback_problem() -> String:
	var sprite := _sprite()
	begin_death()
	if sprite.animation != &"death" or sprite.frame != 0:
		return "death did not start on the first frame"
	# The clip is 25 frames at 12 fps, about 2.08s. The shared fade is 0.7s.
	# Waiting past both shows that the corpse is still the last frame.
	await get_tree().create_timer(2.4).timeout
	if not corpse_visible():
		return "the corpse was hidden"
	if sprite.animation != &"death" or sprite.frame != 24:
		return "death did not hold frame 25"
	if not is_equal_approx(sprite.modulate.a, 1.0):
		return "the corpse faded"
	if not is_equal_approx(sprite.scale.x, 0.5):
		return "the body scale changed during death"
	await get_tree().create_timer(0.4).timeout
	if not corpse_visible() or sprite.animation != &"death" or sprite.frame != 24:
		return "the corpse left frame 25"
	if not is_equal_approx(sprite.modulate.a, 1.0):
		return "the corpse faded after the clip"
	_restart()
	await get_tree().process_frame
	sprite = _sprite()
	if sprite == null or sprite.animation != &"idle":
		return "restart did not return to idle"
	if not is_equal_approx(sprite.modulate.a, 1.0):
		return "restart left the body faded"
	return ""
