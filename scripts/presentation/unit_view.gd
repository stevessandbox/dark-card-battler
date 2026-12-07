class_name UnitView
extends Node2D

signal attack_released
## Draws one soldier and animates it.
##
## Display only: it reads a BattleUnit's state every frame and never changes it.
## Units with a presentation resource use their frame sets. Every other unit
## keeps the placeholder shapes.
## All effects are cosmetic and each one means one thing:
##   attack -> the attacker lunges; a presented unit also plays its attack clip
##   damage -> the victim flashes white, recoils away from the attacker, and a
##             damage number floats up
##   death  -> the body turns grey, shrinks and fades, and drops behind living units

const LUNGE_DISTANCE := 8.0
const LUNGE_DURATION := 0.18
const RECOIL_DISTANCE := 5.0
const FLASH_DURATION := 0.12
const DEATH_DURATION := 0.7
const DEATH_END_SCALE := 0.6
const NUMBER_DURATION := 0.7
const NUMBER_RISE := 20.0
const NUMBER_FONT_SIZE := 14

## Narrower than a body (28 px) so neighbouring health bars never overlap.
const BAR_SIZE := Vector2(24.0, 4.0)
const BAR_GAP := 6.0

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
const FRIENDLY_NUMBER := Color(1.0, 0.55, 0.5)
const ENEMY_NUMBER := Color(1.0, 0.95, 0.6)

## Alive units draw above dead ones, so corpses never cover the fight.
const Z_ALIVE := 1
const Z_DEAD := 0

## Shared with the battlefield. Identity settings leave positions unchanged.
var projection: BattlefieldProjection = BattlefieldProjection.new()

var _unit: BattleUnit
var _lunge_remaining := 0.0
var _flash_remaining := 0.0
var _recoil_direction := Vector2.ZERO
## -1 while alive, then 0..1 over DEATH_DURATION.
var _death_progress := -1.0
## Floating damage numbers: { "text": String, "age": float }
var _numbers: Array[Dictionary] = []
var _drawn_health := -1
var _drawn_facing := Vector2.ZERO
var _sprite: UnitBattleSprite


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
	queue_redraw()


func unit_facing() -> Vector2:
	if _unit == null:
		return Vector2.RIGHT
	return _unit.facing


func play_attack() -> void:
	_lunge_remaining = LUNGE_DURATION
	if _sprite != null:
		_sprite.play_strike()


## Call before play_hit() to say which way the victim should recoil.
func set_recoil_direction(direction: Vector2) -> void:
	_recoil_direction = direction


func play_hit(amount: int) -> void:
	_flash_remaining = FLASH_DURATION
	_numbers.append({"text": str(amount), "age": 0.0})
	if _sprite != null:
		_sprite.play_hit()


func play_death() -> void:
	_death_progress = 0.0
	z_index = Z_DEAD
	if _sprite != null:
		_sprite.play_death()


