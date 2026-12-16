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
## A short slide away from the attack, then back. Visual only. Longer than a hit jolt, still brief.
const DODGE_DISTANCE := 28.0
const DODGE_OUT := 0.09
const DODGE_BACK := 0.16
const DEATH_DURATION := 0.7
const DEATH_END_SCALE := 0.6
## Brief red multiply on a root hit. Long enough to read, short enough to clear before the next tick.
const RITUAL_FLASH_SECONDS := 0.15
const RITUAL_FLASH_COLOR := Color(1.0, 0.08, 0.06)

## Narrower than a body (28 px) so neighbouring health bars never overlap.
const BAR_SIZE := Vector2(24.0, 4.0)
const BAR_GAP := 6.0
## Reserved line above the health bar. The charge symbol still clears it.
## Charm no longer paints a countdown in that line.
const CHARM_LINE := 14.0
## Space between the Charm line and the bottom of the charge symbol.
## 7px keeps that 18px symbol on its existing centre.
const OVERHEAD_GAP := 7.0
## Status pictures sit this far above the top of the health bar.
const STATUS_BAR_GAP := 8.0
## Side gap when more than one status picture is showing.
const STATUS_MARK_GAP := 6.0
## Burning and Poisoning already occupy the 8px band. Picture marks step over them.
const STATUS_STACK_LIFT := 22.0
## The charge target used to draw a small gold symbol. The animated victim
## indicator now uses the same commitment, so the gold symbol is not painted.

const FRIENDLY_RING := Color(0.85, 0.93, 1.0)
## Ground ring under a soldier the player has selected. Cooler and tighter than
## the Last Testament arc, and only drawn while that soldier is selected.
const SELECT_COLOR := Color(0.78, 0.9, 1.0, 0.95)
const SELECT_GAP := 10.0
const SELECT_WIDTH := 2.0
## Vertical squash of a ring drawn on the ground. The battlefield is seen from
## a low 2/3 angle, so a circle around the feet reads as a flat oval.
const GROUND_SQUASH := 0.5
## Downward mark above a soldier the player has ordered someone to attack.
## Crimson, and above the body, so it is not the selection ring or the Move cross.
const COMMAND_COLOR := Color(0.93, 0.22, 0.18, 0.95)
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
var _soldier_selected := false
var _command_target := false
var _defend_highlight := false
var _jolt_remaining := 0.0
var _recoil_direction := Vector2.ZERO
var _dodge_active := false
var _dodge_time := 0.0
var _dodge_direction := Vector2.ZERO
## -1 while alive, then 0..1 over DEATH_DURATION.
var _death_progress := -1.0
var _floater: DamageFloater
var _drawn_health := -1
var _drawn_facing := Vector2.ZERO
var _drawn_bonus := -1.0
var _drawn_barrier := -1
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
const _StatusIcons := preload("res://scripts/presentation/status_stack_icons.gd")
const _StatusMark := preload("res://scripts/presentation/status_mark.gd")
const FRENZY_MARK_PATH := "res://assets/art/blood_frenzy_indicator.png"
const FRENZY_AURA_MARK_PATH := "res://assets/units/goblin/shaman/source/shaman_blood_frenzy_indicator_original.png"
const BRIBE_MARK_PATH := "res://assets/art/bribed_indicator.png"
const TESTAMENT_MARK_PATH := "res://assets/art/last_testament_indicator.png"

