extends Control
## Development battlefield for the new Warden sheets.
##
## Open scenes/dev/warden_motion_field.tscn and run the current scene. It is
## not on the main menu, and it does not replace data/presentation/warden.tres.
## The spawned Warden still uses catalog stats and the live charge rules. After
## the view creates her sprite, this scene swaps that sprite's presentation and
## frames. Idle, trot, attack, charge, hit, and death all come from the new sheets.
##
## Space pauses the fight and the sprite. Left and Right then step the drawing.
## 1–4 restart against a nearer or farther knight.

const SOURCE := "res://assets/units/solace_human/warden/source"
const CELL := 256
const SHEET_COLUMNS := 5
const TROT_COLUMNS := 5
const CHARGE_COLUMNS := 6
const IDLE_FPS := 8.0
const TROT_FPS := 12.0
const ATTACK_FPS := 12.0
const HIT_FPS := 12.0
const DEATH_FPS := 10.0
const CHARGE_FPS := 12.0
## Frames 3–9 leave the stand once. Frame 1 matches the idle exactly, and frame 2
## is the same plant, so those two skate when the body is already moving.
## Frames 10–23 are the closed gait. 140.5 texture pixels of planted-hoof travel,
## times the 0.62 visual scale. Frames 24–25 repeat the start of that gait.
const TROT_START := 3
const TROT_LOOP_FROM := 10
const TROT_LOOP_LAST := 23
const TROT_STRIDE := 87.1
## Distance the eight-frame gallop covers so the cycle reads near 16 fps at the
## 240 launch and 20 fps at 300. Playback stays locked to the distance she travels.
const CHARGE_STRIDE := 120.0
const CATALOG_SPEED := 56.0
## The battle view arms for one second before the first tick. This hold includes
## that arming time, then leaves her standing long enough to see the idle.
const IDLE_HOLD := 2.4
const WARDEN_START := Vector2(200.0, 320.0)
const DUEL_X: Array[float] = [560.0, 900.0, 1280.0, 1760.0]
const RANGE_NAME: PackedStringArray = ["short", "medium", "field", "long"]

var _warden: BattleUnit
var _duel: BattleUnit
var _held: Array[BattleUnit] = []
var _held_speed: Dictionary = {}
var _pack_released := false
var _idle_left := IDLE_HOLD
var _range_index := 2
var _paused := false
var _simulation: BattleSimulation
var _charge_state := {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		var problem := _headless_problem()
		if problem.is_empty():
			print("warden motion field: trot intro %d loop %d stride %.2f, gallop 8 stride %.2f, impact 12" % [TROT_LOOP_FROM - TROT_START, TROT_LOOP_LAST - TROT_LOOP_FROM + 1, TROT_STRIDE, CHARGE_STRIDE])
			get_tree().quit(0)
		else:
			push_error("warden motion field: %s" % problem)
			get_tree().quit(1)
		return
	%Restart.pressed.connect(_restart)
	_restart()


func _restart() -> void:
	_paused = false
	_charge_state = fresh_charge_state()
	var previous := _warden_sprite()
	if previous != null and previous.animation_finished.is_connected(_on_motion_clip_finished):
		previous.animation_finished.disconnect(_on_motion_clip_finished)
	_warden = null
	_duel = null
	_held.clear()
	_held_speed.clear()
	_pack_released = false
	_idle_left = IDLE_HOLD
	var simulation := _build_simulation(get_node("/root/GameData"))
	_simulation = simulation
	_bind(simulation)
	var view := %BattleView as BattleView
	view.begin_simulation(simulation)
	view.set_environment(load("res://resources/environments/warden_field.gd").build())
	view.enable_development_grid()
	_install_motion()
	simulation.unit_attacked.connect(_on_attack_committed)
	simulation.unit_damaged.connect(_on_charge_damage)


func _build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var brace: AbilityData = content.get_ability(&"brace")
	var strike: AbilityData = content.get_ability(&"strike")
	var warden: UnitData = content.get_unit(&"warden")
	var knight: UnitData = content.get_unit(&"knight")
	simulation.add_unit(warden, brace, BattleUnit.Team.FRIENDLY, WARDEN_START)
	var duel_x := DUEL_X[_range_index]
	simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, Vector2(duel_x, WARDEN_START.y))
	var spots: Array[Vector2] = [
		Vector2(40.0, 160.0),
		Vector2(80.0, 260.0),
		Vector2(40.0, 360.0),
		Vector2(80.0, 460.0),
		Vector2(40.0, 560.0),
	]
	for spot in spots:
		simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, spot)
	return simulation


