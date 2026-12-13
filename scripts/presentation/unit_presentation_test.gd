extends Control
## Side-by-side Knight, Slimebug, Scumbucket, Human Slave and Scumqueen presentation lab.
##
## Not used by the campaign. Open this scene directly. Scale and ground offset
## change the in-memory presentation only; the imported frames stay as they are.
## The knight animation lab remains a separate scene.
## Scumbucket, the Slave and the Scumqueen are loaded from in-memory ids so the
## shared sprite can show each presentation without a combat unit.

const GROUND_Y := 640.0
const KNIGHT_X := 130.0
const SLIME_X := 360.0
const SCUM_X := 590.0
const SLAVE_X := 830.0
const QUEEN_X := 1080.0
const SCALE_PRESETS: Array[float] = [0.35, 0.5, 0.75, 1.0, 1.25]

@onready var _status: Label = %StatusLabel

var _views: Array[UnitView] = []
var _units: Array[BattleUnit] = []
var _selected := 0
var _marching := false


func _ready() -> void:
	var sim := BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var strike: AbilityData = load("res://data/abilities/strike.tres")
	_add_unit(sim, load("res://data/units/knight.tres"), strike, Vector2(KNIGHT_X, GROUND_Y))
	_add_unit(sim, load("res://data/units/slimebug.tres"), strike, Vector2(SLIME_X, GROUND_Y))
	_add_unit(sim, _scumbucket_harness(), strike, Vector2(SCUM_X, GROUND_Y))
	_add_unit(sim, _slave_harness(), strike, Vector2(SLAVE_X, GROUND_Y))
	_add_unit(sim, _scumqueen_harness(), strike, Vector2(QUEEN_X, GROUND_Y))
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			print("presentation lab: knight, slimebug, scumbucket, slave and scumqueen")
			get_tree().quit(0)
		else:
			push_error("presentation lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if not _marching:
		return
	for index in _units.size():
		var unit := _units[index]
		unit.position.x += unit.facing.x * unit.move_speed * delta
		_views[index].position = Vector2(unit.position.x, GROUND_Y)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_TAB:
			_selected = (_selected + 1) % _units.size()
			_refresh_status()
		KEY_LEFT:
			_face(Vector2.LEFT)
		KEY_RIGHT:
			_face(Vector2.RIGHT)
		KEY_SPACE:
			_marching = false
			_views[_selected].play_attack()
		KEY_H:
			_marching = false
			_views[_selected].play_hit(3)
		KEY_J:
			_marching = false
			_views[_selected].play_hit(_heavy_hit_amount(), false, BattleSimulation.Impact.SIGNIFICANT)
		KEY_K:
			_marching = false
			_views[_selected].play_death()
		KEY_W:
			_marching = true
		KEY_I:
			_marching = false
		KEY_BRACKETLEFT:
			_nudge_scale(-0.05)
		KEY_BRACKETRIGHT:
			_nudge_scale(0.05)
		KEY_COMMA:
			_nudge_ground(-1.0)
		KEY_PERIOD:
			_nudge_ground(1.0)
		KEY_1, KEY_KP_1:
			_set_scale(SCALE_PRESETS[0])
		KEY_2, KEY_KP_2:
			_set_scale(SCALE_PRESETS[1])
		KEY_3, KEY_KP_3:
			_set_scale(SCALE_PRESETS[2])
		KEY_4, KEY_KP_4:
			_set_scale(SCALE_PRESETS[3])
		KEY_5, KEY_KP_5:
			_set_scale(SCALE_PRESETS[4])


func _scumbucket_harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"scumbucket"
	data.display_name = "Scumbucket"
	data.description = "Presentation harness only. Not a combat unit."
	return data


func _slave_harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"slave"
	data.display_name = "Human Slave"
	data.description = "Presentation harness only. Not a combat unit."
	return data


func _scumqueen_harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"scumqueen"
	data.display_name = "Scumqueen"
	data.description = "Presentation harness only. Not a combat unit."
	return data


func _add_unit(sim: BattleSimulation, data: UnitData, strike: AbilityData, point: Vector2) -> void:
	var unit := sim.add_unit(data, strike, BattleUnit.Team.FRIENDLY, point)
	unit.facing = Vector2.RIGHT
	var view := UnitView.new()
	add_child(view)
	view.setup(unit)
	view.position = point
	_units.append(unit)
	_views.append(view)


func _heavy_hit_amount() -> int:
	var sprite := _sprite()
	var threshold := 10
	if sprite != null and sprite.presentation != null:
		threshold = sprite.presentation.hit_animation_threshold
	return threshold + 1


func _face(facing: Vector2) -> void:
	_units[_selected].facing = facing
	_sprite().sync(_units[_selected], 0.0)
	_refresh_status()


func _nudge_scale(amount: float) -> void:
	_set_scale(maxf(0.2, _sprite().presentation.visual_scale + amount))


func _set_scale(value: float) -> void:
	_sprite().presentation.visual_scale = value
	_sprite().apply_body(1.0, false, -1.0)
	queue_redraw()
	_refresh_status()


func _nudge_ground(amount: float) -> void:
	_sprite().presentation.ground_offset += amount
	_sprite().apply_body(1.0, false, -1.0)
	queue_redraw()
	_refresh_status()


func _sprite() -> UnitBattleSprite:
	return _views[_selected].get_node("UnitSprite") as UnitBattleSprite


func _refresh_status() -> void:
	var sprite := _sprite()
	var unit := _units[_selected]
	var facing := "left" if unit.facing.x < 0.0 else "right"
	_status.text = "%s    Facing: %s    Scale: %.2f    Ground: %.0f    Animation: %s" % [
		unit.data.display_name, facing, sprite.presentation.visual_scale, sprite.presentation.ground_offset, sprite.animation
	]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 300), Color(0.62, 0.64, 0.60))
	draw_rect(Rect2(0, 300, 1280, 180), Color(0.55, 0.48, 0.36))
	draw_rect(Rect2(0, 480, 1280, 240), Color(0.43, 0.35, 0.24))
	draw_rect(Rect2(0, GROUND_Y, 1280, 2), Color(0.28, 0.22, 0.15, 0.9))
	draw_rect(Rect2(0, 0, 1280, 78), Color(0.93, 0.91, 0.86, 0.82))
	var font := get_theme_default_font()
	var help := "Tab unit    [ ] scale    , . ground    Left/Right face    W walk    I idle    Space attack    H light hit    J heavy hit    K death    1–5 scale presets"
	draw_string(font, Vector2(24, 68), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.28, 0.24, 0.18))


