extends Control
## Standalone Knight scale lab.
##
## Not used by battle, UnitView, or the campaign. Open this scene directly.
## Scale only changes the sprite node. The PNG frames are left as imported.

const IDLE_FPS := 8.0
const WALK_FPS := 9.0
const ATTACK_FPS := 11.0
## The standing pose is the idle clip. The stride is walk_02 through walk_09.
const WALK_LOOP_FIRST := 2
const WALK_LOOP_LAST := 9
const FRAME_ROOT := "res://assets/units/solace_human/knight/animations"
const KNIGHT_X := 640.0
const GROUND_Y := 640.0
## Texture pixels from the sprite centre down to the soles. Measured from the frames.
const FEET_OFFSET := 124.0
const SCALE_PRESETS: Array[float] = [2.0, 1.5, 1.0, 0.75, 0.5]
const SCALE_LABELS: PackedStringArray = ["2×", "1.5×", "1×", "0.75×", "0.5×"]

## x, y, radius, team (0 beside the left, 1 beside the right).
const SOLDIERS: Array[Vector4] = [
	Vector4(90, 500, 13, 0),
	Vector4(150, 560, 16, 0),
	Vector4(220, 520, 14, 0),
	Vector4(80, 620, 15, 0),
	Vector4(160, 650, 18, 0),
	Vector4(250, 610, 16, 0),
	Vector4(330, 660, 20, 0),
	Vector4(950, 640, 16, 1),
	Vector4(1020, 590, 15, 1),
	Vector4(1080, 660, 20, 1),
	Vector4(1150, 610, 17, 1),
	Vector4(1210, 560, 14, 1),
	Vector4(1000, 500, 13, 1),
	Vector4(1120, 520, 16, 1),
	Vector4(470, 688, 12, 0),
	Vector4(600, 690, 13, 0),
	Vector4(740, 686, 12, 1),
	Vector4(860, 692, 14, 1),
]

@onready var _sprite: AnimatedSprite2D = %Knight
@onready var _status: Label = %StatusLabel

var _scale_index := 2


func _ready() -> void:
	var frames := SpriteFrames.new()
	_add_animation(frames, &"idle_intro", _load_range("idle", 1, 3, "solace_knight_idle"), IDLE_FPS, false)
	_add_animation(frames, &"idle", _load_range("idle", 4, 9, "solace_knight_idle"), IDLE_FPS, true)
	_add_animation(frames, &"walk", _load_range("walk", WALK_LOOP_FIRST, WALK_LOOP_LAST), WALK_FPS, true)
	_add_animation(frames, &"attack", _load_sequence("attack", 9), ATTACK_FPS, false)
	_sprite.sprite_frames = frames
	_sprite.centered = true
	_sprite.animation_finished.connect(_on_animation_finished)
	_apply_scale(_scale_index)
	_play(&"idle_intro")
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem(frames)
		if problem.is_empty():
			problem = await _playback_problem()
		if problem.is_empty():
			print("knight lab: idle intro %d, idle %d, walk %d, attack %d, 5 scales, %d soldiers" % [frames.get_frame_count(&"idle_intro"), frames.get_frame_count(&"idle"), frames.get_frame_count(&"walk"), frames.get_frame_count(&"attack"), SOLDIERS.size()])
			get_tree().quit(0)
		else:
			push_error("knight lab: %s" % problem)
			get_tree().quit(1)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_play(&"attack")
		KEY_W:
			_play(&"walk")
		KEY_I:
			_play(&"idle_intro")
		KEY_LEFT:
			_sprite.flip_h = true
			_refresh_status()
		KEY_RIGHT:
			_sprite.flip_h = false
			_refresh_status()
		KEY_1, KEY_KP_1:
			_apply_scale(0)
		KEY_2, KEY_KP_2:
			_apply_scale(1)
		KEY_3, KEY_KP_3:
			_apply_scale(2)
		KEY_4, KEY_KP_4:
			_apply_scale(3)
		KEY_5, KEY_KP_5:
			_apply_scale(4)


