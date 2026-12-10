extends Control
## Development view for the Solace Ballista artwork.
##
## Open scenes/dev/ballista_field.tscn and run the current scene. It is not on
## the main menu. The engine is a presentation harness, not a catalog unit:
## it has no combat stats, projectile, or recipe. A Knight and a Footman stand
## on the same line so the drawing can be judged against ordinary infantry.
## The Footman is the placeholder circle. The Knight is the numbered-frame soldier.


const GROUND_Y := 560.0
const BALLISTA_X := 760.0
const KNIGHT_X := 360.0
const FOOTMAN_X := 220.0

@onready var _status: Label = %StatusLabel

var _ballista: BattleUnit
var _view: UnitView
var _marching := false


func _ready() -> void:
	var sim := BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var strike: AbilityData = load("res://data/abilities/strike.tres")
	var content: Node = get_node_or_null("/root/GameData")
	var knight_data: UnitData = content.get_unit(&"knight") if content != null else load("res://data/units/knight.tres")
	var foot_data: UnitData = content.get_unit(&"footman") if content != null else load("res://data/units/footman.tres")
	_add(sim, knight_data, strike, Vector2(KNIGHT_X, GROUND_Y))
	_add(sim, foot_data, strike, Vector2(FOOTMAN_X, GROUND_Y))
	_ballista = _add(sim, _harness(), strike, Vector2(BALLISTA_X, GROUND_Y))
	_view = _view_for(_ballista)
	if _view == null:
		push_error("ballista field: the engine sprite did not load")
		if DisplayServer.get_name() == "headless":
			get_tree().quit(1)
		return
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem()
		if problem.is_empty():
			print("ballista field: five clips, scale %.2f, ground %.0f" % [_view.get_node("UnitSprite").presentation.visual_scale, _view.get_node("UnitSprite").presentation.ground_offset])
			get_tree().quit(0)
		else:
			push_error("ballista field: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if not _marching or _ballista == null:
		return
	var sprite := _view.get_node("UnitSprite") as UnitBattleSprite
	var speed := sprite.reference_speed()
	_ballista.position.x += _ballista.facing.x * speed * delta


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or _view == null:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_I:
			_marching = false
			_ballista.move_speed = 0.0
		KEY_W:
			_marching = not _marching
		KEY_SPACE:
			_marching = false
			_view.play_attack()
		KEY_H:
			_marching = false
			_view.play_hit(3)
		KEY_J:
			_marching = false
			_view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
		KEY_K:
			_marching = false
			_view.play_death()
		KEY_LEFT:
			_ballista.facing = Vector2.LEFT
		KEY_RIGHT:
			_ballista.facing = Vector2.RIGHT
	_refresh_status()


func _harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"ballista"
	data.display_name = "Ballista"
	data.description = "Presentation harness only. Not a combat unit."
	data.max_health = 1
	data.attack = 0
	data.move_speed = 0.0
	data.attack_range = 0.0
	return data


func _add(sim: BattleSimulation, data: UnitData, strike: AbilityData, point: Vector2) -> BattleUnit:
	var unit := sim.add_unit(data, strike, BattleUnit.Team.FRIENDLY, point)
	unit.facing = Vector2.RIGHT
	var view := UnitView.new()
	add_child(view)
	view.setup(unit)
	return unit


func _view_for(unit: BattleUnit) -> UnitView:
	for child in get_children():
		var view := child as UnitView
		if view != null and view.unit_facing() == unit.facing and view.get_node_or_null("UnitSprite") != null:
			var sprite := view.get_node("UnitSprite") as UnitBattleSprite
			if sprite.presentation != null and sprite.presentation.unit_id == unit.data.id:
				return view
	return null


func _refresh_status() -> void:
	if _status == null or _view == null:
		return
	var sprite := _view.get_node("UnitSprite") as UnitBattleSprite
	var facing := "left" if _ballista.facing.x < 0.0 else "right"
	var motion := "marching" if _marching else "standing"
	_status.text = "Ballista    %s    %s    Scale: %.2f    Ground: %.0f    Animation: %s" % [
		facing, motion, sprite.presentation.visual_scale, sprite.presentation.ground_offset, sprite.animation
	]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 280), Color(0.62, 0.64, 0.60))
	draw_rect(Rect2(0, 280, 1280, 180), Color(0.55, 0.48, 0.36))
	draw_rect(Rect2(0, 460, 1280, 260), Color(0.43, 0.35, 0.24))
	draw_rect(Rect2(0, GROUND_Y, 1280, 2), Color(0.95, 0.9, 0.78, 0.9))
	draw_rect(Rect2(0, 0, 1280, 78), Color(0.93, 0.91, 0.86, 0.82))
	var font := get_theme_default_font()
	draw_string(font, Vector2(24, 68), "I idle    W march    Space attack    H light hit    J heavy hit    K death    Left/Right face", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.28, 0.24, 0.18))


func _lab_problem() -> String:
	var sprite := _view.get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite == null or sprite.presentation == null:
		return "missing sprite"
	var frames := sprite.sprite_frames
	if frames.get_frame_count(&"idle") != 9 or frames.get_frame_count(&"walk") != 12 or frames.get_frame_count(&"attack") != 8 or frames.get_frame_count(&"hit") != 9 or frames.get_frame_count(&"death") != 9:
		return "missing frames"
	if not frames.get_frame_texture(&"attack", 3).resource_path.ends_with("solace_ballista_attack_04.png") or not frames.get_frame_texture(&"attack", 4).resource_path.ends_with("solace_ballista_attack_06.png") or not is_equal_approx(frames.get_frame_duration(&"attack", 4), 2.0):
		return "attack frame 5 is still shown"
	if not frames.get_animation_loop(&"idle") or not frames.get_animation_loop(&"walk") or frames.get_animation_loop(&"attack") or frames.get_animation_loop(&"hit") or frames.get_animation_loop(&"death"):
		return "loop flags"
	if sprite.presentation.clip(&"attack").release_frame != 0:
		return "release frame is set"
	if not sprite.presentation.death_holds_frame or not is_equal_approx(sprite.position.y, -101.0 * 0.72):
		return "feet are not planted"
	if not frames.get_frame_texture(&"idle", 0).resource_path.ends_with("solace_ballista_idle_01.png") or not frames.get_frame_texture(&"death", 8).resource_path.ends_with("solace_ballista_death_09.png"):
		return "frames did not load from the numbered files"
	for index in 12:
		var expected := "solace_ballista_walk_%02d.png" % [index + 1]
		if not frames.get_frame_texture(&"walk", index).resource_path.ends_with(expected):
			return "walk frames are out of order"
	if not is_equal_approx(sprite.reference_speed(), 32.0) or not is_equal_approx(frames.get_animation_speed(&"walk"), 8.0):
		return "walk cadence"
	return ""
