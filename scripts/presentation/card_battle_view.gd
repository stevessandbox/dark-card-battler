class_name CardBattleView
extends Node2D
## Staged 3v3 card battle. The rules object decides every play.
## This view shows the player hand only. Enemy cards appear in the log when they resolve.


const PLAY_GAP := 0.65
const PICK_RADIUS := 56.0

var projection := BattlefieldProjection.new()
var _environment: BattlefieldEnvironment
var _battle: CardBattle
var _stage: Node2D
var _camera: Camera2D
var _views := {}
var _hand_box: HBoxContainer
var _energy_label: Label
var _turn_label: Label
var _log_label: Label
var _end_button: Button
var _result_label: Label
var _flight_shots: Node2D
var _visual_shots: Array[Projectile] = []
var _selected_instance := -1
var _selected_actor := -1
var _pair_targets: Array[int] = []
var _busy := false
var _next_shot_id := 1


func _ready() -> void:
	_environment = BattlefieldEnvironments.get_environment(&"village_outskirts")
	if _environment == null:
		_environment = BattlefieldEnvironments.plain_ground()
	_stage = Node2D.new()
	_stage.name = "Stage"
	_stage.y_sort_enabled = true
	add_child(_stage)
	_camera = Camera2D.new()
	_camera.name = "BattlefieldCamera"
	_camera.enabled = true
	add_child(_camera)
	var presentation := _environment.resolved_presentation(1, &"card_battle")
	for piece in presentation.scenery:
		var scenery := SceneryView.new()
		scenery.setup(piece, projection)
		_stage.add_child(scenery)
	_battle = CardBattle.new()
	_flight_shots = preload("res://scripts/presentation/flight_shot_view.gd").new()
	_flight_shots.name = "FlightShots"
	_flight_shots.z_index = 2
	_flight_shots.projection = projection
	_stage.add_child(_flight_shots)
	_battle.card_played.connect(_on_card_played)
	_battle.turn_started.connect(_on_turn_started)
	_battle.poison_ticked.connect(_on_poison_ticked)
	_battle.bleed_ticked.connect(_on_bleed_ticked)
	_battle.battle_ended.connect(_on_battle_ended)
	_battle.begin(get_node("/root/GameData"), 1)
	for unit in _battle.units:
		var view := UnitView.new()
		view.name = "Unit%d" % unit.id
		view.setup(unit, projection)
		_stage.add_child(view)
		_views[unit.id] = view
	_build_hud()
	_fit_camera()
	_refresh()


func _process(delta: float) -> void:
	if _flight_shots == null:
		return
	for shot in _visual_shots:
		if shot.active:
			shot.advance(delta)
	_flight_shots.present(_visual_shots, delta)


