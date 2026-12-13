extends Control
## Scumbucket walk observation. Plays the production walk_cycle frames.
##
## Not used by battle, UnitView, or the campaign. Open this scene directly.
## The production frames and scumbucket.tres are only read, never written.
##
## Poses, measured from the soles against texture row 247:
##   1–4    planted anticipation
##   5–11   airborne (peak on frame 8)
##   12     landing, soles still 3px above the ground line
##   13–17  planted recovery (16 and 17 settle on the same pose as frame 1)

const CYCLE_ROOT := "res://assets/units/goblin/scumbucket/animations/walk_cycle"
const BACKUP_FRAME := "res://assets/units/goblin/scumbucket/animations/walk_13_backup/scumbucket_walk_01.png"
const FRAME_COUNT := 17
const WALK_FPS := 11.0
## 0-based indices of the airborne window. Display frames 5 through 11.
const AIR_FIRST := 4
const AIR_LAST := 10
## Extra hold on the settled plant after frame 17, before the next anticipation.
const GROUNDED_RECOVERY_SECONDS := 0.12
const GROUND_Y := 580.0
const LEFT_LIMIT := 160.0
const RIGHT_LIMIT := 1120.0

@onready var _status: Label = %StatusLabel
@onready var _walker: Node2D = %Walker
@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _shadow: Polygon2D = %Shadow

var _presentation: UnitPresentation
var _move_speed := 70.0
var _direction := 1.0
var _marching := true
var _elapsed := 0.0


