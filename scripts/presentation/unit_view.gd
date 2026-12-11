class_name UnitView
extends Node2D

signal attack_released
## Draws one soldier and animates it.
##
## Display only: it reads a BattleUnit's state every frame and never changes it.
## Units with a presentation resource use their frame sets. Every other unit
## keeps the placeholder shapes.
## All effects are cosmetic and each one means one thing:
##   attack -> a presented unit plays its attack clip; the body stays planted
##   damage -> ordinary damage jolts a few pixels. A significant hit plays the
##             unit's hit clip when it has one, and jolts when it does not.
##             A killing blow leaves the body to the death clip. The floater
##             shows the damage that was actually applied.
##   death  -> the body turns grey, shrinks and fades, and drops behind living units

## How long a unit with no attack clip stays planted after it commits.
const LUNGE_DURATION := 0.18
const JOLT_DISTANCE := 4.0
const JOLT_DURATION := 0.12
const DEATH_DURATION := 0.7
const DEATH_END_SCALE := 0.6

## Narrower than a body (28 px) so neighbouring health bars never overlap.
const BAR_SIZE := Vector2(24.0, 4.0)
const BAR_GAP := 6.0
## One text line above the health bar. The damage number uses it only while Charm shows.
const CHARM_LINE := 14.0
## Space between the Charm line and the bottom of the charge symbol.
## 7px keeps that 18px symbol on its existing centre.
const OVERHEAD_GAP := 7.0
const CHARM_FONT_SIZE := 12
const CHARM_COLOR := Color(0.98, 0.45, 0.72)
## The charge target used to draw a small gold symbol. The animated victim
## indicator now uses the same commitment, so the gold symbol is not painted.

const FRIENDLY_RING := Color(0.85, 0.93, 1.0)
const ENEMY_RING := Color(0.3, 0.08, 0.08)
## Team halo drawn just outside the body, so the same unit type (for example a
## Goblin) is easy to tell apart on the two sides.
const FRIENDLY_HALO := Color(0.3, 0.75, 1.0)
const ENEMY_HALO := Color(1.0, 0.3, 0.25)
const HALO_GAP := 3.0
const HALO_WIDTH := 3.0
const DEAD_COLOR := Color(0.35, 0.35, 0.35)
const BAR_BACKGROUND := Color(0.08, 0.08, 0.08, 0.85)
const BAR_FULL := Color(0.35, 0.85, 0.35)
const BAR_EMPTY := Color(0.9, 0.25, 0.2)

## Alive units draw above dead ones, so corpses never cover the fight.
const Z_ALIVE := 1
const Z_DEAD := 0

## Shared with the battlefield. Identity settings leave positions unchanged.
var projection: BattlefieldProjection = BattlefieldProjection.new()

var _unit: BattleUnit
var _jolt_remaining := 0.0
var _recoil_direction := Vector2.ZERO
## -1 while alive, then 0..1 over DEATH_DURATION.
var _death_progress := -1.0
var _floater: DamageFloater
var _drawn_health := -1
var _drawn_facing := Vector2.ZERO
var _drawn_bonus := -1.0
var _drawn_poison_token := 0
## Last painted Charm tenth. -1 means the indicator is hidden.
var _drawn_charm_tenths := -1
var _charge_marked := false
## Target id latched when this charge began. No target until the next commitment
## if she switches while the same run is still underway.
var _charge_mark_id := BattleUnit.NO_TARGET
var _charge_mark_wait := false
## True once this commitment has reached the stationary lance preparation.
var _charge_mark_shown := false
var _charm_paint_requests := 0
var _sprite: UnitBattleSprite
var _wheel_dust: BallistaWheelDust


func setup(unit: BattleUnit, shared: BattlefieldProjection = null) -> void:
	_unit = unit
	if shared != null:
		projection = shared
	position = projection.project(unit.position)
	z_index = Z_ALIVE
	_sprite = UnitBattleSprite.create_for(unit)
	if _sprite != null:
		_sprite.bind(self)
		_sprite.attack_released.connect(func() -> void: attack_released.emit())
	if unit.data != null and unit.data.id == &"ballista":
		_wheel_dust = BallistaWheelDust.new()
		_wheel_dust.name = "WheelDust"
		add_child(_wheel_dust)
	_floater = DamageFloater.new()
	_floater.name = "DamageFloater"
	_floater.z_index = 3
	add_child(_floater)
	_place_floater()
	queue_redraw()


func battle_unit_id() -> int:
	if _unit == null:
		return BattleUnit.NO_TARGET
	return _unit.id