func _draw() -> void:
	if _environment == null:
		return
	var ground := _environment.resolved_ground()
	projection.draw_rect(self, ground, _environment.ground_color)
	for road in _environment.resolved_roads():
		projection.draw_rect(self, road, _environment.road_color)
	projection.draw_rect(self, _environment.resolved_arena(), Color(0.93, 0.88, 0.72, 0.4), false, 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _battle == null or _battle.result != CardBattle.Result.ONGOING:
		return
	if _battle.acting != BattleUnit.Team.FRIENDLY or _selected_instance < 0:
		return
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var unit := _unit_at(get_global_mouse_position())
	if unit == null:
		return
	var card := _selected_card()
	if card == null:
		return
	if _selected_actor < 0:
		if unit.team == BattleUnit.Team.FRIENDLY and _actor_allowed(card, unit):
			_selected_actor = unit.id
			if card.data.pattern == CardData.Pattern.ALL_ALLIES:
				get_viewport().set_input_as_handled()
				var posture_actor := _selected_actor
				var posture_card := _selected_instance
				_selected_instance = -1
				_selected_actor = -1
				_battle.play(posture_card, posture_actor, posture_actor)
				_refresh()
				return
			_refresh_marks()
		return
	if card.data.pattern == CardData.Pattern.PAIR:
		get_viewport().set_input_as_handled()
		_choose_pair_target(unit)
		return
	if _solace_target(card, unit):
		get_viewport().set_input_as_handled()
		var flames_actor := _selected_actor
		var flames_card := _selected_instance
		_selected_instance = -1
		_selected_actor = -1
		var flames_outcome: Dictionary = _battle.play(flames_card, flames_actor, unit.id)
		if flames_outcome.get("ok", false) == false and str(flames_outcome.get("reason", "")) == "target":
			_log_label.text = "%s is not a valid target." % unit.data.display_name
		_refresh()
		return
	if unit.team != BattleUnit.Team.ENEMY or not unit.alive:
		return
	get_viewport().set_input_as_handled()
	var actor_id := _selected_actor
	var instance_id := _selected_instance
	_selected_instance = -1
	_selected_actor = -1
	var outcome: Dictionary = _battle.play(instance_id, actor_id, unit.id)
	if outcome.get("ok", false) == false and str(outcome.get("reason", "")) == "target":
		_log_label.text = "%s is not a valid target." % unit.data.display_name
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_fit_camera()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Hud"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := Label.new()
	top.name = "TurnLabel"
	top.position = Vector2(24, 16)
	top.add_theme_font_size_override("font_size", 22)
	top.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	root.add_child(top)
	_turn_label = top
	var energy := Label.new()
	energy.name = "EnergyLabel"
	energy.position = Vector2(24, 48)
	energy.add_theme_font_size_override("font_size", 18)
	energy.add_theme_color_override("font_color", Color(0.95, 0.76, 0.2))
	root.add_child(energy)
	_energy_label = energy
	var log := Label.new()
	log.name = "LogLabel"
	log.position = Vector2(24, 80)
	log.custom_minimum_size = Vector2(900, 28)
	log.add_theme_font_size_override("font_size", 16)
	log.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	root.add_child(log)
	_log_label = log
	var menu := Button.new()
	menu.name = "MenuButton"
	menu.text = "Main Menu"
	menu.position = Vector2(1100, 16)
	menu.pressed.connect(func() -> void: get_node("/root/GameManager").return_to_main_menu())
	root.add_child(menu)
	var bar := PanelContainer.new()
	bar.name = "HandBar"
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -132.0
	bar.offset_bottom = -8.0
	bar.offset_left = 16.0
	bar.offset_right = -16.0
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.name = "HandRow"
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	_hand_box = HBoxContainer.new()
	_hand_box.name = "PlayerHand"
	_hand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_box.add_theme_constant_override("separation", 8)
	row.add_child(_hand_box)
	_end_button = Button.new()
	_end_button.name = "EndTurnButton"
	_end_button.text = "End Turn"
	_end_button.custom_minimum_size = Vector2(120, 64)
	_end_button.pressed.connect(_on_end_turn)
	row.add_child(_end_button)
	_result_label = Label.new()
	_result_label.name = "ResultLabel"
	_result_label.set_anchors_preset(Control.PRESET_CENTER)
	_result_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 48)
	_result_label.hide()
	root.add_child(_result_label)


func _on_end_turn() -> void:
	if _busy or _battle.result != CardBattle.Result.ONGOING or _battle.acting != BattleUnit.Team.FRIENDLY:
		return
	_selected_instance = -1
	_selected_actor = -1
	_pair_targets.clear()
	_battle.end_turn()
	_refresh()
	_run_enemy_turn()


func _run_enemy_turn() -> void:
	while _battle.result == CardBattle.Result.ONGOING and _battle.acting == BattleUnit.Team.ENEMY:
		var choice := _battle.enemy_choice()
		if choice.is_empty():
			_battle.end_turn()
			break
		_refresh()
		var outcome: Dictionary = _battle.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))
		if outcome.get("ok", false) == false:
			break
		while _busy:
			await get_tree().process_frame
		if _battle.result != CardBattle.Result.ONGOING:
			break
	_busy = false
	_refresh()


func _on_card_pressed(instance_id: int) -> void:
	if _busy or _battle.acting != BattleUnit.Team.FRIENDLY or _battle.result != CardBattle.Result.ONGOING:
		return
	var card := _card_in_hand(instance_id)
	if card == null or _battle.energy(BattleUnit.Team.FRIENDLY) < card.data.cost:
		return
	var actors := _battle.eligible_actors(card)
	if actors.is_empty():
		return
	if card.data.pattern == CardData.Pattern.PAIR and _selected_instance == instance_id and not _pair_targets.is_empty():
		_confirm_pair()
		return
	if card.data.pattern == CardData.Pattern.ALL_ENEMIES and actors.size() == 1:
		_selected_instance = -1
		_selected_actor = -1
		_battle.play(instance_id, actors[0].id, -1)
		_refresh()
		return
	if card.data.pattern == CardData.Pattern.ALL_ALLIES and actors.size() == 1:
		_selected_instance = -1
		_selected_actor = -1
		_battle.play(instance_id, actors[0].id, actors[0].id)
		_refresh()
		return
	_selected_instance = instance_id
	_selected_actor = actors[0].id if actors.size() == 1 else -1
	_pair_targets.clear()
	if card.data.pattern == CardData.Pattern.PAIR:
		_log_label.text = "Choose one or two enemies, then press Slash. A second enemy swings at once."
	_refresh_marks()
	_refresh_hand()


