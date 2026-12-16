extends SceneTree
## Headless checks for the staged card battle.
##
##   godot --headless --path . -s res://tests/card_battle_tests.gd


var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var content := root.get_node("GameData")
	_test_assets()
	_test_cards(content)
	_test_opening(content)
	_test_damage_and_eligibility(content)
	_test_energy_and_retention(content)
	_test_reshuffle(content)
	_test_wipe(content)
	_test_enemy_choice(content)
	_test_secret_deck(content)
	_test_bucket_violence(content)
	_test_hamstring(content)
	await _test_scene()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(_failures)


func _test_assets() -> void:
	_check("archer presentation is present", ResourceLoader.exists("res://data/presentation/archer.tres"))
	_check("knight presentation is present", ResourceLoader.exists("res://data/presentation/knight.tres"))
	_check("hobgoblin presentation is present", ResourceLoader.exists("res://data/presentation/hobgoblin.tres"))
	_check("scumbucket presentation is present", ResourceLoader.exists("res://data/presentation/scumbucket.tres"))
	_check("sludge projectile is present", ResourceLoader.exists("res://data/projectiles/sludge.tres"))
	_check("village battlefield is present", ResourceLoader.exists("res://resources/environments/village_outskirts.gd"))


func _test_cards(content: Node) -> void:
	var hack: CardData = content.get_card(&"hack")
	var shoot: CardData = content.get_card(&"shoot")
	_check("hack costs 1", hack != null and hack.cost == 1 and hack.damage == 8 and hack.side == BattleUnit.Team.ENEMY)
	_check("shoot is a player card", shoot != null and shoot.side == BattleUnit.Team.FRIENDLY and shoot.damage == 10 and shoot.eligible_unit_ids.has(&"archer"))


func _test_opening(content: Node) -> void:
	var battle := CardBattle.new()
	battle.begin(content, 4)
	var archers := 0
	var knights := 0
	var hobs := 0
	var buckets := 0
	var planted := true
	for unit in battle.units:
		if unit.data.id == &"archer":
			archers += 1
		elif unit.data.id == &"knight":
			knights += 1
		elif unit.data.id == &"hobgoblin":
			hobs += 1
		elif unit.data.id == &"scumbucket":
			buckets += 1
		if unit.position == Vector2.ZERO:
			planted = false
	_check("the roster is two archers, a knight, two hobgoblins and a scumbucket", archers == 2 and knights == 1 and hobs == 2 and buckets == 1 and planted)
	_check("both sides draw an opening hand of 5", battle.hand_size(BattleUnit.Team.FRIENDLY) == 5 and battle.hand_size(BattleUnit.Team.ENEMY) == 5)
	_check("the first turn grants 3 energy and the enemy pool stays empty", battle.energy(BattleUnit.Team.FRIENDLY) == 3 and battle.energy(BattleUnit.Team.ENEMY) == 0 and battle.acting == BattleUnit.Team.FRIENDLY)
	var player_only := true
	for card in battle.player_hand():
		if card.data.side != BattleUnit.Team.FRIENDLY:
			player_only = false
	_check("the player hand contains only player cards", player_only)


func _test_damage_and_eligibility(content: Node) -> void:
	var battle := _battle_with(content, [&"strike", &"strike"], [&"hack"], 9)
	var hob := battle.get_unit(3)
	var before := hob.health
	var before_position := hob.position
	var strike := battle.player_hand()[0]
	var refused := battle.play(strike.instance_id, 0, hob.id)
	_check("an archer cannot play Strike", refused["ok"] == false and refused["reason"] == "actor" and hob.health == before)
	var landed := battle.play(strike.instance_id, 2, hob.id)
	_check("strike deals its printed damage and does not move the target", landed["ok"] == true and landed["damage"] == 12 and hob.health == before - 12 and hob.position == before_position)
	var again := battle.play(strike.instance_id, 2, hob.id)
	_check("a played card leaves the hand", again["ok"] == false and again["reason"] == "not in hand")