func _bind(simulation: BattleSimulation) -> void:
	var duel_x := DUEL_X[_range_index]
	for unit in simulation.units:
		if unit.data != null and unit.data.id == &"warden":
			_warden = unit
		elif unit.team == BattleUnit.Team.ENEMY and is_equal_approx(unit.position.x, duel_x):
			_duel = unit
		elif unit.team == BattleUnit.Team.ENEMY:
			_held.append(unit)
			_held_speed[unit.id] = unit.move_speed
			unit.move_speed = 0.0
	if _warden != null and _duel != null:
		_warden.target_id = _duel.id


func _process(delta: float) -> void:
	_refresh_status()
	if _warden == null or not _warden.alive:
		return
	if _paused:
		_freeze_sprite()
		return
	# Runs after the view has sampled this frame, before the picture is drawn.
	call_deferred("_present_trot_departure")
	if _idle_left > 0.0:
		_idle_left = maxf(0.0, _idle_left - delta)
		_warden.move_speed = 0.0
		if _duel != null and _duel.alive:
			_duel.move_speed = 0.0
		return
	_warden.move_speed = CATALOG_SPEED
	if _duel != null and _duel.alive:
		_duel.move_speed = _duel.data.move_speed if _duel.data != null else CATALOG_SPEED
		if _warden.target_id != _duel.id and not _warden.charge_moving and not _warden.charge_closing:
			_warden.target_id = _duel.id
		return
	if _pack_released:
		return
	_pack_released = true
	for unit in _held:
		if _held_speed.has(unit.id):
			unit.move_speed = _held_speed[unit.id]


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_set_paused(not _paused)
		KEY_LEFT:
			_step_frame(-1)
		KEY_RIGHT:
			_step_frame(1)
		KEY_1, KEY_2, KEY_3, KEY_4:
			_range_index = key.keycode - KEY_1
			_restart()
		KEY_R:
			_restart()


func _set_paused(paused: bool) -> void:
	_paused = paused
	if _simulation != null:
		_simulation.paused = paused
	var body := _warden_sprite()
	if body != null:
		_view_of(body).set_process(not paused)
		if paused:
			body.speed_scale = 0.0


func _freeze_sprite() -> void:
	var body := _warden_sprite()
	if body != null:
		body.speed_scale = 0.0


func _step_frame(direction: int) -> void:
	if not _paused:
		return
	_step_one(_warden_sprite(), direction)


func _step_one(body: UnitBattleSprite, direction: int) -> void:
	if body == null or body.sprite_frames == null or not body.sprite_frames.has_animation(body.animation):
		return
	var count := body.sprite_frames.get_frame_count(body.animation)
	if count <= 0:
		return
	body.frame = posmod(body.frame + direction, count)
	body.frame_progress = 0.0
	body.speed_scale = 0.0


func _install_motion() -> void:
	var body := _warden_sprite()
	if body == null or body.sprite_frames == null:
		return
	var live_frames := body.sprite_frames
	body.presentation = _motion_presentation()
	body.sprite_frames = _motion_frames(live_frames)
	_reset_sprite(body)
	body.apply_body(1.0, false, -1.0)
	if not body.animation_finished.is_connected(_on_motion_clip_finished):
		body.animation_finished.connect(_on_motion_clip_finished)
	if body.sprite_frames.has_animation(&"idle"):
		body.play(&"idle")