func _choose_pair_target(unit: BattleUnit) -> void:
	if unit == null or not unit.alive or unit.team != BattleUnit.Team.ENEMY:
		return
	if _pair_targets.has(unit.id):
		_log_label.text = "%s is already chosen." % unit.data.display_name
		return
	if _pair_targets.size() >= 2:
		return
	_pair_targets.append(unit.id)
	if _pair_targets.size() >= 2:
		_confirm_pair()
		return
	_log_label.text = "%s is marked. Choose another enemy, or press Slash to swing." % unit.data.display_name
	_refresh_marks()


func _confirm_pair() -> void:
	if _pair_targets.is_empty() or _selected_actor < 0 or _selected_instance < 0:
		return
	var first := _pair_targets[0]
	var second := -1
	if _pair_targets.size() > 1:
		second = _pair_targets[1]
	var actor_id := _selected_actor
	var instance_id := _selected_instance
	_selected_instance = -1
	_selected_actor = -1
	_pair_targets.clear()
	var outcome: Dictionary = _battle.play(instance_id, actor_id, first, second)
	if outcome.get("ok", false) == false and str(outcome.get("reason", "")) == "target":
		_log_label.text = "Those are not valid targets."
	_refresh()


func _on_card_played(_side: BattleUnit.Team, card_name: String, actor_id: int, _target_id: int, damage: int, _killed: bool, hits: Array, launches: Array) -> void:
	_busy = true
	var actor := _battle.get_unit(actor_id)
	var actor_name := actor.data.display_name if actor != null and actor.data != null else "Unit"
	var self_bleed := not hits.is_empty() and bool(hits[0].get("self_bleed", false))
	var missed := not hits.is_empty() and bool(hits[0].get("missed", false))
	var all_missed := not hits.is_empty()
	for hit in hits:
		if not bool(hit.get("missed", false)):
			all_missed = false
	var blind_miss := missed and bool(hits[0].get("blind_miss", false))
	var stir_miss := missed and bool(hits[0].get("stir_miss", false))
	var blinded := not hits.is_empty() and bool(hits[0].get("blinded", false))
	var stirred := not hits.is_empty() and bool(hits[0].get("stirred", false))
	var dazed := not hits.is_empty() and bool(hits[0].get("dazed", false))
	var posture := not hits.is_empty() and bool(hits[0].get("posture", false))
	var bloody := not hits.is_empty() and bool(hits[0].get("bloody", false))
	var wicked := not hits.is_empty() and bool(hits[0].get("wicked", false))
	var flames_grant := not hits.is_empty() and bool(hits[0].get("flames_grant", false))
	var redirected := not hits.is_empty() and bool(hits[0].get("redirected", false))
	var wicked_miss := false
	for hit in hits:
		if bool(hit.get("wicked_miss", false)):
			wicked_miss = true
	if all_missed:
		if blind_miss:
			_log_label.text = "%s plays %s, but they are blinded and the attack misses." % [actor_name, card_name]
		elif wicked_miss:
			_log_label.text = _escape_line(actor_name, card_name, hits)
		elif stir_miss:
			var evaded_names: PackedStringArray = []
			for blow in hits:
				if not bool(blow.get("stir_miss", false)):
					continue
				var evader := _battle.get_unit(int(blow["target_id"]))
				evaded_names.append(evader.data.display_name if evader != null and evader.data != null else "Unit")
			_log_label.text = "%s plays %s, but %s evades." % [actor_name, card_name, ", ".join(evaded_names)]
		else:
			_log_label.text = "%s plays %s, but the attack misses." % [actor_name, card_name]
		_play_strike(actor_id)
		for hit in hits:
			var target_view := _views.get(int(hit["target_id"])) as UnitView
			if target_view != null:
				target_view.show_miss()
		_present_escapes(hits)
		_sync_daze_marks()
		_sync_blind_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif dazed:
		var dazed_unit := _battle.get_unit(int(hits[0]["target_id"]))
		var dazed_name := dazed_unit.data.display_name if dazed_unit != null and dazed_unit.data != null else "Unit"
		_log_label.text = "%s plays %s. %s is dazed and may miss the next damaging card." % [actor_name, card_name, dazed_name]
		_play_strike(actor_id)
		_show_hits(hits)
		_sync_daze_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif blinded:
		var target := _battle.get_unit(int(hits[0]["target_id"]))
		var target_name := target.data.display_name if target != null and target.data != null else "Unit"
		if bool(hits[0].get("blind_kept", false)):
			_log_label.text = "%s plays %s. %s is already blinded, so the turn is unchanged." % [actor_name, card_name, target_name]
		else:
			_log_label.text = "%s plays %s. %s is blinded for their next turn." % [actor_name, card_name, target_name]
		_play_strike(actor_id, &"sand_throw")
		_sync_blind_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif stirred:
		var stirred_unit := _battle.get_unit(int(hits[0]["target_id"]))
		var stirred_name := stirred_unit.data.display_name if stirred_unit != null and stirred_unit.data != null else "Unit"
		if bool(hits[0].get("stir_kept", false)):
			_log_label.text = "%s plays %s. The fumes are already stirred, so the turn is unchanged." % [actor_name, card_name]
		else:
			_log_label.text = "%s plays %s. %s has a 50%% chance to evade attacks on the next player turn." % [actor_name, card_name, stirred_name]
		_play_strike(actor_id)
		_sync_stir_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif bloody:
		var fresh := false
		for hit in hits:
			if bool(hit.get("bloody", false)) and not bool(hit.get("bloody_kept", false)):
				fresh = true
		if fresh:
			_log_label.text = "%s plays %s. The Goblins deal 20%% more damage for %d turns." % [actor_name, card_name, CardBattle.BLOODY_HANDS_TURNS]
		else:
			_log_label.text = "%s plays %s. The blood already on their hands is left unchanged." % [actor_name, card_name]
		_play_strike(actor_id)
		_sync_bloody_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif wicked:
		var marked := _battle.get_unit(int(hits[0]["target_id"]))
		var marked_name := marked.data.display_name if marked != null and marked.data != null else "Unit"
		if bool(hits[0].get("wicked_kept", false)):
			_log_label.text = "%s plays %s. %s is already skittish, so nothing changes." % [actor_name, card_name, marked_name]
		else:
			_log_label.text = "%s plays %s. %s grows skittish." % [actor_name, card_name, marked_name]
		_play_strike(actor_id)
		_sync_wicked_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif flames_grant:
		var burning := _battle.get_unit(int(hits[0]["target_id"]))
		var burning_name := burning.data.display_name if burning != null and burning.data != null else "Unit"
		if bool(hits[0].get("flames_kept", false)):
			_log_label.text = "%s plays %s. The flames already on %s are left unchanged." % [actor_name, card_name, burning_name]
		else:
			_log_label.text = "%s plays %s. %s may strike twice on each of the next %d attacks." % [actor_name, card_name, burning_name, CardBattle.FLAMES_CHARGES]
		_play_strike(actor_id)
		_sync_flames_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif redirected:
		var turned := _battle.get_unit(int(hits[0]["target_id"]))
		var turned_name := turned.data.display_name if turned != null and turned.data != null else "Unit"
		_log_label.text = "%s plays %s. I don't think so! It turns on %s, who takes %d." % [actor_name, card_name, turned_name, damage]
		if bool(hits[0].get("critical", false)):
			_log_label.text += " Critical hit."
		if bool(hits[0]["killed"]):
			_log_label.text += " %s falls." % turned_name
		_play_strike(actor_id)
		_show_hits(hits)
		_append_flames(hits)
		_sync_betrayal_marks()
		_sync_flames_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif posture:
		var renewed := false
		for hit in hits:
			if not bool(hit.get("posture_kept", false)):
				renewed = true
		if renewed:
			_log_label.text = "%s plays %s. Solace takes 10%% less damage from enemy attacks for %d turns." % [actor_name, card_name, CardBattle.DEFENSIVE_POSTURE_TURNS]
		else:
			_log_label.text = "%s plays %s. The posture already in place is left unchanged." % [actor_name, card_name]
		_play_strike(actor_id)
		_sync_posture_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif self_bleed:
		_log_label.text = "%s plays %s. %s starts bleeding. His next damaging card deals 50%% more." % [actor_name, card_name, actor_name]
		_play_strike(actor_id, &"sand_throw")
		_sync_bleed_marks()
		_sync_buff_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	elif launches.is_empty():
		_log_one(actor_name, card_name, hits, damage)
		_play_strike(actor_id)
		_show_hits(hits)
		_sync_hamstring_marks()
		_sync_bleed_marks()
		_sync_buff_marks()
		_sync_flames_marks()
		await get_tree().create_timer(PLAY_GAP).timeout
	else:
		_log_volley(actor_name, card_name, hits, damage)
		await _play_volley(actor_id, hits, launches)
	_busy = false
	_refresh()