func _test_energy_and_retention(content: Node) -> void:
	var battle := _battle_with(content, [&"strike", &"strike", &"strike", &"strike"], [&"hack"], 2)
	var kept: Array[int] = []
	for card in battle.player_hand():
		kept.append(card.instance_id)
	var played_id: int = battle.player_hand()[0].instance_id
	battle.play(played_id, 2, 3)
	_check("one strike leaves 1 energy", battle.energy(BattleUnit.Team.FRIENDLY) == 1)
	var still_held := true
	for instance_id in kept:
		if instance_id == played_id:
			continue
		var found := false
		for card in battle.player_hand():
			if card.instance_id == instance_id:
				found = true
		if not found:
			still_held = false
	_check("unplayed cards stay in hand", still_held and battle.hand_size(BattleUnit.Team.FRIENDLY) == 3)
	battle.end_turn()
	_finish_enemy(battle)
	_check("energy refills to 3 with no carryover", battle.acting == BattleUnit.Team.FRIENDLY and battle.energy(BattleUnit.Team.FRIENDLY) == 3)
	var returned := true
	for instance_id in kept:
		if instance_id == played_id:
			continue
		var found := false
		for card in battle.player_hand():
			if card.instance_id == instance_id:
				found = true
		if not found:
			returned = false
	_check("those cards are still in hand on the next player turn", returned)


func _test_reshuffle(content: Node) -> void:
	var battle := _battle_with(content, [&"shoot"], [&"hack"], 6)
	var shoot := battle.player_hand()[0]
	battle.play(shoot.instance_id, 0, 3)
	_check("the hand is empty after the only card is played", battle.hand_size(BattleUnit.Team.FRIENDLY) == 0)
	battle.end_turn()
	_finish_enemy(battle)
	_check("an empty draw pile reshuffles the discard", battle.acting == BattleUnit.Team.FRIENDLY and battle.hand_size(BattleUnit.Team.FRIENDLY) == 1 and battle.player_hand()[0].data.id == &"shoot")


func _test_wipe(content: Node) -> void:
	var battle := _battle_with(content, [&"shoot", &"shoot"], [&"hack"], 8)
	for unit in battle.units:
		if unit.team != BattleUnit.Team.ENEMY:
			continue
		unit.health = 0
		unit.alive = unit.id == 3
		if unit.id == 3:
			unit.health = 10
	var shoot := battle.player_hand()[0]
	var first := battle.play(shoot.instance_id, 0, 3)
	var spare := battle.player_hand()[0]
	var second := battle.play(spare.instance_id, 0, 4)
	_check("wiping the enemy side ends the battle", first["ok"] == true and first["killed"] == true and battle.result == CardBattle.Result.VICTORY)
	_check("a finished battle rejects another play", second["ok"] == false and second["reason"] == "battle over")


func _test_enemy_choice(content: Node) -> void:
	var first := CardBattle.new()
	var second := CardBattle.new()
	first.begin(content, 21)
	second.begin(content, 21)
	var same_hand := true
	for index in first.player_hand().size():
		if first.player_hand()[index].data.id != second.player_hand()[index].data.id:
			same_hand = false
	_check("the same seed deals the same player hand", same_hand and first.enemy_draw_ids() == second.enemy_draw_ids())
	first.end_turn()
	var choice := first.enemy_choice()
	var played := first.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))
	_check("the enemy plays the cheapest legal card", played["ok"] == true and played["card_name"] == "Hack" and played["damage"] == 8)


func _test_secret_deck(content: Node) -> void:
	var deck := CardDeck.new()
	var fling := CardInstance.new()
	fling.data = content.get_card(&"fling")
	deck.draw_pile.append(fling)
	var hack := CardInstance.new()
	hack.data = content.get_card(&"hack")
	deck.hand.append(hack)
	_check("a later event can remove one enemy draw-pile card", deck.remove_from_draw(&"fling") and deck.draw_pile.is_empty() and deck.hand.size() == 1 and not deck.remove_from_draw(&"hack"))
	var battle := CardBattle.new()
	battle.begin(content, 15)
	var shown := ""
	for card in battle.player_hand():
		shown += card.data.display_name
	_check("the display hand does not name enemy cards", shown.find("Hack") < 0 and shown.find("Fling") < 0 and shown.find("Bloody") < 0)


