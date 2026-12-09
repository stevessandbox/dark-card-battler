class_name UnitBattleSprite
extends AnimatedSprite2D
## Shared battlefield sprite for any unit that has a UnitPresentation.
##
## Display only. The simulation still decides movement and strikes. Walk
## playback follows the distance the soldier actually travelled. Backing up
## plays that same cycle in reverse.

const PRESENTATION_ROOT := "res://data/presentation"

static var _frames_by_unit: Dictionary = {}

var presentation: UnitPresentation
var _shadow: Node2D
var _shown_alpha := 1.0
var _marks: Node2D
var _last_logical := Vector2.ZERO
var _has_sample := false
signal attack_released

var _attacking := false
var _invoking := false
var _hitting := false
var _dying := false
var _jolt := Vector2.ZERO
## MeleeLunge offset. Replaced every sample. The shadow never reads it.
var _lunge := Vector2.ZERO
var _lunge_active := false
var _lunge_elapsed := 0.0
var _lunge_contact := 0.0
var _lunge_extend := 0.0
var _lunge_recover := 0.0
var _lunge_hold := 0.0
var _lunge_full := Vector2.ZERO
var _lunge_ease := 0
## Uniform body scale. Shadows and feet use this so a jolt cannot resize them.
var _body_scale := 1.0
var _last_speed := 0.0
var _last_travel := Vector2.ZERO
var _release_sent := false

## A backward creep slower than this stays idle, so a standing soldier does not hop.
const RETREAT_START_SPEED := 1.5
## Slowest reverse playback while backing up. One walk frame per second is enough
## for a short retreat to leave the planted pose. Faster travel still uses distance.
const RETREAT_MIN_PLAYBACK := 1.0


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