var _sprite: UnitBattleSprite
var _wheel_dust: BallistaWheelDust
var _sand: HobgoblinSandSpray
var _blind: BlindIndicator
var _status_icons: _StatusIcons
var _frenzy_mark
var _frenzy_aura_mark
var _bribe_mark
var _testament_mark: Sprite2D
## Seconds left on the ritual damage tint. A new hit replaces it, so the colour cannot stack.
var _ritual_flash := 0.0
var _slide_from := Vector2.ZERO
var _slide_to := Vector2.ZERO
var _slide_time := 0.0
var _slide_active := false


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
		_sprite.tree_exiting.connect(_on_sprite_exiting)
	if unit.data != null and unit.data.id == &"ballista":
		_wheel_dust = BallistaWheelDust.new()
		_wheel_dust.name = "WheelDust"
		add_child(_wheel_dust)
	if unit.data != null and unit.data.id == &"hobgoblin":
		_sand = HobgoblinSandSpray.new()
		_sand.name = "SandSpray"
		# In front of this body, still sorted with the soldier. Damage numbers stay above it.
		_sand.z_index = 1
		add_child(_sand)
	_floater = DamageFloater.new()
	_floater.name = "DamageFloater"
	_floater.z_index = 3
	add_child(_floater)
	_status_icons = _StatusIcons.new()
	_status_icons.name = "StatusIcons"
	_status_icons.z_index = 2
	add_child(_status_icons)
	if _blind != null:
		_blind.free()
		_blind = null
	_place_floater()
	_sync_status_icons(0.0)
	_sync_blind_indicator(0.0)
	queue_redraw()


func battle_unit_id() -> int:
	if _unit == null:
		return BattleUnit.NO_TARGET
	return _unit.id


func soldier_selected() -> bool:
	return _soldier_selected


## Presentation only. The ring follows the view because it is drawn in local space.
func set_soldier_selected(selected: bool) -> void:
	if _soldier_selected == selected:
		return
	_soldier_selected = selected
	queue_redraw()


func command_target() -> bool:
	return _command_target


func defend_highlight() -> bool:
	return _defend_highlight


## Temporary presentation. Hovering a Defend marker lights that soldier. It does not select him.
func set_defend_highlight(active: bool) -> void:
	if _defend_highlight == active:
		return
	_defend_highlight = active
	queue_redraw()


## Presentation only. Cleared when that Attack order is gone or the soldier is not a living hostile.
func set_command_target(marked: bool) -> void:
	if _command_target == marked:
		return
	_command_target = marked
	queue_redraw()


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


## Draws a presentation that battle does not load for this unit, then leaves it on the caller.
func attach_presentation(source: UnitPresentation) -> void:
	if source == null or _sprite != null:
		return
	var sprite := UnitBattleSprite.new()
	sprite.presentation = source.duplicate(true) as UnitPresentation
	sprite.presentation.set_meta(&"frames_key", source.resource_path if source.resource_path != "" else String(source.unit_id))
	_sprite = sprite
	sprite.bind(self)


func play_stunned() -> void:
	if _sprite != null:
		_sprite.play_stunned()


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


## True while a channel loop is actually running. Blood Ritual does not start one.
func ritual_wants_channel() -> bool:
	return _unit != null and _unit.channeling


## The old poison squiggle stays off. Stack icons are sprites, not this mark.
func shows_poison_mark() -> bool:
	return false


func status_icon_count() -> int:
	if _status_icons == null:
		return 0
	return _status_icons.icon_count()


func status_icon_kinds() -> Array[int]:
	if _status_icons == null:
		return []
	return _status_icons.icon_kinds()


func status_icon_positions() -> Array[Vector2]:
	if _status_icons == null:
		return []
	return _status_icons.icon_positions()


func status_icon_frames() -> Array[int]:
	if _status_icons == null:
		return []
	return _status_icons.icon_frames()


func status_icon_textures() -> Array[String]:
	if _status_icons == null:
		return []
	return _status_icons.icon_textures()


## One eye above a blinded soldier. A refresh keeps that node. Death drops it
## at once. Expiry fades it, then frees it.
func _sync_blind_indicator(delta: float) -> void:
	if _unit == null:
		return
	if not _unit.alive:
		if _blind != null:
			var dead_mark := _blind
			_blind = null
			dead_mark.free()
		return
	var active := _unit.blind_remaining > 0.0
	if not active and _blind == null:
		return
	if _blind == null:
		_blind = BlindIndicator.new()
		_blind.name = "BlindIndicator"
		_blind.z_index = 2
		add_child(_blind)
	_blind.show_application(_unit.blind_application)
	_blind.follow(active, delta, body_crown())
	if _blind.retired():
		var finished := _blind
		_blind = null
		finished.free()