## A restarted fight builds a new sprite. Clearing these fields makes that sprite
## match one that has just been bound, including when install runs again.
func _reset_sprite(body: UnitBattleSprite) -> void:
	body._attacking = false
	body._invoking = false
	body._hitting = false
	body._dying = false
	body._charge_run = false
	body._charge_intro_started = false
	body._charge_pose = false
	body._charge_recover = 0.0
	body._has_sample = false
	body._gait = &"walk"
	body.frame = 0
	body.frame_progress = 0.0
	body.speed_scale = 1.0


func _on_motion_clip_finished() -> void:
	release_queued_attack(_warden_sprite(), _charge_state)


func _present_trot_departure() -> void:
	if _paused or _warden == null:
		return
	present_trot_departure(_warden_sprite(), _warden)


## The motion attack keeps playing after the simulation lets her walk.
## Its sheet is longer than the live clip the hold is timed from, so the
## planted swing slides until the clip ends. A real departure leaves that
## swing and plays frames 3–9 once. An impact still plays out, and a trot
## that is already running is left on its current frame.
static func present_trot_departure(sprite: UnitBattleSprite, unit: BattleUnit) -> void:
	if sprite == null or unit == null or sprite.presentation == null or sprite.sprite_frames == null:
		return
	if not sprite._attacking or sprite.animation == &"charge":
		return
	if sprite._last_speed <= sprite.presentation.stop_speed:
		return
	if not sprite.sprite_frames.has_animation(&"walk_intro"):
		return
	sprite.cancel_strike()
	sprite._gait = &"walk"
	unit.gait_travel = 0.0
	var frames := float(TROT_LOOP_LAST - TROT_LOOP_FROM + 1)
	sprite.speed_scale = sprite._last_speed / (TROT_STRIDE * TROT_FPS / frames)
	sprite.play(&"walk_intro")
	sprite.frame = 0
	sprite.frame_progress = 0.0


func _warden_sprite() -> UnitBattleSprite:
	if _warden == null:
		return null
	return sprite_for(%BattleView.get_node("Stage/Units"), _warden.id)


## The battle view frees the previous fight at the end of the frame. Until then
## those views are still children, and they reuse the new units' ids. Skip them
## so the sheets are installed on the sprite that stays.
static func sprite_for(units: Node, unit_id: int) -> UnitBattleSprite:
	if units == null:
		return null
	for child in units.get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		var view := child as UnitView
		if view != null and view.battle_unit_id() == unit_id:
			return view.get_node_or_null("UnitSprite") as UnitBattleSprite
	return null


func _view_of(body: UnitBattleSprite) -> UnitView:
	return body.get_parent() as UnitView


func _refresh_status() -> void:
	var body := _warden_sprite()
	var clip := "—"
	var shown := 0
	var sheet := 0
	var count := 0
	var rate := 0.0
	if body != null and body.sprite_frames != null and body.sprite_frames.has_animation(body.animation):
		clip = String(body.animation)
		count = body.sprite_frames.get_frame_count(body.animation)
		shown = body.frame + 1
		sheet = _sheet_frame(body.animation, body.frame)
		rate = body.speed_scale
	var travel := 0.0
	if _warden != null and _duel != null and _duel.alive:
		travel = _warden.position.distance_to(_duel.position)
	var state := "paused" if _paused else "running"
	%StatusLabel.text = "New Warden  %s  %s  %s  frame %d/%d  sheet %d  playback %.2f\nDistance %.0f    Space pause  ← → step  1–4 range  R restart" % [
		RANGE_NAME[_range_index], state, clip, shown, count, sheet, rate, travel
	]


func _on_attack_committed(attacker_id: int, _target_id: int) -> void:
	if _warden == null:
		return
	note_charge_committed(_warden_sprite(), attacker_id, _warden.id, _charge_state, _warden.strike_animation)


func _on_charge_damage(_unit_id: int, _amount: int, attacker_id: int, _impact: int) -> void:
	if _warden == null:
		return
	note_charge_damage(_warden_sprite(), attacker_id, _warden.id, _charge_state)