func _on_battle_ended(result: CardBattle.Result) -> void:
	_result_label.text = "Victory" if result == CardBattle.Result.VICTORY else "Defeat"
	_result_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55) if result == CardBattle.Result.VICTORY else Color(1.0, 0.45, 0.45))
	_result_label.show()
	_end_button.disabled = true
	_refresh_hand()


func _refresh() -> void:
	var player_turn := _battle.acting == BattleUnit.Team.FRIENDLY and _battle.result == CardBattle.Result.ONGOING
	_turn_label.text = _turn_text(player_turn)
	if _battle.result == CardBattle.Result.VICTORY:
		_turn_label.text = "Victory"
	elif _battle.result == CardBattle.Result.DEFEAT:
		_turn_label.text = "Defeat"
	if player_turn:
		_energy_label.text = "Energy %d / %d" % [_battle.energy(BattleUnit.Team.FRIENDLY), CardBattle.ENERGY_CAP]
	else:
		_energy_label.text = ""
	_end_button.disabled = _busy or not player_turn
	_refresh_hand()
	_refresh_marks()
	_sync_hamstring_marks()
	_sync_bleed_marks()
	_sync_buff_marks()
	_sync_daze_marks()
	_sync_posture_marks()
	_sync_blind_marks()
	_sync_stir_marks()
	_sync_bloody_marks()
	_sync_wicked_marks()
	_sync_betrayal_marks()
	_sync_flames_marks()