func _sync_status_icons(delta: float) -> void:
	if _status_icons == null or _unit == null:
		return
	_status_icons.sync(_unit, delta, body_crown())


func _sync_status_marks(delta: float) -> void:
	if _unit == null:
		return
	if not _unit.alive:
		_dismiss_mark(_frenzy_mark)
		_dismiss_mark(_frenzy_aura_mark)
		_dismiss_mark(_bribe_mark)
		return
	var frenzy: StatusApplication = _unit.frenzy_application
	var bribed := shows_charm()
	var bribe: StatusApplication = _unit.charm_application if bribed else null
	if bribed and bribe == null:
		bribe = StatusApplication.make_bribe(&"bribe", "Bribe", BattleUnit.NO_TARGET, "")
	# The handshake sits on the centre line. Frenzy steps aside only while both show.
	var frenzy_slot := 1 if bribed else 0
	_frenzy_mark = _follow_mark(_frenzy_mark, "FrenzyMark", FRENZY_MARK_PATH, frenzy, frenzy_slot, delta)
	if _unit.frenzy_bonus > 0.0 or (_frenzy_aura_mark != null and is_instance_valid(_frenzy_aura_mark)):
		var emitted: StatusApplication = null
		if _unit.frenzy_bonus > 0.0 and not _unit.ritual_holding:
			emitted = StatusApplication.make_frenzy_aura(_unit.frenzy_bonus)
		_frenzy_aura_mark = _follow_mark(_frenzy_aura_mark, "FrenzyAuraMark", FRENZY_AURA_MARK_PATH, emitted, 0, delta)
	_bribe_mark = _follow_mark(_bribe_mark, "BribeMark", BRIBE_MARK_PATH, bribe, 0, delta)


func _follow_mark(mark, node_name: String, path: String, application: StatusApplication, slot: int, delta: float):
	if mark == null or not is_instance_valid(mark):
		mark = _StatusMark.new()
		mark.name = node_name
		mark.z_index = 2
		mark.setup(path)
		add_child(mark)
	mark.follow(application, body_crown(), slot, delta)
	return mark


func _dismiss_mark(mark) -> void:
	if mark != null and is_instance_valid(mark):
		mark.dismiss()


## Golden orb while Last Testament's barrier is up. The tooltip leaves with it.
func _sync_testament_mark(delta: float) -> void:
	if _unit != null and not _unit.alive:
		_dismiss_mark(_testament_mark)
		return
	var application: StatusApplication = null
	if _unit != null and _unit.testament_warded():
		var caster := ""
		if _unit.data != null:
			caster = _unit.data.display_name
		application = StatusApplication.make_testament(_unit.testament_barrier, _unit.testament_barrier_max, _unit.testament_remaining, caster)
	_testament_mark = _follow_mark(_testament_mark, "TestamentMark", TESTAMENT_MARK_PATH, application, 0, delta)


## Centres every visible picture mark as one row, 8px above the health bar.
## A Burning or Poisoning row already uses that band, so the pictures step above it.
func _layout_status_marks() -> void:
	var row: Array = []
	for mark in [_bribe_mark, _frenzy_mark, _frenzy_aura_mark, _testament_mark]:
		if mark != null and is_instance_valid(mark) and mark.visible:
			row.append(mark)
	if row.is_empty():
		return
	var lift := 0.0
	if _status_icons != null and _status_icons.icon_count() > 0:
		lift = STATUS_STACK_LIFT
	var widths: Array[float] = []
	var total := 0.0
	for mark in row:
		var width := float(mark.drawn_width())
		widths.append(width)
		total += width
	if row.size() > 1:
		total += STATUS_MARK_GAP * float(row.size() - 1)
	var cursor := -total * 0.5
	for index in row.size():
		var mark = row[index]
		var center := status_mark_center(body_crown(), float(mark.drawn_height()))
		mark.position = center + Vector2(cursor + widths[index] * 0.5, -lift)
		cursor += widths[index] + STATUS_MARK_GAP