func _test_scene() -> void:
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	_check("the card battle scene loads", battle_view != null)
	if battle_view == null:
		return
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var units := 0
	for child in battle_view.get_node("Stage").get_children():
		if child is UnitView:
			units += 1
	var hand := battle_view.get_node("Hud").get_child(0).get_node("HandBar/HandRow/PlayerHand")
	var texts := ""
	var buttons := 0
	for child in hand.get_children():
		if child is Button:
			buttons += 1
			texts += (child as Button).text
	var player_cards := texts.find("Hack") < 0 and texts.find("Fling") < 0 and (texts.find("Shoot") >= 0 or texts.find("Strike") >= 0 or texts.find("Hamstring") >= 0)
	var hud := battle_view.get_node("Hud").get_child(0)
	var energy := (hud.get_node("EnergyLabel") as Label).text
	_check("the scene plants six soldiers and only the player hand", units == 6 and buttons == 5 and player_cards and energy == "Energy 3 / 3")
	(hud.get_node("HandBar/HandRow/EndTurnButton") as Button).pressed.emit()
	await create_timer(4.5).timeout
	var log := (hud.get_node("LogLabel") as Label).text
	var after := (hud.get_node("EnergyLabel") as Label).text
	var showed_card := log.find("plays Hack") >= 0 or log.find("plays Fling") >= 0 or log.find("plays Bucket Violence") >= 0
	_check("ending the turn shows the enemy card as it resolves", showed_card and after == "Energy 3 / 3")
	battle_view.queue_free()
	await process_frame


func _test_bucket_violence(content: Node) -> void:
	var card: CardData = content.get_card(&"bucket_violence")
	var profile: ProjectileProfile = load("res://data/projectiles/sludge.tres")
	_check("bucket violence costs 3 and prints 5 damage", card != null and card.cost == 3 and card.damage == 5 and card.pattern == CardData.Pattern.ALL_ENEMIES and is_equal_approx(card.poison_chance, 0.3) and card.eligible_unit_ids.has(&"scumbucket") and card.damage != profile.impact_damage)
	var battle := _battle_with(content, [&"shoot"], [&"bucket_violence"], 3)
	var hob := battle.get_unit(3)
	var player_has_bucket := false
	for held in battle.player_hand():
		if held.data.id == &"bucket_violence":
			player_has_bucket = true
	_check("the player deck does not receive bucket violence", not player_has_bucket)
	battle.end_turn()
	var choice := battle.enemy_choice()
	var refused := battle.play(int(choice["instance_id"]), hob.id, 0)
	_check("only a scumbucket can play bucket violence", refused["ok"] == false and refused["reason"] == "actor" and battle.get_unit(0).health == 35)
	var health_before := {}
	for unit in battle.living(BattleUnit.Team.FRIENDLY):
		health_before[unit.id] = unit.health
	battle.get_unit(1).alive = false
	battle.get_unit(1).health = 0
	var played := battle.play(int(choice["instance_id"]), 5, -1)
	var launches: Array = played["launches"]
	var hits: Array = played["hits"]
	var damage_once := true
	for unit_id in health_before.keys():
		if int(unit_id) == 1:
			continue
		if battle.get_unit(int(unit_id)).health != int(health_before[unit_id]) - 5:
			damage_once = false
	_check("each living enemy loses exactly 5 and the dead enemy is not launched at", played["ok"] == true and played["damage"] == 5 and launches.size() == 2 and hits.size() == 2 and launches.has(1) == false and battle.get_unit(1).health == 0 and damage_once)
	var again := battle.play(int(choice["instance_id"]), 5, -1)
	_check("bucket violence resolves once", again["ok"] == false and again["reason"] == "not in hand" and battle.get_unit(0).health == 30)
	var broke := _battle_with(content, [&"shoot"], [&"hack", &"bucket_violence"], 4)
	broke.end_turn()
	var opening := broke.enemy_choice()
	broke.play(int(opening["instance_id"]), int(opening["actor_id"]), int(opening["target_id"]))
	var bucket_id := broke.first_hand_instance(BattleUnit.Team.ENEMY, &"bucket_violence")
	var blocked := broke.play(bucket_id, 5, 0)
	_check("bucket violence requires 3 energy", broke.energy(BattleUnit.Team.ENEMY) == 2 and broke.enemy_choice().is_empty() and blocked["ok"] == false and blocked["reason"] == "energy")
	for unit in broke.living(BattleUnit.Team.FRIENDLY):
		unit.health = 0
		unit.alive = false
	var empty := _battle_with(content, [&"shoot"], [&"bucket_violence"], 8)
	for unit in empty.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			unit.health = 0
			unit.alive = false
	empty.end_turn()
	var no_target := empty.enemy_choice()
	_check("bucket violence needs a living enemy", no_target.is_empty())
	var poison_seed := 1
	var pattern: Array = []
	for candidate in 40:
		pattern = _poison_rolls(candidate, 3)
		if bool(pattern[0]) != bool(pattern[1]) or bool(pattern[1]) != bool(pattern[2]):
			poison_seed = candidate
			break
	var poisoned := _battle_with(content, [&"shoot"], [&"bucket_violence"], poison_seed)
	poisoned.end_turn()
	var volley := poisoned.enemy_choice()
	var result := poisoned.play(int(volley["instance_id"]), 5, -1)
	var rolls_match := true
	var result_hits: Array = result["hits"]
	for index in result_hits.size():
		var hit: Dictionary = result_hits[index]
		if bool(hit["poisoned"]) != bool(pattern[index]):
			rolls_match = false
		if bool(hit["poisoned"]) != poisoned.is_poisoned(int(hit["target_id"])):
			rolls_match = false
		if poisoned.get_unit(int(hit["target_id"])).poison_remaining != 0.0:
			rolls_match = false
	var mixed := bool(pattern[0]) != bool(pattern[1]) or bool(pattern[1]) != bool(pattern[2])
	_check("each living enemy rolls poison on its own", mixed and result_hits.size() == 3 and rolls_match)


