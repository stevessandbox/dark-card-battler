class_name KnightBattleSprite
extends AnimatedSprite2D
## Knight frames for one battlefield soldier.
##
## Display only. The simulation still decides movement and strikes. Playback
## speed follows the distance the soldier actually travelled since the last frame.

const UNIT_ID := &"knight"
## Sprite scale. The frames are 256 px; 0.5 draws them at 128 px.
const DISPLAY_SCALE := 0.5
## Texture pixels from the sprite centre down to the soles.
const FEET_OFFSET := 124.0
const FRAME_ROOT := "res://assets/units/solace_human/knight/animations"
const WALK_FIRST := 2
const WALK_LAST := 8
const WALK_FRAME_COUNT := WALK_LAST - WALK_FIRST + 1
## Logical pixels covered by one walk cycle (frames 02–08).
const STRIDE_LENGTH := 48.0
const REFERENCE_FPS := 9.0
const ATTACK_FPS := 11.0
## Below this, the soldier is treated as standing still.
const STOP_SPEED := 8.0

static var _frames: SpriteFrames

var _shadow: Polygon2D
var _marks: Node2D
var _last_logical := Vector2.ZERO
var _has_sample := false
var _attacking := false
var _last_speed := 0.0


static func matches(unit: BattleUnit) -> bool:
	return unit != null and unit.data != null and unit.data.id == UNIT_ID


static func reference_speed() -> float:
	return STRIDE_LENGTH * REFERENCE_FPS / float(WALK_FRAME_COUNT)


func bind(view: UnitView) -> void:
	name = "KnightSprite"
	centered = true
	sprite_frames = _shared_frames()
	_shadow = Polygon2D.new()
	_shadow.name = "Shadow"
	_shadow.color = Color(0.0, 0.0, 0.0, 0.32)
	_shadow.polygon = _ellipse(48.0 * DISPLAY_SCALE, 11.0 * DISPLAY_SCALE)
	_shadow.position = Vector2(0.0, 2.0)
	view.add_child(_shadow)
	view.add_child(self)
	_marks = StatusMarks.new()
	_marks.name = "Status"
	_marks.z_index = 1
	view.add_child(_marks)
	animation_finished.connect(_on_animation_finished)
	apply_body(1.0, false, -1.0)
	_apply_facing(view.unit_facing())
	play(&"idle")


func sync(unit: BattleUnit, delta: float) -> void:
	var speed := 0.0
	if _has_sample and delta > 0.0:
		speed = unit.position.distance_to(_last_logical) / delta
	_last_logical = unit.position
	_has_sample = true
	_last_speed = speed
	_apply_facing(unit.facing)
	if _attacking:
		return
	_sync_locomotion(speed)


func play_strike() -> void:
	_attacking = true
	speed_scale = 1.0
	play(&"attack")


func apply_body(alpha: float, flashed: bool, death_progress: float) -> void:
	var shrink := 1.0
	if death_progress >= 0.0:
		shrink = lerpf(1.0, 0.6, death_progress)
	var shown := DISPLAY_SCALE * shrink
	scale = Vector2(shown, shown)
	# The view sits on the projected logical point. The soles stay on that point.
	position = Vector2(0.0, -FEET_OFFSET * shown)
	modulate = Color(1.6, 1.6, 1.6, alpha) if flashed else Color(1.0, 1.0, 1.0, alpha)
	if _shadow != null:
		_shadow.scale = Vector2(shrink, shrink)
		_shadow.modulate = Color(1.0, 1.0, 1.0, alpha)


func visual_crown() -> float:
	return (FEET_OFFSET + 128.0) * scale.y


func queue_status() -> void:
	if _marks != null:
		_marks.queue_redraw()


func _sync_locomotion(speed: float) -> void:
	if speed > STOP_SPEED:
		if animation != &"walk" or not is_playing():
			play(&"walk")
		speed_scale = speed / reference_speed()
	else:
		if animation != &"idle":
			play(&"idle")
		speed_scale = 1.0


func _apply_facing(facing: Vector2) -> void:
	if facing.x < 0.0:
		flip_h = true
	elif facing.x > 0.0:
		flip_h = false


func _on_animation_finished() -> void:
	if animation != &"attack":
		return
	_attacking = false
	_sync_locomotion(_last_speed)


static func _shared_frames() -> SpriteFrames:
	if _frames == null:
		var built := SpriteFrames.new()
		_add(built, &"idle", [_load("walk", 1)], 1.0, false)
		var walk: Array[Texture2D] = []
		for index in range(WALK_FIRST, WALK_LAST + 1):
			walk.append(_load("walk", index))
		_add(built, &"walk", walk, REFERENCE_FPS, true)
		var attack: Array[Texture2D] = []
		for index in range(1, 10):
			attack.append(_load("attack", index))
		_add(built, &"attack", attack, ATTACK_FPS, false)
		_frames = built
	return _frames


static func _add(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	for texture in textures:
		frames.add_frame(animation_name, texture)


static func _load(folder: String, index: int) -> Texture2D:
	var path := "%s/%s/%s_%02d.png" % [FRAME_ROOT, folder, folder, index]
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("knight sprite: cannot load %s" % path)
		return PlaceholderTexture2D.new()
	return texture


static func _ellipse(radius_x: float, radius_y: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step in 16:
		var angle := TAU * float(step) / 16.0
		points.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


class StatusMarks extends Node2D:
	func _draw() -> void:
		var view := get_parent() as UnitView
		if view == null:
			return
		var sprite := view.get_node_or_null("KnightSprite") as KnightBattleSprite
		if sprite != null:
			view.paint_combat_feedback(self, sprite.visual_crown())