func _process(delta: float) -> void:
	if _unit == null:
		return

	var offset := Vector2.ZERO
	var needs_redraw := false

	if _lunge_remaining > 0.0:
		_lunge_remaining = maxf(0.0, _lunge_remaining - delta)
		var progress := 1.0 - _lunge_remaining / LUNGE_DURATION
		offset += _unit.facing * sin(progress * PI) * LUNGE_DISTANCE
		needs_redraw = true

	if _flash_remaining > 0.0:
		_flash_remaining = maxf(0.0, _flash_remaining - delta)
		var progress := 1.0 - _flash_remaining / FLASH_DURATION
		offset += _recoil_direction * sin(progress * PI) * RECOIL_DISTANCE
		needs_redraw = true

	for i in range(_numbers.size() - 1, -1, -1):
		_numbers[i]["age"] += delta
		if _numbers[i]["age"] >= NUMBER_DURATION:
			_numbers.remove_at(i)
		needs_redraw = true

	if _death_progress >= 0.0 and _death_progress < 1.0:
		_death_progress = minf(1.0, _death_progress + delta / DEATH_DURATION)
		needs_redraw = true

	position = projection.project(_unit.position + offset)

	if _sprite != null:
		_sprite.sync(_unit, delta)
		_sprite.apply_body(_shown_alpha(), _flash_remaining > 0.0, _death_progress)

	if _death_progress >= 1.0 and _numbers.is_empty():
		visible = false
		set_process(false)
		return

	if _unit.health != _drawn_health or _unit.facing != _drawn_facing or _unit.flee_panic_remaining > 0.0:
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	if _unit == null:
		return
	_drawn_health = _unit.health
	_drawn_facing = _unit.facing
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
	elif _flash_remaining > 0.0:
		body_color = body_color.lerp(Color.WHITE, 0.75)
	body_color.a = alpha
	ring_color.a = alpha

	var halo_color := FRIENDLY_HALO if friendly else ENEMY_HALO
	halo_color.a = alpha

	draw_circle(_ground_offset(Vector2(0.0, 4.0)), radius, Color(0.0, 0.0, 0.0, 0.25 * alpha))
	draw_arc(Vector2.ZERO, radius + HALO_GAP, 0.0, TAU, 32, halo_color, HALO_WIDTH, true)
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, ring_color, 2.0, true)

	if _death_progress < 0.0:
		# Facing is a logical direction. Projecting it keeps the weapon on the
		# ground plane; at identity settings the vector is unchanged.
		var facing_visual := _ground_offset(_unit.facing)
		draw_line(facing_visual * radius * 0.3, facing_visual * (radius + 7.0), ring_color, 3.0, true)
		if _lunge_remaining > 0.0:
			var slash_alpha := _lunge_remaining / LUNGE_DURATION
			var angle := facing_visual.angle()
			draw_arc(facing_visual * (radius + 4.0), radius * 0.8, angle - 0.9, angle + 0.9, 10, Color(1.0, 1.0, 1.0, slash_alpha), 2.0, true)

		_paint_bar(self, radius, alpha)

	_paint_numbers(self, radius, alpha)
	_paint_panic(self, radius)


## Health bar and damage numbers for a presented sprite. The sprite covers this node's own draw.
func paint_combat_feedback(canvas: CanvasItem, crown: float) -> void:
	if _unit == null or _death_progress >= 1.0:
		return
	var alpha := _shown_alpha()
	if _death_progress < 0.0:
		_paint_bar(canvas, crown, alpha)
	_paint_numbers(canvas, crown, alpha)
	_paint_panic(canvas, crown)


func _paint_panic(canvas: CanvasItem, crown: float) -> void:
	if _unit == null or _unit.flee_panic_remaining <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var mark := Color(0.62, 0.78, 0.22)
	canvas.draw_string(font, Vector2(-5.0, -crown - 16.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, mark)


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


func _paint_numbers(canvas: CanvasItem, crown: float, alpha: float) -> void:
	var font := ThemeDB.fallback_font
	var friendly := _unit.team == BattleUnit.Team.FRIENDLY
	var number_color := FRIENDLY_NUMBER if friendly else ENEMY_NUMBER
	for number in _numbers:
		var age_ratio: float = number["age"] / NUMBER_DURATION
		var text_position := Vector2(-20.0, -crown - BAR_GAP - BAR_SIZE.y - 4.0 - NUMBER_RISE * age_ratio)
		var text_color := Color(number_color, (1.0 - age_ratio * age_ratio) * alpha)
		var outline_color := Color(0.0, 0.0, 0.0, text_color.a)
		canvas.draw_string_outline(font, text_position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40.0, NUMBER_FONT_SIZE, 4, outline_color)
		canvas.draw_string(font, text_position, number["text"], HORIZONTAL_ALIGNMENT_CENTER, 40.0, NUMBER_FONT_SIZE, text_color)


## Logical offset mapped into this soldier's local view space.
func _ground_offset(logical_offset: Vector2) -> Vector2:
	return projection.project(logical_offset) - projection.project(Vector2.ZERO)