func _test_hamstring(content: Node) -> void:
	var card: CardData = content.get_card(&"hamstring")
	_check("hamstring costs 2 and deals 5", card != null and card.cost == 2 and card.damage == 5 and is_equal_approx(card.hamstring_chance, 0.5) and card.melee_only and card.eligible_unit_ids.has(&"knight"))
	var applied_seed := _hamstring_seed(true, 1)
	var missed_seed := _hamstring_seed(false, 1)
	var battle := _hamstring_battle(content, applied_seed)
	var hob := battle.get_unit(3)
	var before := hob.health
	var instance_id := battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring")
	var wrong_actor := battle.play(instance_id, 0, hob.id)
	var ranged := battle.play(instance_id, 2, 5)
	_check("only the knight can play hamstring", wrong_actor["ok"] == false and wrong_actor["reason"] == "actor" and hob.health == before and battle.energy(BattleUnit.Team.FRIENDLY) == 3)
	_check("scumbucket cannot be hamstrung", ranged["ok"] == false and ranged["reason"] == "target" and battle.get_unit(5).health == battle.get_unit(5).max_health)
	var landed := battle.play(instance_id, 2, hob.id)
	_check("a successful hamstring deals 5 once and marks the hobgoblin", landed["ok"] == true and landed["damage"] == 5 and bool(landed["hits"][0]["hamstrung"]) and hob.health == before - 5 and battle.is_hamstrung(hob.id) and battle.energy(BattleUnit.Team.FRIENDLY) == 1)
	var missed := _hamstring_battle(content, missed_seed)
	var missed_hob := missed.get_unit(3)
	var missed_before := missed_hob.health
	var missed_play := missed.play(missed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, missed_hob.id)
	_check("a missed roll still deals 5 and does not mark the hobgoblin", missed_play["ok"] == true and missed_play["damage"] == 5 and bool(missed_play["hits"][0]["hamstrung"]) == false and missed_hob.health == missed_before - 5 and missed.is_hamstrung(missed_hob.id) == false)
	battle.end_turn()
	var blocked := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), hob.id, 0)
	var other := battle.enemy_choice()
	_check("the hamstrung hobgoblin skips one turn while the other hobgoblin acts", blocked["ok"] == false and blocked["reason"] == "actor" and int(other["actor_id"]) == 4 and battle.energy(BattleUnit.Team.ENEMY) == 3)
	var drawing := _battle_with(content, [&"hamstring"], [&"hack", &"hack", &"hack", &"hack", &"hack", &"hack"], applied_seed)
	drawing.end_turn()
	var spent := drawing.enemy_choice()
	drawing.play(int(spent["instance_id"]), int(spent["actor_id"]), int(spent["target_id"]))
	drawing.end_turn()
	drawing.play(drawing.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, 3)
	var before_draw := drawing.hand_size(BattleUnit.Team.ENEMY)
	drawing.end_turn()
	_check("hamstring still refills energy and draws", before_draw == 4 and drawing.hand_size(BattleUnit.Team.ENEMY) == 5 and drawing.energy(BattleUnit.Team.ENEMY) == 3 and drawing.is_hamstrung(3))
	var bucket_side := _battle_with(content, [&"hamstring"], [&"fling", &"fling"], applied_seed)
	bucket_side.play(bucket_side.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, 3)
	bucket_side.end_turn()
	var bucket_play := bucket_side.play(bucket_side.first_hand_instance(BattleUnit.Team.ENEMY, &"fling"), 5, 0)
	_check("the scumbucket can act while a hobgoblin is hamstrung", bucket_play["ok"] == true and bucket_side.energy(BattleUnit.Team.ENEMY) == 1)
	battle.end_turn()
	_check("hamstring expires when the skipped turn ends", battle.is_hamstrung(hob.id) == false and battle.skipping_ids().is_empty())
	battle.end_turn()
	var resumed := battle.enemy_choice()
	_check("the effect does not skip a second turn", int(resumed["actor_id"]) == hob.id and battle.is_hamstrung(hob.id) == false)
	var twice_seed := _hamstring_seed(true, 2)
	var twice := _hamstring_battle(content, twice_seed)
	var twice_id := twice.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring")
	twice.play(twice_id, 2, 3)
	twice._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var second_id := twice.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring")
	var second := twice.play(second_id, 2, 3)
	_check("a second hamstring does not add another skip", second["ok"] == true and twice.is_hamstrung(3))
	twice.end_turn()
	twice.end_turn()
	_check("the repeated hamstring still lasts one turn", twice.is_hamstrung(3) == false)
	var dying := _hamstring_battle(content, applied_seed)
	dying.get_unit(3).health = 5
	var fatal := dying.play(dying.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, 3)
	dying.end_turn()
	_check("a dead unit does not keep hamstring", fatal["killed"] == true and dying.is_hamstrung(3) == false and dying.skipping_ids().has(3) == false)