func _sheet_frame(animation_name: StringName, frame_index: int) -> int:
	if animation_name == &"walk_intro":
		return frame_index + TROT_START
	if animation_name == &"walk":
		return frame_index + TROT_LOOP_FROM
	if animation_name == &"charge_run":
		return frame_index + 7
	if animation_name == &"charge":
		return frame_index + 18
	return frame_index + 1


static func _motion_presentation() -> UnitPresentation:
	var live := UnitBattleSprite.presentation_for(&"warden")
	var sheet := live.duplicate(true) as UnitPresentation
	sheet.unit_id = &"warden_motion"
	# Zero selects the existing travel-locked gallop. Combat still reads the
	# live presentation, whose charge cadence stays 14 rising to 20.
	sheet.charge_animation_fps = 0.0
	sheet.charge_impact_animation_fps = 0.0
	var clips: Array[UnitClip] = [
		_idle_clip(),
		_walk_clip(),
		_attack_clip(),
		_charge_run_clip(),
		_charge_clip(),
		_hit_clip(),
		_death_clip(),
	]
	sheet.clips = clips
	return sheet


static func _idle_clip() -> UnitClip:
	return _sheet_clip(&"idle", "warden_idle_original", 1, 17, IDLE_FPS, true, 0, 0.0, 0)


static func _attack_clip() -> UnitClip:
	return _sheet_clip(&"attack", "warden_attack_original", 1, 25, ATTACK_FPS, false, 16, 0.0, 0)


static func _hit_clip() -> UnitClip:
	return _sheet_clip(&"hit", "warden_hit_original", 1, 25, HIT_FPS, false, 0, 0.0, 0)


static func _death_clip() -> UnitClip:
	return _sheet_clip(&"death", "warden_death_original", 1, 25, DEATH_FPS, false, 0, 0.0, 0)


static func _walk_clip() -> UnitClip:
	var clip := _sheet_clip(&"walk", "warden_trot_original", TROT_START, TROT_LOOP_LAST, TROT_FPS, true, 0, TROT_STRIDE, TROT_LOOP_FROM)
	clip.folder = "trot"
	return clip


static func _charge_run_clip() -> UnitClip:
	var clip := _sheet_clip(&"charge_run", "warden_charge_original", 1, 14, CHARGE_FPS, true, 0, CHARGE_STRIDE, 7)
	clip.sheet_columns = CHARGE_COLUMNS
	return clip


static func _charge_clip() -> UnitClip:
	var clip := _sheet_clip(&"charge", "warden_charge_original", 18, 29, CHARGE_FPS, false, 0, 0.0, 0)
	clip.sheet_columns = CHARGE_COLUMNS
	return clip


static func _sheet_clip(animation_name: StringName, file_name: String, first: int, last: int, fps: float, looping: bool, contact: int, stride: float, loop_from: int) -> UnitClip:
	var clip := UnitClip.new()
	clip.animation = animation_name
	clip.file_prefix = file_name
	clip.first_frame = first
	clip.last_frame = last
	clip.fps = fps
	clip.loop = looping
	clip.contact_frame = contact
	clip.stride_length = stride
	clip.loop_from_frame = loop_from
	clip.sheet_columns = SHEET_COLUMNS
	clip.sheet_frame_size = CELL
	clip.sheet_path = "%s/%s.png" % [SOURCE, file_name]
	return clip