## The poison token last painted. Tests use it to confirm a redraw.
func observed_poison_token() -> int:
	return _drawn_poison_token


## True while this living soldier is Charmed. The Bribed mark is the only indicator.
func shows_charm() -> bool:
	return _unit != null and _unit.alive and _unit.charm_remaining > 0.0 and _death_progress < 0.0


## Charm has no overhead caption. The handshake mark carries the status.
func charm_caption() -> String:
	return ""


## How many times a Charm change has been painted. Unchanged tenths do not add one.
func observed_charm_paints() -> int:
	return _charm_paint_requests


func _charm_tenths() -> int:
	if not shows_charm():
		return -1
	return maxi(0, int(round(_unit.charm_remaining * 10.0)))


## Soft glow on a soldier who was just healed. A second heal restarts it.
func play_gentle_heal() -> void:
	var effect := get_node_or_null("GentleHeal") as GentleHeal
	if effect == null or effect.is_queued_for_deletion():
		effect = GentleHeal.new()
		effect.name = "GentleHeal"
		add_child(effect)
	effect.fit_to(_recipient_visual_scale())
	effect.restart()


## Presented soldiers use their visual scale. A placeholder uses its body
## height against the Knight sprite, which is the healing effect's reference.
func _recipient_visual_scale() -> float:
	if _sprite != null and _sprite.presentation != null:
		return _sprite.presentation.visual_scale
	var body := GentleHeal.KNIGHT_BODY_HEIGHT
	if _unit != null:
		body = _unit.radius * 2.0
	return GentleHeal.KNIGHT_VISUAL * body / GentleHeal.KNIGHT_BODY_HEIGHT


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
	if _unit != null and _unit.testament_casting():
		return
	if direction.length_squared() > 0.0001:
		_recoil_direction = direction
	if _unit == null or _unit.health <= 0 or _sprite == null:
		return
	_sprite.play_impact()


func play_hit(amount: int, is_critical: bool = false, impact: int = BattleSimulation.Impact.ORDINARY, absorbed: bool = false) -> void:
	# The activation pose keeps the body. A swallowed hit still prints ABSORB.
	if _unit != null and _unit.testament_casting() and not absorbed:
		return
	# An active hit clip owns the body. Another blow only adds its number.
	# A killing blow leaves the body for the death clip.
	var living := _unit != null and _unit.health > 0 and not (_unit.testament_casting() and absorbed)
	if living and _sprite != null and _sprite.is_hit_reacting():
		pass
	elif living and _plays_significant_clip(impact) and not _unit.testament_casting():
		_jolt_remaining = 0.0
		_sprite.set_visual_jolt(Vector2.ZERO)
		# Invocation refuses the clip inside the sprite, so a cast stays put.
		_sprite.play_hit()
	elif living:
		_jolt_remaining = JOLT_DURATION
		_apply_visual_jolt()
	if _floater != null:
		if absorbed:
			_floater.spawn_absorb(amount)
		else:
			_floater.spawn(amount, is_critical)
	_place_floater()
	queue_redraw()


const BLEED_MARK_COLOR := Color(0.92, 0.16, 0.16)
const BUFF_MARK_COLOR := Color(0.62, 0.78, 1.0)
const DAZE_MARK_COLOR := Color(0.78, 0.62, 0.95)
const POSTURE_MARK_COLOR := Color(0.55, 0.78, 0.62)
const BLIND_MARK_COLOR := Color(0.93, 0.78, 0.42)
const STIR_MARK_COLOR := Color(0.62, 0.72, 0.28)
const BLOODY_MARK_COLOR := Color(0.78, 0.18, 0.18)
const WICKED_MARK_COLOR := Color(0.72, 0.48, 0.86)
const FLAMES_MARK_COLOR := Color(0.95, 0.48, 0.16)
const BETRAYAL_MARK_COLOR := Color(0.9, 0.4, 0.62)


