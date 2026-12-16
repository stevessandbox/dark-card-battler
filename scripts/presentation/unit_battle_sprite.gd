class_name UnitBattleSprite
extends AnimatedSprite2D
## Shared battlefield sprite for any unit that has a UnitPresentation.
##
## Display only. The simulation still decides movement and strikes. Walk
## playback follows the distance the soldier actually travelled. Backing up
## plays that same cycle in reverse.

const PRESENTATION_ROOT := "res://data/presentation"

static var _frames_by_unit: Dictionary = {}
static var _presentation_by_unit: Dictionary = {}

var presentation: UnitPresentation
var _shadow: Node2D
var _shown_alpha := 1.0
var _marks: Node2D
var _last_logical := Vector2.ZERO
var _has_sample := false
## Playback before the battle speed is applied. 1 is the authored clip rate.
var _base_rate := 1.0
## 1 outside a battle. 0 while the simulation is paused.
var _time_scale := 1.0
signal attack_released

var _attacking := false
## Card-battle escape slide. Real-time movement leaves this false.
var _escape_walk := false
## The strike clip has finished, and this soldier is still waiting on the same
## fight. The recovered drawing stays up so idle does not cut in before the
## next swing. Walking, or losing the target, drops it.
var _ready_hold := false
var _engaged := false
var _invoking := false
var _hitting := false
## Holds the stunned clip until something else takes the body. Battle never sets this.
var _stunned := false
var _dying := false
var _jolt := Vector2.ZERO
## Dodge slide. Visual only, added beside the hit jolt. The feet stay planted.
var _dodge := Vector2.ZERO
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
## True while the committed run should show the charge sheet, not the trot.
var _charge_run := false
## True after this charge has started its intro. Later syncs must not play frame 1 again.
var _charge_intro_started := false
## True while she stands on the collected pose between the trot and the ramp.
var _charge_pose := false
## Holds the last charge drawing while she is planted, so idle does not cut in
## before the recovery step.
var _charge_recover := 0.0
## Strike playback captured while the gallop was still climbing. The run clears
## its pace on impact, and the frames after the blow keep this rate.
var _charge_strike_rate := -1.0
var _release_sent := false
## Walk or gallop, kept so a speed change does not flicker between the two.
var _gait := &"walk"
## Attack or charge, whichever swing is on screen.
var _strike_clip := &"attack"
## Pace sampled for the gallop sheet. The intro ignores it and stays at the launch rate.
var _shown_charge_pace := 0.0

## A backward creep slower than this stays idle, so a standing soldier does not hop.
const RETREAT_START_SPEED := 1.5
## Slowest reverse playback while backing up. One walk frame per second is enough
## for a short retreat to leave the planted pose. Faster travel still uses distance.
const RETREAT_MIN_PLAYBACK := 1.0


static func presentation_for(unit_id: StringName) -> UnitPresentation:
	if unit_id == &"":
		return null
	if _presentation_by_unit.has(unit_id):
		return _presentation_by_unit[unit_id]
	var path := "%s/%s.tres" % [PRESENTATION_ROOT, String(unit_id)]
	if not ResourceLoader.exists(path):
		return null
	var source := load(path) as UnitPresentation
	if source != null:
		_presentation_by_unit[unit_id] = source
	return source


static func create_for(unit: BattleUnit) -> UnitBattleSprite:
	if unit == null or unit.data == null:
		return null
	var source := presentation_for(unit.data.id)
	if source == null:
		return null
	var sprite := UnitBattleSprite.new()
	sprite.presentation = source.duplicate(true) as UnitPresentation
	sprite.presentation.set_meta(&"frames_key", source.resource_path if source.resource_path != "" else String(source.unit_id))
	return sprite


static func attack_clip_seconds(unit_id: StringName) -> float:
	return clip_seconds(unit_id, &"attack")