func _ready() -> void:
	_presentation = load("res://data/presentation/scumbucket.tres") as UnitPresentation
	var unit := load("res://data/units/scumbucket.tres") as UnitData
	if unit != null:
		_move_speed = unit.move_speed
	var frames := _build_frames()
	_sprite.sprite_frames = frames
	_sprite.centered = true
	_sprite.play(&"walk")
	_apply_presentation()
	_walker.position = Vector2(360.0, GROUND_Y)
	_face(false)
	_apply_frame()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem(frames)
		if problem.is_empty():
			print("scumbucket walk lab: 17 frames, 11 fps, air 5-11, cycle %.1f px, hold %.2fs" % [_cycle_distance(), GROUNDED_RECOVERY_SECONDS])
			get_tree().quit(0)
		else:
			push_error("scumbucket walk lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if _marching:
		_advance_hop(delta)
	else:
		_sprite.pause()
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_marching = not _marching
			if not _marching:
				_sprite.pause()
		KEY_LEFT:
			_direction = -1.0
			_face(true)
			_marching = true
		KEY_RIGHT:
			_direction = 1.0
			_face(false)
			_marching = true


func _face(flip: bool) -> void:
	_sprite.flip_h = flip
	var offset := _presentation.shadow_offset
	if flip:
		offset.x = -offset.x
	_shadow.position = offset * _presentation.visual_scale


func _apply_presentation() -> void:
	var scale_value := _presentation.visual_scale
	_sprite.scale = Vector2(scale_value, scale_value)
	_sprite.position = Vector2(0.0, -_presentation.ground_offset * scale_value)
	_shadow.polygon = _ellipse(_presentation.shadow_width * 0.5, _presentation.shadow_height * 0.5)
	_shadow.color = _presentation.shadow_color
	_shadow.scale = Vector2(scale_value, scale_value)
	_face(_sprite.flip_h)


func _cycle_seconds() -> float:
	return float(FRAME_COUNT) / WALK_FPS + GROUNDED_RECOVERY_SECONDS


func _air_seconds() -> float:
	return float(AIR_LAST - AIR_FIRST + 1) / WALK_FPS


func _cycle_distance() -> float:
	return _move_speed * _cycle_seconds()


func _air_speed() -> float:
	return _cycle_distance() / _air_seconds()


func _advance_hop(delta: float) -> void:
	if not _marching or delta <= 0.0:
		_apply_frame()
		return
	var left := delta
	var guard := 0
	while left > 0.0000001 and guard < 8:
		guard += 1
		var end := _phase_end()
		var span := end - _elapsed
		if span <= 0.0000001:
			_elapsed = 0.0
			continue
		var step := minf(left, span)
		if _in_air():
			_move_forward(_air_speed() * step)
		if step >= span - 0.0000001:
			_elapsed = end
		else:
			_elapsed += step
		left -= step
		if _elapsed >= _cycle_seconds() - 0.0000001:
			_elapsed = 0.0
	_apply_frame()


func _in_air() -> bool:
	var air_start := float(AIR_FIRST) / WALK_FPS
	var air_end := float(AIR_LAST + 1) / WALK_FPS
	return _elapsed >= air_start and _elapsed < air_end


func _phase_end() -> float:
	var air_start := float(AIR_FIRST) / WALK_FPS
	var air_end := float(AIR_LAST + 1) / WALK_FPS
	var anim_end := float(FRAME_COUNT) / WALK_FPS
	if _elapsed < air_start:
		return air_start
	if _elapsed < air_end:
		return air_end
	if _elapsed < anim_end:
		return anim_end
	return _cycle_seconds()


func _move_forward(distance: float) -> void:
	if distance <= 0.0:
		return
	var destination := RIGHT_LIMIT if _direction > 0.0 else LEFT_LIMIT
	var next := _walker.position.x + _direction * distance
	var crossed := next >= destination if _direction > 0.0 else next <= destination
	if crossed:
		_walker.position.x = destination
		_direction = -_direction
		_face(_direction < 0.0)
		return
	_walker.position.x = next


func _apply_frame() -> void:
	var anim_end := float(FRAME_COUNT) / WALK_FPS
	var frame := FRAME_COUNT - 1
	if _elapsed < anim_end:
		frame = mini(int(_elapsed * WALK_FPS + 0.0001), FRAME_COUNT - 1)
	_sprite.frame = frame
	_sprite.pause()


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.add_animation(&"walk")
	frames.set_animation_speed(&"walk", WALK_FPS)
	frames.set_animation_loop(&"walk", true)
	for index in FRAME_COUNT:
		var texture := load("%s/scumbucket_walk_%02d.png" % [CYCLE_ROOT, index + 1]) as Texture2D
		if texture == null:
			push_error("scumbucket walk lab: missing production frame %d" % (index + 1))
			return frames
		frames.add_frame(&"walk", texture)
	return frames


func _phase_label() -> String:
	if not _marching:
		return "paused"
	if _in_air():
		return "airborne"
	var anim_end := float(FRAME_COUNT) / WALK_FPS
	if _elapsed >= anim_end:
		return "recovery"
	if _sprite.frame >= AIR_LAST + 1:
		return "landing"
	return "grounded"


func _refresh_status() -> void:
	var facing := "left" if _sprite.flip_h else "right"
	_status.text = "Walk test    frame %d/%d    %.0f fps    %s    facing %s" % [_sprite.frame + 1, FRAME_COUNT, WALK_FPS, _phase_label(), facing]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 300), Color(0.62, 0.64, 0.60))
	draw_rect(Rect2(0, 300, 1280, 180), Color(0.55, 0.48, 0.36))
	draw_rect(Rect2(0, 480, 1280, 240), Color(0.43, 0.35, 0.24))
	draw_rect(Rect2(0, GROUND_Y, 1280, 2), Color(0.28, 0.22, 0.15, 0.9))
	draw_rect(Rect2(0, 0, 1280, 96), Color(0.93, 0.91, 0.86, 0.88))
	var font := get_theme_default_font()
	var help_color := Color(0.28, 0.24, 0.18)
	var help := PackedStringArray([
		"Production walk cycle. The old 13-frame walk is in walk_13_backup.",
		"Space  pause animation and movement     Left / Right  walk that way",
	])
	var baseline := 58.0
	for line in help:
		draw_string(font, Vector2(24, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, help_color)
		baseline += 18.0


func _lab_problem(frames: SpriteFrames) -> String:
	if _presentation == null:
		return "production presentation did not load"
	if frames.get_frame_count(&"walk") != FRAME_COUNT:
		return "expected %d walk frames" % FRAME_COUNT
	if not is_equal_approx(frames.get_animation_speed(&"walk"), WALK_FPS) or not frames.get_animation_loop(&"walk"):
		return "walk should loop at 11 fps"
	var walk := _presentation.clip(&"walk")
	if walk == null or walk.first_frame != 1 or walk.last_frame != 17 or not is_equal_approx(walk.fps, 11.0) or walk.folder != "walk_cycle":
		return "production walk clip is not the 17-frame cycle"
	if not ResourceLoader.exists(BACKUP_FRAME):
		return "the original walk frames were removed"
	if not is_equal_approx(_presentation.visual_scale, 0.44 * 0.9) or not is_equal_approx(_presentation.ground_offset, 119.0):
		return "production scale or ground offset was changed"
	if not is_equal_approx(_presentation.shadow_width, 58.0) or not is_equal_approx(_presentation.shadow_height, 20.0):
		return "production shadow size was changed"
	if not is_equal_approx(_presentation.shadow_offset.x, -24.0) or not is_equal_approx(_presentation.shadow_offset.y, 2.0):
		return "production shadow offset was changed"
	if not is_equal_approx(_presentation.shadow_color.a, 0.4):
		return "production shadow alpha was changed"
	if not is_equal_approx(_move_speed, 70.0):
		return "movement speed is not 70"
	if not is_equal_approx(_sprite.scale.x, 0.44 * 0.9) or not is_equal_approx(_sprite.position.y, -119.0 * 0.44 * 0.9):
		return "sprite is not planted at the production scale"
	if not is_equal_approx(_shadow.position.x, -24.0 * 0.44 * 0.9) or not is_equal_approx(_shadow.position.y, 2.0 * 0.44 * 0.9):
		return "shadow is not at the production offset"
	if not is_equal_approx(_shadow.color.a, 0.4) or _shadow.polygon.size() != 16:
		return "shadow ellipse was not built"
	for index in FRAME_COUNT:
		var texture := frames.get_frame_texture(&"walk", index)
		var expected := "walk_cycle/scumbucket_walk_%02d.png" % (index + 1)
		if texture == null or not texture.resource_path.ends_with(expected):
			return "frame %d is not the production walk frame" % (index + 1)
	var planted_y := _sprite.position.y
	var shadow_y := _shadow.position.y
	_elapsed = 0.0
	_walker.position = Vector2(500.0, GROUND_Y)
	_direction = 1.0
	_face(false)
	_advance_hop(float(AIR_FIRST) / WALK_FPS)
	if not is_equal_approx(_walker.position.x, 500.0) or _sprite.frame != AIR_FIRST:
		return "anticipation frames moved the body"
	_advance_hop(_air_seconds())
	var hopped := _walker.position.x - 500.0
	if absf(hopped - _cycle_distance()) > 0.05:
		return "airborne travel was %.2f, expected %.2f" % [hopped, _cycle_distance()]
	if _sprite.frame != AIR_LAST + 1:
		return "landing frame was %d" % (_sprite.frame + 1)
	var landed_at := _walker.position.x
	_advance_hop(_cycle_seconds() - float(AIR_LAST + 1) / WALK_FPS)
	if absf(_walker.position.x - landed_at) > 0.05 or _sprite.frame != 0:
		return "landing and recovery moved the body"
	if not is_equal_approx(_walker.position.y, GROUND_Y) or not is_equal_approx(_sprite.position.y, planted_y):
		return "the hop raised the sprite"
	if not is_equal_approx(_shadow.position.y, shadow_y):
		return "the shadow left the ground"
	_elapsed = float(AIR_FIRST) / WALK_FPS
	_direction = 1.0
	_face(false)
	_walker.position = Vector2(RIGHT_LIMIT - 5.0, GROUND_Y)
	_advance_hop(0.05)
	if not is_equal_approx(_walker.position.x, RIGHT_LIMIT) or _direction > 0.0 or not _sprite.flip_h:
		return "the hop overshot the right limit"
	if not is_equal_approx(_shadow.position.x, 24.0 * 0.44 * 0.9):
		return "the shadow did not flip with facing"
	var turned_from := _walker.position.x
	_advance_hop(0.05)
	if _walker.position.x >= turned_from:
		return "reversing did not walk back"
	var frozen_x := _walker.position.x
	var frozen_frame := _sprite.frame
	var frozen_elapsed := _elapsed
	_marching = false
	_advance_hop(0.5)
	if not is_equal_approx(_walker.position.x, frozen_x) or _sprite.frame != frozen_frame or not is_equal_approx(_elapsed, frozen_elapsed) or _sprite.is_playing():
		return "pause did not freeze animation and movement"
	_marching = true
	return ""


static func _ellipse(radius_x: float, radius_y: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step in 16:
		var angle := TAU * float(step) / 16.0
		points.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