static func _motion_frames(_live_frames: SpriteFrames) -> SpriteFrames:
	var built := SpriteFrames.new()
	var idle := load(SOURCE + "/warden_idle_original.png") as Texture2D
	var trot := load(SOURCE + "/warden_trot_original.png") as Texture2D
	var attack := load(SOURCE + "/warden_attack_original.png") as Texture2D
	var charge := load(SOURCE + "/warden_charge_original.png") as Texture2D
	var hit := load(SOURCE + "/warden_hit_original.png") as Texture2D
	var death := load(SOURCE + "/warden_death_original.png") as Texture2D
	UnitBattleSprite._add(built, &"idle", _cells(idle, SHEET_COLUMNS, 1, 17), IDLE_FPS, true)
	UnitBattleSprite._add(built, &"walk_intro", _cells(trot, TROT_COLUMNS, TROT_START, TROT_LOOP_FROM - 1), TROT_FPS, false)
	UnitBattleSprite._add(built, &"walk", _cells(trot, TROT_COLUMNS, TROT_LOOP_FROM, TROT_LOOP_LAST), TROT_FPS, true)
	UnitBattleSprite._add(built, &"attack", _cells(attack, SHEET_COLUMNS, 1, 25), ATTACK_FPS, false)
	UnitBattleSprite._add(built, &"charge_run_intro", _cells(charge, CHARGE_COLUMNS, 1, 6), CHARGE_FPS, false)
	UnitBattleSprite._add(built, &"charge_run", _cells(charge, CHARGE_COLUMNS, 7, 14), CHARGE_FPS, true)
	UnitBattleSprite._add(built, &"charge", _cells(charge, CHARGE_COLUMNS, 18, 29), CHARGE_FPS, false)
	UnitBattleSprite._add(built, &"hit", _cells(hit, SHEET_COLUMNS, 1, 25), HIT_FPS, false)
	UnitBattleSprite._add(built, &"death", _cells(death, SHEET_COLUMNS, 1, 25), DEATH_FPS, false)
	return built


static func _cells(sheet: Texture2D, columns: int, first: int, last: int) -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	for index in range(first, last + 1):
		textures.append(_cell(sheet, columns, index))
	return textures


static func _cell(sheet: Texture2D, columns: int, index: int) -> AtlasTexture:
	var cell := index - 1
	var region := AtlasTexture.new()
	region.atlas = sheet
	region.region = Rect2((cell % columns) * CELL, int(cell / float(columns)) * CELL, CELL, CELL)
	return region


static func fresh_charge_state() -> Dictionary:
	return {
		"charge_armed": false,
		"impact_started": false,
		"plays": 0,
		"replays": 0,
		"queued_attack": false,
	}


## The battle view starts the impact clip when the charge commits. That is the
## lead before damage. Drop that early clip so the gallop keeps playing.
## An ordinary attack committed during the impact stays queued. Its damage is
## already on the simulation clock; only the drawing waits for the impact.
static func note_charge_committed(sprite: UnitBattleSprite, attacker_id: int, warden_id: int, state: Dictionary, clip_name: StringName = &"charge") -> void:
	if attacker_id != warden_id or sprite == null:
		return
	if clip_name != &"charge":
		if bool(state.get("impact_started", false)) and sprite.is_striking() and sprite.animation == &"charge":
			state["queued_attack"] = true
		return
	state["queued_attack"] = false
	state["charge_armed"] = true
	state["impact_started"] = false
	if sprite.is_striking() and sprite.animation == &"charge":
		sprite.cancel_strike()


## Frame 18 starts on the damage signal, and a second signal does not replay it.
static func note_charge_damage(sprite: UnitBattleSprite, attacker_id: int, warden_id: int, state: Dictionary) -> void:
	if attacker_id != warden_id or sprite == null:
		return
	if not bool(state.get("charge_armed", false)):
		return
	if bool(state.get("impact_started", false)):
		state["replays"] = int(state.get("replays", 0)) + 1
		return
	state["impact_started"] = true
	state["charge_armed"] = false
	state["plays"] = int(state.get("plays", 0)) + 1
	sprite.play_strike(&"charge")


## The impact clip owns the body, so the view cannot start the follow-up.
## Play it once the impact has released the sprite. Damage has already landed.
static func release_queued_attack(sprite: UnitBattleSprite, state: Dictionary) -> void:
	if sprite == null or not bool(state.get("queued_attack", false)):
		return
	if sprite.is_striking():
		return
	state["queued_attack"] = false
	sprite.play_strike(&"attack")