static func clip_seconds(unit_id: StringName, clip_name: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	var clip := source.clip(clip_name)
	if clip == null or clip.fps <= 0.0:
		return 0.0
	return float(clip.last_frame - clip.first_frame + 1) / clip.fps


## Seconds from the start of the attack clip to its melee contact frame.
## Negative when this unit has no attack clip, or the clip does not name a contact frame.
static func attack_contact_seconds(unit_id: StringName) -> float:
	return clip_contact_seconds(unit_id, &"attack")


## Seconds from the start of one clip to its melee contact frame.
## Negative when that clip is missing or does not name a contact frame.
static func clip_contact_seconds(unit_id: StringName, clip_name: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return -1.0
	var clip := source.clip(clip_name)
	if clip == null or clip.fps <= 0.0 or clip.contact_frame <= clip.first_frame:
		return -1.0
	var index := mini(clip.contact_frame, clip.last_frame) - clip.first_frame
	var rate := clip.fps
	if clip_name == &"charge" and source.charge_animation_fps > 0.0:
		rate = source.charge_animation_fps
	return float(index) / rate


## Drawings from the start of a clip to its contact frame.
## Negative when that clip is missing or does not name a contact frame.
## This is a frame count, so a charge whose playback speeds up still hits
## the same drawing.
static func clip_contact_frames(unit_id: StringName, clip_name: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return -1.0
	var clip := source.clip(clip_name)
	if clip == null or clip.fps <= 0.0 or clip.contact_frame <= clip.first_frame:
		return -1.0
	return float(mini(clip.contact_frame, clip.last_frame) - clip.first_frame)


## Planted swings use attack. The charge clip is chosen by the simulation, not by a step.
static func clip_for_strike(unit_id: StringName, approached: bool) -> StringName:
	if not approached or unit_id == &"":
		return &"attack"
	var source := presentation_for(unit_id)
	if source == null or not source.has_clip(&"charge"):
		return &"attack"
	return &"charge"


## Seconds one Channel loop plays. Zero when this unit has no channel clip.
static func channel_clip_seconds(unit_id: StringName) -> float:
	return clip_seconds(unit_id, &"channel")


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


## Height of the standing body, from the ground to the top of its frame.
## A unit with no presentation uses twice its footprint.
static func body_height_for(unit_id: StringName, footprint: float) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return maxf(footprint * 2.0, 1.0)
	return maxf((source.ground_offset + 128.0) * source.visual_scale, 1.0)


static var _silhouettes: Dictionary = {}


## Knee height and head height, in logical pixels above the unit point.
## The head is the top opaque pixel of the idle pose, after scale and ground offset.
## The knee is about a third of the way up that visible body. Facing does not change it.
static func silhouette_for(unit_id: StringName, footprint: float) -> Vector2:
	if _silhouettes.has(unit_id):
		return _silhouettes[unit_id]
	var measured := _measure_silhouette(unit_id, footprint)
	_silhouettes[unit_id] = measured
	return measured


static func _measure_silhouette(unit_id: StringName, footprint: float) -> Vector2:
	var fallback_head := maxf(footprint * 2.0, 1.0)
	var fallback := Vector2(fallback_head * 0.32, fallback_head)
	var source := presentation_for(unit_id)
	if source == null:
		return fallback
	var picture := _idle_picture(source)
	if picture == null or picture.is_empty():
		return fallback
	var top := picture.get_height()
	var bottom := -1
	for y in picture.get_height():
		for x in picture.get_width():
			if picture.get_pixel(x, y).a <= 0.06:
				continue
			top = mini(top, y)
			bottom = maxi(bottom, y)
	if bottom < top:
		return fallback
	var center := float(picture.get_height()) * 0.5
	var scale := source.visual_scale
	var head := scale * (center + source.ground_offset - float(top))
	var sole := maxf(scale * (center + source.ground_offset - float(bottom)), 0.0)
	if head <= sole + 1.0:
		return fallback
	return Vector2(sole + (head - sole) * 0.32, head)


static func _idle_picture(source: UnitPresentation) -> Image:
	var clip := source.clip(&"idle")
	if clip == null:
		return null
	if clip.sheet_columns > 0:
		var sheet := Image.new()
		var sheet_path := clip.sheet_path if clip.sheet_path != "" else "%s/%s/%s.png" % [source.frame_root, clip.folder, clip.file_prefix]
		if sheet.load(sheet_path) != OK:
			return null
		var size := maxi(clip.sheet_frame_size, 1)
		var index := maxi(clip.first_frame - 1, 0)
		var cell := Image.create(size, size, false, sheet.get_format())
		cell.blit_rect(sheet, Rect2i((index % clip.sheet_columns) * size, int(index / clip.sheet_columns) * size, size, size), Vector2i.ZERO)
		return cell
	var path := "%s/%s/%s_%02d.png" % [source.frame_root, clip.folder, clip.file_prefix, clip.first_frame]
	var picture := Image.new()
	if picture.load(path) != OK:
		return null
	return picture


## Centre distance at which this unit commits to a charge. 0 never starts one.
static func charge_acquire_distance_for(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	return source.charge_acquire_distance


## Ground distance of one ordinary walk cycle. 0 when this unit has no stride.
static func walk_stride_for(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	var clip := source.clip(&"walk")
	if clip == null:
		return 0.0
	if clip.stride_length > 0.0:
		return clip.stride_length
	return source.stride_length


## Authored charge speed at impact, or the gallop clip's own cadence when none is set.
static func charge_speed_for(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	if source.charge_speed > 0.0:
		return source.charge_speed
	var clip := source.clip(&"gallop")
	if clip == null or clip.fps <= 0.0:
		return 0.0
	var frames := maxi(1, clip.last_frame - clip.first_frame + 1)
	var stride := clip.stride_length if clip.stride_length > 0.0 else source.stride_length
	return stride * clip.fps / float(frames)


## Speed at the first gallop step. 0 when the whole run uses charge_speed_for.
static func charge_launch_speed_for(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null:
		return 0.0
	return source.charge_launch_speed


func reference_speed() -> float:
	return _clip_reference(&"walk")


func _clip_reference(clip_name: StringName) -> float:
	var clip := presentation.clip(clip_name) if presentation != null else null
	if clip == null or clip.fps <= 0.0:
		return 1.0
	var frames := maxi(1, clip.last_frame - clip.first_frame + 1)
	if clip.loop_from_frame > clip.first_frame and clip.loop_from_frame <= clip.last_frame:
		frames = clip.last_frame - clip.loop_from_frame + 1
	var stride := clip.stride_length if clip.stride_length > 0.0 else presentation.stride_length
	var rate := clip.distance_fps if clip.distance_fps > 0.0 else clip.fps
	return stride * rate / float(frames)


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


func set_time_scale(value: float) -> void:
	_time_scale = value
	speed_scale = _base_rate * _time_scale


## Authored rate, then the battle speed. Pausing stores the rate and stops the clip.
func _set_rate(rate: float) -> void:
	_base_rate = rate
	speed_scale = _base_rate * _time_scale


func _live_time_scale() -> float:
	var battle := BattleHost.find(self)
	if battle == null:
		return _time_scale
	if battle.simulation_paused():
		return 0.0
	if battle.simulation_steps() < 0:
		return 1.0
	return battle.simulation_speed()


func _notification(what: int) -> void:
	if what != NOTIFICATION_INTERNAL_PROCESS:
		return
	_time_scale = _live_time_scale()
	speed_scale = _base_rate * _time_scale


## delta advances presentation timers such as the charge recovery.
## hold_movement keeps the last gait when this frame contained no simulation tick.
## stepped_ticks is the number of 1/60 steps just run. Negative keeps the old frame-delta sample.
func sync(unit: BattleUnit, delta: float, hold_movement: bool = false, stepped_ticks: int = -1) -> void:
	var travel := _last_travel
	var speed := _last_speed
	var measure := not (hold_movement and _has_sample)
	if measure:
		var sample := delta
		if stepped_ticks > 0:
			sample = float(stepped_ticks) * BattleSimulation.TICK_SECONDS
		travel = Vector2.ZERO
		speed = 0.0
		if _has_sample and sample > 0.0:
			travel = unit.position - _last_logical
			speed = travel.length() / sample
		_last_logical = unit.position
		_has_sample = true
		_last_speed = speed
		_last_travel = travel
	_note_engagement(unit)
	if _ready_hold and not _attacking:
		if _keeps_ready_hold(unit, speed):
			if is_playing():
				pause()
			return
		_ready_hold = false
	if _stunned and not _dying:
		_apply_facing(unit.facing)
		if animation != &"stunned" or not is_playing():
			_set_rate(1.0)
			_play_clip(&"stunned")
		return
	if _charge_recover > 0.0:
		_charge_recover = maxf(0.0, _charge_recover - delta)
	if not unit.charge_moving:
		_charge_intro_started = false
	# The trot finishes, then the charge intro plays while she stands.
	_charge_pose = unit.charge_hold > 0.0
	_charge_run = unit.charge_moving and unit.charge_trot_left <= 0.0 and unit.charge_hold <= 0.0
	_shown_charge_pace = unit.charge_pace
	_apply_facing(unit.facing)
	_poll_release()
	if unit.testament_posing() and not _dying:
		_apply_facing(unit.facing)
		cancel_strike()
		if animation != &"last_testament":
			play_testament()
		return
	if unit.channeling and not _dying and not _hitting:
		if animation != &"channel":
			play_channel()
		return
	if _attacking and _strike_clip == &"charge":
		_apply_charge_strike_rate(unit.charge_pace)
	if _attacking or _invoking or _hitting or _dying:
		return
	if _sync_scumbucket_hop(unit):
		return
	_note_trot_phase(unit)
	_sync_locomotion(speed, travel)


func is_striking() -> bool:
	return _attacking


func set_escape_walk(active: bool) -> void:
	_escape_walk = active


func is_hit_reacting() -> bool:
	return _hitting


func cancel_strike() -> void:
	_attacking = false
	_ready_hold = false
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
	var clip := presentation.clip(animation)
	if clip == null:
		clip = presentation.clip(&"attack")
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


func play_strike(clip_name: StringName = &"attack") -> void:
	if _dying or presentation == null:
		return
	if not sprite_frames.has_animation(clip_name):
		clip_name = &"attack"
	if not sprite_frames.has_animation(clip_name):
		return
	_hitting = false
	_attacking = true
	_ready_hold = false
	_release_sent = false
	_strike_clip = clip_name
	_set_rate(1.0)
	_charge_strike_rate = -1.0
	if clip_name == &"charge":
		var charge_rate := _charge_playback_scale(&"charge", _shown_charge_pace, false)
		if charge_rate >= 0.0:
			_set_rate(charge_rate)
			if _shown_charge_pace > 0.0:
				_charge_strike_rate = charge_rate
		_align_charge_strike_to_gallop()
	_play_clip(clip_name)
	_poll_release()


func play_invocation() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"invocation"):
		return
	_hitting = false
	_invoking = true
	_set_rate(1.0)
	_play_clip(&"invocation")


func play_testament() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"last_testament"):
		return
	_hitting = false
	_attacking = false
	_ready_hold = false
	_invoking = false
	_set_rate(1.0)
	_play_clip(&"last_testament")


func play_channel() -> void:
	if _dying or presentation == null or not sprite_frames.has_animation(&"channel"):
		return
	_set_rate(1.0)
	if animation == &"channel":
		return
	_hitting = false
	_invoking = false
	_play_clip(&"channel")


## Loops the stunned clip. Idle and the other clips stay available.
func play_stunned() -> void:
	if _dying or presentation == null or sprite_frames == null or not sprite_frames.has_animation(&"stunned"):
		return
	_stunned = true
	_hitting = false
	_attacking = false
	_ready_hold = false
	_invoking = false
	_set_rate(1.0)
	_play_clip(&"stunned")


func play_hit() -> void:
	if _dying or _invoking or _hitting or presentation == null or not sprite_frames.has_animation(&"hit"):
		return
	cancel_strike()
	_hitting = true
	_set_rate(1.0)
	_play_clip(&"hit")


## The hit clip, already on the drawing that reads as the blow.
## An active hit is left where it is, so a later tick cannot restart it.
## Walk, attack, and a charge recovery do not get to play first.
func play_impact() -> void:
	if _hitting:
		return
	play_hit()
	if not _hitting or animation != &"hit":
		return
	var clip := presentation.clip(&"hit")
	if clip == null or clip.impact_frame <= clip.first_frame:
		return
	var index := mini(clip.impact_frame, clip.last_frame) - clip.first_frame
	if index <= 0 or index >= sprite_frames.get_frame_count(&"hit"):
		return
	frame = index
	frame_progress = 0.0


## Visual offset only. The planted feet stay on the same line, and the shadow is a sibling.
func set_visual_jolt(offset: Vector2) -> void:
	_jolt = offset
	_plant_feet()


func set_visual_dodge(offset: Vector2) -> void:
	_dodge = offset
	_plant_feet()


func _rear_shift() -> float:
	if presentation == null or is_zero_approx(presentation.visual_rear_offset):
		return 0.0
	# flip_h points the nose left, so behind the fighting point is to the right.
	return presentation.visual_rear_offset * (1.0 if flip_h else -1.0)


func _plant_feet() -> void:
	if presentation == null:
		return
	var body := scale.y
	if body <= 0.001:
		body = presentation.visual_scale
	position = _jolt + _dodge + _lunge + Vector2(_rear_shift(), -presentation.ground_offset * body)


func play_death() -> void:
	if _dying:
		return
	_dying = true
	_stunned = false
	_attacking = false
	_ready_hold = false
	_invoking = false
	_hitting = false
	_clear_melee_lunge()
	if presentation == null or not sprite_frames.has_animation(&"death"):
		return
	_set_rate(1.0)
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
	_set_rate(0.0)
	pause()
	return true


func _note_engagement(unit: BattleUnit) -> void:
	_engaged = unit != null and unit.alive and unit.flee_remaining <= 0.0 and unit.target_id >= 0 and (unit.cooldown_remaining > 0.0 or unit.attack_motion_remaining > 0.0)


## Still planted on the same target, with the swing's wait unfinished.
func _keeps_ready_hold(unit: BattleUnit, speed: float) -> bool:
	if not _engaged or unit == null or presentation == null:
		return false
	if unit.hop_active() or unit.charge_moving or unit.charge_closing:
		return false
	return speed <= presentation.stop_speed


## Leaves the recovered attack drawing in place. The next swing replaces it.
func _hold_recovered_strike() -> bool:
	if not _engaged or presentation == null or _last_speed > presentation.stop_speed:
		return false
	_ready_hold = true
	pause()
	return true


func _sync_locomotion(speed: float, travel: Vector2) -> void:
	if _charge_pose:
		_play_stationary_intro()
		return
	if _play_charge_run(speed):
		return
	if _charge_recover > 0.0 and speed <= presentation.stop_speed:
		pause()
		return
	if _escape_walk and sprite_frames.has_animation(&"walk"):
		if not _is_playing_clip(&"walk"):
			_play_clip(&"walk")
		_set_rate(1.0)
		return
	var backing := _is_backing_up(travel)
	var walking := speed > presentation.stop_speed or (backing and speed > RETREAT_START_SPEED)
	if walking and sprite_frames.has_animation(&"walk"):
		var gait := _gait_for(speed)
		_play_gait(gait)
		var rate := speed / _clip_reference(gait)
		if backing:
			rate = -maxf(absf(rate), RETREAT_MIN_PLAYBACK)
		_set_rate(rate)
	elif sprite_frames.has_animation(&"idle"):
		_gait = &"walk"
		if not _is_playing_clip(&"idle"):
			_play_clip(&"idle")
		_set_rate(1.0)


## The charge run plays frames 1–6 once, then frames 7–12 until the lance
## replaces them. A later sync never restarts the intro. The stationary
## wind-up has already started it, so the launch frame continues in place.
func _play_charge_run(speed: float) -> bool:
	if not _charge_run or not sprite_frames.has_animation(&"charge_run"):
		return false
	if not _charge_intro_started:
		_charge_intro_started = true
		_gait = &"charge_run"
		_play_clip(&"charge_run")
	elif animation == &"charge_run_intro" and not is_playing():
		_gait = &"charge_run"
		play(&"charge_run")
	elif not _is_playing_clip(&"charge_run"):
		_gait = &"charge_run"
		play(&"charge_run")
	var on_intro := animation == &"charge_run_intro"
	var locked := _charge_playback_scale(&"charge_run", _shown_charge_pace, on_intro)
	if locked >= 0.0:
		_set_rate(locked)
	else:
		_set_rate(maxf(speed / _clip_reference(&"charge_run"), 0.0))
	return true


## The strike clip's opening drawings are copies of gallop frames 7–10, then the
## older lance poses. The gallop may be on any beat of 7–12, so starting at
## frame 0 rewinds the cycle, and the fifth drawing snaps the lance off the
## horizontal shaft. Keep this sprite's copy of the strike, and put the next
## six gallop poses in front of the contact drawing. Frame 7 stays that
## contact drawing. The shared frames are left alone.
func _align_charge_strike_to_gallop() -> void:
	if animation != &"charge_run" or sprite_frames == null or presentation == null:
		return
	if not sprite_frames.has_animation(&"charge_run") or not sprite_frames.has_animation(&"charge"):
		return
	# The splice continues a gallop into a strike that names a later contact
	# drawing. A clip with no contact frame, such as the motion-test impact,
	# plays its own frames from the start. The live Warden strike still names one.
	var strike := presentation.clip(&"charge")
	if strike == null or strike.contact_frame <= strike.first_frame:
		return
	var loop_count := sprite_frames.get_frame_count(&"charge_run")
	if loop_count <= 0 or sprite_frames.get_frame_count(&"charge") < 7:
		return
	var copied := sprite_frames.duplicate() as SpriteFrames
	if copied == null:
		return
	var start := (frame + 1) % loop_count
	for step in 6:
		var texture := sprite_frames.get_frame_texture(&"charge_run", (start + step) % loop_count)
		if texture == null:
			return
		copied.set_frame(&"charge", step, texture)
	sprite_frames = copied


## Frames per second of the charge clips divided into the authored clip rate.
## Negative when this presentation keeps the travel-locked gallop.
## The intro stays on the launch rate. The loop and the lance follow the pace.
func _charge_playback_scale(clip_name: StringName, pace: float, intro: bool) -> float:
	if presentation == null or presentation.charge_animation_fps <= 0.0:
		return -1.0
	var clip := presentation.clip(clip_name)
	if clip == null or clip.fps <= 0.0:
		return -1.0
	var rate := presentation.charge_animation_fps
	if not intro:
		rate = _charge_frames_per_second(pace)
	return rate / clip.fps


func _charge_frames_per_second(pace: float) -> float:
	var floor_rate := presentation.charge_animation_fps
	var ceil_rate := presentation.charge_impact_animation_fps
	var launch := presentation.charge_launch_speed
	var top := presentation.charge_speed
	if ceil_rate <= floor_rate or top <= launch or launch <= 0.0:
		return floor_rate
	var blend := clampf((pace - launch) / (top - launch), 0.0, 1.0)
	return lerpf(floor_rate, ceil_rate, blend)


## Keeps the lance on the gallop's cadence after the run clears its pace.
func _apply_charge_strike_rate(pace: float) -> void:
	var rate := _charge_playback_scale(&"charge", pace, false)
	if pace > 0.0 and rate >= 0.0:
		_charge_strike_rate = rate
	elif _charge_strike_rate >= 0.0:
		rate = _charge_strike_rate
	if rate >= 0.0:
		_set_rate(rate)


## Ordinary movement uses the walk cycle. The Warden's walk cycle is her trot.
## The old gallop clip stays on the presentation and is not selected.
func _gait_for(_speed: float) -> StringName:
	return &"walk"


func _play_gait(gait: StringName) -> void:
	if _is_playing_clip(gait) and is_playing():
		_gait = gait
		return
	var continued := _walk_frame_continuing_charge() if gait == &"walk" else -1
	var phase := 0.0
	if continued < 0 and is_playing() and (animation == &"walk" or animation == &"gallop"):
		var count := maxi(1, sprite_frames.get_frame_count(animation))
		phase = (float(frame) + frame_progress) / float(count)
	_gait = gait
	_play_clip(gait)
	var next := maxi(1, sprite_frames.get_frame_count(animation))
	if continued >= 0:
		frame = mini(continued, next - 1)
		frame_progress = 0.0
		return
	var scaled := phase * float(next)
	frame = mini(int(scaled), next - 1)
	frame_progress = scaled - float(frame)


## Intro sheet frame that begins the stride. The lance is already on the
## charging line, and this is the first drawing whose foreleg has left the ground.
const CHARGE_LAUNCH_FRAME := 5


## Seconds the charge intro plays before that launch frame. Zero for units
## without a charge wind-up.
static func charge_windup_seconds(unit_id: StringName) -> float:
	var source := presentation_for(unit_id)
	if source == null or source.unit_id != &"warden" or source.charge_animation_fps <= 0.0:
		return 0.0
	return float(CHARGE_LAUNCH_FRAME) / source.charge_animation_fps


## The intro lowers the lance while the horse stays where the trot finished.
## Playback runs, so the launch frame arrives with the movement.
func _play_stationary_intro() -> void:
	if not sprite_frames.has_animation(&"charge_run"):
		return
	if not _charge_intro_started:
		_charge_intro_started = true
		_gait = &"charge_run"
		_play_clip(&"charge_run")
	var locked := _charge_playback_scale(&"charge_run", 0.0, true)
	if locked >= 0.0:
		_set_rate(locked)


## The simulation finishes whatever trot step is on screen. Record that step
## as distance along the stride so the stop lands on the cycle, not inside it.
func _note_trot_phase(unit: BattleUnit) -> void:
	if presentation == null or unit.charge_moving or unit.charge_closing:
		return
	if animation != &"walk" or not is_playing():
		return
	var clip := presentation.clip(&"walk")
	if clip == null or clip.stride_length <= 0.0:
		return
	var count := sprite_frames.get_frame_count(&"walk")
	if count <= 0:
		return
	unit.gait_travel = (float(frame) + frame_progress) / float(count) * clip.stride_length


## Walk frame to show when a charge clip gives way to the trot. -1 keeps the
## usual restart. The numbers are the trot frames whose hooves sit nearest the
## outgoing charge pose.
func _walk_frame_continuing_charge() -> int:
	if presentation == null or presentation.unit_id != &"warden":
		return -1
	if animation == &"charge_run_intro":
		return 0
	if animation == &"charge_run":
		var loop_frames := [8, 2, 10, 7, 3, 7]
		return loop_frames[posmod(frame, loop_frames.size())]
	if animation != &"charge":
		return -1
	if frame >= 8:
		return 10
	if frame >= 6:
		return 4
	return -1


func _is_backing_up(travel: Vector2) -> bool:
	if travel.length_squared() <= 0.0000001:
		return false
	var facing := Vector2.LEFT if _faces_left() else Vector2.RIGHT
	return travel.dot(facing) < 0.0


func unit_channeling() -> bool:
	var host := get_parent() as UnitView
	if host == null:
		return false
	return host.ritual_wants_channel()


func _faces_left() -> bool:
	var mirrored := presentation != null and presentation.mirror_artwork
	return flip_h != mirrored


func _apply_facing(facing: Vector2) -> void:
	var mirrored := presentation != null and presentation.mirror_artwork
	if facing.x < 0.0:
		flip_h = not mirrored
	elif facing.x > 0.0:
		flip_h = mirrored
	_plant_feet()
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
	_shadow.position = offset * shown + Vector2(_rear_shift(), 0.0)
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
	var finished_charge := _strike_clip == &"charge" and animation == &"charge"
	if _strike_clip != &"" and animation == _strike_clip:
		_attacking = false
		_clear_melee_lunge()
		if finished_charge:
			_charge_recover = 0.35
		elif _hold_recovered_strike():
			return
	elif animation == &"invocation":
		_invoking = false
		if unit_channeling():
			play_channel()
			return
	elif animation == &"hit":
		_hitting = false
	elif animation == &"stunned":
		return
	else:
		return
	_sync_locomotion(_last_speed, _last_travel)


static func _frames_key(source: UnitPresentation) -> String:
	if source.has_meta(&"frames_key"):
		return String(source.get_meta(&"frames_key"))
	if source.resource_path != "":
		return source.resource_path
	return String(source.unit_id)


static func _shared_frames(source: UnitPresentation) -> SpriteFrames:
	var key := _frames_key(source)
	if _frames_by_unit.has(key):
		return _frames_by_unit[key]
	var built := SpriteFrames.new()
	for entry in source.clips:
		if entry == null or entry.animation == &"":
			continue
		var split := entry.loop_from_frame > entry.first_frame and entry.loop_from_frame <= entry.last_frame
		if not split:
			var textures: Array[Texture2D] = []
			var durations: Array[float] = []
			var held := 0.0
			for index in range(entry.first_frame, entry.last_frame + 1):
				if entry.skips_frame(index):
					held += 1.0
					continue
				var texture := _load_frame(source, entry, index)
				if texture == null:
					continue
				textures.append(texture)
				durations.append(_shown_duration(entry, index, held))
				held = 0.0
			if held > 0.0 and not durations.is_empty():
				durations[durations.size() - 1] += held
			if textures.is_empty():
				continue
			_add(built, entry.animation, textures, entry.fps, entry.loop, durations)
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


## One shown frame, in animation-speed units. Recovery frames after the contact
## frame use recovery_fps, so the strike frame itself keeps the clip rate.
static func _shown_duration(entry: UnitClip, index: int, held: float) -> float:
	var span := 1.0 + held
	if entry.recovery_fps > entry.fps and entry.contact_frame > 0 and index > entry.contact_frame:
		span *= entry.fps / entry.recovery_fps
	return span


static func _add(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D], fps: float, looping: bool, durations: Array[float] = []) -> void:
	if frames.has_animation(animation_name):
		return
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looping)
	for index in textures.size():
		var duration := 1.0
		if index < durations.size():
			duration = durations[index]
		frames.add_frame(animation_name, textures[index], duration)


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
	var path := entry.sheet_path if entry.sheet_path != "" else "%s/%s/%s.png" % [source.frame_root, entry.folder, entry.file_prefix]
	if not ResourceLoader.exists(path):
		push_error("unit sprite: cannot load %s" % path)
		return null
	var sheet := load(path) as Texture2D
	if sheet == null:
		push_error("unit sprite: cannot load %s" % path)
		return null
	# Loose frames are numbered from 1. A sheet uses that same number, so
	# first_frame 4 is the fourth cell. Subtracting first_frame itself would
	# keep every clip glued to cell 0 and only change how many cells it takes.
	var cell := index - 1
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
