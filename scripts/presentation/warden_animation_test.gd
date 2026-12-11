extends Control
## Standalone viewer for the new Warden source sheets.
##
## Not used by battle, UnitView, or the live Warden presentation. Open this
## scene directly. Every frame is a cell of a source sheet. Nothing here is
## cropped, and the sheets themselves are not edited.

const SOURCE := "res://assets/units/solace_human/warden/source"
const CELL := 256
const ANCHOR_X := 640.0
const GROUND_Y := 600.0
## Texture pixels from the cell centre down to the standing soles.
const FEET_OFFSET := 124.0
const SPEEDS: Array[float] = [0.25, 0.5, 1.0, 2.0]
const SCALES: Array[float] = [0.62, 1.0, 1.5, 2.0]
const SCALE_LABELS: PackedStringArray = ["battle 0.62", "1×", "1.5×", "2×"]

const IDLE_FPS := 8.0
const TROT_FPS := 12.0
const ATTACK_FPS := 12.0
const HIT_FPS := 12.0
const DEATH_FPS := 10.0
const CHARGE_FPS := 12.0

@onready var _sprite: AnimatedSprite2D = %Warden
@onready var _status: Label = %StatusLabel

var _frames := SpriteFrames.new()
var _speed_index := 2
var _scale_index := 2
var _playing := true
var _held := false
var _accum := 0.0
var _mode := &"idle"
var _cycle := false
var _impact_queued := false