func _lab_problem() -> String:
	if _views.size() != 5:
		return "expected five units"
	var knight := _views[0].get_node_or_null("UnitSprite") as UnitBattleSprite
	var slime := _views[1].get_node_or_null("UnitSprite") as UnitBattleSprite
	var scum := _views[2].get_node_or_null("UnitSprite") as UnitBattleSprite
	var slave := _views[3].get_node_or_null("UnitSprite") as UnitBattleSprite
	var queen := _views[4].get_node_or_null("UnitSprite") as UnitBattleSprite
	if knight == null or slime == null or scum == null or slave == null or queen == null:
		return "missing sprite"
	if knight.sprite_frames == slime.sprite_frames or knight.sprite_frames == scum.sprite_frames or slime.sprite_frames == scum.sprite_frames or slave.sprite_frames == knight.sprite_frames or slave.sprite_frames == scum.sprite_frames or queen.sprite_frames == slave.sprite_frames or queen.sprite_frames == scum.sprite_frames:
		return "units share one frame set"
	if queen.sprite_frames.get_frame_count(&"idle") != 17 or queen.sprite_frames.get_frame_count(&"walk") != 17 or queen.sprite_frames.get_frame_count(&"attack") != 17 or queen.sprite_frames.get_frame_count(&"hit") != 17 or queen.sprite_frames.get_frame_count(&"death") != 21:
		return "scumqueen is missing frames"
	if not queen.sprite_frames.get_animation_loop(&"idle") or not queen.sprite_frames.get_animation_loop(&"walk") or queen.sprite_frames.get_animation_loop(&"attack") or queen.sprite_frames.get_animation_loop(&"hit") or queen.sprite_frames.get_animation_loop(&"death"):
		return "scumqueen loop flags are wrong"
	if not is_equal_approx(queen.sprite_frames.get_animation_speed(&"walk"), 9.0) or not is_equal_approx(queen.sprite_frames.get_animation_speed(&"death"), 18.0):
		return "scumqueen playback speeds are wrong"
	if not queen.sprite_frames.get_frame_texture(&"walk", 0).resource_path.ends_with("scumqueen_walk_01.png") or not queen.sprite_frames.get_frame_texture(&"death", 20).resource_path.ends_with("scumqueen_death_21.png"):
		return "scumqueen frames did not load from her folders"
	if not queen.presentation.death_holds_frame or not is_equal_approx(queen.position.y, -114.0 * 0.56):
		return "scumqueen death does not hold, or her bucket is not planted"
	if not queen.presentation.mirror_artwork or not queen.flip_h or knight.flip_h or slime.flip_h or scum.flip_h or slave.flip_h:
		return "scumqueen art is not the only mirrored sprite"
	var queen_shadow := _views[4].get_node_or_null("Shadow") as Node2D
	if queen_shadow == null or not is_equal_approx(queen_shadow.position.x, 4.0 * 0.56):
		return "scumqueen shadow did not follow the mirrored artwork"
	for index in _views.size():
		var body := _views[index].get_node("UnitSprite") as UnitBattleSprite
		var threshold := body.presentation.hit_animation_threshold
		_views[index].play_hit(3)
		if body.sprite_frames.has_animation(&"hit") and body.animation == &"hit":
			return "an ordinary hit played a hit clip"
		if not body.sprite_frames.has_animation(&"hit") and _views[index].jolt_offset() == Vector2.ZERO:
			return "an ordinary hit did not jolt a unit without a hit clip"
		_views[index].play_hit(threshold + 1)
		if body.sprite_frames.has_animation(&"hit") and body.animation == &"hit":
			return "damage above the old threshold played a hit clip"
		_views[index].play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
		if body.sprite_frames.has_animation(&"hit"):
			if body.animation != &"hit" or _views[index].jolt_offset() != Vector2.ZERO:
				return "a significant hit did not play the hit clip"
		elif _views[index].jolt_offset() == Vector2.ZERO:
			return "a significant hit did not jolt a unit without a hit clip"
		body.emit_signal("animation_finished")
	if not queen.flip_h:
		return "scumqueen lost her mirror while changing animation"
	_views[4].play_attack()
	if queen.animation != &"attack":
		return "scumqueen attack did not play"
	queen.emit_signal("animation_finished")
	_views[4].set_recoil_direction(Vector2.RIGHT)
	_views[4].play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	if queen.animation != &"hit" or _views[4].jolt_offset() != Vector2.ZERO:
		return "scumqueen hit did not play"
	_views[4].play_death()
	queen.frame = 20
	queen.emit_signal("animation_finished")
	_views[4]._process(1.0)
	if queen.animation != &"death" or queen.frame != 20 or not is_equal_approx(queen.scale.x, 0.56) or not is_equal_approx(queen.modulate.a, 1.0):
		return "scumqueen death did not hold its final frame"
	if slave.sprite_frames.get_frame_count(&"idle") != 9 or slave.sprite_frames.get_frame_count(&"walk") != 17 or slave.sprite_frames.get_frame_count(&"attack") != 17 or slave.sprite_frames.get_frame_count(&"hit") != 17 or slave.sprite_frames.get_frame_count(&"death") != 17:
		return "slave is missing frames"
	if not slave.sprite_frames.get_animation_loop(&"idle") or not slave.sprite_frames.get_animation_loop(&"walk") or slave.sprite_frames.get_animation_loop(&"attack") or slave.sprite_frames.get_animation_loop(&"hit") or slave.sprite_frames.get_animation_loop(&"death"):
		return "slave loop flags are wrong"
	if not is_equal_approx(slave.sprite_frames.get_animation_speed(&"idle"), 8.0) or not is_equal_approx(slave.sprite_frames.get_animation_speed(&"walk"), 9.0) or not is_equal_approx(slave.sprite_frames.get_animation_speed(&"attack"), 12.0) or not is_equal_approx(slave.sprite_frames.get_animation_speed(&"hit"), 14.0) or not is_equal_approx(slave.sprite_frames.get_animation_speed(&"death"), 18.0):
		return "slave playback speeds are wrong"
	if not slave.sprite_frames.get_frame_texture(&"idle", 0).resource_path.ends_with("slave_idle_01.png") or not slave.sprite_frames.get_frame_texture(&"walk", 16).resource_path.ends_with("slave_walk_17.png") or not slave.sprite_frames.get_frame_texture(&"death", 16).resource_path.ends_with("slave_death_17.png"):
		return "slave frames did not load from his folders"
	if not slave.presentation.death_holds_frame or not is_equal_approx(slave.position.y, -119.0 * 0.45):
		return "slave death does not hold, or his feet are not planted"
	_views[3].play_attack()
	if slave.animation != &"attack":
		return "slave attack did not play"
	slave.emit_signal("animation_finished")
	_views[3].set_recoil_direction(Vector2.RIGHT)
	_views[3].play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	if slave.animation != &"hit" or _views[3].jolt_offset() != Vector2.ZERO:
		return "slave hit did not play"
	_views[3].play_death()
	slave.frame = 16
	slave.emit_signal("animation_finished")
	_views[3]._process(1.0)
	if slave.animation != &"death" or slave.frame != 16 or not is_equal_approx(slave.scale.x, 0.45) or not is_equal_approx(slave.modulate.a, 1.0):
		return "slave death did not hold its final frame"
	if knight.sprite_frames.get_frame_count(&"walk") != 8 or slime.sprite_frames.get_frame_count(&"walk") != 9 or scum.sprite_frames.get_frame_count(&"walk") != 17:
		return "unexpected walk length"
	if not slime.sprite_frames.has_animation(&"hit") or not slime.sprite_frames.has_animation(&"death"):
		return "slimebug is missing hit or death"
	if knight.sprite_frames.get_frame_count(&"idle_intro") != 3 or knight.sprite_frames.get_animation_loop(&"idle_intro") or knight.sprite_frames.get_frame_count(&"idle") != 6 or not knight.sprite_frames.get_animation_loop(&"idle") or knight.sprite_frames.get_frame_count(&"hit") != 9 or knight.sprite_frames.get_frame_count(&"death") != 9:
		return "knight is missing idle, hit, or death"
	if not knight.sprite_frames.get_frame_texture(&"idle_intro", 0).resource_path.ends_with("solace_knight_idle_01.png") or not knight.sprite_frames.get_frame_texture(&"idle", 0).resource_path.ends_with("solace_knight_idle_04.png"):
		return "knight idle intro does not lead into the held shield"
	if scum.sprite_frames.get_frame_count(&"idle") != 13 or scum.sprite_frames.get_frame_count(&"attack") != 13 or scum.sprite_frames.get_frame_count(&"hit") != 13 or scum.sprite_frames.get_frame_count(&"death") != 17:
		return "scumbucket is missing frames"
	if not scum.sprite_frames.get_frame_texture(&"attack", 0).resource_path.ends_with("scumbucket_attack_01.png"):
		return "scumbucket attack frames did not load"
	if not is_equal_approx(scum.position.y, -119.0 * 0.44 * 0.9) or not is_equal_approx(scum.presentation.visual_scale, 0.44 * 0.9):
		return "scumbucket is not planted at his presentation scale"
	var knight_radius := _units[0].radius
	var slime_radius := _units[1].radius
	var scum_radius := _units[2].radius
	var slave_radius := _units[3].radius
	var queen_radius := _units[4].radius
	for value in SCALE_PRESETS:
		knight.presentation.visual_scale = value
		slime.presentation.visual_scale = value * 0.8
		scum.presentation.visual_scale = value * 0.88
		slave.presentation.visual_scale = value
		queen.presentation.visual_scale = value
		knight.apply_body(1.0, false, -1.0)
		slime.apply_body(1.0, false, -1.0)
		scum.apply_body(1.0, false, -1.0)
		slave.apply_body(1.0, false, -1.0)
		queen.apply_body(1.0, false, -1.0)
		if not is_equal_approx(knight.position.y, -knight.presentation.ground_offset * value):
			return "knight feet left the ground at scale %.2f" % value
		if not is_equal_approx(slime.position.y, -slime.presentation.ground_offset * value * 0.8):
			return "slimebug feet left the ground at scale %.2f" % value
		if not is_equal_approx(scum.position.y, -scum.presentation.ground_offset * value * 0.88):
			return "scumbucket feet left the ground at scale %.2f" % value
		if not is_equal_approx(slave.position.y, -slave.presentation.ground_offset * value):
			return "slave feet left the ground at scale %.2f" % value
		if not is_equal_approx(queen.position.y, -queen.presentation.ground_offset * value):
			return "scumqueen bucket left the ground at scale %.2f" % value
		if not is_equal_approx(_units[0].radius, knight_radius) or not is_equal_approx(_units[1].radius, slime_radius) or not is_equal_approx(_units[2].radius, scum_radius) or not is_equal_approx(_units[3].radius, slave_radius) or not is_equal_approx(_units[4].radius, queen_radius):
			return "visual scale changed a collision radius"
		if _units[0].position != Vector2(KNIGHT_X, GROUND_Y) or _units[1].position != Vector2(SLIME_X, GROUND_Y) or _units[2].position != Vector2(SCUM_X, GROUND_Y) or _units[3].position != Vector2(SLAVE_X, GROUND_Y) or _units[4].position != Vector2(QUEEN_X, GROUND_Y):
			return "visual scale moved a logical position"
	return ""