## One red label per Bleeding stack. Poison keeps the green droplet row.
func sync_bleed_marks(count: int) -> void:
	var existing: Array[Label] = []
	for child in get_children():
		if String(child.name).begins_with("BleedMark"):
			existing.append(child as Label)
	while existing.size() > count:
		var extra: Label = existing.pop_back()
		if extra != null:
			extra.free()
	var crown := 140.0
	var sprite := get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite != null:
		crown = sprite.visual_crown()
	for index in count:
		var mark: Label
		if index < existing.size():
			mark = existing[index]
		else:
			mark = Label.new()
			mark.name = "BleedMark%d" % index
			mark.text = "Bleed"
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.z_index = 5
			mark.add_theme_font_size_override("font_size", 14)
			mark.add_theme_color_override("font_color", BLEED_MARK_COLOR)
			add_child(mark)
		mark.position = Vector2(-28.0 + float(index) * 36.0, -crown - 52.0)
		mark.visible = true


## Walk from the old ground point to the position CardBattle already stored.
func begin_escape_slide(from_world: Vector2) -> void:
	_slide_from = projection.project(from_world)
	_slide_to = projection.project(_unit.position if _unit != null else from_world)
	_slide_time = 0.0
	_slide_active = true
	if _sprite != null:
		_sprite.set_escape_walk(true)


func escape_sliding() -> bool:
	return _slide_active