func _hamstring_battle(content: Node, battle_seed: int) -> CardBattle:
	var player: Array[StringName] = [&"hamstring", &"hamstring", &"hamstring"]
	var enemy: Array[StringName] = [&"hack", &"hack", &"hack", &"hack", &"hack", &"fling"]
	return _battle_with(content, player, enemy, battle_seed)


func _hamstring_seed(want: bool, rolls: int) -> int:
	for candidate in 80:
		var flags := _chance_flags(candidate, rolls, 0.5)
		var matched := true
		for flag in flags:
			if bool(flag) != want:
				matched = false
		if matched:
			return candidate
	return 1


func _chance_flags(battle_seed: int, count: int, chance: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = battle_seed
	var flags: Array = []
	for _index in count:
		flags.append(rng.randf() < chance)
	return flags


func _poison_rolls(battle_seed: int, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = battle_seed
	var rolls: Array = []
	for _index in count:
		rolls.append(rng.randf() < 0.3)
	return rolls


func _battle_with(content: Node, player_ids: Array, enemy_ids: Array, battle_seed: int) -> CardBattle:
	var player: Array[StringName] = []
	var enemy: Array[StringName] = []
	for card_id in player_ids:
		player.append(card_id)
	for card_id in enemy_ids:
		enemy.append(card_id)
	var battle := CardBattle.new()
	battle.begin(content, battle_seed, player, enemy)
	return battle


func _finish_enemy(battle: CardBattle) -> void:
	while battle.result == CardBattle.Result.ONGOING and battle.acting == BattleUnit.Team.ENEMY:
		var choice := battle.enemy_choice()
		if choice.is_empty():
			battle.end_turn()
			return
		battle.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))


func _check(label: String, passed: bool) -> void:
	_checks += 1
	if passed:
		return
	_failures += 1
	print("FAIL: %s" % label)