func _headless_problem() -> String:
	var live := UnitBattleSprite.presentation_for(&"warden")
	if live == null:
		return "live presentation missing"
	var live_walk := live.clip(&"walk")
	var live_run := live.clip(&"charge_run")
	var live_strike := live.clip(&"charge")
	if live_walk == null or live_walk.last_frame != 12 or not is_equal_approx(live_walk.stride_length, 79.6):
		return "live trot changed"
	if live_run == null or live_run.last_frame != 12 or live_run.loop_from_frame != 7 or live_run.sheet_columns != 6 or not is_equal_approx(live_run.stride_length, 45.0):
		return "live charge run changed"
	if live_strike == null or live_strike.contact_frame != 7 or live_strike.last_frame != 9:
		return "live strike changed"
	if not is_equal_approx(live.charge_animation_fps, 14.0):
		return "live charge cadence changed"
	var content := get_node("/root/GameData")
	var rider := BattleUnit.new(1, content.get_unit(&"warden"), content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, WARDEN_START)
	var view := UnitView.new()
	add_child(view)
	view.setup(rider)
	view.set_process(false)
	var body := view.get_node("UnitSprite") as UnitBattleSprite
	if body.sprite_frames.get_frame_count(&"walk") != 12:
		return "live sprite trot was not 12 frames"
	var live_frames := body.sprite_frames
	body.presentation = _motion_presentation()
	body.sprite_frames = _motion_frames(live_frames)
	if live_frames.get_frame_count(&"walk") != 12 or live_frames.get_frame_count(&"charge_run") != 6:
		return "installing the motion frames rewrote the live cache"
	if body.presentation.unit_id != &"warden_motion" or body.presentation.charge_animation_fps != 0.0:
		return "motion presentation was not selected"
	if body.sprite_frames.get_frame_count(&"walk_intro") != 7 or body.sprite_frames.get_animation_loop(&"walk_intro"):
		return "trot startup"
	if body.sprite_frames.get_frame_count(&"walk") != 14 or not body.sprite_frames.get_animation_loop(&"walk"):
		return "trot loop"
	if body.sprite_frames.get_frame_count(&"charge_run_intro") != 6 or body.sprite_frames.get_animation_loop(&"charge_run_intro"):
		return "charge preparation"
	if body.sprite_frames.get_frame_count(&"charge_run") != 8 or not body.sprite_frames.get_animation_loop(&"charge_run"):
		return "charge gallop"
	if body.sprite_frames.has_animation(&"charge_gather"):
		return "gather is still present"
	var gallop_end := body.sprite_frames.get_frame_texture(&"charge_run", 7) as AtlasTexture
	if gallop_end == null or gallop_end.region.position != Vector2(256, 512):
		return "gallop frame 14 region"
	var walk_clip := body.presentation.clip(&"walk")
	if walk_clip == null or walk_clip.first_frame != TROT_START or walk_clip.last_frame != TROT_LOOP_LAST or walk_clip.loop_from_frame != TROT_LOOP_FROM or not is_equal_approx(walk_clip.stride_length, TROT_STRIDE):
		return "trot stride"
	var run_clip := body.presentation.clip(&"charge_run")
	if run_clip == null or run_clip.last_frame != 14 or run_clip.loop_from_frame != 7 or not is_equal_approx(run_clip.stride_length, CHARGE_STRIDE):
		return "gallop stride"
	if body.sprite_frames.get_frame_count(&"charge") != 12 or body.sprite_frames.get_animation_loop(&"charge"):
		return "charge impact"
	var trot_start := body.sprite_frames.get_frame_texture(&"walk_intro", 0) as AtlasTexture
	var trot_loop := body.sprite_frames.get_frame_texture(&"walk", 0) as AtlasTexture
	var trot_end := body.sprite_frames.get_frame_texture(&"walk", 13) as AtlasTexture
	var gallop_start := body.sprite_frames.get_frame_texture(&"charge_run", 0) as AtlasTexture
	var impact := body.sprite_frames.get_frame_texture(&"charge", 0) as AtlasTexture
	if trot_start == null or trot_start.region.position != Vector2(512, 0):
		return "trot frame 3 region"
	if trot_loop == null or trot_loop.region.position != Vector2(1024, 256):
		return "trot frame 10 region"
	if trot_end == null or trot_end.region.position != Vector2(512, 1024):
		return "trot frame 23 region"
	if gallop_start == null or gallop_start.region.position != Vector2(0, 256):
		return "gallop frame 7 region"
	if impact == null or impact.region.position != Vector2(1280, 512):
		return "impact frame 18 region"
	if body.sprite_frames.has_animation(&"gallop"):
		return "old gallop is still present"
	if not _new_sheet(body, &"idle", 17, true, "warden_idle_original.png", Vector2(256, 768)):
		return "idle is not the new sheet"
	if not _new_sheet(body, &"attack", 25, false, "warden_attack_original.png", Vector2(1024, 1024)):
		return "attack is not the full new sheet"
	if not _new_sheet(body, &"hit", 25, false, "warden_hit_original.png", Vector2(1024, 1024)):
		return "hit is not the new sheet"
	if not _new_sheet(body, &"death", 25, false, "warden_death_original.png", Vector2(1024, 1024)):
		return "death is not the new sheet"
	body.sync(rider, 0.1)
	rider.position += Vector2(5.6, 0.0)
	body.sync(rider, 0.1)
	var trot_ref := TROT_STRIDE * TROT_FPS / 14.0
	if body.animation != &"walk_intro" or not is_equal_approx(body.speed_scale, CATALOG_SPEED / trot_ref):
		return "trot was not locked to distance, scale %.3f" % body.speed_scale
	rider.charge_moving = true
	rider.charge_trot_left = 0.0
	rider.charge_hold = 0.0
	rider.position += Vector2(30.0, 0.0)
	body.sync(rider, 0.1)
	var gallop_ref := CHARGE_STRIDE * CHARGE_FPS / 8.0
	if body.animation != &"charge_run_intro" or not is_equal_approx(body.speed_scale, 300.0 / gallop_ref):
		return "gallop was not locked to distance, anim %s scale %.3f" % [body.animation, body.speed_scale]
	body.play(&"charge_run")
	var authored := body.sprite_frames
	body.play_strike(&"charge")
	if body.animation != &"charge" or body.frame != 0 or body.sprite_frames != authored or not is_equal_approx(body.speed_scale, 1.0):
		return "impact did not start intact at the strike"
	if UnitBattleSprite.clip_contact_frames(&"warden", &"charge") != 6.0:
		return "live charge contact frames changed"
	body.play_strike(&"attack")
	body.frame = 18
	body._last_speed = 0.0
	present_trot_departure(body, rider)
	if body.animation != &"attack" or body.frame != 18 or not body.is_striking():
		return "a standing attack was cut off"
	body._last_speed = CATALOG_SPEED
	rider.gait_travel = 37.0
	present_trot_departure(body, rider)
	if body.animation != &"walk_intro" or body.frame != 0 or body.is_striking() or not is_zero_approx(rider.gait_travel):
		return "trot did not restart from the stand"
	body.frame = 3
	present_trot_departure(body, rider)
	if body.animation != &"walk_intro" or body.frame != 3:
		return "trot startup was replayed"
	body.play(&"walk")
	body.frame = 6
	body._last_speed = CATALOG_SPEED
	present_trot_departure(body, rider)
	if body.animation != &"walk" or body.frame != 6:
		return "the trot loop was restarted"
	body.play_strike(&"charge")
	body._last_speed = 300.0
	present_trot_departure(body, rider)
	if body.animation != &"charge" or not body.is_striking():
		return "the impact was replaced by the trot"
	return ""


static func _new_sheet(body: UnitBattleSprite, animation_name: StringName, count: int, looping: bool, file_name: String, last_region: Vector2) -> bool:
	var frames := body.sprite_frames
	if frames == null or frames.get_frame_count(animation_name) != count or frames.get_animation_loop(animation_name) != looping:
		return false
	var opening := frames.get_frame_texture(animation_name, 0) as AtlasTexture
	var closing := frames.get_frame_texture(animation_name, count - 1) as AtlasTexture
	if opening == null or closing == null or opening.atlas == null:
		return false
	return opening.region.position == Vector2.ZERO and opening.atlas.resource_path.ends_with(file_name) and closing.region.position == last_region and closing.atlas.resource_path.ends_with(file_name)