func body_crown() -> float:
	if _sprite != null and _sprite.presentation != null:
		return _sprite.visual_crown()
	if _unit != null:
		return _unit.radius
	return BattleUnit.DEFAULT_RADIUS


func unit_facing() -> Vector2:
	if _unit == null:
		return Vector2.RIGHT
	return _unit.facing


func play_attack() -> void:
	if _sprite != null and _sprite.is_striking():
		return
	if _sprite != null:
		var clip_name := &"attack"
		if _unit != null and _unit.strike_animation != &"":
			clip_name = _unit.strike_animation
		_sprite.play_strike(clip_name)


## Starts MeleeLunge toward a target. Units without a configured distance stay planted.
## The unit's world position is not changed.
func begin_melee_lunge(target_position: Vector2, target_radius: float) -> void:
	if _sprite == null or _unit == null or _sprite.presentation == null:
		return
	var sheet := _sprite.presentation
	if sheet.melee_lunge_distance <= 0.0 or _unit.data == null:
		_sprite.begin_melee_lunge(Vector2.ZERO, -1.0, 0.0, 0.0, 0)
		return
	var clip_name := &"attack"
	if _unit.strike_animation != &"":
		clip_name = _unit.strike_animation
	var contact := UnitBattleSprite.clip_contact_seconds(_unit.data.id, clip_name)
	var attack := sheet.clip(clip_name)
	var frame_seconds := 0.0 if attack == null or attack.fps <= 0.0 else 1.0 / attack.fps
	# Lead moves only this sprite's step. Damage still uses the contact frame.
	contact = maxf(contact - float(sheet.melee_lunge_lead_frames) * frame_seconds, 0.0)
	var hold := float(sheet.melee_lunge_hold_frames) * frame_seconds
	var full := MeleeLunge.displacement(_unit.position, target_position, _unit.radius, target_radius, sheet.melee_lunge_distance, projection)
	_sprite.begin_melee_lunge(full, contact, sheet.melee_lunge_extend, sheet.melee_lunge_recover, sheet.melee_lunge_ease, hold)


## Call before play_hit() to say which way the blow pushes the sprite.
func set_recoil_direction(direction: Vector2) -> void:
	_recoil_direction = direction


func play_invocation() -> void:
	if _sprite != null:
		_sprite.play_invocation()


func shows_blood_drop() -> bool:
	return _unit != null and _unit.alive and _unit.attack_speed_bonus > 0.0 and _death_progress < 0.0


## True while this living soldier is poisoned. Immune soldiers never show it.
func shows_poison_mark() -> bool:
	return _unit != null and _unit.alive and not _unit.poison_immune and _unit.poison_remaining > 0.0 and _death_progress < 0.0


## The poison token last painted. Tests use it to confirm a redraw.
func observed_poison_token() -> int:
	return _drawn_poison_token


## True while this living soldier is Charmed. A corpse never shows the countdown.
func shows_charm() -> bool:
	return _unit != null and _unit.alive and _unit.charm_remaining > 0.0 and _death_progress < 0.0


## "♥ 9.8s", or empty when the indicator is hidden. One decimal place.
func charm_caption() -> String:
	var tenths := _charm_tenths()
	if tenths < 0:
		return ""
	return "♥ %.1fs" % (float(tenths) / 10.0)


## How many times a Charm change has been painted. Unchanged tenths do not add one.
func observed_charm_paints() -> int:
	return _charm_paint_requests


func _charm_tenths() -> int:
	if not shows_charm():
		return -1
	return maxi(0, int(round(_unit.charm_remaining * 10.0)))


## Money over this soldier. A second hit restarts the same effect.
func play_bribery() -> void:
	var host: Node = _sprite if _sprite != null else self
	var effect := host.get_node_or_null("Bribery") as BriberyEffect
	if effect == null or effect.is_queued_for_deletion():
		effect = BriberyEffect.new()
		effect.name = "Bribery"
		host.add_child(effect)
	effect.restart()


## The body's hit clip, with no damage number. A unit without that clip only slides.
func play_shove_reaction(direction: Vector2) -> void:
	if direction.length_squared() > 0.0001:
		_recoil_direction = direction
	if _unit == null or _unit.health <= 0 or _sprite == null:
		return
	_sprite.play_impact()