func _refresh_hand() -> void:
	for child in _hand_box.get_children():
		_hand_box.remove_child(child)
		child.free()
	var player_turn := _battle.acting == BattleUnit.Team.FRIENDLY and _battle.result == CardBattle.Result.ONGOING and not _busy
	for card in _battle.player_hand():
		var button := Button.new()
		button.text = "%s\n%d" % [card.data.display_name, card.data.cost]
		button.custom_minimum_size = Vector2(110, 88)
		button.disabled = not player_turn or _battle.energy(BattleUnit.Team.FRIENDLY) < card.data.cost or not _battle.can_play(card)
		if card.instance_id == _selected_instance:
			button.modulate = Color(1.0, 0.9, 0.55)
		button.pressed.connect(_on_card_pressed.bind(card.instance_id))
		_hand_box.add_child(button)


func _refresh_marks() -> void:
	var card := _selected_card()
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		var actor := card != null and _actor_allowed(card, unit) and (_selected_actor < 0 or unit.id == _selected_actor)
		var target := false
		if card != null and card.data.grants_flames:
			target = _selected_actor >= 0 and _solace_target(card, unit)
		elif card != null and card.data.pattern != CardData.Pattern.ALL_ALLIES and _selected_actor >= 0 and unit.team == BattleUnit.Team.ENEMY and unit.alive:
			target = true
		if target and card.data.melee_only and unit.data != null and unit.data.combat_role == &"ranged":
			target = false
		view.set_soldier_selected(actor)
		view.set_command_target(target)


func _selected_card() -> CardInstance:
	return _card_in_hand(_selected_instance)


func _card_in_hand(instance_id: int) -> CardInstance:
	for card in _battle.player_hand():
		if card.instance_id == instance_id:
			return card
	return null


func _solace_target(card: CardInstance, unit: BattleUnit) -> bool:
	if card == null or unit == null or not card.data.grants_flames or not unit.alive:
		return false
	if unit.team != BattleUnit.Team.FRIENDLY:
		return false
	return unit.data != null and unit.data.family_id != &"goblin_infantry"


func _actor_allowed(card: CardInstance, unit: BattleUnit) -> bool:
	if card == null or unit == null or not unit.alive:
		return false
	for actor in _battle.eligible_actors(card):
		if actor.id == unit.id:
			return true
	return false


func _unit_at(world: Vector2) -> BattleUnit:
	var best: BattleUnit = null
	var best_distance := PICK_RADIUS
	for unit in _battle.units:
		if not unit.alive:
			continue
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		var distance := world.distance_to(view.global_position)
		if distance <= best_distance:
			best = unit
			best_distance = distance
	return best