func _ready() -> void:
	_build_frames()
	_sprite.sprite_frames = _frames
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.speed_scale = 0.0
	_apply_scale(_scale_index)
	_select(&"idle")
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			print("warden animation lab: idle 17, trot 25, attack 25, charge 29, hit 25, death 25")
			get_tree().quit(0)
		else:
			push_error("warden animation lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if _playing and not _held:
		var rate := _clip_fps() * SPEEDS[_speed_index]
		_accum += delta
		var step := 1.0 / rate
		while _accum >= step and _playing and not _held:
			_accum -= step
			_advance()
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_I:
			_select(&"idle")
		KEY_T:
			_select(&"trot")
		KEY_A:
			_select(&"attack")
		KEY_H:
			_select(&"hit")
		KEY_D:
			_select(&"death")
		KEY_1, KEY_KP_1:
			_select(&"charge_prep")
		KEY_2, KEY_KP_2:
			_select(&"charge_gallop")
		KEY_3, KEY_KP_3:
			_select(&"charge_impact")
		KEY_4, KEY_KP_4:
			_select(&"charge_full")
		KEY_5, KEY_KP_5:
			_select(&"charge_cycle")
		KEY_SPACE:
			_toggle_playback()
		KEY_R:
			_restart()
		KEY_LEFT:
			_step(-1)
		KEY_RIGHT:
			_step(1)
		KEY_G:
			_request_impact()
		KEY_F:
			_sprite.flip_h = not _sprite.flip_h
		KEY_MINUS, KEY_COMMA:
			_speed_index = maxi(_speed_index - 1, 0)
		KEY_EQUAL, KEY_PERIOD:
			_speed_index = mini(_speed_index + 1, SPEEDS.size() - 1)
		KEY_7, KEY_KP_7:
			_apply_scale(0)
		KEY_8, KEY_KP_8:
			_apply_scale(1)
		KEY_9, KEY_KP_9:
			_apply_scale(2)
		KEY_0, KEY_KP_0:
			_apply_scale(3)
	_refresh_status()


func _select(mode: StringName) -> void:
	_mode = mode
	_cycle = mode == &"charge_cycle"
	_impact_queued = false
	_restart()


func _restart() -> void:
	_held = false
	_accum = 0.0
	_playing = true
	if _cycle:
		_impact_queued = false
		_show(&"charge_prep", 0)
	else:
		_show(_mode, 0)


func _toggle_playback() -> void:
	if _held:
		_restart()
		return
	_playing = not _playing
	if _playing:
		_accum = 0.0


func _step(direction: int) -> void:
	_playing = false
	_accum = 0.0
	var count := _frame_count()
	if count <= 0:
		return
	var next := _sprite.frame + direction
	if _loops():
		_sprite.frame = posmod(next, count)
		_held = false
	elif next < 0:
		_sprite.frame = 0
		_held = false
	elif next >= count:
		_sprite.frame = count - 1
		_held = true
	else:
		_sprite.frame = next
		_held = false


func _request_impact() -> void:
	if not _cycle:
		return
	if _sprite.animation == &"charge_gallop":
		_begin_impact()
	elif _sprite.animation == &"charge_prep":
		_impact_queued = true


func _advance() -> void:
	var count := _frame_count()
	if count <= 0:
		_playing = false
		return
	if _sprite.frame + 1 < count:
		_sprite.frame += 1
		return
	if _loops():
		_sprite.frame = 0
		return
	_held = true
	_playing = false
	if _cycle and _sprite.animation == &"charge_prep":
		if _impact_queued:
			_begin_impact()
		else:
			_held = false
			_playing = true
			_accum = 0.0
			_show(&"charge_gallop", 0)


func _begin_impact() -> void:
	_impact_queued = false
	_held = false
	_playing = true
	_accum = 0.0
	_show(&"charge_impact", 0)


func _show(animation_name: StringName, frame_index: int) -> void:
	_sprite.play(animation_name)
	_sprite.pause()
	_sprite.speed_scale = 0.0
	_sprite.frame = frame_index
	_sprite.frame_progress = 0.0


func _apply_scale(index: int) -> void:
	_scale_index = index
	var value := SCALES[index]
	_sprite.scale = Vector2(value, value)
	_sprite.position = Vector2(ANCHOR_X, GROUND_Y - FEET_OFFSET * value)
	queue_redraw()


func _frame_count() -> int:
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(_sprite.animation):
		return 0
	return _sprite.sprite_frames.get_frame_count(_sprite.animation)


func _loops() -> bool:
	return _sprite.sprite_frames.get_animation_loop(_sprite.animation)


func _clip_fps() -> float:
	return _sprite.sprite_frames.get_animation_speed(_sprite.animation)


func _sheet_frame() -> int:
	return _sheet_origin(_sprite.animation) + _sprite.frame


func _sheet_total() -> int:
	match _sprite.animation:
		&"idle":
			return 17
		&"trot", &"attack", &"hit", &"death":
			return 25
		_:
			return 29


func _sheet_origin(animation_name: StringName) -> int:
	match animation_name:
		&"charge_gallop":
			return 7
		&"charge_impact":
			return 18
		_:
			return 1


func _mode_label() -> String:
	if _cycle:
		var phase := "Preparation"
		if _sprite.animation == &"charge_gallop":
			phase = "Gallop"
		elif _sprite.animation == &"charge_impact":
			phase = "Impact"
		var queued := ""
		if _impact_queued:
			queued = "    impact queued"
		return "Charge cycle · %s%s" % [phase, queued]
	match _sprite.animation:
		&"idle":
			return "Idle"
		&"trot":
			return "Trot"
		&"attack":
			return "Attack"
		&"hit":
			return "Hit"
		&"death":
			return "Death"
		&"charge_prep":
			return "Charge · Preparation"
		&"charge_gallop":
			return "Charge · Gallop"
		&"charge_impact":
			return "Charge · Impact and recovery"
		&"charge_full":
			return "Charge · Full sequence"
		_:
			return String(_sprite.animation)


func _playback_label() -> String:
	if _held:
		return "held"
	if _playing:
		return "playing" if _loops() else "playing once"
	return "paused"


func _refresh_status() -> void:
	var facing := "left" if _sprite.flip_h else "right"
	_status.text = "%s    frame %d / %d    %.0f fps × %s    %s    %s    facing %s" % [
		_mode_label(),
		_sheet_frame(),
		_sheet_total(),
		_clip_fps(),
		_speed_text(),
		_playback_label(),
		SCALE_LABELS[_scale_index],
		facing,
	]


func _speed_text() -> String:
	var value := SPEEDS[_speed_index]
	if is_equal_approx(value, 0.25):
		return "0.25"
	if is_equal_approx(value, 0.5):
		return "0.5"
	if is_equal_approx(value, 1.0):
		return "1"
	return "2"


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.11, 0.12, 0.11))
	var value := SCALES[_scale_index]
	var half := float(CELL) * 0.5 * value
	var centre := _sprite.position
	var cell := Rect2(centre.x - half, centre.y - half, half * 2.0, half * 2.0)
	draw_rect(cell, Color(1, 1, 1, 0.16), false, 1.0)
	draw_line(Vector2(centre.x, cell.position.y), Vector2(centre.x, cell.end.y), Color(1, 1, 1, 0.12))
	draw_line(Vector2(0, GROUND_Y), Vector2(1280, GROUND_Y), Color(0.86, 0.78, 0.42), 2.0)
	var font := get_theme_default_font()
	var help_color := Color(0.78, 0.76, 0.70)
	var help := PackedStringArray([
		"I idle    T trot    A attack    H hit    D death",
		"1 preparation 1–6    2 gallop 7–17    3 impact 18–29    4 full 1–29    5 cycle",
		"Space play / pause    R restart    Left / Right step    G start impact during a cycle    F flip",
		"- / = speed    7 battle scale    8 1×    9 1.5×    0 2×",
	])
	var baseline := 640.0
	for line in help:
		draw_string(font, Vector2(24, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, help_color)
		baseline += 18.0


func _build_frames() -> void:
	var idle := _load_sheet("warden_idle_original.png", 5, 1, 17)
	var trot := _load_sheet("warden_trot_original.png", 5, 1, 25)
	var attack := _load_sheet("warden_attack_original.png", 5, 1, 25)
	var charge := _load_sheet("warden_charge_original.png", 6, 1, 29)
	var hit := _load_sheet("warden_hit_original.png", 5, 1, 25)
	var death := _load_sheet("warden_death_original.png", 5, 1, 25)
	_add(&"idle", idle, IDLE_FPS, true)
	_add(&"trot", trot, TROT_FPS, true)
	_add(&"attack", attack, ATTACK_FPS, false)
	_add(&"hit", hit, HIT_FPS, false)
	_add(&"death", death, DEATH_FPS, false)
	_add(&"charge_prep", _slice(charge, 0, 5), CHARGE_FPS, false)
	_add(&"charge_gallop", _slice(charge, 6, 16), CHARGE_FPS, true)
	_add(&"charge_impact", _slice(charge, 17, 28), CHARGE_FPS, false)
	_add(&"charge_full", charge, CHARGE_FPS, false)


func _add(animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool) -> void:
	_frames.add_animation(animation_name)
	_frames.set_animation_speed(animation_name, fps)
	_frames.set_animation_loop(animation_name, looping)
	for texture in textures:
		_frames.add_frame(animation_name, texture)


func _slice(textures: Array[Texture2D], first: int, last: int) -> Array[Texture2D]:
	var chosen: Array[Texture2D] = []
	for index in range(first, last + 1):
		chosen.append(textures[index])
	return chosen


func _load_sheet(file_name: String, columns: int, first: int, last: int) -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	var sheet := load("%s/%s" % [SOURCE, file_name]) as Texture2D
	if sheet == null:
		push_error("warden animation lab: cannot load %s" % file_name)
		return textures
	for number in range(first, last + 1):
		var cell := number - 1
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2((cell % columns) * CELL, int(cell / float(columns)) * CELL, CELL, CELL)
		textures.append(region)
	return textures


func _lab_problem() -> String:
	if _frames.get_frame_count(&"idle") != 17 or not _frames.get_animation_loop(&"idle"):
		return "idle is not 17 looping frames"
	if _frames.get_frame_count(&"trot") != 25 or not _frames.get_animation_loop(&"trot"):
		return "trot is not 25 looping frames"
	if _frames.get_frame_count(&"attack") != 25 or _frames.get_animation_loop(&"attack"):
		return "attack is not 25 held frames"
	if _frames.get_frame_count(&"hit") != 25 or _frames.get_animation_loop(&"hit"):
		return "hit is not 25 held frames"
	if _frames.get_frame_count(&"death") != 25 or _frames.get_animation_loop(&"death"):
		return "death is not 25 held frames"
	if _frames.get_frame_count(&"charge_prep") != 6 or _frames.get_animation_loop(&"charge_prep"):
		return "charge preparation is not frames 1–6 once"
	if _frames.get_frame_count(&"charge_gallop") != 11 or not _frames.get_animation_loop(&"charge_gallop"):
		return "charge gallop is not frames 7–17 looping"
	if _frames.get_frame_count(&"charge_impact") != 12 or _frames.get_animation_loop(&"charge_impact"):
		return "charge impact is not frames 18–29 once"
	if _frames.get_frame_count(&"charge_full") != 29 or _frames.get_animation_loop(&"charge_full"):
		return "charge sequence is not frames 1–29 once"
	var prep := _frames.get_frame_texture(&"charge_prep", 0) as AtlasTexture
	var sixth := _frames.get_frame_texture(&"charge_prep", 5) as AtlasTexture
	var gallop := _frames.get_frame_texture(&"charge_gallop", 0) as AtlasTexture
	var impact := _frames.get_frame_texture(&"charge_impact", 0) as AtlasTexture
	var last := _frames.get_frame_texture(&"charge_full", 28) as AtlasTexture
	if prep == null or prep.region != Rect2(0, 0, CELL, CELL):
		return "charge frame 1 is not the first cell"
	if sixth == null or sixth.region != Rect2(1280, 0, CELL, CELL):
		return "charge frame 6 is not the sixth cell"
	if gallop == null or gallop.region != Rect2(0, 256, CELL, CELL):
		return "charge frame 7 is not the first cell of the second row"
	if impact == null or impact.region != Rect2(1280, 512, CELL, CELL):
		return "charge frame 18 is not the impact cell"
	if last == null or last.region != Rect2(1024, 1024, CELL, CELL):
		return "charge frame 29 is not the last populated cell"
	if not str(prep.atlas.resource_path).ends_with("warden_charge_original.png"):
		return "charge frames are not the source sheet"
	var idle := _frames.get_frame_texture(&"idle", 0) as AtlasTexture
	if idle == null or not str(idle.atlas.resource_path).ends_with("warden_idle_original.png"):
		return "idle frames are not the source sheet"
	if not is_equal_approx(_sprite.position.y + FEET_OFFSET * _sprite.scale.y, GROUND_Y):
		return "the standing soles leave the ground line"
	return ""