func play_hit(amount: int, is_critical: bool = false, impact: int = BattleSimulation.Impact.ORDINARY) -> void:
	# An active hit clip owns the body. Another blow only adds its number.
	# A killing blow leaves the body for the death clip.
	var living := _unit != null and _unit.health > 0
	if living and _sprite != null and _sprite.is_hit_reacting():
		pass
	elif living and _plays_significant_clip(impact):
		_jolt_remaining = 0.0
		_sprite.set_visual_jolt(Vector2.ZERO)
		# Invocation refuses the clip inside the sprite, so a cast stays put.
		_sprite.play_hit()
	elif living:
		_jolt_remaining = JOLT_DURATION
		_apply_visual_jolt()
	if _floater != null:
		_floater.spawn(amount, is_critical)
	_place_floater()
	queue_redraw()


func jolt_offset() -> Vector2:
	return _jolt_offset()


func shown_damage() -> PackedStringArray:
	if _floater == null:
		return PackedStringArray()
	return _floater.texts()


func play_death() -> void:
	_death_progress = 0.0
	z_index = Z_DEAD
	if _sprite != null:
		_sprite.play_death()


func _process(delta: float) -> void:
	if _unit == null:
		return

	var needs_redraw := false

	if _jolt_remaining > 0.0:
		_jolt_remaining = maxf(0.0, _jolt_remaining - delta)
		needs_redraw = true

	if _death_progress >= 0.0 and _death_progress < 1.0 and not _holds_death_frame():
		_death_progress = minf(1.0, _death_progress + delta / DEATH_DURATION)
		needs_redraw = true

	position = projection.project(_unit.position)

	if _sprite != null:
		if _sprite.is_striking() and _unit.flee_remaining > 0.0:
			_sprite.cancel_strike()
		_sprite.sync(_unit, delta)
		_sprite.apply_body(_shown_alpha(), false, _death_progress)
		_apply_visual_jolt()
	if _wheel_dust != null:
		_wheel_dust.follow(_unit, _sprite, delta)
	_place_floater()

	var numbers_done := _floater == null or _floater.texts().is_empty()
	if _death_progress >= 1.0 and numbers_done:
		visible = false
		set_process(false)
		return

	if _unit.health != _drawn_health or _unit.facing != _drawn_facing or _unit.flee_panic_remaining > 0.0 or not is_equal_approx(_unit.attack_speed_bonus, _drawn_bonus) or _unit.poison_token != _drawn_poison_token or _charm_tenths() != _drawn_charm_tenths or shows_charge_mark() != _charge_marked:
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	if _unit == null:
		return
	_drawn_health = _unit.health
	_drawn_facing = _unit.facing
	_drawn_bonus = _unit.attack_speed_bonus
	_drawn_poison_token = _unit.poison_token
	var charm_tenths := _charm_tenths()
	if charm_tenths != _drawn_charm_tenths:
		_charm_paint_requests += 1
	_drawn_charm_tenths = charm_tenths
	if _sprite != null:
		_sprite.queue_status()
		return

	var friendly := _unit.team == BattleUnit.Team.FRIENDLY
	var body_color := _unit.data.placeholder_color
	var ring_color := FRIENDLY_RING if friendly else ENEMY_RING
	var radius := _unit.radius
	var alpha := 1.0

	if _death_progress >= 0.0:
		var t := _death_progress
		var grey := minf(1.0, t * 2.0)
		body_color = body_color.lerp(DEAD_COLOR, grey)
		ring_color = ring_color.lerp(DEAD_COLOR, grey)
		radius *= lerpf(1.0, DEATH_END_SCALE, t)
		alpha = 1.0 - t
	body_color.a = alpha
	ring_color.a = alpha

	var halo_color := FRIENDLY_HALO if friendly else ENEMY_HALO
	halo_color.a = alpha

	var jolt := _jolt_offset()
	draw_circle(_ground_offset(Vector2(0.0, 4.0)), radius, Color(0.0, 0.0, 0.0, 0.25 * alpha))
	draw_arc(jolt, radius + HALO_GAP, 0.0, TAU, 32, halo_color, HALO_WIDTH, true)
	draw_circle(jolt, radius, body_color)
	draw_arc(jolt, radius, 0.0, TAU, 28, ring_color, 2.0, true)

	if _death_progress < 0.0:
		# Facing is a logical direction. Projecting it keeps the weapon on the
		# ground plane; at identity settings the vector is unchanged.
		var facing_visual := _ground_offset(_unit.facing)
		draw_line(jolt + facing_visual * radius * 0.3, jolt + facing_visual * (radius + 7.0), ring_color, 3.0, true)

		_paint_bar(self, radius, alpha)
		_paint_charm(self, radius, alpha)

	_paint_panic(self, radius)
	_paint_blood_drop(self, radius)
	_paint_poison_mark(self, radius)
	_paint_charge_mark(self, radius)