func _fit_camera() -> void:
	if _camera == null or _environment == null:
		return
	var arena := _environment.resolved_arena()
	_camera.position = projection.project(arena.get_center())
	var span := projection.project(arena.end) - projection.project(arena.position)
	var screen := get_viewport_rect().size
	var usable_y := maxf(screen.y - 170.0, 1.0)
	var zoom_x := screen.x / maxf(absf(span.x), 1.0)
	var zoom_y := usable_y / maxf(absf(span.y), 1.0)
	var fitted := minf(zoom_x, zoom_y) * 0.92
	_camera.zoom = Vector2(fitted, fitted)


func _log_one(actor_name: String, card_name: String, hits: Array, damage: int) -> void:
	if hits.is_empty():
		_log_label.text = "%s plays %s." % [actor_name, card_name]
		return
	var target := _battle.get_unit(int(hits[0]["target_id"]))
	var target_name := target.data.display_name if target != null and target.data != null else "Unit"
	var opening: Array = []
	for hit in hits:
		if not bool(hit.get("flames", false)):
			opening.append(hit)
	if opening.size() > 1:
		_log_label.text = "%s plays %s." % [actor_name, card_name]
		for blow in opening:
			var struck := _battle.get_unit(int(blow["target_id"]))
			var struck_name := struck.data.display_name if struck != null and struck.data != null else "Unit"
			if bool(blow.get("stir_miss", false)):
				_log_label.text += " %s evades." % struck_name
			elif bool(blow.get("missed", false)):
				_log_label.text += " %s is missed." % struck_name
			else:
				_log_label.text += " %s takes %d." % [struck_name, int(blow["damage"])]
				if bool(blow["killed"]):
					_log_label.text += " %s falls." % struck_name
		if bool(hits[0].get("buff_spent", false)):
			_log_label.text += " The damage buff is spent."
		_append_flames(hits)
		return
	_log_label.text = "%s plays %s. %s takes %d." % [actor_name, card_name, target_name, damage]
	if bool(hits[0].get("critical", false)):
		_log_label.text += " Critical hit."
	if bool(hits[0]["killed"]):
		_log_label.text += " %s falls." % target_name
	elif bool(hits[0].get("hamstrung", false)):
		_log_label.text += " %s is hamstrung and cannot act next turn." % target_name
	if bool(hits[0].get("buff_spent", false)):
		_log_label.text += " The damage buff is spent."
	_append_flames(hits)


func _on_poison_ticked(ticks: Array) -> void:
	_present_ailment(ticks, "poison", false)


func _on_bleed_ticked(ticks: Array) -> void:
	_present_ailment(ticks, "bleeding", true)


func _present_ailment(ticks: Array, noun: String, bleeding: bool) -> void:
	var lines: PackedStringArray = []
	for tick in ticks:
		var unit := _battle.get_unit(int(tick["unit_id"]))
		var unit_name := unit.data.display_name if unit != null and unit.data != null else "Unit"
		var view := _views.get(int(tick["unit_id"])) as UnitView
		if view != null:
			if bleeding:
				view.show_bleed_damage(int(tick["damage"]))
			else:
				view.show_poison_damage(int(tick["damage"]))
			if bool(tick["killed"]):
				view.play_death()
		lines.append("%s takes %d from %s." % [unit_name, int(tick["damage"]), noun])
		if bool(tick["killed"]):
			lines.append("%s falls." % unit_name)
	if lines.is_empty() or _log_label == null:
		return
	var sentence := " ".join(lines)
	if _log_label.text == "":
		_log_label.text = sentence
	else:
		_log_label.text += " " + sentence
	_sync_bleed_marks()


func _sync_bleed_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		var count := _battle.bleed_count(unit.id) if unit.alive else 0
		view.sync_bleed_marks(count)


func _on_turn_started(_side: BattleUnit.Team) -> void:
	_sync_hamstring_marks()
	if _battle.skipping_ids().is_empty():
		return
	var names: PackedStringArray = []
	for unit_id in _battle.skipping_ids():
		var unit := _battle.get_unit(int(unit_id))
		if unit != null and unit.data != null:
			names.append(unit.data.display_name)
	if not names.is_empty():
		_log_label.text = "%s cannot act this turn." % ", ".join(names)


func _turn_text(player_turn: bool) -> String:
	var label := "Your turn" if player_turn else "Enemy turn"
	if _battle.skipping_ids().is_empty():
		return label
	var names: PackedStringArray = []
	for unit_id in _battle.skipping_ids():
		var unit := _battle.get_unit(int(unit_id))
		if unit != null and unit.data != null:
			names.append(unit.data.display_name)
	if names.is_empty():
		return label
	return "%s. %s cannot act." % [label, ", ".join(names)]