## One orange label while this Solace unit may strike twice.
func sync_flames_mark(show: bool) -> void:
	var mark := get_node_or_null("FlamesMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "FlamesMark"
		mark.text = "Flames"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", FLAMES_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(48.0, -crown - 140.0)
	mark.visible = true


## One violet label while this Goblin will flee the next damaging card.
func sync_wicked_mark(show: bool) -> void:
	var mark := get_node_or_null("WickedMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "WickedMark"
		mark.text = "Skittish"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", WICKED_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(-20.0, -crown - 118.0)
	mark.visible = true


## One rose label while this unit may turn on the Goblin who spooked him.
func sync_betrayal_mark(show: bool) -> void:
	var mark := get_node_or_null("BetrayalMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "BetrayalMark"
		mark.text = "I don't think so!"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 12)
		mark.add_theme_color_override("font_color", BETRAYAL_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(-96.0, -crown - 140.0)
	mark.visible = true


## One red label while this Goblin's cards deal 20% more damage.
func sync_bloody_mark(show: bool) -> void:
	var mark := get_node_or_null("BloodyMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "BloodyMark"
		mark.text = "Bloody"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", BLOODY_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(36.0, -crown - 96.0)
	mark.visible = true


## One murky label while this unit may evade incoming damaging cards.
func sync_stir_mark(show: bool) -> void:
	var mark := get_node_or_null("StirMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "StirMark"
		mark.text = "Stirring"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", STIR_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(-78.0, -crown - 96.0)
	mark.visible = true


## One sand-colored label while this unit will miss with damaging cards on their next turn.
func sync_blind_mark(show: bool) -> void:
	var mark := get_node_or_null("BlindMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "BlindMark"
		mark.text = "Blind"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", BLIND_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(-70.0, -crown - 74.0)
	mark.visible = true


## One violet label while this unit's next damaging card may miss.
func sync_daze_mark(show: bool) -> void:
	var mark := get_node_or_null("DazeMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "DazeMark"
		mark.text = "Dazed"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", DAZE_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var body := get_node_or_null("UnitSprite") as UnitBattleSprite
	if body != null:
		crown = body.visual_crown()
	mark.position = Vector2(8.0, -crown - 74.0)
	mark.visible = true


## One green label while enemy attack cards deal 10% less damage to this unit.
func sync_posture_mark(show: bool) -> void:
	var mark := get_node_or_null("PostureMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "PostureMark"
		mark.text = "Guarded"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", POSTURE_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var sprite := get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite != null:
		crown = sprite.visual_crown()
	mark.position = Vector2(-18.0, -crown - 96.0)
	mark.visible = true


## One blue label while this unit's next damaging card is increased.
func sync_buff_mark(show: bool) -> void:
	var mark := get_node_or_null("BuffMark") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "BuffMark"
		mark.text = "Empowered"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 5
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", BUFF_MARK_COLOR)
		add_child(mark)
	var crown := 140.0
	var sprite := get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite != null:
		crown = sprite.visual_crown()
	mark.position = Vector2(-46.0, -crown - 74.0)
	mark.visible = true


## Card-battle Bleeding tick. Red number, no hit clip.
func show_bleed_damage(amount: int) -> void:
	if _floater != null:
		_floater.spawn_bleed(amount)
	_place_floater()
	queue_redraw()


## Card-battle Poison tick. Green number, no hit clip.
func show_poison_damage(amount: int) -> void:
	if _floater != null:
		_floater.spawn_poison(amount)
	_place_floater()
	queue_redraw()


## A direct attack failed its hit check. No jolt and no hit clip.
## Green +N for Divine Healing. Zero is still shown, as +0.
func show_heal(amount: int) -> void:
	if _floater != null:
		_floater.spawn_heal(amount)
	_place_floater()
	queue_redraw()


func show_miss() -> void:
	if _floater != null:
		_floater.spawn_miss()
	_place_floater()
	queue_redraw()


## The defender avoided a hit that would have landed. The body slides away and
## back without changing animation or the soldier's world position.
func play_dodge(away: Vector2) -> void:
	if away.length_squared() > 0.0001:
		_dodge_direction = away.normalized()
	else:
		_dodge_direction = Vector2.RIGHT
	_dodge_active = true
	_dodge_time = 0.0
	if _floater != null:
		_floater.spawn_dodge()
	_place_floater()
	_apply_visual_jolt()
	queue_redraw()


func dodge_offset() -> Vector2:
	return _dodge_offset()


## Multiplies the sprite. The ritual glow stays on the material, and a finished flash is white again.
func _on_sprite_exiting() -> void:
	_ritual_flash = 0.0
	if _sprite != null and is_instance_valid(_sprite):
		_sprite.self_modulate = Color.WHITE
	_sprite = null
	if _sand != null:
		_sand.clear()


func _apply_ritual_flash() -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		_ritual_flash = 0.0
		return
	var weight := 0.0
	if RITUAL_FLASH_SECONDS > 0.0:
		weight = clampf(_ritual_flash / RITUAL_FLASH_SECONDS, 0.0, 1.0)
	_sprite.self_modulate = Color.WHITE.lerp(RITUAL_FLASH_COLOR, weight)


func jolt_offset() -> Vector2:
	return _jolt_offset()


func shown_damage() -> PackedStringArray:
	if _floater == null:
		return PackedStringArray()
	return _floater.texts()


## The body's hit clip when a Blood Ritual orb arrives. Playback stays with that clip.
func play_ritual_arrival() -> void:
	if _unit == null or _unit.health <= 0 or _sprite == null or not is_instance_valid(_sprite):
		return
	_sprite.play_hit()


## Tints this soldier red. Another successful root hit starts the tint over.
func flash_ritual_damage() -> void:
	_ritual_flash = RITUAL_FLASH_SECONDS
	_apply_ritual_flash()


func play_death() -> void:
	_death_progress = 0.0
	z_index = Z_DEAD
	if _sprite != null:
		_sprite.play_death()


## Simulation time for this frame. Real frame time when this soldier is not on a battlefield.
func _combat_motion(frame_delta: float) -> float:
	var battle := BattleHost.find(self)
	if battle == null:
		return frame_delta
	return battle.combat_delta(frame_delta)


func _process(delta: float) -> void:
	if _unit == null:
		return
	var motion := _combat_motion(delta)

	var needs_redraw := false

	if _jolt_remaining > 0.0:
		_jolt_remaining = maxf(0.0, _jolt_remaining - motion)
		needs_redraw = true
	if _dodge_active:
		_dodge_time += motion
		if _dodge_time >= DODGE_OUT + DODGE_BACK:
			_dodge_active = false
			_dodge_time = 0.0
		needs_redraw = true
	if _ritual_flash > 0.0:
		_ritual_flash = maxf(0.0, _ritual_flash - motion)

	if _death_progress >= 0.0 and _death_progress < 1.0 and not _holds_death_frame():
		_death_progress = minf(1.0, _death_progress + motion / DEATH_DURATION)
		needs_redraw = true

	position = projection.project(_unit.position)
	if _slide_active:
		_slide_time += delta
		var weight := clampf(_slide_time / 0.5, 0.0, 1.0)
		position = _slide_from.lerp(projection.project(_unit.position), weight)
		if weight >= 1.0:
			_slide_active = false
			if _sprite != null:
				_sprite.set_escape_walk(false)
	_sync_status_icons(motion)
	_sync_blind_indicator(motion)
	_sync_status_marks(motion)
	_sync_testament_mark(motion)
	_layout_status_marks()

	if _sprite != null:
		if _sprite.is_striking() and _unit.flee_remaining > 0.0:
			_sprite.cancel_strike()
		var battle := BattleHost.find(self)
		var steps := -1
		var hold := false
		if battle != null:
			var scale := 1.0
			if battle.simulation_paused():
				scale = 0.0
			elif battle.simulation_steps() >= 0:
				scale = battle.simulation_speed()
			_sprite.set_time_scale(scale)
			steps = battle.simulation_steps()
			# A frame with no tick keeps the gait only while the fight is still
			# running. After victory every frame has no tick, so holding would
			# leave a soldier walking in place.
			hold = steps == 0 and battle.battle_is_ongoing()
		_sprite.sync(_unit, motion, hold, steps)
		_sprite.apply_body(_shown_alpha(), false, _death_progress)
		_apply_ritual_flash()
		_apply_visual_jolt()
	if _wheel_dust != null:
		_wheel_dust.follow(_unit, _sprite, motion)
	if _sand != null:
		_sand.follow(_unit, _sprite, motion)
	_place_floater()

	var numbers_done := _floater == null or _floater.texts().is_empty()
	if _death_progress >= 1.0 and numbers_done:
		visible = false
		set_process(false)
		return

	if _unit.health != _drawn_health or _unit.facing != _drawn_facing or _unit.flee_panic_remaining > 0.0 or not is_equal_approx(_unit.attack_speed_bonus, _drawn_bonus) or _unit.poison_token != _drawn_poison_token or _charm_tenths() != _drawn_charm_tenths or shows_charge_mark() != _charge_marked or _unit.testament_barrier != _drawn_barrier:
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
	_drawn_barrier = _unit.testament_barrier
	if _unit.testament_warded():
		_draw_ground_ring(Vector2.ZERO, _unit.radius + 8.0, Color(0.95, 0.84, 0.45, 0.9), 2.5)
	if _unit.alive and (_soldier_selected or _defend_highlight):
		_draw_ground_ring(Vector2.ZERO, _unit.radius + SELECT_GAP, SELECT_COLOR, SELECT_WIDTH)
	if _command_target and _unit.alive:
		var tip := Vector2(0.0, -body_crown() - 10.0)
		draw_line(tip + Vector2(-8.0, -11.0), tip, COMMAND_COLOR, 2.5)
		draw_line(tip + Vector2(8.0, -11.0), tip, COMMAND_COLOR, 2.5)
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
	_draw_ground_disc(_ground_offset(Vector2(0.0, 4.0)), radius, Color(0.0, 0.0, 0.0, 0.25 * alpha))
	draw_arc(jolt, radius + HALO_GAP, 0.0, TAU, 32, halo_color, HALO_WIDTH, true)
	draw_circle(jolt, radius, body_color)
	draw_arc(jolt, radius, 0.0, TAU, 28, ring_color, 2.0, true)

	if _death_progress < 0.0:
		# Facing is a logical direction. Projecting it keeps the weapon on the
		# ground plane; at identity settings the vector is unchanged.
		var facing_visual := _ground_offset(_unit.facing)
		draw_line(jolt + facing_visual * radius * 0.3, jolt + facing_visual * (radius + 7.0), ring_color, 3.0, true)

		_paint_bar(self, radius, alpha)

	_paint_panic(self, radius)
	_paint_charge_mark(self, radius)


## Health bar and damage numbers for a presented sprite. The sprite covers this node's own draw.
func paint_combat_feedback(canvas: CanvasItem, crown: float) -> void:
	if _unit == null or _death_progress >= 1.0:
		return
	var alpha := _shown_alpha()
	if _death_progress < 0.0:
		_paint_bar(canvas, crown, alpha)
	_paint_panic(canvas, crown)
	_paint_charge_mark(canvas, crown)


## A ground circle, squashed so it lies on the battlefield instead of facing the camera.
func _draw_ground_ring(center: Vector2, radius: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var steps := 32
	for step in steps:
		var angle := TAU * float(step) / float(steps)
		points.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * GROUND_SQUASH))
	points.append(points[0])
	draw_polyline(points, color, width, true)


func _draw_ground_disc(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	var steps := 24
	for step in steps:
		var angle := TAU * float(step) / float(steps)
		points.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * GROUND_SQUASH))
	draw_colored_polygon(points, color)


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


## Centre of a status picture whose bottom sits STATUS_BAR_GAP above the health bar.
static func status_mark_center(crown: float, mark_height: float) -> Vector2:
	var bar_top := -crown - BAR_GAP - BAR_SIZE.y
	return Vector2(0.0, bar_top - STATUS_BAR_GAP - mark_height * 0.5)


## Records whether this body is the committed charge target. The picture is the
## victim indicator on the status node, in the same overhead slot.
func _paint_charge_mark(_canvas: CanvasItem, _crown: float) -> void:
	_charge_marked = shows_charge_mark()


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


func _dodge_offset() -> Vector2:
	if not _dodge_active or _dodge_direction.length_squared() < 0.0001:
		return Vector2.ZERO
	var weight := 0.0
	if _dodge_time <= DODGE_OUT:
		weight = smoothstep(0.0, 1.0, _dodge_time / DODGE_OUT)
	else:
		var back := (_dodge_time - DODGE_OUT) / DODGE_BACK
		weight = 1.0 - smoothstep(0.0, 1.0, clampf(back, 0.0, 1.0))
	var visual := _ground_offset(_dodge_direction)
	if visual.length_squared() < 0.0001:
		visual = _dodge_direction
	else:
		visual = visual.normalized()
	return visual * DODGE_DISTANCE * weight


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
	if _sprite == null:
		return
	_sprite.set_visual_jolt(_jolt_offset())
	_sprite.set_visual_dodge(_dodge_offset())


func _place_floater() -> void:
	if _floater == null or _unit == null:
		return
	var crown := _unit.radius
	if _sprite != null:
		crown = _sprite.visual_crown()
	_floater.position = Vector2(0.0, -crown - BAR_GAP - BAR_SIZE.y - 6.0)


## Logical offset mapped into this soldier's local view space.
func _ground_offset(logical_offset: Vector2) -> Vector2:
	return projection.project(logical_offset) - projection.project(Vector2.ZERO)