static func attack_clip_seconds(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	var attack := source.clip(&"attack")
	if attack == null or attack.fps <= 0.0:
		return 0.0
	return float(attack.last_frame - attack.first_frame + 1) / attack.fps


## Seconds from the start of the attack clip to its melee contact frame.
## Negative when this unit has no attack clip, or the clip does not name a contact frame.
static func attack_contact_seconds(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return -1.0
	var attack := source.clip(&"attack")
	if attack == null or attack.fps <= 0.0 or attack.contact_frame <= attack.first_frame:
		return -1.0
	var index := mini(attack.contact_frame, attack.last_frame) - attack.first_frame
	return float(index) / attack.fps


## Seconds the invocation clip plays. Zero when this unit has no invocation.
static func invocation_clip_seconds(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	var clip := source.clip(&"invocation")
	if clip == null or clip.fps <= 0.0:
		return 0.0
	return float(clip.last_frame - clip.first_frame + 1) / clip.fps


## Seconds from the start of the invocation until its release frame.
## Negative when the clip does not name a release frame.
static func invocation_release_seconds(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return -1.0
	var clip := source.clip(&"invocation")
	if clip == null or clip.fps <= 0.0 or clip.release_frame <= 0:
		return -1.0
	var index := mini(clip.release_frame, clip.last_frame) - clip.first_frame
	return float(index) / clip.fps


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
	_shadow = _make_shadow()
	view.add_child(_shadow)
	_place_shadow(1.0)
	view.add_child(self)
	_marks = StatusMarks.new()
	_marks.name = "Status"
	_marks.z_index = 1
	view.add_child(_marks)
	animation_finished.connect(_on_animation_finished)
	apply_body(1.0, false, -1.0)
	_apply_facing(view.unit_facing())
	if sprite_frames.has_animation(&"idle"):
		_play_clip(&"idle")


func sync(unit: BattleUnit, delta: float) -> void:
	var travel := Vector2.ZERO
	var speed := 0.0
	if _has_sample and delta > 0.0:
		travel = unit.position - _last_logical
		speed = travel.length() / delta
	_last_logical = unit.position
	_has_sample = true
	_last_speed = speed
	_last_travel = travel
	_apply_facing(unit.facing)
	_poll_release()
	if _attacking or _invoking or _hitting or _dying:
		return
	if _sync_scumbucket_hop(unit):
		return
	_sync_locomotion(speed, travel)


func is_striking() -> bool:
	return _attacking


func is_hit_reacting() -> bool:
	return _hitting


func cancel_strike() -> void:
	_attacking = false
	_release_sent = true
	_clear_melee_lunge()


func begin_melee_lunge(full: Vector2, contact: float, extend: float, recover: float, ease: int, hold: float = 0.0) -> void:
	_lunge_full = full
	_lunge_contact = contact
	_lunge_extend = extend
	_lunge_recover = recover
	_lunge_hold = hold
	_lunge_ease = ease
	_lunge_elapsed = 0.0
	_lunge_active = full.length_squared() > 0.0000001 and contact >= 0.0
	_lunge = MeleeLunge.sample(0.0, contact, extend, recover, full, ease, hold)
	_plant_feet()


func melee_lunge_offset() -> Vector2:
	return _lunge


## Sets the lunge as if this many seconds of the attack clip had played.
func sample_melee_lunge(elapsed: float) -> Vector2:
	_lunge_elapsed = elapsed
	_lunge = MeleeLunge.sample(elapsed, _lunge_contact, _lunge_extend, _lunge_recover, _lunge_full, _lunge_ease, _lunge_hold)
	_plant_feet()
	return _lunge


func _process(_delta: float) -> void:
	if not _lunge_active or presentation == null:
		return
	var clip := presentation.clip(&"attack")
	if clip == null or clip.fps <= 0.0 or not _attacking:
		_clear_melee_lunge()
		return
	# The attack clip has already stepped this frame, so the lunge matches the drawn frame.
	var elapsed := (float(frame) + frame_progress) / clip.fps
	_lunge_elapsed = elapsed
	_lunge = MeleeLunge.sample(elapsed, _lunge_contact, _lunge_extend, _lunge_recover, _lunge_full, _lunge_ease, _lunge_hold)
	_plant_feet()
	if elapsed >= _lunge_contact + _lunge_hold + _lunge_recover:
		_clear_melee_lunge()


func _clear_melee_lunge() -> void:
	_lunge_active = false
	_lunge_full = Vector2.ZERO
	_lunge = Vector2.ZERO
	_plant_feet()


func play_strike() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"attack"):
		return
	_hitting = false
	_attacking = true
	_release_sent = false
	speed_scale = 1.0
	_play_clip(&"attack")
	_poll_release()


func play_invocation() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"invocation"):
		return
	_hitting = false
	_invoking = true
	speed_scale = 1.0
	_play_clip(&"invocation")


func play_hit() -> void:
	if _dying or _invoking or _hitting or presentation == null or not sprite_frames.has_animation(&"hit"):
		return
	cancel_strike()
	_hitting = true
	speed_scale = 1.0
	_play_clip(&"hit")


## Visual offset only. The planted feet stay on the same line, and the shadow is a sibling.
func set_visual_jolt(offset: Vector2) -> void:
	_jolt = offset
	_plant_feet()


func _plant_feet() -> void:
	if presentation == null:
		return
	var body := scale.y
	if body <= 0.001:
		body = presentation.visual_scale
	position = _jolt + _lunge + Vector2(0.0, -presentation.ground_offset * body)


func play_death() -> void:
	_dying = true
	_attacking = false
	_invoking = false
	_hitting = false
	_clear_melee_lunge()
	if presentation == null or not sprite_frames.has_animation(&"death"):
		return
	speed_scale = 1.0
	_play_clip(&"death")


func apply_body(alpha: float, _flashed: bool, death_progress: float) -> void:
	var shrink := 1.0
	# A death clip already shows the body falling. Extra shrinking would fight
	# that drawing. Units without a death clip keep the original fade-and-shrink.
	var plays_death := death_progress >= 0.0 and _dying and sprite_frames != null and sprite_frames.has_animation(&"death")
	if death_progress >= 0.0 and not plays_death:
		shrink = lerpf(1.0, 0.6, death_progress)
	_body_scale = presentation.visual_scale * shrink
	scale = Vector2(_body_scale, _body_scale)
	rotation = 0.0
	# The view sits on the projected logical point. The soles stay on that point.
	_plant_feet()
	modulate = Color(1.0, 1.0, 1.0, alpha)
	_shown_alpha = alpha
	if _shadow != null:
		_place_shadow(alpha)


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


func _sync_scumbucket_hop(unit: BattleUnit) -> bool:
	if presentation == null or not ScumbucketHop.applies(unit) or not unit.hop_active():
		return false
	if not sprite_frames.has_animation(&"walk"):
		return false
	if animation != &"walk":
		_play_clip(&"walk")
	frame = ScumbucketHop.frame_index(unit.hop_elapsed)
	speed_scale = 0.0
	pause()
	return true


func _sync_locomotion(speed: float, travel: Vector2) -> void:
	var backing := _is_backing_up(travel)
	var walking := speed > presentation.stop_speed or (backing and speed > RETREAT_START_SPEED)
	if walking and sprite_frames.has_animation(&"walk"):
		if not _is_playing_clip(&"walk") or not is_playing():
			_play_clip(&"walk")
		var rate := speed / reference_speed()
		if backing:
			rate = -maxf(rate, RETREAT_MIN_PLAYBACK)
		speed_scale = rate
	elif sprite_frames.has_animation(&"idle"):
		if not _is_playing_clip(&"idle"):
			_play_clip(&"idle")
		speed_scale = 1.0


func _is_backing_up(travel: Vector2) -> bool:
	if travel.length_squared() <= 0.0000001:
		return false
	var facing := Vector2.LEFT if _faces_left() else Vector2.RIGHT
	return travel.dot(facing) < 0.0


func _faces_left() -> bool:
	var mirrored := presentation != null and presentation.mirror_artwork
	return flip_h != mirrored


func _apply_facing(facing: Vector2) -> void:
	var mirrored := presentation != null and presentation.mirror_artwork
	if facing.x < 0.0:
		flip_h = not mirrored
	elif facing.x > 0.0:
		flip_h = mirrored
	if _shadow != null and presentation != null:
		_place_shadow(_shown_alpha)


func _make_shadow() -> Node2D:
	var mark: Node2D
	if presentation.shadow_texture != null:
		var image := Sprite2D.new()
		image.texture = presentation.shadow_texture
		image.centered = true
		mark = image
	else:
		var ellipse := Polygon2D.new()
		ellipse.polygon = _ellipse(presentation.shadow_width * 0.5, presentation.shadow_height * 0.5)
		mark = ellipse
	mark.name = "Shadow"
	return mark


func _place_shadow(body_alpha: float) -> void:
	if _shadow == null or presentation == null:
		return
	var shown := _body_scale if _body_scale > 0.001 else presentation.visual_scale
	var offset := presentation.shadow_offset
	if flip_h:
		offset.x = -offset.x
	_shadow.position = offset * shown
	_shadow.scale = Vector2(shown, shown)
	var tint := presentation.shadow_color
	tint.a *= body_alpha
	if _shadow is Polygon2D:
		(_shadow as Polygon2D).color = tint
		_shadow.modulate = Color.WHITE
	else:
		_shadow.modulate = tint


func _on_animation_finished() -> void:
	if _dying:
		return
	var intro_base := _intro_base(animation)
	if intro_base != &"" and sprite_frames.has_animation(intro_base):
		# The intro has already reached its last frame. Continue into the loop
		# without asking locomotion to choose a clip again.
		play(intro_base)
		return
	if animation == &"attack":
		_attacking = false
		_clear_melee_lunge()
	elif animation == &"invocation":
		_invoking = false
	elif animation == &"hit":
		_hitting = false
	else:
		return
	_sync_locomotion(_last_speed, _last_travel)


static func _shared_frames(source: UnitPresentation) -> SpriteFrames:
	var key := String(source.unit_id)
	if _frames_by_unit.has(key):
		return _frames_by_unit[key]
	var built := SpriteFrames.new()
	for entry in source.clips:
		if entry == null or entry.animation == &"":
			continue
		var split := entry.loop_from_frame > entry.first_frame and entry.loop_from_frame <= entry.last_frame
		if not split:
			var textures: Array[Texture2D] = []
			for index in range(entry.first_frame, entry.last_frame + 1):
				var texture := _load_frame(source, entry, index)
				if texture != null:
					textures.append(texture)
			if textures.is_empty():
				continue
			_add(built, entry.animation, textures, entry.fps, entry.loop)
			continue
		var intro: Array[Texture2D] = []
		for intro_index in range(entry.first_frame, entry.loop_from_frame):
			var intro_texture := _load_frame(source, entry, intro_index)
			if intro_texture != null:
				intro.append(intro_texture)
		var held: Array[Texture2D] = []
		for held_index in range(entry.loop_from_frame, entry.last_frame + 1):
			var held_texture := _load_frame(source, entry, held_index)
			if held_texture != null:
				held.append(held_texture)
		if not intro.is_empty():
			_add(built, _intro_animation(entry.animation), intro, entry.fps, false)
		if not held.is_empty():
			_add(built, entry.animation, held, entry.fps, true)
	_frames_by_unit[key] = built
	return built


func _play_clip(base: StringName) -> void:
	var intro := _intro_animation(base)
	if sprite_frames.has_animation(intro):
		play(intro)
	else:
		play(base)


func _is_playing_clip(base: StringName) -> bool:
	return animation == base or animation == _intro_animation(base)


static func _intro_animation(base: StringName) -> StringName:
	return StringName(String(base) + "_intro")


static func _intro_base(animation_name: StringName) -> StringName:
	var text := String(animation_name)
	if not text.ends_with("_intro"):
		return &""
	return StringName(text.trim_suffix("_intro"))


static func _add(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool) -> void:
	if frames.has_animation(animation_name):
		return
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	for texture in textures:
		frames.add_frame(animation_name, texture)


static func _load_frame(source: UnitPresentation, entry: UnitClip, index: int) -> Texture2D:
	if entry.sheet_columns > 0:
		return _load_sheet_frame(source, entry, index)
	var path := "%s/%s/%s_%02d.png" % [source.frame_root, entry.folder, entry.file_prefix, index]
	if not ResourceLoader.exists(path):
		push_error("unit sprite: cannot load %s" % path)
		return null
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("unit sprite: cannot load %s" % path)
	return texture


static func _load_sheet_frame(source: UnitPresentation, entry: UnitClip, index: int) -> Texture2D:
	var path := "%s/%s/%s.png" % [source.frame_root, entry.folder, entry.file_prefix]
	if not ResourceLoader.exists(path):
		push_error("unit sprite: cannot load %s" % path)
		return null
	var sheet := load(path) as Texture2D
	if sheet == null:
		push_error("unit sprite: cannot load %s" % path)
		return null
	var cell := index - entry.first_frame
	if cell < 0:
		return null
	var size := entry.sheet_frame_size if entry.sheet_frame_size > 0 else 256
	var column := cell % entry.sheet_columns
	var row := int(cell / float(entry.sheet_columns))
	var region := AtlasTexture.new()
	region.atlas = sheet
	region.region = Rect2(column * size, row * size, size, size)
	return region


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