func _sync_hamstring_marks() -> void:
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		var mark := view.get_node_or_null("HamstringMark") as Label
		var show := _battle.is_hamstrung(unit.id)
		if not show:
			if mark != null:
				mark.visible = false
			continue
		if mark == null:
			mark = Label.new()
			mark.name = "HamstringMark"
			mark.text = "Hamstrung"
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.z_index = 5
			mark.add_theme_font_size_override("font_size", 14)
			mark.add_theme_color_override("font_color", Color(0.95, 0.72, 0.28))
			var crown := 140.0
			var sprite := view.get_node_or_null("UnitSprite") as UnitBattleSprite
			if sprite != null:
				crown = sprite.visual_crown()
			mark.position = Vector2(-58.0, -crown - 16.0)
			view.add_child(mark)
		mark.visible = true


func _log_volley(actor_name: String, card_name: String, hits: Array, damage: int) -> void:
	var names: PackedStringArray = []
	var evaded: PackedStringArray = []
	var poisoned := 0
	for hit in hits:
		if bool(hit.get("flames", false)):
			continue
		var target := _battle.get_unit(int(hit["target_id"]))
		var target_name := target.data.display_name if target != null and target.data != null else "Unit"
		if bool(hit.get("wicked_miss", false)):
			continue
		if bool(hit.get("stir_miss", false)):
			evaded.append(target_name)
			continue
		if bool(hit["killed"]):
			target_name += " falls"
		names.append(target_name)
		if bool(hit["poisoned"]):
			poisoned += 1
	if names.is_empty():
		_log_label.text = "%s plays %s, but %s evades." % [actor_name, card_name, ", ".join(evaded)]
	else:
		_log_label.text = "%s plays %s. %s take %d." % [actor_name, card_name, ", ".join(names), damage]
		if not evaded.is_empty():
			_log_label.text += " %s evades." % ", ".join(evaded)
	var slipped := _escape_line("", "", hits)
	if slipped != "":
		_log_label.text += " " + slipped
	if poisoned > 0:
		_log_label.text += " Poisoned: %d." % poisoned
	if not hits.is_empty() and bool(hits[0].get("buff_spent", false)):
		_log_label.text += " The damage buff is spent."
	_append_flames(hits)


func _sync_daze_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_daze_mark(_battle.is_dazed(unit.id))


func _sync_buff_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_buff_mark(_battle.has_damage_buff(unit.id))


func _sync_posture_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_posture_mark(_battle.has_defensive_posture(unit.id))


func _escape_line(actor_name: String, card_name: String, hits: Array) -> String:
	var sentence := ""
	for hit in hits:
		if not bool(hit.get("wicked_miss", false)):
			continue
		var runner := _battle.get_unit(int(hit["target_id"]))
		var runner_name := runner.data.display_name if runner != null and runner.data != null else "Unit"
		var piece := "%s slips away" % runner_name
		if bool(hit.get("escape_moved", false)):
			var comrade := _battle.get_unit(int(hit.get("comrade_id", -1)))
			var comrade_name := comrade.data.display_name if comrade != null and comrade.data != null else "a comrade"
			piece = "%s slips behind %s" % [runner_name, comrade_name]
		if sentence == "":
			sentence = piece
		else:
			sentence += ", and " + piece
	if sentence == "":
		return ""
	if actor_name == "":
		return sentence + "."
	return "%s plays %s, but %s." % [actor_name, card_name, sentence]


func _present_escapes(hits: Array) -> void:
	for hit in hits:
		if not bool(hit.get("escape_moved", false)):
			continue
		var view := _views.get(int(hit["target_id"])) as UnitView
		if view != null:
			view.begin_escape_slide(hit["escape_from"])


func _append_flames(hits: Array) -> void:
	var extra_damage := 0
	var extra := 0
	for hit in hits:
		if not bool(hit.get("flames", false)):
			continue
		extra += 1
		extra_damage += int(hit["damage"])
	if extra == 0:
		return
	_log_label.text += " The flames strike again for %d." % extra_damage


func _sync_flames_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_flames_mark(_battle.has_flames(unit.id))


func _sync_wicked_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_wicked_mark(_battle.is_skittish(unit.id))


func _sync_betrayal_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_betrayal_mark(_battle.has_betrayal(unit.id))


func _sync_bloody_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_bloody_mark(_battle.has_bloody_hands(unit.id))