## Health bar and damage numbers for a presented sprite. The sprite covers this node's own draw.
func paint_combat_feedback(canvas: CanvasItem, crown: float) -> void:
	if _unit == null or _death_progress >= 1.0:
		return
	var alpha := _shown_alpha()
	if _death_progress < 0.0:
		_paint_bar(canvas, crown, alpha)
		_paint_charm(canvas, crown, alpha)
	_paint_panic(canvas, crown)
	_paint_blood_drop(canvas, crown)
	_paint_poison_mark(canvas, crown)
	_paint_charge_mark(canvas, crown)


func shows_charge_mark() -> bool:
	if _unit == null or not _unit.alive:
		return false
	var host := get_parent()
	if host == null:
		return false
	for child in host.get_children():
		var other := child as UnitView
		if other == null or other == self:
			continue
		if other.charge_mark_target() == _unit.id:
			return true
	return false


## The id this view is marking, or NO_TARGET. The mark appears when the
## stationary lance preparation begins. Starting the gallop does not clear it.
## It leaves when the lance lands, the charge is cancelled, or the target is gone.
func charge_mark_target() -> int:
	if _unit == null or not _unit.alive or not _charge_committed():
		_charge_mark_id = BattleUnit.NO_TARGET
		_charge_mark_wait = false
		_charge_mark_shown = false
		return BattleUnit.NO_TARGET
	if _charge_mark_wait:
		return BattleUnit.NO_TARGET
	if _charge_mark_id == BattleUnit.NO_TARGET:
		_charge_mark_id = _unit.charge_target
	elif _unit.charge_target != _charge_mark_id:
		_charge_mark_id = BattleUnit.NO_TARGET
		_charge_mark_wait = true
		_charge_mark_shown = false
		return BattleUnit.NO_TARGET
	if _unit.charge_hold > 0.0:
		_charge_mark_shown = true
	if not _charge_mark_shown:
		return BattleUnit.NO_TARGET
	return _charge_mark_id


func _charge_committed() -> bool:
	return _unit.charge_moving or _unit.charge_closing or _unit.charge_hold > 0.0 or _unit.charge_trot_left > 0.0


## Centre of a symbol whose bottom clears the health bar and the Charm line.
## The charge symbol's 18px size lands on the centre it has always used.
static func overhead_mark_center(crown: float, mark_height: float) -> Vector2:
	var bar_top := -crown - BAR_GAP - BAR_SIZE.y
	return Vector2(0.0, bar_top - CHARM_LINE - OVERHEAD_GAP - mark_height * 0.5)


## Records whether this body is the committed charge target. The picture is the
## victim indicator on the status node, in the same overhead slot.
func _paint_charge_mark(_canvas: CanvasItem, _crown: float) -> void:
	_charge_marked = shows_charge_mark()


func _paint_blood_drop(canvas: CanvasItem, crown: float) -> void:
	if not shows_blood_drop():
		return
	var anchor := Vector2(14.0, -crown - 14.0)
	if _sprite != null:
		var half := 18.0
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"idle") and _sprite.sprite_frames.get_frame_count(&"idle") > 0:
			var texture := _sprite.sprite_frames.get_frame_texture(&"idle", 0)
			if texture != null:
				half = texture.get_height() * 0.5 * _sprite.scale.y
		anchor = _sprite.position + Vector2(16.0, -half - 6.0)
	var drop := Color(0.72, 0.06, 0.08, 0.92)
	canvas.draw_colored_polygon(PackedVector2Array([
		anchor + Vector2(0.0, -5.0),
		anchor + Vector2(4.2, 2.2),
		anchor + Vector2(0.0, 5.2),
		anchor + Vector2(-4.2, 2.2),
	]), drop)
	canvas.draw_circle(anchor + Vector2(0.0, 2.4), 3.1, drop)


