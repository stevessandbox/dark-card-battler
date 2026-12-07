class_name UnitBattleSprite
extends AnimatedSprite2D
## Shared battlefield sprite for any unit that has a UnitPresentation.
##
## Display only. The simulation still decides movement and strikes. Walk
## playback follows the distance the soldier actually travelled.

const PRESENTATION_ROOT := "res://data/presentation"

static var _frames_by_unit: Dictionary = {}

var presentation: UnitPresentation
var _shadow: Polygon2D
var _marks: Node2D
var _last_logical := Vector2.ZERO
var _has_sample := false
signal attack_released

var _attacking := false
var _hitting := false
var _dying := false
var _last_speed := 0.0
var _release_sent := false


static func presentation_for(unit_id: StringName) -> UnitPresentation:
	if unit_id == &"":
		return null
	var path := "%s/%s.tres" % [PRESENTATION_ROOT, String(unit_id)]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as UnitPresentation


static func create_for(unit: BattleUnit) -> UnitBattleSprite:
	if unit == null or unit.data == null:
		return null
	var source := presentation_for(unit.data.id)
	if source == null:
		return null
	var sprite := UnitBattleSprite.new()
	sprite.presentation = source.duplicate(true) as UnitPresentation
	return sprite


func reference_speed() -> float:
	var walk := presentation.clip(&"walk") if presentation != null else null
	if walk == null:
		return 1.0
	var frames := maxi(1, walk.last_frame - walk.first_frame + 1)
	return presentation.stride_length * walk.fps / float(frames)


func bind(view: UnitView) -> void:
	name = "UnitSprite"
	centered = true
	sprite_frames = _shared_frames(presentation)
	var shown := presentation.visual_scale
	_shadow = Polygon2D.new()
	_shadow.name = "Shadow"
	_shadow.color = Color(0.0, 0.0, 0.0, 0.32)
	_shadow.polygon = _ellipse(presentation.shadow_width * 0.5, presentation.shadow_height * 0.5)
	_shadow.position = presentation.shadow_offset * shown
	_shadow.scale = Vector2(shown, shown)
	view.add_child(_shadow)
	view.add_child(self)
	_marks = StatusMarks.new()
	_marks.name = "Status"
	_marks.z_index = 1
	view.add_child(_marks)
	animation_finished.connect(_on_animation_finished)
	apply_body(1.0, false, -1.0)
	_apply_facing(view.unit_facing())
	if sprite_frames.has_animation(&"idle"):
		play(&"idle")


func sync(unit: BattleUnit, delta: float) -> void:
	var speed := 0.0
	if _has_sample and delta > 0.0:
		speed = unit.position.distance_to(_last_logical) / delta
	_last_logical = unit.position
	_has_sample = true
	_last_speed = speed
	_apply_facing(unit.facing)
	_poll_release()
	if _attacking or _hitting or _dying:
		return
	_sync_locomotion(speed)


func play_strike() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"attack"):
		return
	_hitting = false
	_attacking = true
	_release_sent = false
	speed_scale = 1.0
	play(&"attack")
	_poll_release()


func play_hit() -> void:
	if _dying or _attacking or presentation == null or not sprite_frames.has_animation(&"hit"):
		return
	_hitting = true
	speed_scale = 1.0
	play(&"hit")


func play_death() -> void:
	_dying = true
	_attacking = false
	_hitting = false
	if presentation == null or not sprite_frames.has_animation(&"death"):
		return
	speed_scale = 1.0
	play(&"death")


func apply_body(alpha: float, flashed: bool, death_progress: float) -> void:
	var shrink := 1.0
	# A death clip already shows the body falling. Extra shrinking would fight
	# that drawing. Units without a death clip keep the original fade-and-shrink.
	var plays_death := death_progress >= 0.0 and _dying and sprite_frames != null and sprite_frames.has_animation(&"death")
	if death_progress >= 0.0 and not plays_death:
		shrink = lerpf(1.0, 0.6, death_progress)
	var shown := presentation.visual_scale * shrink
	scale = Vector2(shown, shown)
	# The view sits on the projected logical point. The soles stay on that point.
	position = Vector2(0.0, -presentation.ground_offset * shown)
	modulate = Color(1.6, 1.6, 1.6, alpha) if flashed else Color(1.0, 1.0, 1.0, alpha)
	if _shadow != null:
		_shadow.scale = Vector2(shown, shown)
		_shadow.position = presentation.shadow_offset * shown
		_shadow.modulate = Color(1.0, 1.0, 1.0, alpha)


func visual_crown() -> float:
	var half := 128.0
	if sprite_frames != null and sprite_frames.has_animation(&"idle") and sprite_frames.get_frame_count(&"idle") > 0:
		var texture := sprite_frames.get_frame_texture(&"idle", 0)
		if texture != null:
			half = texture.get_height() * 0.5
	return (presentation.ground_offset + half) * scale.y


func queue_status() -> void:
	if _marks != null:
		_marks.queue_redraw()


func _poll_release() -> void:
	if not _attacking or _release_sent or presentation == null:
		return
	var clip := presentation.clip(&"attack")
	if clip == null or clip.release_frame <= 0:
		return
	if frame + clip.first_frame < clip.release_frame:
		return
	_release_sent = true
	attack_released.emit()


func _sync_locomotion(speed: float) -> void:
	if speed > presentation.stop_speed and sprite_frames.has_animation(&"walk"):
		if animation != &"walk" or not is_playing():
			play(&"walk")
		speed_scale = speed / reference_speed()
	elif sprite_frames.has_animation(&"idle"):
		if animation != &"idle":
			play(&"idle")
		speed_scale = 1.0


func _apply_facing(facing: Vector2) -> void:
	if facing.x < 0.0:
		flip_h = true
	elif facing.x > 0.0:
		flip_h = false


func _on_animation_finished() -> void:
	if _dying:
		return
	if animation == &"attack":
		_attacking = false
	elif animation == &"hit":
		_hitting = false
	else:
		return
	_sync_locomotion(_last_speed)


static func _shared_frames(source: UnitPresentation) -> SpriteFrames:
	var key := String(source.unit_id)
	if _frames_by_unit.has(key):
		return _frames_by_unit[key]
	var built := SpriteFrames.new()
	for entry in source.clips:
		if entry == null or entry.animation == &"":
			continue
		var textures: Array[Texture2D] = []
		for index in range(entry.first_frame, entry.last_frame + 1):
			var texture := _load_frame(source, entry, index)
			if texture != null:
				textures.append(texture)
		if textures.is_empty():
			continue
		_add(built, entry.animation, textures, entry.fps, entry.loop)
	_frames_by_unit[key] = built
	return built


static func _add(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool) -> void:
	if frames.has_animation(animation_name):
		return
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	for texture in textures:
		frames.add_frame(animation_name, texture)


static func _load_frame(source: UnitPresentation, entry: UnitClip, index: int) -> Texture2D:
	var path := "%s/%s/%s_%02d.png" % [source.frame_root, entry.folder, entry.file_prefix, index]
	if not ResourceLoader.exists(path):
		push_error("unit sprite: cannot load %s" % path)
		return null
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("unit sprite: cannot load %s" % path)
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
		var sprite := view.get_node_or_null("UnitSprite") as UnitBattleSprite
		if sprite != null:
			view.paint_combat_feedback(self, sprite.visual_crown())