func _sync_stir_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_stir_mark(_battle.is_stirring(unit.id))


func _sync_blind_marks() -> void:
	if _battle == null:
		return
	for unit in _battle.units:
		var view := _views.get(unit.id) as UnitView
		if view == null:
			continue
		view.sync_blind_mark(_battle.is_blinded(unit.id))


func _play_strike(actor_id: int, clip_name: StringName = &"attack") -> UnitBattleSprite:
	var actor_view := _views.get(actor_id) as UnitView
	if actor_view == null:
		return null
	var sprite := actor_view.get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite != null:
		sprite.play_strike(clip_name)
	return sprite


func _show_hits(hits: Array) -> void:
	for hit in hits:
		var target_view := _views.get(int(hit["target_id"])) as UnitView
		if target_view == null:
			continue
		if bool(hit.get("missed", false)):
			target_view.show_miss()
			_present_escapes([hit])
			continue
		var amount := int(hit["damage"])
		target_view.play_hit(amount, bool(hit.get("critical", false)), BattleSimulation.Impact.SIGNIFICANT)
		if bool(hit["killed"]):
			target_view.play_death()


## The attack clip's release frame launches one visual sludge shot per enemy.
## Damage was already applied. These shots do not resolve a second hit.
func _play_volley(actor_id: int, hits: Array, launches: Array) -> void:
	var sprite := _play_strike(actor_id)
	await _wait_for_release(sprite)
	var profile := load("res://data/projectiles/sludge.tres") as ProjectileProfile
	var actor := _battle.get_unit(actor_id)
	var origin := actor.position if actor != null else Vector2.ZERO
	for target_id in launches:
		var target := _battle.get_unit(int(target_id))
		if target == null:
			continue
		var shot := _visual_sludge(profile, origin, target.position, int(target_id))
		_visual_shots.append(shot)
		_flight_shots.launch(shot)
	while _volley_flying():
		await get_tree().process_frame
	_show_hits(hits)


func _wait_for_release(sprite: UnitBattleSprite) -> void:
	if sprite == null:
		return
	var released := {"done": false}
	var notice := func() -> void: released["done"] = true
	sprite.attack_released.connect(notice, CONNECT_ONE_SHOT)
	var elapsed := 0.0
	while not bool(released["done"]) and elapsed < 1.5:
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func _volley_flying() -> bool:
	for shot in _visual_shots:
		if shot.active:
			return true
	return false


func _visual_sludge(profile: ProjectileProfile, from: Vector2, aim: Vector2, target_id: int) -> Projectile:
	var shot := Projectile.new()
	shot.id = _next_shot_id
	_next_shot_id += 1
	shot.target_id = target_id
	shot.aim = aim
	shot.damage = 0
	shot.active = true
	var travel := aim - from
	var direction := travel.normalized() if travel.length_squared() > 0.0001 else Vector2.RIGHT
	var forward := 0.0 if profile == null else maxf(profile.launch_forward, 0.0)
	shot.origin = from + direction * forward
	shot.position = shot.origin
	shot.direction = direction
	shot.trajectory = Projectile.Trajectory.ARC
	shot.impact = Projectile.Impact.GROUND
	if profile != null:
		shot.travel_duration = profile.travel_duration if profile.travel_duration > 0.0 else 0.7
		shot.arc_height = maxf(profile.arc_height, 0.0)
		shot.launch_height = maxf(profile.launch_height, 0.0)
		shot.spin_speed = profile.spin_speed
		shot.visual_scale = maxf(profile.visual_scale, 0.1)
		shot.drawn_scale = profile.drawn_scale
		shot.speed = profile.speed
		shot.sprite_path = profile.sprite_path
		shot.sprite_sheet = profile.sprite_sheet
		shot.sprite_sheet_columns = maxi(profile.sprite_sheet_columns, 0)
		shot.sprite_sheet_rows = maxi(profile.sprite_sheet_rows, 0)
		shot.sheet_loop_start = maxi(profile.sheet_loop_start, 0)
		shot.sheet_loop_count = maxi(profile.sheet_loop_count, 0)
		shot.sheet_settle_start = profile.sheet_settle_start
		shot.sheet_settle_count = maxi(profile.sheet_settle_count, 0)
		shot.sheet_rest_start = profile.sheet_rest_start
		shot.sheet_rest_count = maxi(profile.sheet_rest_count, 0)
	shot.flight_limit = shot.solve_ground_progress()
	shot.remaining_lifetime = shot.travel_duration * shot.flight_limit + 0.05
	return shot