## Placeholder poison mark: a green-black wriggle with a few nodes, drawn on
## the opposite side of the health bar from the Blood Rain drop. Replace this
## painter with dedicated artwork later; callers should keep using it.
func _paint_poison_mark(canvas: CanvasItem, crown: float) -> void:
	if not shows_poison_mark():
		return
	var anchor := Vector2(-14.0, -crown - 14.0)
	if _sprite != null:
		var half := 18.0
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"idle") and _sprite.sprite_frames.get_frame_count(&"idle") > 0:
			var texture := _sprite.sprite_frames.get_frame_texture(&"idle", 0)
			if texture != null:
				half = texture.get_height() * 0.5 * _sprite.scale.y
		anchor = _sprite.position + Vector2(-16.0, -half - 6.0)
	var points := PackedVector2Array()
	for step in 9:
		var along := float(step) / 8.0
		points.append(anchor + Vector2(lerpf(-7.0, 7.0, along), sin(along * TAU * 1.5) * 3.2))
	canvas.draw_polyline(points, Color(0.05, 0.08, 0.04, 0.95), 3.2, true)
	canvas.draw_polyline(points, Color(0.42, 0.75, 0.18, 0.95), 1.5, true)
	canvas.draw_circle(points[1], 1.5, Color(0.05, 0.08, 0.04, 0.95))
	canvas.draw_circle(points[4], 1.8, Color(0.55, 0.82, 0.22, 0.95))
	canvas.draw_circle(points[7], 1.5, Color(0.05, 0.08, 0.04, 0.95))


func _paint_panic(canvas: CanvasItem, crown: float) -> void:
	if _unit == null or _unit.flee_panic_remaining <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var mark := Color(0.62, 0.78, 0.22)
	canvas.draw_string(font, Vector2(-5.0, -crown - 16.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, mark)


## Significant damage uses the dedicated clip. Ordinary damage, and a unit
## with no hit clip, keep the shared jolt. The old damage threshold is not read.
func _plays_significant_clip(impact: int) -> bool:
	if impact != BattleSimulation.Impact.SIGNIFICANT:
		return false
	if _sprite == null or _sprite.sprite_frames == null:
		return false
	return _sprite.sprite_frames.has_animation(&"hit")


func _holds_death_frame() -> bool:
	return _sprite != null and _sprite.presentation != null and _sprite.presentation.death_holds_frame and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"death")


func _shown_alpha() -> float:
	if _death_progress < 0.0:
		return 1.0
	return 1.0 - _death_progress


func _paint_bar(canvas: CanvasItem, crown: float, alpha: float) -> void:
	var ratio := float(_unit.health) / float(_unit.max_health)
	var bar_origin := Vector2(-BAR_SIZE.x * 0.5, -crown - BAR_GAP - BAR_SIZE.y)
	var background := Color(BAR_BACKGROUND, BAR_BACKGROUND.a * alpha)
	var fill := BAR_EMPTY.lerp(BAR_FULL, ratio)
	fill.a = alpha
	canvas.draw_rect(Rect2(bar_origin - Vector2.ONE, BAR_SIZE + Vector2(2.0, 2.0)), background)
	canvas.draw_rect(Rect2(bar_origin, Vector2(BAR_SIZE.x * ratio, BAR_SIZE.y)), fill)


## Centred on the health bar, one line above it. The baseline sits clear of the bar.
func _paint_charm(canvas: CanvasItem, crown: float, alpha: float) -> void:
	var text := charm_caption()
	if text.is_empty():
		return
	var font := ThemeDB.fallback_font
	var width := 64.0
	var bar_top := -crown - BAR_GAP - BAR_SIZE.y
	var origin := Vector2(-width * 0.5, bar_top - 3.0)
	var ink := CHARM_COLOR
	ink.a = alpha
	var shade := Color(0.1, 0.04, 0.08, alpha)
	canvas.draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, width, CHARM_FONT_SIZE, 3, shade)
	canvas.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, width, CHARM_FONT_SIZE, ink)


func _jolt_offset() -> Vector2:
	if _jolt_remaining <= 0.0 or _recoil_direction.length_squared() < 0.0001:
		return Vector2.ZERO
	var life := clampf(_jolt_remaining / JOLT_DURATION, 0.0, 1.0)
	var visual := _ground_offset(_recoil_direction.normalized())
	if visual.length_squared() < 0.0001:
		visual = _recoil_direction.normalized()
	else:
		visual = visual.normalized()
	return visual * JOLT_DISTANCE * life * life


func _apply_visual_jolt() -> void:
	if _sprite != null:
		_sprite.set_visual_jolt(_jolt_offset())


func _place_floater() -> void:
	if _floater == null or _unit == null:
		return
	var crown := _unit.radius
	if _sprite != null:
		crown = _sprite.visual_crown()
	var lift := CHARM_LINE if shows_charm() else 0.0
	_floater.position = Vector2(0.0, -crown - BAR_GAP - BAR_SIZE.y - 6.0 - lift)


## Logical offset mapped into this soldier's local view space.
func _ground_offset(logical_offset: Vector2) -> Vector2:
	return projection.project(logical_offset) - projection.project(Vector2.ZERO)