func _play(animation_name: StringName) -> void:
	_sprite.play(animation_name)
	_refresh_status()


func _on_animation_finished() -> void:
	if _sprite.animation == &"idle_intro":
		_play(&"idle")
	elif _sprite.animation == &"attack":
		_play(&"idle_intro")


func _apply_scale(index: int) -> void:
	_scale_index = index
	var value := SCALE_PRESETS[index]
	_sprite.scale = Vector2(value, value)
	_sprite.position = Vector2(KNIGHT_X, GROUND_Y - FEET_OFFSET * value)
	queue_redraw()
	_refresh_status()


func _refresh_status() -> void:
	var facing := "left" if _sprite.flip_h else "right"
	_status.text = "Animation: %s    Facing: %s    Scale: %s" % [
		_sprite.animation, facing, SCALE_LABELS[_scale_index]
	]


func _draw() -> void:
	var sky := Color(0.62, 0.64, 0.60)
	var far_ground := Color(0.55, 0.48, 0.36)
	var near_ground := Color(0.43, 0.35, 0.24)
	draw_rect(Rect2(0, 0, 1280, 300), sky)
	draw_rect(Rect2(0, 300, 1280, 180), far_ground)
	draw_rect(Rect2(0, 480, 1280, 240), near_ground)
	var mark := Color(0.62, 0.55, 0.42, 0.45)
	for band_y in [400.0, 480.0, 560.0]:
		draw_rect(Rect2(0, band_y, 1280, 1), mark)
	draw_rect(Rect2(0, GROUND_Y, 1280, 2), Color(0.28, 0.22, 0.15, 0.9))
	var tick := Color(0.28, 0.22, 0.15, 0.35)
	for tick_x in [200.0, 640.0, 1080.0]:
		draw_rect(Rect2(tick_x, 480, 1, 220), tick)
	var friendly := Color(0.33, 0.42, 0.48)
	var enemy := Color(0.52, 0.34, 0.30)
	for soldier in SOLDIERS:
		var radius := soldier.z
		var fill := friendly if soldier.w < 0.5 else enemy
		if radius >= 19.0:
			fill = fill.darkened(0.12)
		var centre := Vector2(soldier.x, soldier.y)
		draw_circle(centre, radius + 2.0, fill.darkened(0.38))
		draw_circle(centre, radius, fill)
	var shadow_scale := SCALE_PRESETS[_scale_index]
	_draw_ellipse(Vector2(KNIGHT_X, GROUND_Y + 2.0), 48.0 * shadow_scale, 11.0 * shadow_scale, Color(0, 0, 0, 0.32))
	draw_rect(Rect2(0, 0, 1280, 122), Color(0.93, 0.91, 0.86, 0.82))
	var font := get_theme_default_font()
	var help_color := Color(0.28, 0.24, 0.18)
	var help := PackedStringArray([
		"Space  attack, then idle",
		"W  walk (loops)     I  idle",
		"Left / Right  face that way",
		"1  2×     2  1.5×     3  1×     4  0.75×     5  0.5×",
	])
	var baseline := 50.0
	for line in help:
		draw_string(font, Vector2(24, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, help_color)
		baseline += 18.0


func _draw_ellipse(centre: Vector2, radius_x: float, radius_y: float, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 24:
		var angle := TAU * float(step) / 24.0
		points.append(centre + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	draw_colored_polygon(points, color)


func _add_animation(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	for texture in textures:
		frames.add_frame(animation_name, texture)


func _load_sequence(folder: String, count: int) -> Array[Texture2D]:
	return _load_range(folder, 1, count)


func _load_range(folder: String, first: int, last: int, prefix: String = "") -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	for index in range(first, last + 1):
		textures.append(_load_frame(folder, index, prefix))
	return textures


func _load_frame(folder: String, index: int, prefix: String = "") -> Texture2D:
	var name := folder if prefix.is_empty() else prefix
	var path := "%s/%s/%s_%02d.png" % [FRAME_ROOT, folder, name, index]
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("knight lab: cannot load %s" % path)
		return PlaceholderTexture2D.new()
	return texture


func _lab_problem(frames: SpriteFrames) -> String:
	var missing := _missing_frames(frames)
	if not missing.is_empty():
		return "missing frames: %s" % ", ".join(missing)
	if SOLDIERS.size() < 10 or SOLDIERS.size() > 20:
		return "soldier count %d" % SOLDIERS.size()
	if SCALE_PRESETS.size() != 5:
		return "expected 5 scale presets"
	_sprite.play(&"walk")
	_sprite.frame = 3
	_sprite.flip_h = true
	for index in SCALE_PRESETS.size():
		_apply_scale(index)
		var value := SCALE_PRESETS[index]
		if not is_equal_approx(_sprite.scale.x, value) or not is_equal_approx(_sprite.scale.y, value):
			return "scale %s was not applied" % SCALE_LABELS[index]
		if _sprite.animation != &"walk" or _sprite.frame != 3 or not _sprite.flip_h:
			return "scale %s interrupted playback" % SCALE_LABELS[index]
		var half := 128.0 * value
		var centre := _sprite.position
		var rect := Rect2(centre.x - half, centre.y - half, half * 2.0, half * 2.0)
		if rect.position.x < 8.0 or rect.position.y < 8.0 or rect.end.x > 1272.0 or rect.end.y > 712.0:
			return "sprite leaves the view at %s" % SCALE_LABELS[index]
		var feet_y := centre.y + FEET_OFFSET * value
		if not is_equal_approx(feet_y, GROUND_Y):
			return "feet leave the ground line at %s" % SCALE_LABELS[index]
		if not is_equal_approx(centre.x, KNIGHT_X):
			return "knight left centre at %s" % SCALE_LABELS[index]
	for soldier in SOLDIERS:
		var radius := soldier.z
		if soldier.x - radius < 8.0 or soldier.x + radius > 1272.0:
			return "soldier off the sides"
		if soldier.y - radius < 130.0 or soldier.y + radius > 712.0:
			return "soldier off the top or bottom"
	if not frames.get_animation_loop(&"walk"):
		return "walk should loop"
	if frames.get_animation_loop(&"idle_intro") or not frames.get_animation_loop(&"idle") or frames.get_animation_loop(&"attack"):
		return "idle intro should play once, then the held shield should loop"
	_sprite.play(&"idle_intro")
	_sprite.frame = 1
	if _sprite.animation != &"idle_intro" or _sprite.frame != 1:
		return "idle intro did not hold its frame"
	_sprite.emit_signal("animation_finished")
	if _sprite.animation != &"idle" or _sprite.frame != 0:
		return "idle intro did not continue into the held shield"
	return ""


func _playback_problem() -> String:
	_sprite.flip_h = false
	_play(&"attack")
	await get_tree().create_timer(1.5).timeout
	if _sprite.animation != &"idle" and _sprite.animation != &"idle_intro":
		return "attack did not return to idle"
	_play(&"walk")
	_apply_scale(0)
	await get_tree().create_timer(0.4).timeout
	if _sprite.animation != &"walk" or not _sprite.is_playing():
		return "walk stopped after a scale change"
	_sprite.flip_h = true
	_apply_scale(4)
	if not _sprite.flip_h or _sprite.animation != &"walk":
		return "flip or walk was lost at the smallest scale"
	return ""


func _missing_frames(frames: SpriteFrames) -> PackedStringArray:
	var missing: PackedStringArray = []
	if frames.get_frame_count(&"idle_intro") != 3 or frames.get_frame_count(&"idle") != 6:
		missing.append("idle")
	if frames.get_frame_count(&"walk") != WALK_LOOP_LAST - WALK_LOOP_FIRST + 1:
		missing.append("walk")
	if frames.get_frame_count(&"attack") != 9:
		missing.append("attack")
	for folder in ["walk", "attack"]:
		for index in 9:
			var path := "%s/%s/%s_%02d.png" % [FRAME_ROOT, folder, folder, index + 1]
			var texture := load(path) as Texture2D
			if texture == null or texture.get_width() != 256 or texture.get_height() != 256:
				missing.append(path)
	return missing
