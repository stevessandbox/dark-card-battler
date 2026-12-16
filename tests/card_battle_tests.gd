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
	_test_poison(content)
	_test_bleeding(content)
	_test_mental_deficiency(content)
	_test_daze(content)
	await _test_defensive_posture(content)
	await _test_sand_in_the_eye(content)
	await _test_stir(content)
	await _test_bloody_hands(content)
	await _test_wicked_thoughts(content)
	await _test_flames_of_solace(content)
	await _test_prodigal_shot(content)
	await _test_slash(content)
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
	var cheapest := 99
	for held in first._deck(BattleUnit.Team.ENEMY).hand:
		if first.energy(BattleUnit.Team.ENEMY) >= held.data.cost and first.can_play(held):
			cheapest = mini(cheapest, held.data.cost)
	var played := first.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))
	var played_cost := 99
	if played["ok"]:
		played_cost = content.get_card(played["card_id"]).cost
	_check("the enemy plays the cheapest legal card", played["ok"] == true and played_cost == cheapest and cheapest < 99)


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
	_check("the display hand does not name enemy cards", shown.find("Hack") < 0 and shown.find("Fling") < 0 and shown.find("Bloody") < 0 and shown.find("Stir") < 0 and shown.find("Wicked") < 0)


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
	var player_cards := texts.find("Hack") < 0 and texts.find("Fling") < 0 and (texts.find("Shoot") >= 0 or texts.find("Strike") >= 0 or texts.find("Hamstring") >= 0 or texts.find("Daze") >= 0 or texts.find("Defensive Posture") >= 0 or texts.find("Flames of Solace") >= 0 or texts.find("Prodigal Shot") >= 0 or texts.find("Slash") >= 0)
	var hud := battle_view.get_node("Hud").get_child(0)
	var energy := (hud.get_node("EnergyLabel") as Label).text
	_check("the scene plants six soldiers and only the player hand", units == 6 and buttons == 5 and player_cards and energy == "Energy 3 / 3")
	(hud.get_node("HandBar/HandRow/EndTurnButton") as Button).pressed.emit()
	await create_timer(4.5).timeout
	var log := (hud.get_node("LogLabel") as Label).text
	var after := (hud.get_node("EnergyLabel") as Label).text
	var showed_card := log.find("plays Hack") >= 0 or log.find("plays Fling") >= 0 or log.find("plays Bucket Violence") >= 0 or log.find("plays Mental Deficiency") >= 0 or log.find("plays Sand in the Eye") >= 0 or log.find("plays Stir") >= 0 or log.find("plays Bloody Hands") >= 0 or log.find("plays Wicked Thoughts") >= 0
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


func _test_poison(content: Node) -> void:
	var success_seed := 1
	var success_pattern: Array = []
	for candidate in 40:
		success_pattern = _poison_rolls(candidate, 3)
		if bool(success_pattern[0]) and not bool(success_pattern[1]):
			success_seed = candidate
			break
	var rolled := _battle_with(content, [&"shoot"], [&"bucket_violence"], success_seed)
	rolled.end_turn()
	var volley := rolled.enemy_choice()
	var played := rolled.play(int(volley["instance_id"]), 5, -1)
	var hits: Array = played["hits"]
	var first: Dictionary = hits[0]
	var second: Dictionary = hits[1]
	var marked := rolled.get_unit(int(first["target_id"]))
	var clean := rolled.get_unit(int(second["target_id"]))
	_check("a successful poison roll creates one stack and a miss creates none", bool(first["poisoned"]) and marked.health == marked.max_health - 5 and rolled.poison_count(marked.id) == 1 and rolled.poison_durations(marked.id) == [CardBattle.POISON_TURNS] and bool(second["poisoned"]) == false and rolled.poison_count(clean.id) == 0 and marked.poison_remaining == 0.0)
	var immune := _battle_with(content, [&"shoot"], [&"hack"], 2)
	var scumbucket := immune.get_unit(5)
	var immune_before := scumbucket.health
	scumbucket.health -= 5
	var hob := immune.get_unit(3)
	hob.poison_immune = true
	var hob_before := hob.health
	hob.health -= 5
	_check("immune units take damage and refuse poison", immune.apply_poison(scumbucket.id) == false and immune.poison_count(scumbucket.id) == 0 and scumbucket.health == immune_before - 5 and immune.apply_poison(hob.id) == false and immune.poison_count(hob.id) == 0 and hob.health == hob_before - 5)
	var ticking := _battle_with(content, [&"shoot"], [&"hack"], 3)
	var victim := ticking.get_unit(3)
	var health := victim.health
	ticking.apply_poison(victim.id)
	_check("poison waits for the victim's side turn", victim.health == health and ticking.poison_durations(victim.id) == [3])
	var pulses := {"count": 0, "damage": 0}
	ticking.poison_ticked.connect(func(tick_rows: Array) -> void:
		pulses["count"] = int(pulses["count"]) + 1
		pulses["damage"] = int(tick_rows[0]["damage"])
	)
	ticking.end_turn()
	_check("one stack deals 2 damage once on the victim's turn", victim.health == health - CardBattle.POISON_DAMAGE and int(pulses["count"]) == 1 and int(pulses["damage"]) == CardBattle.POISON_DAMAGE and ticking.poison_durations(victim.id) == [2] and ticking.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP and victim.poison_remaining == 0.0)
	var after_tick := victim.health
	ticking.end_turn()
	_check("poison does not tick on the opposing turn", victim.health == after_tick and ticking.poison_durations(victim.id) == [2])
	ticking.end_turn()
	ticking.end_turn()
	ticking.end_turn()
	_check("one stack ticks three times and then expires", victim.health == health - CardBattle.POISON_DAMAGE * 3 and ticking.poison_count(victim.id) == 0 and ticking.is_poisoned(victim.id) == false)
	var quiet := victim.health
	ticking.end_turn()
	ticking.end_turn()
	_check("an expired stack does not tick a fourth time", victim.health == quiet and int(pulses["count"]) == 3)
	var paired := _battle_with(content, [&"shoot"], [&"hack"], 4)
	var doubled := paired.get_unit(3)
	var doubled_health := doubled.health
	paired.apply_poison(doubled.id)
	paired.apply_poison(doubled.id)
	paired.end_turn()
	_check("two stacks deal 4 damage", doubled.health == doubled_health - 4 and paired.poison_durations(doubled.id) == [2, 2])
	var staggered := _battle_with(content, [&"shoot"], [&"hack"], 5)
	var staggered_unit := staggered.get_unit(3)
	var staggered_health := staggered_unit.health
	staggered.apply_poison(staggered_unit.id)
	staggered.end_turn()
	staggered.end_turn()
	staggered.apply_poison(staggered_unit.id)
	_check("a new stack does not refresh an older one", staggered.poison_durations(staggered_unit.id) == [2, 3] and staggered_unit.health == staggered_health - 2)
	staggered.end_turn()
	_check("both stacks tick together", staggered_unit.health == staggered_health - 6 and staggered.poison_durations(staggered_unit.id) == [1, 2])
	staggered.end_turn()
	staggered.end_turn()
	_check("stacks applied on different turns expire on their own", staggered.poison_durations(staggered_unit.id) == [1] and staggered_unit.health == staggered_health - 10)
	staggered.end_turn()
	staggered.end_turn()
	_check("the later stack expires on its own third tick", staggered.poison_count(staggered_unit.id) == 0 and staggered_unit.health == staggered_health - 12)
	var slain := _battle_with(content, [&"shoot"], [&"hack"], 6)
	slain.get_unit(3).health = CardBattle.POISON_DAMAGE
	slain.apply_poison(3)
	slain.end_turn()
	_check("poison can kill a unit and the corpse keeps no stack", slain.get_unit(3).alive == false and slain.get_unit(3).health == 0 and slain.is_poisoned(3) == false and slain.poison_count(3) == 0)
	var victory := _battle_with(content, [&"shoot"], [&"hack"], 7)
	var immune_enemy := victory.get_unit(5)
	immune_enemy.health = 0
	immune_enemy.alive = false
	for unit in victory.living(BattleUnit.Team.ENEMY):
		unit.health = CardBattle.POISON_DAMAGE
		victory.apply_poison(unit.id)
	victory.end_turn()
	var after_victory := victory.play(1, 5, 0)
	_check("poison killing the enemy side wins the battle", victory.result == CardBattle.Result.VICTORY and after_victory["ok"] == false and after_victory["reason"] == "battle over" and victory.enemy_choice().is_empty())
	var defeat := _battle_with(content, [&"shoot"], [&"hack"], 8)
	defeat.end_turn()
	for unit in defeat.living(BattleUnit.Team.FRIENDLY):
		unit.health = CardBattle.POISON_DAMAGE
		defeat.apply_poison(unit.id)
	defeat.end_turn()
	var after_defeat := defeat.play(1, 0, 3)
	_check("poison killing the player side loses the battle", defeat.result == CardBattle.Result.DEFEAT and after_defeat["ok"] == false and after_defeat["reason"] == "battle over")
	var corpse := _battle_with(content, [&"shoot"], [&"hack"], 9)
	corpse.apply_poison(3)
	corpse.get_unit(3).health = 0
	corpse.get_unit(3).alive = false
	var ticked := {"ids": []}
	corpse.poison_ticked.connect(func(tick_rows: Array) -> void:
		for row in tick_rows:
			ticked["ids"].append(int(row["unit_id"]))
	)
	corpse.end_turn()
	_check("a dead unit does not tick or keep poison", corpse.poison_count(3) == 0 and ticked["ids"].has(3) == false)
	var fatal_seed := 1
	for candidate in 40:
		var flags := _poison_rolls(candidate, 3)
		if bool(flags[0]):
			fatal_seed = candidate
			break
	var fatal := _battle_with(content, [&"shoot"], [&"bucket_violence"], fatal_seed)
	fatal.get_unit(0).health = 5
	fatal.end_turn()
	var fatal_choice := fatal.enemy_choice()
	var fatal_play := fatal.play(int(fatal_choice["instance_id"]), 5, -1)
	var fatal_hit: Dictionary = fatal_play["hits"][0]
	_check("a killing blow leaves no poison stack", bool(fatal_hit["killed"]) and bool(fatal_hit["poisoned"]) == false and fatal.poison_count(0) == 0 and fatal.get_unit(0).poison_remaining == 0.0)
	var shown := _battle_with(content, [&"shoot"], [&"hack"], 10)
	shown.apply_poison(3)
	shown.apply_poison(3)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(shown.get_unit(3))
	var icons := view.get_node("StatusIcons")
	var textures: Array = icons.icon_textures()
	var droplets := textures.size() == 2
	for path in textures:
		if String(path).ends_with("poison_droplet.png") == false:
			droplets = false
	var host := CardBattleView.new()
	var label := Label.new()
	host._log_label = label
	host._battle = shown
	host._views[3] = view
	host._on_poison_ticked([{"unit_id": 3, "damage": 4, "killed": false, "stacks": 2}])
	var floater: DamageFloater = view.get_node("DamageFloater")
	_check("the poison icon counts stacks and the tick prints a green number", icons.icon_count() == 2 and droplets and label.text == "Hobgoblin takes 4 from poison." and floater.texts() == PackedStringArray(["4"]) and true in floater.poison_flags() and DamageFloater.POISON_COLOR.g > DamageFloater.POISON_COLOR.r and DamageFloater.POISON_COLOR.g > DamageFloater.POISON_COLOR.b)
	for _turn in 6:
		shown.end_turn()
	icons.sync(shown.get_unit(3), 0.0, 40.0)
	_check("the poison icon disappears when the stacks expire", icons.icon_count() == 0 and shown.poison_count(3) == 0)
	shown.get_unit(3).alive = true
	shown.get_unit(3).health = 10
	shown.apply_poison(3)
	icons.sync(shown.get_unit(3), 0.0, 40.0)
	shown.get_unit(3).alive = false
	icons.sync(shown.get_unit(3), 0.0, 40.0)
	_check("the poison icon disappears when the unit dies", icons.icon_count() == 0)
	view.queue_free()
	var mixed := _hamstring_battle(content, _hamstring_seed(true, 1))
	var mixed_hob := mixed.get_unit(3)
	var mixed_health := mixed_hob.health
	mixed.apply_poison(mixed_hob.id)
	mixed.play(mixed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, mixed_hob.id)
	mixed.end_turn()
	var skipped := mixed.play(mixed.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), mixed_hob.id, 0)
	var other := mixed.enemy_choice()
	mixed.end_turn()
	_check("poison does not change hamstring", skipped["ok"] == false and skipped["reason"] == "actor" and int(other["actor_id"]) == 4 and mixed_hob.health == mixed_health - 5 - CardBattle.POISON_DAMAGE and mixed.is_hamstrung(mixed_hob.id) == false and mixed.poison_durations(mixed_hob.id) == [2])


func _test_bleeding(content: Node) -> void:
	var battle := _battle_with(content, [&"shoot"], [&"hack"], 11)
	var hob := battle.get_unit(3)
	var health := hob.health
	_check("one bleeding stack is applied and does not tick yet", battle.apply_bleed(hob.id) and battle.bleed_count(hob.id) == 1 and battle.bleed_durations(hob.id) == [CardBattle.BLEED_TURNS] and hob.health == health and battle.is_bleeding(hob.id))
	battle.apply_bleed(hob.id)
	var pulses := {"count": 0, "damage": 0}
	battle.bleed_ticked.connect(func(tick_rows: Array) -> void:
		pulses["count"] = int(pulses["count"]) + 1
		pulses["damage"] = int(tick_rows[0]["damage"])
	)
	battle.end_turn()
	_check("two bleeding stacks deal 6 once", hob.health == health - CardBattle.BLEED_DAMAGE * 2 and int(pulses["count"]) == 1 and int(pulses["damage"]) == CardBattle.BLEED_DAMAGE * 2 and battle.bleed_durations(hob.id) == [2, 2] and battle.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP)
	var held := hob.health
	battle.end_turn()
	_check("bleeding does not tick on the opposing turn", hob.health == held and battle.bleed_durations(hob.id) == [2, 2])
	var single := _battle_with(content, [&"shoot"], [&"hack"], 12)
	var victim := single.get_unit(3)
	var single_health := victim.health
	single.apply_bleed(victim.id)
	var single_pulses := {"count": 0}
	single.bleed_ticked.connect(func(tick_rows: Array) -> void:
		single_pulses["count"] = int(single_pulses["count"]) + tick_rows.size()
	)
	single.end_turn()
	single.end_turn()
	single.end_turn()
	single.end_turn()
	single.end_turn()
	_check("one bleeding stack ticks three times and then expires", victim.health == single_health - CardBattle.BLEED_DAMAGE * 3 and single.bleed_count(victim.id) == 0 and single.is_bleeding(victim.id) == false and int(single_pulses["count"]) == 3)
	var quiet := victim.health
	single.end_turn()
	single.end_turn()
	_check("an expired bleeding stack does not tick again", victim.health == quiet and int(single_pulses["count"]) == 3)
	var staggered := _battle_with(content, [&"shoot"], [&"hack"], 13)
	var staggered_unit := staggered.get_unit(3)
	var staggered_health := staggered_unit.health
	staggered.apply_bleed(staggered_unit.id)
	staggered.end_turn()
	staggered.end_turn()
	staggered.apply_bleed(staggered_unit.id)
	_check("a new bleeding stack does not refresh an older one", staggered.bleed_durations(staggered_unit.id) == [2, 3] and staggered_unit.health == staggered_health - CardBattle.BLEED_DAMAGE)
	staggered.end_turn()
	staggered.end_turn()
	staggered.end_turn()
	_check("bleeding stacks applied on different turns expire on their own", staggered.bleed_durations(staggered_unit.id) == [1] and staggered_unit.health == staggered_health - CardBattle.BLEED_DAMAGE * 5)
	staggered.end_turn()
	staggered.end_turn()
	_check("the later bleeding stack expires on its own third tick", staggered.bleed_count(staggered_unit.id) == 0 and staggered_unit.health == staggered_health - CardBattle.BLEED_DAMAGE * 6)
	var slain := _battle_with(content, [&"shoot"], [&"hack"], 14)
	slain.get_unit(3).alive = false
	_check("a dead unit cannot receive bleeding", slain.apply_bleed(3) == false and slain.bleed_count(3) == 0)
	var corpse := _battle_with(content, [&"shoot"], [&"hack"], 15)
	corpse.apply_bleed(3)
	corpse.get_unit(3).health = 0
	corpse.get_unit(3).alive = false
	var ticked := {"ids": []}
	corpse.bleed_ticked.connect(func(tick_rows: Array) -> void:
		for row in tick_rows:
			ticked["ids"].append(int(row["unit_id"]))
	)
	corpse.end_turn()
	_check("a dead unit does not keep bleeding", corpse.bleed_count(3) == 0 and ticked["ids"].has(3) == false)
	var fatal := _battle_with(content, [&"shoot"], [&"hack"], 16)
	fatal.get_unit(3).health = CardBattle.BLEED_DAMAGE
	fatal.apply_bleed(3)
	fatal.end_turn()
	_check("bleeding can kill a unit", fatal.get_unit(3).alive == false and fatal.bleed_count(3) == 0)
	var victory := _battle_with(content, [&"shoot"], [&"hack"], 17)
	for unit in victory.living(BattleUnit.Team.ENEMY):
		unit.health = CardBattle.BLEED_DAMAGE
		victory.apply_bleed(unit.id)
	victory.end_turn()
	var after_victory := victory.play(1, 5, 0)
	_check("bleeding killing the enemy side wins the battle", victory.result == CardBattle.Result.VICTORY and after_victory["ok"] == false and after_victory["reason"] == "battle over")
	var defeat := _battle_with(content, [&"shoot"], [&"hack"], 18)
	defeat.end_turn()
	for unit in defeat.living(BattleUnit.Team.FRIENDLY):
		unit.health = CardBattle.BLEED_DAMAGE
		defeat.apply_bleed(unit.id)
	defeat.end_turn()
	var after_defeat := defeat.play(1, 0, 3)
	_check("bleeding killing the player side loses the battle", defeat.result == CardBattle.Result.DEFEAT and after_defeat["ok"] == false and after_defeat["reason"] == "battle over")
	var both := _battle_with(content, [&"shoot"], [&"hack"], 19)
	var shared := both.get_unit(3)
	var shared_health := shared.health
	both.apply_poison(shared.id)
	both.apply_bleed(shared.id)
	var kinds := {"poison": 0, "bleed": 0}
	both.poison_ticked.connect(func(tick_rows: Array) -> void:
		kinds["poison"] = int(kinds["poison"]) + int(tick_rows[0]["damage"])
	)
	both.bleed_ticked.connect(func(tick_rows: Array) -> void:
		kinds["bleed"] = int(kinds["bleed"]) + int(tick_rows[0]["damage"])
	)
	both.end_turn()
	_check("poison and bleeding tick once each on the same turn", shared.health == shared_health - CardBattle.POISON_DAMAGE - CardBattle.BLEED_DAMAGE and int(kinds["poison"]) == CardBattle.POISON_DAMAGE and int(kinds["bleed"]) == CardBattle.BLEED_DAMAGE and both.poison_durations(shared.id) == [2] and both.bleed_durations(shared.id) == [2] and shared.poison_remaining == 0.0)
	var marked := _battle_with(content, [&"shoot"], [&"hack"], 20)
	marked.apply_poison(3)
	marked.apply_bleed(3)
	marked.apply_bleed(3)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(marked.get_unit(3))
	view.sync_bleed_marks(marked.bleed_count(3))
	var marks: Array[Label] = []
	for child in view.get_children():
		if String(child.name).begins_with("BleedMark"):
			marks.append(child as Label)
	var icons := view.get_node("StatusIcons")
	var host := CardBattleView.new()
	var label := Label.new()
	host._log_label = label
	host._battle = marked
	host._views[3] = view
	host._on_bleed_ticked([{"unit_id": 3, "damage": CardBattle.BLEED_DAMAGE, "killed": false, "stacks": 2}])
	var floater: DamageFloater = view.get_node("DamageFloater")
	var mark_color: Color = marks[0].get_theme_color("font_color")
	_check("bleeding marks are red and separate from the poison droplet", marks.size() == 2 and mark_color == UnitView.BLEED_MARK_COLOR and icons.icon_count() == 1 and label.text == "Hobgoblin takes 3 from bleeding." and floater.texts() == PackedStringArray(["3"]) and true in floater.bleed_flags() and DamageFloater.BLEED_COLOR.r > DamageFloater.BLEED_COLOR.g and DamageFloater.POISON_COLOR.g > DamageFloater.POISON_COLOR.r)
	view.sync_bleed_marks(0)
	var remaining := 0
	for child in view.get_children():
		if String(child.name).begins_with("BleedMark"):
			remaining += 1
	_check("bleeding marks disappear when no stacks remain", remaining == 0)
	view.free()
	var mixed := _hamstring_battle(content, _hamstring_seed(true, 1))
	var mixed_hob := mixed.get_unit(3)
	var mixed_health := mixed_hob.health
	mixed.apply_bleed(mixed_hob.id)
	mixed.play(mixed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, mixed_hob.id)
	mixed.end_turn()
	var skipped := mixed.play(mixed.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), mixed_hob.id, 0)
	var other := mixed.enemy_choice()
	mixed.end_turn()
	_check("bleeding does not change hamstring", skipped["ok"] == false and skipped["reason"] == "actor" and int(other["actor_id"]) == 4 and mixed_hob.health == mixed_health - 5 - CardBattle.BLEED_DAMAGE and mixed.is_hamstrung(mixed_hob.id) == false and mixed.bleed_durations(mixed_hob.id) == [2])


func _test_mental_deficiency(content: Node) -> void:
	var card: CardData = content.get_card(&"mental_deficiency")
	_check("mental deficiency costs 2 and belongs to the hobgoblin", card != null and card.cost == 2 and card.damage == 0 and card.pattern == CardData.Pattern.SELF and card.bleed_self and card.next_damage_boost and card.side == BattleUnit.Team.ENEMY and card.eligible_unit_ids.has(&"hobgoblin") and CardBattle.boosted_damage(8) == 12 and CardBattle.boosted_damage(9) == 14)
	var refused := _battle_with(content, [&"shoot"], [&"mental_deficiency"], 21)
	refused.end_turn()
	var before_energy := refused.energy(BattleUnit.Team.ENEMY)
	var wrong := refused.play(refused.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 5, 5)
	_check("only a hobgoblin can play mental deficiency", wrong["ok"] == false and wrong["reason"] == "actor" and refused.energy(BattleUnit.Team.ENEMY) == before_energy and refused.bleed_count(5) == 0 and refused.has_damage_buff(5) == false and refused.bleed_count(3) == 0)
	refused._energy[BattleUnit.Team.ENEMY] = 1
	var broke := refused.play(refused.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	_check("an illegal play does not bleed, buff, or spend energy", broke["ok"] == false and broke["reason"] == "energy" and refused.energy(BattleUnit.Team.ENEMY) == 1 and refused.bleed_count(3) == 0 and refused.has_damage_buff(3) == false)
	var battle := _battle_with(content, [&"shoot"], [&"mental_deficiency", &"hack", &"hack"], 22)
	var hob := battle.get_unit(3)
	var health := hob.health
	battle.end_turn()
	var played := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), hob.id, 0)
	_check("mental deficiency bleeds the hobgoblin and buffs only him", played["ok"] == true and played["damage"] == 0 and bool(played["hits"][0]["self_bleed"]) and hob.health == health and battle.bleed_count(hob.id) == 1 and battle.bleed_durations(hob.id) == [CardBattle.BLEED_TURNS] and battle.has_damage_buff(hob.id) and battle.has_damage_buff(4) == false and battle.energy(BattleUnit.Team.ENEMY) == 1)
	var held := hob.health
	battle.end_turn()
	_check("the self bleed does not tick on the player's turn", hob.health == held and battle.bleed_durations(hob.id) == [3] and battle.has_damage_buff(hob.id))
	battle.end_turn()
	var other := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 4, 0)
	_check("another hobgoblin does not receive the buff", other["ok"] == true and other["damage"] == 8 and battle.get_unit(0).health == 35 - 8 and battle.has_damage_buff(hob.id) and battle.has_damage_buff(4) == false)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var hacked := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), hob.id, 1)
	_check("hack deals 12 once and the buff is consumed", hacked["ok"] == true and hacked["damage"] == 12 and bool(hacked["hits"][0]["buff_spent"]) and battle.get_unit(1).health == 35 - 12 and battle.has_damage_buff(hob.id) == false and hob.health == health - CardBattle.BLEED_DAMAGE)
	var plain := _battle_with(content, [&"shoot"], [&"mental_deficiency", &"mental_deficiency", &"hack"], 23)
	plain.end_turn()
	var first_hob := plain.get_unit(3)
	plain.play(plain.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), first_hob.id, first_hob.id)
	plain._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var again := plain.play(plain.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), first_hob.id, first_hob.id)
	_check("a second non-damaging card keeps the buff and adds a bleed stack", again["ok"] == true and again["damage"] == 0 and plain.has_damage_buff(first_hob.id) and plain.bleed_durations(first_hob.id) == [3, 3] and first_hob.health == first_hob.max_health)
	var fling: CardData = content.get_card(&"fling").duplicate(true)
	var fling_users: Array[StringName] = [&"hobgoblin"]
	fling.eligible_unit_ids = fling_users
	var fling_id := _put_card(plain, BattleUnit.Team.ENEMY, fling)
	plain._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var flung := plain.play(fling_id, first_hob.id, 0)
	_check("fling damage rounds 13.5 away from zero to 14 and spends the buff once", flung["ok"] == true and flung["damage"] == 14 and plain.get_unit(0).health == 35 - 14 and plain.has_damage_buff(first_hob.id) == false and content.get_card(&"fling").eligible_unit_ids.has(&"scumbucket"))
	var spread := _battle_with(content, [&"shoot"], [&"mental_deficiency", &"hack"], 24)
	spread.end_turn()
	spread.play(spread.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	var area: CardData = content.get_card(&"hack").duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	var area_id := _put_card(spread, BattleUnit.Team.ENEMY, area)
	var health_before := {}
	for unit in spread.living(BattleUnit.Team.FRIENDLY):
		health_before[unit.id] = unit.health
	var area_play := spread.play(area_id, 3, -1)
	var area_hits: Array = area_play["hits"]
	var every := area_hits.size() == 3
	for hit in area_hits:
		if int(hit["damage"]) != 12 or bool(hit["buff_spent"]) == false:
			every = false
		if spread.get_unit(int(hit["target_id"])).health != int(health_before[int(hit["target_id"])]) - 12:
			every = false
	spread._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var follow := spread.play(spread.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("a multi-target card boosts every hit and consumes the buff once", area_play["ok"] == true and every and spread.has_damage_buff(3) == false and follow["ok"] == true and follow["damage"] == 8 and content.get_card(&"hack").pattern == CardData.Pattern.SINGLE)
	var skipped := _battle_with(content, [&"hamstring"], [&"mental_deficiency", &"hack"], _hamstring_seed(true, 1))
	var skipped_hob := skipped.get_unit(3)
	skipped.end_turn()
	skipped.play(skipped.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), skipped_hob.id, skipped_hob.id)
	skipped.end_turn()
	skipped.play(skipped.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, skipped_hob.id)
	skipped.end_turn()
	var blocked := skipped.play(skipped.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), skipped_hob.id, 0)
	_check("the buff remains while the hobgoblin cannot act", blocked["ok"] == false and blocked["reason"] == "actor" and skipped.has_damage_buff(skipped_hob.id) and skipped.bleed_durations(skipped_hob.id) == [2])
	skipped.end_turn()
	skipped.end_turn()
	var resumed := skipped.play(skipped.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), skipped_hob.id, 0)
	_check("the buff is still spent on the next damaging card", resumed["ok"] == true and resumed["damage"] == 12 and skipped.has_damage_buff(skipped_hob.id) == false)
	var dying := _battle_with(content, [&"shoot"], [&"mental_deficiency"], 25)
	dying.end_turn()
	dying.play(dying.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	dying.get_unit(3).health = CardBattle.BLEED_DAMAGE
	dying.end_turn()
	dying.end_turn()
	_check("death clears the damage buff and the bleed", dying.get_unit(3).alive == false and dying.has_damage_buff(3) == false and dying.bleed_count(3) == 0)
	var ticks := _battle_with(content, [&"shoot"], [&"mental_deficiency"], 26)
	var ticking := ticks.get_unit(3)
	var ticking_health := ticking.health
	ticks.end_turn()
	ticks.play(ticks.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), ticking.id, ticking.id)
	var pulses := {"count": 0}
	ticks.bleed_ticked.connect(func(tick_rows: Array) -> void:
		pulses["count"] = int(pulses["count"]) + tick_rows.size()
	)
	ticks.end_turn()
	ticks.end_turn()
	ticks.end_turn()
	ticks.end_turn()
	ticks.end_turn()
	ticks.end_turn()
	_check("the self bleed ticks for 3 on each of the next 3 side turns", ticking.health == ticking_health - CardBattle.BLEED_DAMAGE * 3 and ticks.bleed_count(ticking.id) == 0 and int(pulses["count"]) == 3)
	var shown := _battle_with(content, [&"shoot"], [&"mental_deficiency"], 27)
	shown.end_turn()
	shown.play(shown.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(shown.get_unit(3))
	view.sync_bleed_marks(shown.bleed_count(3))
	view.sync_buff_mark(shown.has_damage_buff(3))
	var sprite: UnitBattleSprite = view.get_node("UnitSprite")
	sprite.play_strike(&"sand_throw")
	var buff := view.get_node("BuffMark") as Label
	var bleed_marks := 0
	for child in view.get_children():
		if String(child.name).begins_with("BleedMark"):
			bleed_marks += 1
	_check("the sand-throw clip, bleed mark, and empowered mark show the play", sprite.animation == &"sand_throw" and bleed_marks == 1 and buff.text == "Empowered" and buff.get_theme_color("font_color") == UnitView.BUFF_MARK_COLOR)
	view.sync_buff_mark(false)
	_check("the empowered mark is removed when the buff is gone", (view.get_node("BuffMark") as Label).visible == false)
	view.free()


func _test_daze(content: Node) -> void:
	var card: CardData = content.get_card(&"daze")
	_check("daze deals no damage and has no designed cost", card != null and card.damage == 0 and card.cost == 0 and card.applies_daze and card.side == BattleUnit.Team.FRIENDLY and card.eligible_unit_ids.has(&"archer") and is_equal_approx(CardBattle.DAZE_MISS_CHANCE, 0.5))
	var battle := _battle_with(content, [&"daze"], [&"hack"], 30)
	var hob := battle.get_unit(3)
	var knight := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 2, hob.id)
	_check("only an archer can play daze", knight["ok"] == false and knight["reason"] == "actor" and battle.is_dazed(hob.id) == false and battle.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP and hob.health == hob.max_health)
	var applied := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, hob.id)
	_check("daze marks the selected enemy", applied["ok"] == true and applied["damage"] == 0 and bool(applied["hits"][0]["dazed"]) and battle.is_dazed(hob.id) and hob.health == hob.max_health and battle.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP)
	var again := _put_card(battle, BattleUnit.Team.FRIENDLY, card)
	battle.play(again, 0, hob.id)
	_check("a second daze does not add another miss chance", battle.is_dazed(hob.id))
	var miss_seed := _roll_seed(true, true)
	var missed := _battle_with(content, [&"daze"], [&"hack", &"hack"], miss_seed)
	var missed_hob := missed.get_unit(3)
	var missed_health := missed.get_unit(0).health
	missed.play(missed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, missed_hob.id)
	missed.end_turn()
	var before_hand := missed.hand_size(BattleUnit.Team.ENEMY)
	var before_energy := missed.energy(BattleUnit.Team.ENEMY)
	var wide := missed.play(missed.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), missed_hob.id, 0)
	_check("a dazed hack misses, spends energy, and is discarded", wide["ok"] == true and wide["damage"] == 0 and bool(wide["hits"][0]["missed"]) and missed.get_unit(0).health == missed_health and missed.is_dazed(missed_hob.id) == false and missed.energy(BattleUnit.Team.ENEMY) == before_energy - 1 and missed.hand_size(BattleUnit.Team.ENEMY) == before_hand - 1 and missed.is_poisoned(0) == false)
	var follow := missed.play(missed.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), missed_hob.id, 0)
	_check("the consumed daze does not make the next hack miss", follow["ok"] == true and follow["damage"] == 8 and missed.get_unit(0).health == missed_health - 8)
	var hit_seed := _roll_seed(false, false)
	var landed := _battle_with(content, [&"daze"], [&"hack"], hit_seed)
	landed.play(landed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	landed.end_turn()
	var struck := landed.play(landed.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("a dazed attack that hits deals its normal damage", struck["ok"] == true and struck["damage"] == 8 and bool(struck["hits"][0]["missed"]) == false and landed.get_unit(0).health == 35 - 8 and landed.is_dazed(3) == false)
	var quiet := _battle_with(content, [&"daze", &"hamstring"], [&"mental_deficiency", &"hack"], _hamstring_seed(true, 1))
	quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	quiet.end_turn()
	var scratch := quiet.play(quiet.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	_check("a non-damaging card leaves daze in place", scratch["ok"] == true and quiet.is_dazed(3) and quiet.has_damage_buff(3) and quiet.bleed_count(3) == 1)
	quiet.end_turn()
	quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, 3)
	quiet.end_turn()
	var blocked := quiet.play(quiet.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("daze remains through a skipped turn", blocked["ok"] == false and blocked["reason"] == "actor" and quiet.is_dazed(3))
	quiet.end_turn()
	_check("daze does not expire when the skipped turn ends", quiet.is_dazed(3))
	var boosted := _battle_with(content, [&"daze"], [&"mental_deficiency", &"hack"], miss_seed)
	boosted.end_turn()
	boosted.play(boosted.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	boosted.end_turn()
	boosted.play(boosted.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	boosted.end_turn()
	var archer_health := boosted.get_unit(0).health
	var spent := boosted.play(boosted.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("a miss is rolled before the damage buff, which is kept", spent["damage"] == 0 and boosted.get_unit(0).health == archer_health and boosted.has_damage_buff(3) and boosted.is_dazed(3) == false)
	var connected := _battle_with(content, [&"daze"], [&"mental_deficiency", &"hack"], hit_seed)
	connected.end_turn()
	connected.play(connected.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 3, 3)
	connected.end_turn()
	connected.play(connected.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	connected.end_turn()
	var aimed := connected.play(connected.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("a hit applies the damage buff after daze is spent", aimed["damage"] == 12 and connected.get_unit(0).health == 35 - 12 and connected.has_damage_buff(3) == false and connected.is_dazed(3) == false)
	var area := _battle_with(content, [&"daze"], [&"bucket_violence"], miss_seed)
	area.play(area.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 5)
	area.end_turn()
	var health_before := {}
	for unit in area.living(BattleUnit.Team.FRIENDLY):
		health_before[unit.id] = unit.health
	var volley := area.play(area.first_hand_instance(BattleUnit.Team.ENEMY, &"bucket_violence"), 5, -1)
	var untouched := true
	for unit_id in health_before.keys():
		if area.get_unit(int(unit_id)).health != int(health_before[unit_id]) or area.is_poisoned(int(unit_id)):
			untouched = false
	_check("one daze roll makes the whole multi-target card miss", volley["ok"] == true and volley["damage"] == 0 and volley["launches"].is_empty() and volley["hits"].size() == 3 and untouched and area.is_dazed(5) == false)
	var dying := _battle_with(content, [&"daze", &"shoot"], [&"hack"], 31)
	dying.play(dying.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	dying.get_unit(3).health = 10
	var shot := dying.play(dying.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check("death clears daze", shot["killed"] == true and dying.is_dazed(3) == false)
	var shown := _battle_with(content, [&"daze"], [&"hack"], 32)
	shown.play(shown.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(shown.get_unit(3))
	view.sync_daze_mark(shown.is_dazed(3))
	var archer_view := UnitView.new()
	root.add_child(archer_view)
	archer_view.setup(shown.get_unit(0))
	var archer_sprite: UnitBattleSprite = archer_view.get_node("UnitSprite")
	archer_sprite.play_strike()
	var mark := view.get_node("DazeMark") as Label
	_check("daze uses the archer attack clip and a violet mark", archer_sprite.animation == &"attack" and mark.text == "Dazed" and mark.get_theme_color("font_color") == UnitView.DAZE_MARK_COLOR)
	view.sync_daze_mark(false)
	_check("the dazed mark is removed when the effect is gone", (view.get_node("DazeMark") as Label).visible == false)
	view.free()
	archer_view.free()


func _test_defensive_posture(content: Node) -> void:
	var card: CardData = content.get_card(&"defensive_posture")
	var hack: CardData = content.get_card(&"hack")
	var fling: CardData = content.get_card(&"fling")
	var bucket: CardData = content.get_card(&"bucket_violence")
	_check(
		"defensive posture costs 2 and prints no damage",
		card != null and card.cost == 2 and card.damage == 0 and card.pattern == CardData.Pattern.ALL_ALLIES and card.grants_defensive_posture and card.side == BattleUnit.Team.FRIENDLY and card.eligible_unit_ids.is_empty() and CardBattle.DEFENSIVE_POSTURE_TURNS == 5
	)
	_check(
		"ten percent rounds halfway away from zero and leaves printed damage alone",
		CardBattle.reduced_damage(8) == 7 and CardBattle.reduced_damage(9) == 8 and CardBattle.reduced_damage(12) == 11 and CardBattle.reduced_damage(5) == 5 and hack.damage == 8 and fling.damage == 9 and bucket.damage == 5
	)
	var battle := _battle_with(content, [&"defensive_posture", &"defensive_posture", &"strike"], [&"hack", &"hack", &"hack", &"mental_deficiency"], 40)
	var before_energy := battle.energy(BattleUnit.Team.FRIENDLY)
	var played := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	var covered: bool = played["hits"].size() == 3
	for unit in battle.living(BattleUnit.Team.FRIENDLY):
		var marked := false
		for hit in played["hits"]:
			if int(hit["target_id"]) == unit.id and bool(hit["posture"]) and not bool(hit.get("posture_kept", false)):
				marked = true
		if not battle.has_defensive_posture(unit.id) or battle.defensive_posture_turns(unit.id) != 5 or not marked:
			covered = false
	for unit in battle.living(BattleUnit.Team.ENEMY):
		if battle.has_defensive_posture(unit.id):
			covered = false
	_check(
		"playing defensive posture costs 2 and guards every living Solace unit",
		played["ok"] == true and played["damage"] == 0 and battle.energy(BattleUnit.Team.FRIENDLY) == before_energy - 2 and covered and battle.get_unit(0).health == battle.get_unit(0).max_health
	)
	battle._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var struck := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"strike"), 2, 3)
	_check("a Solace attack keeps its printed damage", struck["ok"] == true and struck["damage"] == 12 and battle.get_unit(3).health == battle.get_unit(3).max_health - 12 and hack.damage == 8)
	battle.end_turn()
	var hacked := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("a direct enemy hit is reduced once, from 8 to 7", hacked["ok"] == true and hacked["damage"] == 7 and int(hacked["hits"][0]["damage"]) == 7 and battle.get_unit(0).health == battle.get_unit(0).max_health - 7 and hack.damage == 8)
	var fling_card: CardData = fling.duplicate(true)
	var fling_users: Array[StringName] = [&"hobgoblin"]
	fling_card.eligible_unit_ids = fling_users
	var fling_id := _put_card(battle, BattleUnit.Team.ENEMY, fling_card)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var flung := battle.play(fling_id, 3, 1)
	_check("fling is reduced once, from 9 to 8", flung["damage"] == 8 and battle.get_unit(1).health == battle.get_unit(1).max_health - 8 and content.get_card(&"fling").damage == 9)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"mental_deficiency"), 4, 4)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var boosted := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 4, 2)
	_check("the damage buff is applied once and then reduced once, 12 to 11", boosted["damage"] == 11 and bool(boosted["hits"][0]["buff_spent"]) and battle.get_unit(2).health == battle.get_unit(2).max_health - 11 and battle.has_damage_buff(4) == false)
	var spread := _battle_with(content, [&"defensive_posture"], [&"hack"], 41)
	spread.get_unit(0).health = 0
	spread.get_unit(0).alive = false
	var cast := spread.play(spread.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	var guarded_living: bool = cast["hits"].size() == 2 and spread.has_defensive_posture(1) and spread.has_defensive_posture(2) and spread.has_defensive_posture(0) == false
	var area: CardData = hack.duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	var area_id := _put_card(spread, BattleUnit.Team.ENEMY, area)
	spread.end_turn()
	var health_before := {1: spread.get_unit(1).health, 2: spread.get_unit(2).health}
	var volley := spread.play(area_id, 3, -1)
	var each_once: bool = volley["hits"].size() == 2
	var lost := 0
	for hit in volley["hits"]:
		lost += int(hit["damage"])
		var target_id := int(hit["target_id"])
		if int(hit["damage"]) != 7 or spread.get_unit(target_id).health != int(health_before[target_id]) - 7:
			each_once = false
	_check(
		"each living target is reduced once and a corpse is not guarded",
		guarded_living and volley["ok"] == true and each_once and lost == 14 and spread.get_unit(0).health == 0 and spread.has_defensive_posture(0) == false and content.get_card(&"hack").pattern == CardData.Pattern.SINGLE and content.get_card(&"hack").damage == 8
	)
	spread.get_unit(1).health = 7
	spread._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var lethal := spread.play(spread.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 1)
	_check("death removes the posture", lethal["killed"] == true and spread.get_unit(1).alive == false and spread.has_defensive_posture(1) == false and spread.has_defensive_posture(2))
	var poisoned := _battle_with(content, [&"defensive_posture"], [&"mental_deficiency"], 42)
	poisoned.play(poisoned.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	var poison_health := poisoned.get_unit(1).health
	poisoned.apply_poison(1)
	poisoned.end_turn()
	_finish_enemy(poisoned)
	_check("poison damage ignores defensive posture", poisoned.get_unit(1).health == poison_health - CardBattle.POISON_DAMAGE and poisoned.poison_durations(1) == [2] and poisoned.defensive_posture_turns(1) == 4)
	var bleeding := _battle_with(content, [&"defensive_posture"], [&"mental_deficiency"], 43)
	bleeding.play(bleeding.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	var bleed_health := bleeding.get_unit(1).health
	bleeding.apply_bleed(1)
	bleeding.end_turn()
	_finish_enemy(bleeding)
	_check("bleeding damage ignores defensive posture", bleeding.get_unit(1).health == bleed_health - CardBattle.BLEED_DAMAGE and bleeding.bleed_durations(1) == [2] and bleeding.defensive_posture_turns(1) == 4)
	var renewed := _battle_with(content, [&"defensive_posture", &"defensive_posture"], [&"mental_deficiency"], 44)
	renewed.play(renewed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 0, 0)
	_to_next_player_turn(renewed)
	var second := renewed.play(renewed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 1, 1)
	var kept: bool = second["hits"].size() == 3
	for hit in second["hits"]:
		if not bool(hit["posture_kept"]) or renewed.defensive_posture_turns(int(hit["target_id"])) != 4:
			kept = false
	_check("a second play leaves the remaining turns in place", second["ok"] == true and kept and renewed.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP - 2)
	var timed := _battle_with(content, [&"defensive_posture"], [&"shoot"], 45)
	timed.play(timed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	for _turn in 4:
		_to_next_player_turn(timed)
	_check("the posture is still active on the fifth player turn", timed.defensive_posture_turns(0) == 1 and timed.acting == BattleUnit.Team.FRIENDLY)
	timed.end_turn()
	var late_id := _put_card(timed, BattleUnit.Team.ENEMY, hack)
	var late := timed.play(late_id, 3, 0)
	var late_health := timed.get_unit(0).health
	_check("the enemy turn after the fifth player turn is still reduced", late["damage"] == 7 and late_health == timed.get_unit(0).max_health - 7)
	_finish_enemy(timed)
	_check("the posture expires at the start of the sixth player turn", timed.acting == BattleUnit.Team.FRIENDLY and timed.has_defensive_posture(0) == false and timed.has_defensive_posture(1) == false and timed.has_defensive_posture(2) == false)
	timed.end_turn()
	var full_id := _put_card(timed, BattleUnit.Team.ENEMY, hack)
	var full := timed.play(full_id, 3, 1)
	_check("enemy card damage is full after the posture expires", full["damage"] == 8 and timed.get_unit(1).health == timed.get_unit(1).max_health - 8)
	var shown := _battle_with(content, [&"defensive_posture"], [&"hack"], 46)
	shown.play(shown.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	var mark_view := UnitView.new()
	root.add_child(mark_view)
	mark_view.setup(shown.get_unit(2))
	mark_view.sync_posture_mark(shown.has_defensive_posture(2))
	var posture_mark := mark_view.get_node("PostureMark") as Label
	_check("the guarded label uses the posture color", posture_mark.text == "Guarded" and posture_mark.get_theme_color("font_color") == UnitView.POSTURE_MARK_COLOR)
	mark_view.sync_posture_mark(false)
	_check("the guarded label is hidden when the posture is gone", (mark_view.get_node("PostureMark") as Label).visible == false)
	mark_view.free()
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	var live_id := _put_card(live, BattleUnit.Team.FRIENDLY, card)
	live.play(live_id, 2, 2)
	await create_timer(0.8).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var knight_view := battle_view._views[2] as UnitView
	var live_mark := knight_view.get_node_or_null("PostureMark") as Label
	var knight_sprite := knight_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"the battle log, guarded label, and knight attack clip show the posture",
		log.find("plays Defensive Posture") >= 0 and log.find("10% less damage") >= 0 and live_mark != null and live_mark.visible and live_mark.text == "Guarded" and knight_sprite._strike_clip == &"attack"
	)
	battle_view.free()
	await process_frame


func _test_sand_in_the_eye(content: Node) -> void:
	var card: CardData = content.get_card(&"sand_in_the_eye")
	_check(
		"sand in the eye costs 2, deals nothing, and belongs to the hobgoblin",
		card != null and card.cost == 2 and card.damage == 0 and card.applies_blind and card.pattern == CardData.Pattern.SINGLE and card.side == BattleUnit.Team.ENEMY and card.eligible_unit_ids.has(&"hobgoblin") and not card.eligible_unit_ids.has(&"scumbucket")
	)
	var battle := _battle_with(content, [&"shoot", &"shoot", &"strike", &"daze", &"hamstring"], [&"sand_in_the_eye", &"sand_in_the_eye", &"hack"], 60)
	battle.end_turn()
	var archer := battle.get_unit(0)
	var health := archer.health
	var refused := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 5, archer.id)
	_check("only a hobgoblin can throw sand", refused["ok"] == false and refused["reason"] == "actor" and battle.is_blinded(archer.id) == false and battle.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP)
	var before_energy := battle.energy(BattleUnit.Team.ENEMY)
	var before_hand := battle.hand_size(BattleUnit.Team.ENEMY)
	var thrown := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 3, archer.id)
	var hidden := true
	for held in battle.player_hand():
		if held.data.id == &"sand_in_the_eye":
			hidden = false
	var discarded := false
	for tossed in battle._deck(BattleUnit.Team.ENEMY).discard_pile:
		if tossed.data.id == &"sand_in_the_eye":
			discarded = true
	_check(
		"sand costs 2, blinds one living enemy, and leaves the player hand",
		thrown["ok"] == true and thrown["damage"] == 0 and bool(thrown["hits"][0]["blinded"]) and thrown["launches"].is_empty() and battle.is_blinded(archer.id) and battle.is_blinded(1) == false and archer.health == health and battle.energy(BattleUnit.Team.ENEMY) == before_energy - 2 and battle.hand_size(BattleUnit.Team.ENEMY) == before_hand - 1 and hidden and discarded
	)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var again := battle.play(battle.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 4, archer.id)
	_check("a second sand does not extend the blind", again["ok"] == true and bool(again["hits"][0]["blind_kept"]) and battle.is_blinded(archer.id))
	battle.end_turn()
	var first_shot := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var second_shot := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	battle._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var knight_hit := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"strike"), 2, 3)
	_check(
		"every damaging card from the blinded unit misses, and another unit still hits",
		first_shot["ok"] == true and first_shot["damage"] == 0 and bool(first_shot["hits"][0]["blind_miss"]) and bool(first_shot["hits"][0]["missed"]) and second_shot["damage"] == 0 and bool(second_shot["hits"][0]["missed"]) and archer.health == health and knight_hit["damage"] == 12 and battle.get_unit(3).health == battle.get_unit(3).max_health - 12
	)
	var dazed := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 4)
	_check("a non-damaging card still resolves while blinded", dazed["ok"] == true and dazed["damage"] == 0 and bool(dazed["hits"][0]["dazed"]) and battle.is_dazed(4) and battle.is_blinded(archer.id))
	battle.end_turn()
	_check("blind expires at the end of that side turn", battle.is_blinded(archer.id) == false and battle.acting == BattleUnit.Team.ENEMY)
	_finish_enemy(battle)
	var later := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"hamstring"), 2, 3)
	_check("the following turn is not blinded", later["ok"] == true and later["damage"] == 5 and battle.get_unit(3).health == battle.get_unit(3).max_health - 12 - 5 and battle.is_blinded(2) == false)
	var spread := _battle_with(content, [&"shoot"], [&"sand_in_the_eye"], 61)
	spread.end_turn()
	spread.play(spread.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 3, 0)
	spread.end_turn()
	var area: CardData = content.get_card(&"shoot").duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	area.poison_chance = 1.0
	var area_id := _put_card(spread, BattleUnit.Team.FRIENDLY, area)
	var volley := spread.play(area_id, 0, -1)
	var every_miss: bool = volley["hits"].size() == 3 and volley["launches"].is_empty()
	for hit in volley["hits"]:
		if int(hit["damage"]) != 0 or bool(hit["missed"]) == false or bool(hit["poisoned"]):
			every_miss = false
		if spread.get_unit(int(hit["target_id"])).health != spread.get_unit(int(hit["target_id"])).max_health:
			every_miss = false
	_check("a blinded multi-target card misses every target and applies nothing", volley["ok"] == true and volley["damage"] == 0 and every_miss and spread.is_poisoned(3) == false and content.get_card(&"shoot").pattern == CardData.Pattern.SINGLE and content.get_card(&"shoot").poison_chance == 0.0)
	var quiet := _battle_with(content, [&"shoot"], [&"sand_in_the_eye"], 62)
	var boost: CardData = content.get_card(&"shoot").duplicate(true)
	boost.damage = 0
	boost.next_damage_boost = true
	var boost_id := _put_card(quiet, BattleUnit.Team.FRIENDLY, boost)
	quiet.play(boost_id, 0, 3)
	quiet.end_turn()
	quiet.play(quiet.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 3, 0)
	quiet.end_turn()
	var tainted: CardData = content.get_card(&"shoot").duplicate(true)
	tainted.poison_chance = 1.0
	tainted.hamstring_chance = 1.0
	var tainted_id := _put_card(quiet, BattleUnit.Team.FRIENDLY, tainted)
	var whiff := quiet.play(tainted_id, 0, 3)
	_check(
		"a blind miss spends the card and leaves poison, hamstring, and the damage buff alone",
		whiff["damage"] == 0 and bool(whiff["hits"][0]["missed"]) and bool(whiff["hits"][0]["poisoned"]) == false and bool(whiff["hits"][0]["hamstrung"]) == false and bool(whiff["hits"][0]["buff_spent"]) == false and quiet.is_poisoned(3) == false and quiet.is_hamstrung(3) == false and quiet.has_damage_buff(0) and quiet.get_unit(3).health == quiet.get_unit(3).max_health
	)
	var both := _battle_with(content, [&"daze", &"shoot"], [&"hack", &"hack"], _roll_seed(true, false))
	var friendly_sand: CardData = card.duplicate(true)
	friendly_sand.side = BattleUnit.Team.FRIENDLY
	var sand_users: Array[StringName] = [&"archer"]
	friendly_sand.eligible_unit_ids = sand_users
	var sand_id := _put_card(both, BattleUnit.Team.FRIENDLY, friendly_sand)
	both.play(sand_id, 0, 3)
	both.play(both.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	both.end_turn()
	var blocked := both.play(both.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("blind misses without rolling or spending daze", blocked["damage"] == 0 and bool(blocked["hits"][0]["blind_miss"]) and both.is_dazed(3) and both.get_unit(0).health == both.get_unit(0).max_health and both.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP - 1)
	both.end_turn()
	both.end_turn()
	var rolled := both.play(both.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 1)
	_check("the saved daze roll still misses on the next turn", both.is_blinded(3) == false and rolled["damage"] == 0 and bool(rolled["hits"][0]["missed"]) and bool(rolled["hits"][0].get("blind_miss", false)) == false and both.is_dazed(3) == false and both.get_unit(1).health == both.get_unit(1).max_health)
	var slain := _battle_with(content, [&"shoot"], [&"sand_in_the_eye", &"hack"], 63)
	slain.end_turn()
	slain.play(slain.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 3, 0)
	slain.get_unit(0).health = 8
	var killed := slain.play(slain.first_hand_instance(BattleUnit.Team.ENEMY, &"hack"), 3, 0)
	_check("death clears blind", killed["killed"] == true and slain.get_unit(0).alive == false and slain.is_blinded(0) == false)
	var piles := _battle_with(content, [&"shoot"], [&"sand_in_the_eye"], 64)
	piles.end_turn()
	piles.play(piles.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye"), 3, 0)
	piles.end_turn()
	piles.end_turn()
	_check("the discarded sand returns through the enemy draw pile", piles.acting == BattleUnit.Team.ENEMY and piles.first_hand_instance(BattleUnit.Team.ENEMY, &"sand_in_the_eye") >= 0 and piles.is_blinded(0) == false)
	var mark_view := UnitView.new()
	root.add_child(mark_view)
	mark_view.setup(battle.get_unit(0))
	mark_view.sync_blind_mark(true)
	var blind_mark := mark_view.get_node("BlindMark") as Label
	_check("the blind label uses the sand color", blind_mark.text == "Blind" and blind_mark.get_theme_color("font_color") == UnitView.BLIND_MARK_COLOR)
	mark_view.sync_blind_mark(false)
	_check("the blind label is hidden when the effect is gone", (mark_view.get_node("BlindMark") as Label).visible == false)
	mark_view.free()
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	live.end_turn()
	var live_id := _put_card(live, BattleUnit.Team.ENEMY, card)
	live.play(live_id, 3, 0)
	await create_timer(0.8).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var hob_sprite := (battle_view._views[3] as UnitView).get_node("UnitSprite") as UnitBattleSprite
	var live_mark := (battle_view._views[0] as UnitView).get_node_or_null("BlindMark") as Label
	_check(
		"sand uses the hobgoblin throw and a blind label, without a damage number",
		log.find("plays Sand in the Eye") >= 0 and log.find("blinded for their next turn") >= 0 and log.find("takes") < 0 and live_mark != null and live_mark.visible and live_mark.text == "Blind" and hob_sprite._strike_clip == &"sand_throw"
	)
	battle_view.free()
	await process_frame


func _test_stir(content: Node) -> void:
	var card: CardData = content.get_card(&"stir")
	_check(
		"stir costs 2, deals nothing, and only Scumbucket can play it",
		card != null and card.cost == 2 and card.damage == 0 and card.grants_stir and card.pattern == CardData.Pattern.SELF and card.side == BattleUnit.Team.ENEMY and card.eligible_unit_ids == [&"scumbucket"] and CardBattle.STIR_MISS_CHANCE == 0.5
	)
	var battle := _battle_with(content, [&"shoot", &"shoot", &"shoot", &"daze"], [&"shoot"], 70)
	battle.end_turn()
	var refused := battle.play(_put_card(battle, BattleUnit.Team.ENEMY, card), 3, 5)
	_check("a hobgoblin cannot play stir", refused["ok"] == false and refused["reason"] == "actor" and battle.get_unit(5).health == battle.get_unit(5).max_health)
	var before_energy := battle.energy(BattleUnit.Team.ENEMY)
	var stirred := battle.play(_put_card(battle, BattleUnit.Team.ENEMY, card), 5, 5)
	_check(
		"stir spends 2 energy, deals no damage, and waits for the next player turn",
		stirred["ok"] == true and stirred["damage"] == 0 and bool(stirred["hits"][0]["stirred"]) and bool(stirred["hits"][0].get("stir_kept", false)) == false and battle.energy(BattleUnit.Team.ENEMY) == before_energy - 2 and battle.is_stirring(5) and battle.stir_is_active(5) == false and battle.get_unit(5).health == battle.get_unit(5).max_health and battle.get_unit(0).health == battle.get_unit(0).max_health
	)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var kept := battle.play(_put_card(battle, BattleUnit.Team.ENEMY, card), 5, 5)
	_check("a second stir while the effect is waiting does not extend it", kept["ok"] == true and bool(kept["hits"][0]["stir_kept"]) and battle.is_stirring(5) and battle.stir_is_active(5) == false)
	battle.end_turn()
	_check("stir activates at the start of the player turn", battle.acting == BattleUnit.Team.FRIENDLY and battle.stir_is_active(5) and battle.is_stirring(5))
	var quiet := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 5)
	_check(
		"a card with no damage does not roll stir",
		quiet["ok"] == true and quiet["damage"] == 0 and bool(quiet["hits"][0].get("stir_miss", false)) == false and battle.stir_is_active(5) and battle.get_unit(5).health == battle.get_unit(5).max_health
	)
	var span_seed := _flag_seed([true, false, true])
	var span := _battle_with(content, [&"shoot", &"shoot", &"shoot"], [&"shoot"], span_seed)
	span.end_turn()
	span.play(_put_card(span, BattleUnit.Team.ENEMY, card), 5, 5)
	span.end_turn()
	var first_shot := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	var still_up: bool = span.stir_is_active(5)
	span._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var second_shot := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	_check(
		"stir stays up for the whole player turn and can both miss and hit",
		bool(first_shot["hits"][0]["stir_miss"]) and first_shot["damage"] == 0 and still_up and bool(second_shot["hits"][0]["stir_miss"]) == false and second_shot["damage"] == 10 and span.stir_is_active(5) and span.get_unit(5).health == span.get_unit(5).max_health - 10
	)
	span.end_turn()
	_check("stir ends when that player turn ends", span.acting == BattleUnit.Team.ENEMY and span.is_stirring(5) == false and span.stir_is_active(5) == false)
	span.end_turn()
	var late := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	_check("the next player turn is not defended, even when that roll would miss", late["damage"] == 10 and bool(late["hits"][0].get("stir_miss", false)) == false and span.get_unit(5).health == span.get_unit(5).max_health - 20)
	var renew_seed := _flag_seed([true])
	var renew := _battle_with(content, [&"shoot"], [&"shoot"], renew_seed)
	renew.end_turn()
	renew.play(_put_card(renew, BattleUnit.Team.ENEMY, card), 5, 5)
	renew.end_turn()
	renew.acting = BattleUnit.Team.ENEMY
	renew._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var renewed := renew.play(_put_card(renew, BattleUnit.Team.ENEMY, card), 5, 5)
	var stayed: bool = bool(renewed["hits"][0]["stir_kept"]) and renew.stir_is_active(5) and renew.is_stirring(5)
	renew.acting = BattleUnit.Team.FRIENDLY
	renew.end_turn()
	renew.end_turn()
	var renewed_shot := renew.play(renew.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	_check(
		"stirring again during the defended turn does not add another turn",
		stayed and renewed["ok"] == true and renew.is_stirring(5) == false and renewed_shot["damage"] == 10 and bool(renewed_shot["hits"][0].get("stir_miss", false)) == false
	)
	var miss_seed := _flag_seed([true])
	var miss := _battle_with(content, [&"shoot"], [&"shoot"], miss_seed)
	miss.end_turn()
	miss.play(_put_card(miss, BattleUnit.Team.ENEMY, card), 5, 5)
	miss.end_turn()
	var boost: CardData = content.get_card(&"shoot").duplicate(true)
	boost.damage = 0
	boost.cost = 0
	boost.next_damage_boost = true
	miss.play(_put_card(miss, BattleUnit.Team.FRIENDLY, boost), 0, 5)
	var tainted: CardData = content.get_card(&"shoot").duplicate(true)
	tainted.poison_chance = 1.0
	tainted.hamstring_chance = 1.0
	var whiff := miss.play(_put_card(miss, BattleUnit.Team.FRIENDLY, tainted), 0, 5)
	_check(
		"a stir miss deals no damage, skips on-hit effects, and keeps the damage buff",
		whiff["damage"] == 0 and bool(whiff["hits"][0]["stir_miss"]) and bool(whiff["hits"][0]["missed"]) and bool(whiff["hits"][0]["poisoned"]) == false and bool(whiff["hits"][0]["hamstrung"]) == false and bool(whiff["hits"][0]["buff_spent"]) == false and miss.is_hamstrung(5) == false and miss.is_poisoned(5) == false and miss.has_damage_buff(0) and miss.get_unit(5).health == miss.get_unit(5).max_health and miss.hand_size(BattleUnit.Team.FRIENDLY) == 1
	)
	var hit_seed := _flag_seed([false])
	var hit := _battle_with(content, [&"shoot"], [&"shoot"], hit_seed)
	hit.end_turn()
	hit.play(_put_card(hit, BattleUnit.Team.ENEMY, card), 5, 5)
	hit.end_turn()
	hit.play(_put_card(hit, BattleUnit.Team.FRIENDLY, boost), 0, 5)
	var landed := hit.play(_put_card(hit, BattleUnit.Team.FRIENDLY, tainted), 0, 5)
	_check(
		"a stir roll that hits resolves the buff and hamstring normally",
		landed["damage"] == 15 and bool(landed["hits"][0]["stir_miss"]) == false and bool(landed["hits"][0]["missed"]) == false and bool(landed["hits"][0]["hamstrung"]) and bool(landed["hits"][0]["buff_spent"]) and hit.is_hamstrung(5) and hit.has_damage_buff(0) == false and hit.get_unit(5).health == hit.get_unit(5).max_health - 15 and content.get_card(&"shoot").damage == 10
	)
	var spread_seed := _flag_seed([false, false, true])
	var spread := _battle_with(content, [&"defensive_posture"], [&"shoot"], spread_seed)
	spread.play(spread.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	spread.end_turn()
	spread.play(_put_card(spread, BattleUnit.Team.ENEMY, card), 5, 5)
	spread.end_turn()
	var area: CardData = content.get_card(&"shoot").duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	area.poison_chance = 1.0
	var volley := spread.play(_put_card(spread, BattleUnit.Team.FRIENDLY, area), 0, -1)
	var bucket_miss := false
	var others_hit := true
	var others_poisoned := true
	for blow in volley["hits"]:
		if int(blow["target_id"]) == 5:
			bucket_miss = bool(blow["stir_miss"]) and int(blow["damage"]) == 0 and bool(blow["poisoned"]) == false
		elif int(blow["damage"]) != 10 or bool(blow["poisoned"]) == false or bool(blow.get("stir_miss", false)):
			others_hit = false
			others_poisoned = false
	_check(
		"a spread can miss Scumbucket and still hit, poison, and leave the other targets",
		volley["hits"].size() == 3 and bucket_miss and others_hit and others_poisoned and spread.get_unit(5).health == spread.get_unit(5).max_health and spread.get_unit(3).health == spread.get_unit(3).max_health - 10 and spread.get_unit(4).health == spread.get_unit(4).max_health - 10 and spread.is_poisoned(3) and spread.is_poisoned(4) and spread.is_poisoned(5) == false and spread.defensive_posture_turns(0) == 4 and spread.stir_is_active(5)
	)
	spread.end_turn()
	var hack: CardData = content.get_card(&"hack")
	var hacked := spread.play(_put_card(spread, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("defensive posture still reduces another Solace target after stir", hacked["damage"] == 7 and spread.get_unit(0).health == spread.get_unit(0).max_health - 7 and spread.has_defensive_posture(0) and hack.damage == 8)
	var blind_seed := _flag_seed([true, false])
	var blind := _battle_with(content, [&"shoot", &"strike"], [&"shoot"], blind_seed)
	blind.end_turn()
	var sand: CardData = content.get_card(&"sand_in_the_eye")
	blind.play(_put_card(blind, BattleUnit.Team.ENEMY, sand), 3, 0)
	blind._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	blind.play(_put_card(blind, BattleUnit.Team.ENEMY, card), 5, 5)
	blind.end_turn()
	var blinded_shot := blind.play(blind.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	var stirred_strike := blind.play(blind.first_hand_instance(BattleUnit.Team.FRIENDLY, &"strike"), 2, 5)
	_check(
		"blind misses the whole card and does not consume the stir roll",
		bool(blinded_shot["hits"][0]["blind_miss"]) and bool(blinded_shot["hits"][0].get("stir_miss", false)) == false and blinded_shot["damage"] == 0 and bool(stirred_strike["hits"][0]["stir_miss"]) and stirred_strike["damage"] == 0 and blind.get_unit(5).health == blind.get_unit(5).max_health and blind.is_dazed(0) == false
	)
	var daze_seed := _flag_seed([true, false, true])
	var dazed := _battle_with(content, [&"shoot", &"strike"], [&"shoot"], daze_seed)
	dazed.end_turn()
	var enemy_daze: CardData = content.get_card(&"daze").duplicate(true)
	enemy_daze.side = BattleUnit.Team.ENEMY
	var daze_users: Array[StringName] = [&"hobgoblin"]
	enemy_daze.eligible_unit_ids = daze_users
	dazed.play(_put_card(dazed, BattleUnit.Team.ENEMY, enemy_daze), 3, 0)
	dazed.play(_put_card(dazed, BattleUnit.Team.ENEMY, card), 5, 5)
	dazed.end_turn()
	var daze_miss := dazed.play(dazed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	var after_daze := dazed.play(dazed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"strike"), 2, 5)
	_check(
		"a daze miss is resolved first and does not spend a stir roll",
		bool(daze_miss["hits"][0]["missed"]) and bool(daze_miss["hits"][0].get("blind_miss", false)) == false and bool(daze_miss["hits"][0].get("stir_miss", false)) == false and daze_miss["damage"] == 0 and dazed.is_dazed(0) == false and after_daze["damage"] == 12 and bool(after_daze["hits"][0].get("stir_miss", false)) == false and dazed.get_unit(5).health == dazed.get_unit(5).max_health - 12 and dazed.stir_is_active(5)
	)
	var ticks := _battle_with(content, [&"shoot"], [&"shoot"], 71)
	ticks.apply_poison(0)
	ticks.apply_bleed(0)
	ticks.end_turn()
	ticks.play(_put_card(ticks, BattleUnit.Team.ENEMY, card), 5, 5)
	var bleed_applied: bool = ticks.apply_bleed(5)
	var poison_refused: bool = ticks.apply_poison(5) == false
	var health_before := ticks.get_unit(0).health
	var bucket_before := ticks.get_unit(5).health
	ticks.end_turn()
	_check(
		"poison and bleeding still tick while stir is pending or active",
		poison_refused and bleed_applied and ticks.stir_is_active(5) and ticks.get_unit(0).health == health_before - CardBattle.POISON_DAMAGE - CardBattle.BLEED_DAMAGE and ticks.get_unit(5).health == bucket_before
	)
	ticks.end_turn()
	_check(
		"Scumbucket's own bleeding tick is the full amount",
		ticks.is_stirring(5) == false and ticks.get_unit(5).health == bucket_before - CardBattle.BLEED_DAMAGE
	)
	var death_seed := _flag_seed([false])
	var dying := _battle_with(content, [&"shoot"], [&"shoot"], death_seed)
	dying.end_turn()
	dying.play(_put_card(dying, BattleUnit.Team.ENEMY, card), 5, 5)
	dying.end_turn()
	dying.get_unit(5).health = 10
	var killed := dying.play(dying.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	_check("death clears stir immediately", killed["killed"] == true and dying.get_unit(5).alive == false and dying.is_stirring(5) == false and dying.stir_is_active(5) == false)
	var piles := _battle_with(content, [&"shoot"], [&"stir"], 72)
	piles.end_turn()
	var pile_play := piles.play(piles.first_hand_instance(BattleUnit.Team.ENEMY, &"stir"), 5, 5)
	var hidden := true
	for held in piles.player_hand():
		if held.data.id == &"stir":
			hidden = false
	var discarded := false
	for tossed in piles._deck(BattleUnit.Team.ENEMY).discard_pile:
		if tossed.data.id == &"stir":
			discarded = true
	_check(
		"stir leaves the enemy hand for the discard pile and stays out of the player hand",
		pile_play["ok"] == true and piles.hand_size(BattleUnit.Team.ENEMY) == 0 and discarded and hidden and piles.energy(BattleUnit.Team.ENEMY) == 1
	)
	piles.end_turn()
	piles.end_turn()
	_check(
		"the discarded stir returns through the enemy draw pile after the effect expires",
		piles.acting == BattleUnit.Team.ENEMY and piles.first_hand_instance(BattleUnit.Team.ENEMY, &"stir") >= 0 and piles.is_stirring(5) == false and piles.hand_size(BattleUnit.Team.FRIENDLY) == 1
	)
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	live.end_turn()
	live.play(_put_card(live, BattleUnit.Team.ENEMY, card), 5, 5)
	await create_timer(0.4).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var bucket_view := battle_view._views[5] as UnitView
	var bucket_sprite := bucket_view.get_node("UnitSprite") as UnitBattleSprite
	var live_mark := bucket_view.get_node_or_null("StirMark") as Label
	_check(
		"stir uses the scumbucket attack clip and a stirring label",
		log.find("plays Stir") >= 0 and log.find("50% chance to evade") >= 0 and log.find("takes") < 0 and live_mark != null and live_mark.visible and live_mark.text == "Stirring" and live_mark.get_theme_color("font_color") == UnitView.STIR_MARK_COLOR and bucket_sprite._strike_clip == &"attack"
	)
	live.end_turn()
	var shown := live.play(_put_card(live, BattleUnit.Team.FRIENDLY, content.get_card(&"shoot")), 0, 5)
	await create_timer(0.25).timeout
	var shot_log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var floater_text := ""
	if bucket_view._floater != null:
		floater_text = " ".join((bucket_view._floater as DamageFloater).texts())
	var expected_miss: bool = bool(_chance_flags(1, 1, CardBattle.STIR_MISS_CHANCE)[0])
	var presentation_ok := false
	if expected_miss:
		presentation_ok = bool(shown["hits"][0]["stir_miss"]) and shot_log.find("evades") >= 0 and floater_text.find("MISS") >= 0 and shot_log.find("takes") < 0
	else:
		presentation_ok = bool(shown["hits"][0].get("stir_miss", false)) == false and shot_log.find("takes 10") >= 0 and floater_text.find("MISS") < 0 and floater_text.find("10") >= 0
	_check("a stir miss shows MISS, and a landed hit does not", presentation_ok)
	battle_view.free()
	await process_frame


func _test_bloody_hands(content: Node) -> void:
	var card: CardData = content.get_card(&"bloody_hands")
	var hack: CardData = content.get_card(&"hack")
	var fling: CardData = content.get_card(&"fling")
	var bucket: CardData = content.get_card(&"bucket_violence")
	_check(
		"bloody hands costs 3, deals nothing, and raises damage by 20%",
		card != null and card.cost == 3 and card.damage == 0 and card.grants_bloody_hands and card.pattern == CardData.Pattern.ALL_ALLIES and card.side == BattleUnit.Team.ENEMY and card.eligible_unit_ids.has(&"hobgoblin") and card.eligible_unit_ids.has(&"scumbucket") and not card.eligible_unit_ids.has(&"archer") and CardBattle.BLOODY_HANDS_TURNS == 2 and CardBattle.bloody_hands_damage(8) == 10 and CardBattle.bloody_hands_damage(9) == 11 and CardBattle.bloody_hands_damage(5) == 6 and CardBattle.bloody_hands_damage(12) == 14 and CardBattle.reduced_damage(10) == 9 and CardBattle.reduced_damage(14) == 13 and hack.damage == 8 and fling.damage == 9 and bucket.damage == 5
	)
	var battle := _battle_with(content, [&"shoot"], [&"shoot"], 80)
	battle.end_turn()
	var held_id := _put_card(battle, BattleUnit.Team.ENEMY, card)
	var blocked := battle.play(held_id, 3, 3)
	_check(
		"bloody hands cannot be played while any living Goblin is unhurt",
		blocked["ok"] == false and blocked["reason"] == "wounded" and battle.bloody_hands_ready() == false and battle.can_play(battle._deck(BattleUnit.Team.ENEMY).hand[0]) == false and battle.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP and battle.hand_size(BattleUnit.Team.ENEMY) == 1
	)
	battle.get_unit(3).health = battle.get_unit(3).max_health - 1
	battle.get_unit(4).health = battle.get_unit(4).max_health - 1
	var still_blocked := battle.play(held_id, 3, 3)
	_check("one healthy Goblin keeps the card unavailable", still_blocked["reason"] == "wounded" and battle.bloody_hands_ready() == false and battle.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP)
	_wound_goblins(battle)
	var healed := battle.bloody_hands_ready()
	battle.get_unit(5).health = battle.get_unit(5).max_health
	var healed_play := battle.play(held_id, 3, 3)
	_check("healing a Goblin to full health makes bloody hands unavailable again", healed and healed_play["reason"] == "wounded" and battle.bloody_hands_ready() == false)
	_wound_goblins(battle)
	var stranger := battle.play(held_id, 0, 0)
	_check("an archer cannot play bloody hands", stranger["ok"] == false and stranger["reason"] == "actor" and battle.energy(BattleUnit.Team.ENEMY) == CardBattle.ENERGY_CAP)
	var cast := battle.play(held_id, 5, 5)
	var every := battle.has_bloody_hands(3) and battle.has_bloody_hands(4) and battle.has_bloody_hands(5) and battle.bloody_hands_turns(3) == 2 and battle.has_bloody_hands(0) == false
	_check(
		"a wounded roster lets Scumbucket buff every living Goblin for 2 turns",
		cast["ok"] == true and cast["damage"] == 0 and every and battle.energy(BattleUnit.Team.ENEMY) == 0 and battle.get_unit(0).health == battle.get_unit(0).max_health and hack.damage == 8
	)
	var grave := _battle_with(content, [&"shoot"], [&"shoot"], 81)
	grave.end_turn()
	grave.get_unit(5).alive = false
	grave.get_unit(5).health = grave.get_unit(5).max_health
	_wound_goblins(grave)
	var buried := grave.play(_put_card(grave, BattleUnit.Team.ENEMY, card), 3, 3)
	_check(
		"a dead Goblin is ignored by the wound check and does not receive the buff",
		buried["ok"] == true and grave.bloody_hands_ready() and grave.has_bloody_hands(3) and grave.has_bloody_hands(4) and grave.has_bloody_hands(5) == false
	)
	grave.get_unit(3).alive = false
	grave.get_unit(4).alive = false
	grave._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var empty_play := grave.play(_put_card(grave, BattleUnit.Team.ENEMY, card), 3, 3)
	_check("no living Goblin can satisfy bloody hands", empty_play["ok"] == false and empty_play["reason"] == "wounded" and grave.bloody_hands_ready() == false and grave.result == CardBattle.Result.ONGOING)
	var span := _battle_with(content, [&"shoot"], [&"shoot"], 82)
	_wound_goblins(span)
	span.end_turn()
	span.play(_put_card(span, BattleUnit.Team.ENEMY, card), 3, 3)
	span._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var first_hack := span.play(_put_card(span, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("the play turn is the first buffed enemy turn", first_hack["damage"] == 10 and span.bloody_hands_turns(3) == 2 and span.get_unit(0).health == span.get_unit(0).max_health - 10 and hack.damage == 8)
	span.end_turn()
	span.end_turn()
	var second_hack := span.play(_put_card(span, BattleUnit.Team.ENEMY, hack), 4, 1)
	_check("the next enemy turn is still buffed", second_hack["damage"] == 10 and span.bloody_hands_turns(4) == 1 and span.get_unit(1).health == span.get_unit(1).max_health - 10)
	span.end_turn()
	span.end_turn()
	var third_hack := span.play(_put_card(span, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("the buff expires after two enemy turns", third_hack["damage"] == 8 and span.has_bloody_hands(3) == false and span.has_bloody_hands(4) == false and span.has_bloody_hands(5) == false and hack.damage == 8)
	var mixed := _battle_with(content, [&"defensive_posture"], [&"shoot"], 83)
	mixed.play(mixed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"defensive_posture"), 2, 2)
	_wound_goblins(mixed)
	mixed.end_turn()
	mixed.play(_put_card(mixed, BattleUnit.Team.ENEMY, card), 3, 3)
	mixed._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	mixed.play(_put_card(mixed, BattleUnit.Team.ENEMY, content.get_card(&"mental_deficiency")), 3, 3)
	mixed._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var combined := mixed.play(_put_card(mixed, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check(
		"the 50% buff, the 20% buff, and posture resolve once each",
		combined["damage"] == 13 and bool(combined["hits"][0]["buff_spent"]) and mixed.has_damage_buff(3) == false and mixed.has_bloody_hands(3) and mixed.get_unit(0).health == mixed.get_unit(0).max_health - 13 and hack.damage == 8
	)
	mixed._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var follow := mixed.play(_put_card(mixed, BattleUnit.Team.ENEMY, hack), 4, 1)
	_check("bloody hands remains after the one-shot buff is spent", follow["damage"] == 9 and mixed.has_bloody_hands(4) and mixed.get_unit(1).health == mixed.get_unit(1).max_health - 9)
	var area := _battle_with(content, [&"shoot"], [&"shoot"], 84)
	_wound_goblins(area)
	area.end_turn()
	area.play(_put_card(area, BattleUnit.Team.ENEMY, card), 5, 5)
	area._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var volley := area.play(_put_card(area, BattleUnit.Team.ENEMY, bucket), 5, -1)
	var each_six: bool = volley["hits"].size() == 3
	for blow in volley["hits"]:
		if int(blow["damage"]) != 6:
			each_six = false
	_check("a multi-target card gains the 20% once", each_six and area.get_unit(0).health == area.get_unit(0).max_health - 6 and area.get_unit(2).health == area.get_unit(2).max_health - 6 and bucket.damage == 5)
	var ticks := _battle_with(content, [&"shoot"], [&"shoot"], 85)
	_wound_goblins(ticks)
	ticks.end_turn()
	ticks.play(_put_card(ticks, BattleUnit.Team.ENEMY, card), 3, 3)
	ticks.apply_bleed(3)
	ticks.apply_poison(0)
	ticks.apply_bleed(0)
	var hob_health := ticks.get_unit(3).health
	var archer_health := ticks.get_unit(0).health
	ticks.end_turn()
	_check(
		"poison and bleeding are not increased while bloody hands is active",
		ticks.has_bloody_hands(3) and ticks.get_unit(0).health == archer_health - CardBattle.POISON_DAMAGE - CardBattle.BLEED_DAMAGE and ticks.get_unit(3).health == hob_health
	)
	ticks.end_turn()
	_check("a Goblin's bleeding tick stays at 3 under the damage buff", ticks.get_unit(3).health == hob_health - CardBattle.BLEED_DAMAGE and ticks.has_bloody_hands(3))
	var miss_seed := _flag_seed([true])
	var miss := _battle_with(content, [&"daze"], [&"shoot"], miss_seed)
	miss.play(miss.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	_wound_goblins(miss)
	miss.end_turn()
	miss.play(_put_card(miss, BattleUnit.Team.ENEMY, card), 3, 3)
	miss._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var whiff := miss.play(_put_card(miss, BattleUnit.Team.ENEMY, hack), 3, 0)
	miss._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var after_miss := miss.play(_put_card(miss, BattleUnit.Team.ENEMY, hack), 4, 1)
	_check(
		"a missed attack does not remove bloody hands",
		bool(whiff["hits"][0]["missed"]) and whiff["damage"] == 0 and miss.has_bloody_hands(3) and miss.get_unit(0).health == miss.get_unit(0).max_health and after_miss["damage"] == 10 and miss.has_bloody_hands(4)
	)
	var dying := _battle_with(content, [&"shoot"], [&"shoot"], 86)
	_wound_goblins(dying)
	dying.end_turn()
	dying.play(_put_card(dying, BattleUnit.Team.ENEMY, card), 3, 3)
	dying.end_turn()
	dying.get_unit(3).health = 10
	var killed := dying.play(dying.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check("death clears that Goblin's buff and leaves the others", killed["killed"] == true and dying.has_bloody_hands(3) == false and dying.has_bloody_hands(4) and dying.has_bloody_hands(5))
	var renew := _battle_with(content, [&"shoot"], [&"shoot"], 87)
	_wound_goblins(renew)
	renew.end_turn()
	renew.play(_put_card(renew, BattleUnit.Team.ENEMY, card), 3, 3)
	renew.end_turn()
	renew.end_turn()
	var again := renew.play(_put_card(renew, BattleUnit.Team.ENEMY, card), 4, 4)
	_check("playing bloody hands again does not refresh the remaining turn", again["ok"] == true and bool(again["hits"][0]["bloody_kept"]) and renew.bloody_hands_turns(3) == 1 and renew.bloody_hands_turns(4) == 1)
	renew.end_turn()
	renew.end_turn()
	var expired := renew.play(_put_card(renew, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("the repeated card still ends on the original second turn", expired["damage"] == 8 and renew.has_bloody_hands(3) == false)
	var piles := _battle_with(content, [&"shoot"], [&"bloody_hands"], 88)
	piles.end_turn()
	var hidden := true
	for held in piles.player_hand():
		if held.data.display_name.find("Bloody") >= 0:
			hidden = false
	var waiting := piles.enemy_choice().is_empty() and piles.hand_size(BattleUnit.Team.ENEMY) == 1
	_wound_goblins(piles)
	var choice := piles.enemy_choice()
	var played := piles.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))
	var discarded := false
	for tossed in piles._deck(BattleUnit.Team.ENEMY).discard_pile:
		if tossed.data.id == &"bloody_hands":
			discarded = true
	_check(
		"bloody hands stays out of the player hand, and the enemy plays it only once the roster is wounded",
		hidden and waiting and played["ok"] == true and played["card_name"] == "Bloody Hands" and piles.hand_size(BattleUnit.Team.ENEMY) == 0 and discarded and piles.energy(BattleUnit.Team.ENEMY) == 0
	)
	piles.end_turn()
	piles.end_turn()
	_check("the discarded card returns on the enemy draw", piles.acting == BattleUnit.Team.ENEMY and piles.first_hand_instance(BattleUnit.Team.ENEMY, &"bloody_hands") >= 0 and piles.hand_size(BattleUnit.Team.FRIENDLY) == 1 and piles.has_bloody_hands(3))
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	var shown: CardData = card.duplicate(true)
	shown.side = BattleUnit.Team.FRIENDLY
	var archers: Array[StringName] = [&"archer"]
	shown.eligible_unit_ids = archers
	_put_card(live, BattleUnit.Team.FRIENDLY, shown)
	battle_view._refresh()
	var hand := battle_view.get_node("Hud").get_child(0).get_node("HandBar/HandRow/PlayerHand")
	var unavailable := false
	for child in hand.get_children():
		if child is Button and (child as Button).text.begins_with("Bloody Hands") and (child as Button).disabled:
			unavailable = true
	_wound_goblins(live)
	battle_view._refresh()
	var available := false
	for child in hand.get_children():
		if child is Button and (child as Button).text.begins_with("Bloody Hands") and (child as Button).disabled == false:
			available = true
	live.get_unit(5).health = live.get_unit(5).max_health
	battle_view._refresh()
	var unavailable_again := false
	for child in hand.get_children():
		if child is Button and (child as Button).text.begins_with("Bloody Hands") and (child as Button).disabled:
			unavailable_again = true
	_check("the hand button is disabled until every living Goblin is wounded", unavailable and available and unavailable_again)
	_wound_goblins(live)
	live.end_turn()
	live.play(_put_card(live, BattleUnit.Team.ENEMY, card), 3, 3)
	await create_timer(0.4).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var hob_view := battle_view._views[3] as UnitView
	var hob_sprite := hob_view.get_node("UnitSprite") as UnitBattleSprite
	var live_mark := hob_view.get_node_or_null("BloodyMark") as Label
	_check(
		"bloody hands uses the attack clip, a bloody label, and a combat log line",
		log.find("plays Bloody Hands") >= 0 and log.find("20% more damage") >= 0 and log.find("takes") < 0 and live_mark != null and live_mark.visible and live_mark.text == "Bloody" and live_mark.get_theme_color("font_color") == UnitView.BLOODY_MARK_COLOR and hob_sprite._strike_clip == &"attack"
	)
	battle_view.free()
	await process_frame


func _test_wicked_thoughts(content: Node) -> void:
	var card: CardData = content.get_card(&"wicked_thoughts")
	var hack: CardData = content.get_card(&"hack")
	_check(
		"wicked thoughts costs 3, deals nothing, and only a Goblin can aim it at a Goblin",
		card != null and card.cost == 3 and card.damage == 0 and card.grants_wicked_thoughts and card.pattern == CardData.Pattern.ALLY and card.side == BattleUnit.Team.ENEMY and card.eligible_unit_ids.has(&"hobgoblin") and card.eligible_unit_ids.has(&"scumbucket") and not card.eligible_unit_ids.has(&"archer") and is_equal_approx(CardBattle.BETRAYAL_CHANCE, 0.1) and hack.damage == 8
	)
	var battle := _battle_with(content, [&"shoot", &"shoot", &"daze"], [&"shoot"], 90)
	battle.end_turn()
	var held_id := _put_card(battle, BattleUnit.Team.ENEMY, card)
	var stranger := battle.play(held_id, 0, 4)
	var wrong_target := battle.play(held_id, 3, 0)
	var before_energy := battle.energy(BattleUnit.Team.ENEMY)
	var cast := battle.play(held_id, 5, 4)
	_check(
		"Scumbucket marks one Goblin, and an archer or a Solace target cannot play it",
		stranger["reason"] == "actor" and wrong_target["reason"] == "target" and cast["ok"] == true and cast["damage"] == 0 and battle.is_skittish(4) and battle.wicked_caster(4) == 5 and battle.is_skittish(3) == false and battle.energy(BattleUnit.Team.ENEMY) == before_energy - 3 and battle.get_unit(4).health == battle.get_unit(4).max_health
	)
	battle._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	var kept := battle.play(_put_card(battle, BattleUnit.Team.ENEMY, card), 3, 4)
	_check("a second wicked thoughts leaves the same escape", kept["ok"] == true and bool(kept["hits"][0]["wicked_kept"]) and battle.wicked_caster(4) == 5)
	battle.end_turn()
	var tainted: CardData = content.get_card(&"shoot").duplicate(true)
	tainted.poison_chance = 1.0
	tainted.hamstring_chance = 1.0
	var home := battle.get_unit(5).position + Vector2(CardBattle.WICKED_BEHIND, 0)
	var fled := battle.play(_put_card(battle, BattleUnit.Team.FRIENDLY, tainted), 0, 4)
	_check(
		"the first damaging card misses, skips on-hit effects, and the Goblin slips behind the closest healthy comrade",
		bool(fled["hits"][0]["wicked_miss"]) and fled["damage"] == 0 and bool(fled["hits"][0]["poisoned"]) == false and bool(fled["hits"][0]["hamstrung"]) == false and battle.is_poisoned(4) == false and battle.is_hamstrung(4) == false and battle.get_unit(4).health == battle.get_unit(4).max_health and battle.get_unit(4).position == home and battle.is_skittish(4) == false and battle.has_betrayal(0) and battle.betrayal_caster(0) == 5
	)
	var follow := battle.play(battle.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 1, 4)
	_check("the escape does not happen twice", follow["damage"] == 10 and bool(follow["hits"][0].get("wicked_miss", false)) == false and battle.get_unit(4).health == battle.get_unit(4).max_health - 10 and battle.has_betrayal(0))
	var plain := _battle_with(content, [&"shoot"], [&"hack"], 91)
	plain.end_turn()
	var hacked := plain.play(_put_card(plain, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("a normal hack is unchanged", hacked["damage"] == 8 and hack.damage == 8)
	var half := _battle_with(content, [&"shoot"], [&"shoot"], 92)
	half.end_turn()
	half.play(_put_card(half, BattleUnit.Team.ENEMY, card), 3, 4)
	half.get_unit(3).health = 36
	half.get_unit(3).position = Vector2(900, 390)
	half.get_unit(5).position = Vector2(1000, 490)
	half.end_turn()
	half.play(half.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a Goblin at exactly half health is passed over",
		half.get_unit(4).position == Vector2(1000 + CardBattle.WICKED_BEHIND, 490) and half.get_unit(3).position == Vector2(900, 390)
	)
	var tied := _battle_with(content, [&"shoot"], [&"shoot"], 93)
	tied.end_turn()
	tied.play(_put_card(tied, BattleUnit.Team.ENEMY, card), 3, 4)
	tied.get_unit(3).position = Vector2(900, 390)
	tied.get_unit(5).position = Vector2(1000, 490)
	tied.end_turn()
	tied.play(tied.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check("an equal distance uses the lower unit id", tied.get_unit(4).position == Vector2(900 + CardBattle.WICKED_BEHIND, 390))
	var grave := _battle_with(content, [&"shoot"], [&"shoot"], 94)
	grave.end_turn()
	grave.play(_put_card(grave, BattleUnit.Team.ENEMY, card), 3, 4)
	grave.get_unit(5).alive = false
	grave.get_unit(5).position = Vector2(900, 500)
	grave.end_turn()
	grave.play(grave.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check("a dead Goblin is not a destination", grave.get_unit(4).position == grave.get_unit(3).position + Vector2(CardBattle.WICKED_BEHIND, 0) and grave.get_unit(5).position == Vector2(900, 500))
	var stuck := _battle_with(content, [&"shoot"], [&"shoot"], 95)
	stuck.end_turn()
	stuck.play(_put_card(stuck, BattleUnit.Team.ENEMY, card), 3, 4)
	stuck.get_unit(3).health = 36
	stuck.get_unit(5).health = 17
	var stayed := stuck.get_unit(4).position
	stuck.end_turn()
	var nowhere := stuck.play(stuck.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"with nobody healthy enough, the card still misses and the escape is spent",
		bool(nowhere["hits"][0]["wicked_miss"]) and bool(nowhere["hits"][0]["escape_moved"]) == false and stuck.get_unit(4).position == stayed and stuck.get_unit(4).health == stuck.get_unit(4).max_health and stuck.is_skittish(4) == false and stuck.has_betrayal(0)
	)
	var turned_seed := _betrayal_seed([true])
	var turned := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], turned_seed)
	turned.end_turn()
	turned.play(_put_card(turned, BattleUnit.Team.ENEMY, card), 3, 4)
	turned.end_turn()
	turned.play(turned.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var betrayed := turned.play(turned.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a successful roll sends the whole card at the Goblin who played it",
		bool(betrayed["hits"][0]["redirected"]) and betrayed["hits"].size() == 1 and int(betrayed["hits"][0]["target_id"]) == 3 and betrayed["damage"] == 10 and turned.get_unit(3).health == turned.get_unit(3).max_health - 10 and turned.get_unit(4).health == turned.get_unit(4).max_health and turned.has_betrayal(0) == false
	)
	var loyal_seed := _betrayal_seed([false])
	var loyal := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], loyal_seed)
	loyal.end_turn()
	loyal.play(_put_card(loyal, BattleUnit.Team.ENEMY, card), 3, 4)
	loyal.end_turn()
	loyal.play(loyal.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var straight := loyal.play(loyal.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a failed roll hits the original target and still spends the debuff",
		bool(straight["hits"][0].get("redirected", false)) == false and straight["damage"] == 10 and int(straight["hits"][0]["target_id"]) == 4 and loyal.get_unit(4).health == loyal.get_unit(4).max_health - 10 and loyal.get_unit(3).health == loyal.get_unit(3).max_health and loyal.has_betrayal(0) == false
	)
	var spread_seed := _betrayal_seed([false, true, true])
	var spread := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], spread_seed)
	spread.end_turn()
	spread.play(_put_card(spread, BattleUnit.Team.ENEMY, card), 3, 4)
	spread.end_turn()
	spread.play(spread.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var area: CardData = content.get_card(&"shoot").duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	var volley := spread.play(_put_card(spread, BattleUnit.Team.FRIENDLY, area), 0, -1)
	var all_hit: bool = volley["hits"].size() == 3
	for blow in volley["hits"]:
		if int(blow["damage"]) != 10 or bool(blow.get("redirected", false)):
			all_hit = false
	_check("a multi-target card rolls the betrayal once and does not turn aside", all_hit and spread.has_betrayal(0) == false and spread.get_unit(3).health == spread.get_unit(3).max_health - 10 and spread.get_unit(5).health == spread.get_unit(5).max_health - 10)
	var wide_seed := _betrayal_seed([true])
	var wide := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], wide_seed)
	wide.end_turn()
	wide.play(_put_card(wide, BattleUnit.Team.ENEMY, card), 3, 4)
	wide.end_turn()
	wide.play(wide.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var swung := wide.play(_put_card(wide, BattleUnit.Team.FRIENDLY, area), 0, -1)
	_check(
		"a redirected multi-target card hits only the original caster",
		swung["hits"].size() == 1 and int(swung["hits"][0]["target_id"]) == 3 and swung["damage"] == 10 and wide.get_unit(4).health == wide.get_unit(4).max_health and wide.get_unit(5).health == wide.get_unit(5).max_health
	)
	var quiet_seed := _betrayal_seed([true, false])
	var quiet := _battle_with(content, [&"shoot", &"shoot", &"daze"], [&"shoot"], quiet_seed)
	quiet.end_turn()
	quiet.play(_put_card(quiet, BattleUnit.Team.ENEMY, card), 3, 4)
	quiet.end_turn()
	quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var dazed := quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 4)
	var still_doubting: bool = quiet.has_betrayal(0)
	var after_daze := quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a card with no damage leaves the debuff, and the next damaging card spends it",
		dazed["damage"] == 0 and still_doubting and quiet.is_skittish(4) == false and bool(after_daze["hits"][0]["redirected"]) and quiet.has_betrayal(0) == false
	)
	var orphan_seed := _betrayal_seed([true])
	var orphan := _battle_with(content, [&"shoot", &"shoot", &"shoot"], [&"shoot"], orphan_seed)
	orphan.end_turn()
	orphan.play(_put_card(orphan, BattleUnit.Team.ENEMY, card), 3, 4)
	orphan.end_turn()
	orphan.play(orphan.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	orphan.get_unit(3).health = 10
	orphan.play(orphan.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 1, 3)
	var orphaned := orphan.play(orphan.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a dead caster is not retargeted, and the debuff is still spent",
		orphan.get_unit(3).alive == false and bool(orphaned["hits"][0].get("redirected", false)) == false and orphaned["damage"] == 10 and int(orphaned["hits"][0]["target_id"]) == 4 and orphan.has_betrayal(0) == false
	)
	var fallen := _battle_with(content, [&"shoot"], [&"hack"], 96)
	fallen.end_turn()
	fallen.play(_put_card(fallen, BattleUnit.Team.ENEMY, card), 3, 4)
	fallen.end_turn()
	fallen.play(fallen.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	fallen.end_turn()
	fallen.get_unit(0).health = 8
	var axed := fallen.play(_put_card(fallen, BattleUnit.Team.ENEMY, hack), 3, 0)
	_check("death clears I don't think so", axed["killed"] == true and fallen.has_betrayal(0) == false and fallen.get_unit(0).alive == false)
	var poisoned := _battle_with(content, [&"shoot"], [&"shoot"], 97)
	poisoned.end_turn()
	poisoned.play(_put_card(poisoned, BattleUnit.Team.ENEMY, card), 3, 3)
	poisoned.end_turn()
	poisoned.apply_poison(3)
	poisoned.get_unit(3).health = 2
	poisoned.end_turn()
	_check("death clears a pending escape", poisoned.get_unit(3).alive == false and poisoned.is_skittish(3) == false)
	var loop_seed := _betrayal_seed([true])
	var looped := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], loop_seed)
	looped.end_turn()
	looped.play(_put_card(looped, BattleUnit.Team.ENEMY, card), 3, 4)
	looped._energy[BattleUnit.Team.ENEMY] = CardBattle.ENERGY_CAP
	looped.play(_put_card(looped, BattleUnit.Team.ENEMY, card), 3, 3)
	looped.end_turn()
	looped.play(looped.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	var bounced := looped.play(looped.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"redirection hits once and does not start another escape",
		bounced["hits"].size() == 1 and bounced["damage"] == 10 and bool(bounced["hits"][0].get("wicked_miss", false)) == false and looped.is_skittish(3) and looped.has_betrayal(0) == false and looped.get_unit(3).health == looped.get_unit(3).max_health - 10
	)
	var piles := _battle_with(content, [&"shoot"], [&"wicked_thoughts"], 98)
	piles.end_turn()
	var hidden := true
	for held in piles.player_hand():
		if held.data.display_name.find("Wicked") >= 0:
			hidden = false
	var choice := piles.enemy_choice()
	var played := piles.play(int(choice["instance_id"]), int(choice["actor_id"]), int(choice["target_id"]))
	var discarded := false
	for tossed in piles._deck(BattleUnit.Team.ENEMY).discard_pile:
		if tossed.data.id == &"wicked_thoughts":
			discarded = true
	piles.end_turn()
	piles.end_turn()
	_check(
		"wicked thoughts stays out of the player hand and returns through the enemy discard",
		hidden and played["card_name"] == "Wicked Thoughts" and discarded and piles.hand_size(BattleUnit.Team.ENEMY) == 1 and piles.first_hand_instance(BattleUnit.Team.ENEMY, &"wicked_thoughts") >= 0 and piles.hand_size(BattleUnit.Team.FRIENDLY) == 1
	)
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	live.end_turn()
	live.play(_put_card(live, BattleUnit.Team.ENEMY, card), 3, 4)
	await create_timer(0.4).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var hob_view := battle_view._views[4] as UnitView
	var hob_sprite := hob_view.get_node("UnitSprite") as UnitBattleSprite
	var live_mark := hob_view.get_node_or_null("WickedMark") as Label
	_check(
		"wicked thoughts uses the attack clip and a skittish label",
		log.find("plays Wicked Thoughts") >= 0 and log.find("grows skittish") >= 0 and log.find("takes") < 0 and live_mark != null and live_mark.visible and live_mark.text == "Skittish" and live_mark.get_theme_color("font_color") == UnitView.WICKED_MARK_COLOR and hob_sprite._strike_clip == &"attack"
	)
	live.end_turn()
	var shown := live.play(_put_card(live, BattleUnit.Team.FRIENDLY, content.get_card(&"shoot")), 0, 4)
	await create_timer(0.25).timeout
	var shot_log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var floater_text := ""
	if hob_view._floater != null:
		floater_text = " ".join((hob_view._floater as DamageFloater).texts())
	_check(
		"the escape shows a miss, a slip, and the walk",
		bool(shown["hits"][0]["wicked_miss"]) and bool(shown["hits"][0]["escape_moved"]) and shot_log.find("slips behind") >= 0 and floater_text.find("MISS") >= 0 and hob_view.escape_sliding()
	)
	await create_timer(0.7).timeout
	var doubt := (battle_view._views[0] as UnitView).get_node_or_null("BetrayalMark") as Label
	var gone := hob_view.get_node_or_null("WickedMark") as Label
	_check(
		"the skittish label leaves and I don't think so stays on the attacker",
		(gone == null or gone.visible == false) and doubt != null and doubt.visible and doubt.text == "I don't think so!" and live.has_betrayal(0) and live.is_skittish(4) == false
	)
	battle_view.free()
	await process_frame


func _test_slash(content: Node) -> void:
	var card: CardData = content.get_card(&"slash")
	_check(
		"slash costs 3, prints 10, and only the knight may play it",
		card != null and card.cost == 3 and card.damage == 10 and card.pattern == CardData.Pattern.PAIR and card.side == BattleUnit.Team.FRIENDLY and card.guaranteed_critical == false and card.poison_chance == 0.0 and card.bleed_chance == 0.0 and card.hamstring_chance == 0.0 and card.eligible_unit_ids.size() == 1 and card.eligible_unit_ids.has(&"knight")
	)
	var aimed := _battle_with(content, [&"shoot"], [&"shoot"], 31)
	var archer_refused := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 0, 3, 4)
	aimed._energy[BattleUnit.Team.FRIENDLY] = 2
	var short := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	aimed._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var duplicated := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 2, 3, 3)
	var allied := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 2, 0, 3)
	aimed.get_unit(4).alive = false
	var dead := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check("an archer cannot play slash", archer_refused["reason"] == "actor" and aimed.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP)
	_check("two energy cannot pay for slash", short["reason"] == "energy" and aimed.get_unit(3).health == aimed.get_unit(3).max_health)
	_check(
		"duplicate, friendly, and dead targets are rejected",
		duplicated["reason"] == "target" and allied["reason"] == "target" and dead["reason"] == "target" and aimed.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP and aimed.get_unit(3).health == aimed.get_unit(3).max_health
	)
	var single := _battle_with(content, [&"shoot"], [&"shoot"], 32)
	var one := single.play(_put_card(single, BattleUnit.Team.FRIENDLY, card), 2, 3, -1)
	_check(
		"slash can hit one living enemy for its printed damage",
		one["ok"] == true and one["hits"].size() == 1 and int(one["hits"][0]["damage"]) == 10 and bool(one["hits"][0]["critical"]) == false and single.get_unit(3).health == single.get_unit(3).max_health - 10 and single.get_unit(4).health == single.get_unit(4).max_health and single.energy(BattleUnit.Team.FRIENDLY) == 0
	)
	var both := _battle_with(content, [&"shoot"], [&"shoot"], 33)
	var hand_before := both.hand_size(BattleUnit.Team.FRIENDLY)
	var notices := {"count": 0}
	both.card_played.connect(func(_side, _name, _actor, _target, _damage, _killed, _hits, _launches) -> void:
		notices["count"] = int(notices["count"]) + 1
	)
	var paired := both.play(_put_card(both, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	var discarded := 0
	for tossed in both._deck(BattleUnit.Team.FRIENDLY).discard_pile:
		if tossed.data.id == &"slash":
			discarded += 1
	_check(
		"two enemies each take 10, and the card is spent once",
		paired["hits"].size() == 2 and int(paired["hits"][0]["damage"]) == 10 and int(paired["hits"][1]["damage"]) == 10 and int(paired["hits"][0]["target_id"]) == 3 and int(paired["hits"][1]["target_id"]) == 4 and both.get_unit(3).health == both.get_unit(3).max_health - 10 and both.get_unit(4).health == both.get_unit(4).max_health - 10 and both.energy(BattleUnit.Team.FRIENDLY) == 0 and both.hand_size(BattleUnit.Team.FRIENDLY) == hand_before and int(notices["count"]) == 1 and discarded == 1 and both.poison_count(3) == 0 and both.is_hamstrung(4) == false
	)
	var modified := _battle_with(content, [&"shoot"], [&"shoot"], 34)
	modified._next_damage_buff[2] = true
	modified._bloody_hands[2] = 2
	modified._defensive_posture[3] = 5
	var modified_shot := modified.play(_put_card(modified, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"each target keeps its own buff and posture result",
		int(modified_shot["hits"][0]["damage"]) == 16 and int(modified_shot["hits"][1]["damage"]) == 18 and modified.get_unit(3).health == modified.get_unit(3).max_health - 16 and modified.get_unit(4).health == modified.get_unit(4).max_health - 18 and modified.has_damage_buff(2) == false and bool(modified_shot["hits"][0]["critical"]) == false
	)
	var grave := _battle_with(content, [&"shoot"], [&"shoot"], 35)
	grave.get_unit(3).health = 10
	var executed := grave.play(_put_card(grave, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"a killing blow does not change the other target's damage",
		bool(executed["hits"][0]["killed"]) and grave.get_unit(3).alive == false and int(executed["hits"][1]["damage"]) == 10 and grave.get_unit(4).health == grave.get_unit(4).max_health - 10
	)
	var flames := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true, false]))
	flames._flames[2] = CardBattle.FLAMES_CHARGES
	var flamed := flames.play(_put_card(flames, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"flames rolls once and repeats the hit on every survivor",
		flamed["hits"].size() == 4 and _extra_hits(flamed["hits"]) == 2 and flames.get_unit(3).health == flames.get_unit(3).max_health - 20 and flames.get_unit(4).health == flames.get_unit(4).max_health - 20 and flames.flames_charges(2) == 1
	)
	var fallen := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true]))
	fallen._flames[2] = CardBattle.FLAMES_CHARGES
	fallen.get_unit(3).health = 10
	var follow := fallen.play(_put_card(fallen, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	var corpse_extra := 0
	for hit in follow["hits"]:
		if int(hit["target_id"]) == 3 and bool(hit.get("flames", false)):
			corpse_extra += 1
	_check(
		"the extra flames hit skips a target killed by the first pass",
		fallen.get_unit(3).alive == false and corpse_extra == 0 and _extra_hits(follow["hits"]) == 1 and fallen.get_unit(4).health == fallen.get_unit(4).max_health - 20 and fallen.flames_charges(2) == 1
	)
	var dazed := _battle_with(content, [&"shoot"], [&"shoot"], _flag_seed([true]))
	dazed._dazed[2] = true
	dazed._next_damage_buff[2] = true
	var daze_shot := dazed.play(_put_card(dazed, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"daze misses both targets and keeps the damage buff",
		daze_shot["hits"].size() == 2 and bool(daze_shot["hits"][0]["missed"]) and bool(daze_shot["hits"][1]["missed"]) and dazed.get_unit(3).health == dazed.get_unit(3).max_health and dazed.get_unit(4).health == dazed.get_unit(4).max_health and dazed.has_damage_buff(2)
	)
	var blinded := _battle_with(content, [&"shoot"], [&"shoot"], 36)
	blinded._blind_active[2] = true
	var blind_shot := blinded.play(_put_card(blinded, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"blind misses the whole slash",
		bool(blind_shot["hits"][0]["blind_miss"]) and bool(blind_shot["hits"][1]["missed"]) and blinded.get_unit(3).health == blinded.get_unit(3).max_health and blinded.get_unit(4).health == blinded.get_unit(4).max_health
	)
	var stirred := _battle_with(content, [&"shoot"], [&"shoot"], _flag_seed([true]))
	stirred._stir_active[5] = true
	var stir_shot := stirred.play(_put_card(stirred, BattleUnit.Team.FRIENDLY, card), 2, 5, 3)
	_check(
		"stir evades only the stirring target",
		bool(stir_shot["hits"][0]["stir_miss"]) and int(stir_shot["hits"][0]["target_id"]) == 5 and bool(stir_shot["hits"][1]["missed"]) == false and int(stir_shot["hits"][1]["damage"]) == 10 and stirred.get_unit(5).health == stirred.get_unit(5).max_health and stirred.get_unit(3).health == stirred.get_unit(3).max_health - 10
	)
	var wicked := _battle_with(content, [&"shoot"], [&"shoot"], 37)
	wicked._wicked_pending[3] = 5
	var slipped := wicked.play(_put_card(wicked, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"one skittish enemy escapes and the other is still hit",
		bool(slipped["hits"][0].get("wicked_miss", false)) and int(slipped["hits"][1]["damage"]) == 10 and wicked.get_unit(3).health == wicked.get_unit(3).max_health and wicked.get_unit(4).health == wicked.get_unit(4).max_health - 10 and wicked.has_betrayal(2)
	)
	var turned := _battle_with(content, [&"shoot"], [&"shoot"], _betrayal_seed([true]))
	turned._betrayal[2] = 5
	var bounced := turned.play(_put_card(turned, BattleUnit.Team.FRIENDLY, card), 2, 3, 4)
	_check(
		"wicked redirection turns the whole slash once",
		bounced["hits"].size() == 1 and bool(bounced["hits"][0]["redirected"]) and int(bounced["hits"][0]["target_id"]) == 5 and int(bounced["damage"]) == 10 and turned.get_unit(3).health == turned.get_unit(3).max_health and turned.get_unit(4).health == turned.get_unit(4).max_health and turned.has_betrayal(2) == false and turned.is_skittish(5) == false
	)
	var plain := _battle_with(content, [&"strike"], [&"shoot"], 38)
	var strike := plain.play(plain.first_hand_instance(BattleUnit.Team.FRIENDLY, &"strike"), 2, 3)
	_check("strike still deals its own printed damage", strike["ok"] == true and int(strike["damage"]) == 12 and plain.get_unit(3).health == plain.get_unit(3).max_health - 12 and content.get_card(&"slash").damage == 10)
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	var slash_id := _put_card(live, BattleUnit.Team.FRIENDLY, card)
	battle_view._on_card_pressed(slash_id)
	battle_view._choose_pair_target(live.get_unit(3))
	var still_held := false
	for held_card in live.player_hand():
		if held_card.instance_id == slash_id:
			still_held = true
	var marked: bool = live.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP and still_held and battle_view._pair_targets.size() == 1
	battle_view._choose_pair_target(live.get_unit(3))
	var still_one: bool = battle_view._pair_targets.size() == 1 and live.energy(BattleUnit.Team.FRIENDLY) == CardBattle.ENERGY_CAP
	battle_view._choose_pair_target(live.get_unit(4))
	await create_timer(0.4).timeout
	var shot_log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var first_floater := ""
	var second_floater := ""
	var first_view := battle_view._views[3] as UnitView
	var second_view := battle_view._views[4] as UnitView
	if first_view._floater != null:
		first_floater = " ".join((first_view._floater as DamageFloater).texts())
	if second_view._floater != null:
		second_floater = " ".join((second_view._floater as DamageFloater).texts())
	var knight_sprite := (battle_view._views[2] as UnitView).get_node("UnitSprite") as UnitBattleSprite
	_check(
		"the player marks two enemies and the knight swings once",
		marked and still_one and live.energy(BattleUnit.Team.FRIENDLY) == 0 and live.get_unit(3).health == live.get_unit(3).max_health - 10 and live.get_unit(4).health == live.get_unit(4).max_health - 10 and shot_log.count("plays Slash") == 1 and shot_log.find("Hobgoblin takes 10") >= 0 and first_floater == "10" and second_floater == "10" and knight_sprite._strike_clip == &"attack"
	)
	battle_view.free()
	await process_frame
	var confirm_view := packed.instantiate() as CardBattleView
	root.add_child(confirm_view)
	await process_frame
	await process_frame
	var confirm_battle: CardBattle = confirm_view._battle
	var confirm_id := _put_card(confirm_battle, BattleUnit.Team.FRIENDLY, card)
	confirm_view._on_card_pressed(confirm_id)
	confirm_view._choose_pair_target(confirm_battle.get_unit(5))
	confirm_view._on_card_pressed(confirm_id)
	await create_timer(0.3).timeout
	_check(
		"pressing slash again swings at the one marked enemy",
		confirm_battle.energy(BattleUnit.Team.FRIENDLY) == 0 and confirm_battle.get_unit(5).health == confirm_battle.get_unit(5).max_health - 10 and confirm_battle.get_unit(3).health == confirm_battle.get_unit(3).max_health
	)
	confirm_view.free()
	await process_frame


func _test_prodigal_shot(content: Node) -> void:
	var card: CardData = content.get_card(&"prodigal_shot")
	var shoot: CardData = content.get_card(&"shoot")
	_check(
		"prodigal shot costs 3 and keeps its printed damage of 10",
		card != null and card.cost == 3 and card.damage == 10 and card.guaranteed_critical and card.pattern == CardData.Pattern.SINGLE and card.side == BattleUnit.Team.FRIENDLY and card.eligible_unit_ids.size() == 1 and card.eligible_unit_ids.has(&"archer") and card.poison_chance == 0.0 and card.bleed_chance == 0.0 and card.hamstring_chance == 0.0 and shoot.damage == 10
	)
	var aimed := _battle_with(content, [&"shoot"], [&"shoot"], 4)
	var knight_refused := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 2, 3)
	var goblin_refused := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 3, 0)
	aimed.get_unit(3).alive = false
	var dead_refused := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 0, 3)
	var ally_refused := aimed.play(_put_card(aimed, BattleUnit.Team.FRIENDLY, card), 0, 2)
	_check("only an archer can play prodigal shot", knight_refused["reason"] == "actor" and goblin_refused["reason"] == "actor")
	_check("prodigal shot targets one living enemy", dead_refused["reason"] == "target" and ally_refused["reason"] == "target" and aimed.get_unit(2).health == aimed.get_unit(2).max_health)
	var sure := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([false]))
	var before := sure.get_unit(3).health
	var hand_before := sure.hand_size(BattleUnit.Team.FRIENDLY)
	sure._energy[BattleUnit.Team.FRIENDLY] = 2
	var short := sure.play(_put_card(sure, BattleUnit.Team.FRIENDLY, card), 0, 3)
	sure._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var notices := {"count": 0}
	sure.card_played.connect(func(_side, _name, _actor, _target, _damage, _killed, _hits, _launches) -> void:
		notices["count"] = int(notices["count"]) + 1
	)
	var first := sure.play(_put_card(sure, BattleUnit.Team.FRIENDLY, card), 0, 3)
	var after_first := sure.energy(BattleUnit.Team.FRIENDLY)
	sure._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var second := sure.play(_put_card(sure, BattleUnit.Team.FRIENDLY, card), 1, 4)
	var discarded := 0
	for tossed in sure._deck(BattleUnit.Team.FRIENDLY).discard_pile:
		if tossed.data.id == &"prodigal_shot":
			discarded += 1
	_check(
		"every connecting shot crits for half again the printed damage",
		bool(first["hits"][0]["critical"]) and int(first["damage"]) == 15 and sure.get_unit(3).health == before - 15 and bool(second["hits"][0]["critical"]) and int(second["damage"]) == 15 and card.damage == 10 and CardBattle.boosted_damage(10) == 15
	)
	_check(
		"a critical hit adds no poison, bleeding, or hamstring",
		bool(first["hits"][0]["poisoned"]) == false and bool(first["hits"][0]["bled"]) == false and bool(first["hits"][0]["hamstrung"]) == false and sure.poison_count(3) == 0 and sure.bleed_count(3) == 0 and sure.is_hamstrung(3) == false
	)
	_check(
		"each play spends exactly 3 energy and discards one card",
		short["reason"] == "energy" and after_first == 0 and sure.energy(BattleUnit.Team.FRIENDLY) == 0 and sure.hand_size(BattleUnit.Team.FRIENDLY) == hand_before + 1 and int(notices["count"]) == 2 and discarded == 2
	)
	var guarded := _battle_with(content, [&"shoot"], [&"shoot"], 5)
	guarded._defensive_posture[3] = 5
	var guarded_health := guarded.get_unit(3).health
	var guarded_shot := guarded.play(_put_card(guarded, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"defensive posture rounds the critical damage",
		int(guarded_shot["damage"]) == 14 and CardBattle.reduced_damage(15) == 14 and guarded.get_unit(3).health == guarded_health - 14 and bool(guarded_shot["hits"][0]["critical"])
	)
	var boost: CardData = shoot.duplicate(true)
	boost.damage = 0
	boost.cost = 0
	boost.next_damage_boost = true
	var stacked := _battle_with(content, [&"shoot"], [&"shoot"], 6)
	stacked.play(_put_card(stacked, BattleUnit.Team.FRIENDLY, boost), 0, 3)
	stacked._bloody_hands[0] = 2
	stacked._defensive_posture[3] = 5
	var stacked_health := stacked.get_unit(3).health
	var stacked_shot := stacked.play(_put_card(stacked, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"the critical bonus comes before the damage buff, bloody hands, and posture",
		CardBattle.boosted_damage(15) == 23 and CardBattle.bloody_hands_damage(23) == 28 and CardBattle.reduced_damage(28) == 25 and int(stacked_shot["hits"][0]["damage"]) == 25 and stacked.get_unit(3).health == stacked_health - 25 and stacked.has_damage_buff(0) == false and stacked.has_bloody_hands(0) and stacked.has_defensive_posture(3) and bool(stacked_shot["hits"][0]["critical"])
	)
	var dazed := _battle_with(content, [&"shoot"], [&"shoot"], _flag_seed([true]))
	_grant_flames(dazed, content.get_card(&"flames_of_solace"), 0, 0)
	dazed._next_damage_buff[0] = true
	dazed._dazed[0] = true
	var daze_health := dazed.get_unit(3).health
	var daze_shot := dazed.play(_put_card(dazed, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"daze misses the critical, deals nothing, and keeps the damage buff",
		bool(daze_shot["hits"][0]["missed"]) and int(daze_shot["damage"]) == 0 and bool(daze_shot["hits"][0].get("critical", false)) == false and dazed.get_unit(3).health == daze_health and dazed.has_damage_buff(0) and dazed.flames_charges(0) == 1 and dazed.poison_count(3) == 0
	)
	var blinded := _battle_with(content, [&"shoot"], [&"shoot"], 7)
	blinded._next_damage_buff[0] = true
	blinded._blind_active[0] = true
	var blind_health := blinded.get_unit(3).health
	var blind_shot := blinded.play(_put_card(blinded, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"blind misses the critical and deals nothing",
		bool(blind_shot["hits"][0]["blind_miss"]) and int(blind_shot["damage"]) == 0 and bool(blind_shot["hits"][0].get("critical", false)) == false and blinded.get_unit(3).health == blind_health and blinded.has_damage_buff(0)
	)
	var stirred := _battle_with(content, [&"shoot"], [&"shoot"], _flag_seed([true]))
	stirred._next_damage_buff[0] = true
	stirred._stir_active[5] = true
	var stir_shot := stirred.play(_put_card(stirred, BattleUnit.Team.FRIENDLY, card), 0, 5)
	_check(
		"stir can evade the critical",
		bool(stir_shot["hits"][0]["stir_miss"]) and int(stir_shot["damage"]) == 0 and bool(stir_shot["hits"][0].get("critical", false)) == false and stirred.get_unit(5).health == stirred.get_unit(5).max_health and stirred.has_damage_buff(0) and stirred.poison_count(5) == 0
	)
	var wicked := _battle_with(content, [&"shoot"], [&"shoot"], 8)
	wicked._wicked_pending[3] = 4
	var slipped := wicked.play(_put_card(wicked, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"wicked thoughts still escapes a critical shot",
		bool(slipped["hits"][0].get("wicked_miss", false)) and int(slipped["damage"]) == 0 and bool(slipped["hits"][0].get("critical", false)) == false and wicked.get_unit(3).health == wicked.get_unit(3).max_health and wicked.has_betrayal(0)
	)
	var doubled := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true, false]))
	_grant_flames(doubled, content.get_card(&"flames_of_solace"), 0, 0)
	var doubled_health := doubled.get_unit(3).health
	var doubled_shot := doubled.play(_put_card(doubled, BattleUnit.Team.FRIENDLY, card), 0, 3)
	_check(
		"flames adds one extra critical hit without another roll or charge",
		doubled_shot["hits"].size() == 2 and _extra_hits(doubled_shot["hits"]) == 1 and bool(doubled_shot["hits"][0]["critical"]) and bool(doubled_shot["hits"][1]["critical"]) and int(doubled_shot["hits"][0]["damage"]) == 15 and int(doubled_shot["hits"][1]["damage"]) == 15 and doubled.get_unit(3).health == doubled_health - 30 and doubled.flames_charges(0) == 1 and doubled.poison_count(3) == 0
	)
	var hidden := _battle_with(content, [&"prodigal_shot"], [&"shoot"], 9)
	var enemy_named := false
	for held in hidden._deck(BattleUnit.Team.ENEMY).hand:
		if held.data.display_name.find("Prodigal") >= 0:
			enemy_named = true
	var player_side := true
	for held_card in hidden.player_hand():
		if held_card.data.side != BattleUnit.Team.FRIENDLY:
			player_side = false
	_check("prodigal shot stays out of the enemy hand", enemy_named == false and player_side and content.get_card(&"prodigal_shot").damage == 10)
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	live._flames[0] = CardBattle.FLAMES_CHARGES
	live._effect_rng.seed = _flames_seed([true])
	var shown := live.play(_put_card(live, BattleUnit.Team.FRIENDLY, card), 0, 3)
	await create_timer(0.4).timeout
	var shot_log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var hob_view := battle_view._views[3] as UnitView
	var floater_text := ""
	var both_critical := false
	if hob_view._floater != null:
		var floater := hob_view._floater as DamageFloater
		floater_text = " ".join(floater.texts())
		both_critical = floater.critical_flags().size() == 2 and bool(floater.critical_flags()[0]) and bool(floater.critical_flags()[1])
	var archer_sprite := (battle_view._views[0] as UnitView).get_node("UnitSprite") as UnitBattleSprite
	_check(
		"the critical log, gold numbers, and one attack clip present both hits",
		_extra_hits(shown["hits"]) == 1 and shot_log.find("plays Prodigal Shot") >= 0 and shot_log.count("plays Prodigal Shot") == 1 and shot_log.find("Critical hit.") >= 0 and shot_log.find("flames strike again for 15") >= 0 and floater_text == "15 15" and both_critical and archer_sprite._strike_clip == &"attack"
	)
	battle_view.free()
	await process_frame


func _test_flames_of_solace(content: Node) -> void:
	var card: CardData = content.get_card(&"flames_of_solace")
	var shoot: CardData = content.get_card(&"shoot")
	_check(
		"flames of solace costs 3, deals nothing, and only solace may play it",
		card != null and card.cost == 3 and card.damage == 0 and card.grants_flames and card.pattern == CardData.Pattern.ALLY and card.side == BattleUnit.Team.FRIENDLY and card.eligible_unit_ids.has(&"archer") and card.eligible_unit_ids.has(&"knight") and not card.eligible_unit_ids.has(&"hobgoblin") and not card.eligible_unit_ids.has(&"scumbucket") and CardBattle.FLAMES_CHANCE == 0.2 and CardBattle.FLAMES_CHARGES == 2
	)
	var priced := _battle_with(content, [&"shoot"], [&"shoot"], 11)
	priced._energy[BattleUnit.Team.FRIENDLY] = 2
	var short := priced.play(_put_card(priced, BattleUnit.Team.FRIENDLY, card), 0, 0)
	var short_energy := priced.energy(BattleUnit.Team.FRIENDLY)
	priced._energy[BattleUnit.Team.FRIENDLY] = 3
	var before_health := priced.get_unit(0).health
	var cast := priced.play(_put_card(priced, BattleUnit.Team.FRIENDLY, card), 0, 0)
	var knight_cast := _battle_with(content, [&"shoot"], [&"shoot"], 12)
	knight_cast._energy[BattleUnit.Team.FRIENDLY] = 3
	var on_archer := knight_cast.play(_put_card(knight_cast, BattleUnit.Team.FRIENDLY, card), 2, 1)
	var granted: bool = on_archer["ok"] == true and knight_cast.flames_charges(1) == 2 and knight_cast.get_unit(1).health == knight_cast.get_unit(1).max_health
	knight_cast._energy[BattleUnit.Team.FRIENDLY] = 3
	var refused_hob := knight_cast.play(_put_card(knight_cast, BattleUnit.Team.FRIENDLY, card), 3, 0)
	knight_cast._energy[BattleUnit.Team.FRIENDLY] = 3
	var refused_bucket := knight_cast.play(_put_card(knight_cast, BattleUnit.Team.FRIENDLY, card), 5, 2)
	knight_cast._energy[BattleUnit.Team.FRIENDLY] = 3
	var refused_goblin := knight_cast.play(_put_card(knight_cast, BattleUnit.Team.FRIENDLY, card), 0, 3)
	knight_cast.get_unit(1).alive = false
	knight_cast._energy[BattleUnit.Team.FRIENDLY] = 3
	var refused_dead := knight_cast.play(_put_card(knight_cast, BattleUnit.Team.FRIENDLY, card), 0, 1)
	_check("two energy cannot pay the cost", short["ok"] == false and short["reason"] == "energy" and short_energy == 2)
	_check(
		"the chosen solace unit gains two charges and takes no damage",
		cast["ok"] == true and int(cast["damage"]) == 0 and priced.get_unit(0).health == before_health and priced.flames_charges(0) == 2 and priced.has_flames(0) and priced.energy(BattleUnit.Team.FRIENDLY) == 0
	)
	_check(
		"an archer or a knight may grant the buff to a living solace unit",
		granted
	)
	_check(
		"goblins cannot play it or receive it, and a dead soldier cannot",
		refused_hob["reason"] == "actor" and refused_bucket["reason"] == "actor" and refused_goblin["reason"] == "target" and refused_dead["reason"] == "target" and knight_cast.flames_charges(3) == 0
	)
	var success_seed := _flames_seed([true])
	var failure_seed := _flames_seed([false])
	var doubled := _battle_with(content, [&"shoot", &"shoot", &"shoot", &"shoot"], [&"shoot"], success_seed)
	_grant_flames(doubled, card, 0, 0)
	var hob := doubled.get_unit(3)
	var doubled_health := hob.health
	var doubled_shot := doubled.play(doubled.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var missed := _battle_with(content, [&"shoot"], [&"shoot"], failure_seed)
	_grant_flames(missed, card, 0, 0)
	var missed_health := missed.get_unit(3).health
	var missed_shot := missed.play(missed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"a successful 20 percent roll adds exactly one hit",
		_extra_hits(doubled_shot["hits"]) == 1 and doubled_shot["hits"].size() == 2 and int(doubled_shot["hits"][0]["damage"]) == 10 and int(doubled_shot["hits"][1]["damage"]) == 10 and hob.health == doubled_health - 20 and doubled.flames_charges(0) == 1
	)
	_check(
		"a failed roll resolves only the original hit and still spends a charge",
		_extra_hits(missed_shot["hits"]) == 0 and missed_shot["hits"].size() == 1 and int(missed_shot["damage"]) == 10 and missed.get_unit(3).health == missed_health - 10 and missed.flames_charges(0) == 1
	)
	var span_seed := _flames_seed([false, false, true])
	var span := _battle_with(content, [&"shoot", &"shoot", &"shoot"], [&"shoot"], span_seed)
	_grant_flames(span, card, 0, 0)
	var first := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var after_first := span.flames_charges(0)
	var second := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var after_second := span.flames_charges(0)
	var third := span.play(span.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"the buff covers exactly two damaging attacks",
		_extra_hits(first["hits"]) == 0 and after_first == 1 and _extra_hits(second["hits"]) == 0 and after_second == 0 and _extra_hits(third["hits"]) == 0 and third["hits"].size() == 1 and span.has_flames(0) == false
	)
	var quiet_seed := _flames_seed([true])
	var quiet := _battle_with(content, [&"shoot", &"daze"], [&"shoot"], quiet_seed)
	_grant_flames(quiet, card, 0, 0)
	var dazed := quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"daze"), 0, 3)
	var still_charged: bool = quiet.flames_charges(0) == 2 and int(dazed["damage"]) == 0
	var after_quiet := quiet.play(quiet.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a non-damaging card does not spend a charge",
		still_charged and _extra_hits(after_quiet["hits"]) == 1 and quiet.flames_charges(0) == 1
	)
	var poison_card: CardData = shoot.duplicate(true)
	poison_card.poison_chance = 1.0
	poison_card.cost = 0
	var poison_seed := _flames_seed([false, true])
	var poisoned := _battle_with(content, [&"shoot"], [&"shoot"], poison_seed)
	_grant_flames(poisoned, card, 0, 0)
	var venom := poisoned.play(_put_card(poisoned, BattleUnit.Team.FRIENDLY, poison_card), 0, 3)
	_check(
		"poison rolls again on the extra hit and stacks",
		bool(venom["hits"][0]["poisoned"]) and bool(venom["hits"][1]["poisoned"]) and _extra_hits(venom["hits"]) == 1 and poisoned.poison_count(3) == 2 and poisoned.poison_durations(3) == [3, 3]
	)
	var immune_card: CardData = shoot.duplicate(true)
	immune_card.poison_chance = 1.0
	immune_card.cost = 0
	var immune := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true, false]))
	_grant_flames(immune, card, 0, 0)
	var bucket_health := immune.get_unit(5).health
	var spat := immune.play(_put_card(immune, BattleUnit.Team.FRIENDLY, immune_card), 0, 5)
	_check(
		"the extra hit does not poison an immune target",
		_extra_hits(spat["hits"]) == 1 and bool(spat["hits"][0]["poisoned"]) == false and bool(spat["hits"][1]["poisoned"]) == false and immune.poison_count(5) == 0 and immune.get_unit(5).health == bucket_health - 20
	)
	var bleed_card: CardData = shoot.duplicate(true)
	bleed_card.bleed_chance = 1.0
	bleed_card.cost = 0
	var bleeding := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([false, true]))
	_grant_flames(bleeding, card, 0, 0)
	var cut := bleeding.play(_put_card(bleeding, BattleUnit.Team.FRIENDLY, bleed_card), 0, 3)
	_check(
		"bleeding rolls again on the extra hit and stacks",
		bool(cut["hits"][0]["bled"]) and bool(cut["hits"][1]["bled"]) and bleeding.bleed_count(3) == 2 and bleeding.bleed_durations(3) == [3, 3] and shoot.bleed_chance == 0.0
	)
	var ham_card: CardData = content.get_card(&"hamstring").duplicate(true)
	ham_card.cost = 0
	ham_card.hamstring_chance = 1.0
	var ham := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([false, true]))
	_grant_flames(ham, card, 2, 2)
	var both_legs := ham.play(_put_card(ham, BattleUnit.Team.FRIENDLY, ham_card), 2, 3)
	var split_seed := _effect_seed([0.5, 0.2, 0.5], [false, true, true])
	var split_card: CardData = ham_card.duplicate(true)
	split_card.hamstring_chance = 0.5
	var split := _battle_with(content, [&"shoot"], [&"shoot"], split_seed)
	_grant_flames(split, card, 2, 2)
	var second_leg := split.play(_put_card(split, BattleUnit.Team.FRIENDLY, split_card), 2, 3)
	_check(
		"hamstring can land on either hit and does not stack",
		bool(both_legs["hits"][0]["hamstrung"]) and bool(both_legs["hits"][1]["hamstrung"]) and ham._hamstring_pending.size() == 1 and bool(second_leg["hits"][0]["hamstrung"]) == false and bool(second_leg["hits"][1]["hamstrung"]) and split.is_hamstrung(3) and split._hamstring_pending.size() == 1
	)
	var heavy: CardData = shoot.duplicate(true)
	heavy.damage = 8
	heavy.cost = 0
	var boost: CardData = shoot.duplicate(true)
	boost.damage = 0
	boost.cost = 0
	boost.next_damage_boost = true
	var weighed := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true]))
	_grant_flames(weighed, card, 0, 0)
	weighed.play(_put_card(weighed, BattleUnit.Team.FRIENDLY, boost), 0, 3)
	weighed._bloody_hands[0] = 2
	weighed._defensive_posture[3] = 5
	var weighed_health := weighed.get_unit(3).health
	var heavy_hit := weighed.play(_put_card(weighed, BattleUnit.Team.FRIENDLY, heavy), 0, 3)
	_check(
		"both hits use the buffed amount and then defensive posture",
		int(heavy_hit["hits"][0]["damage"]) == 13 and int(heavy_hit["hits"][1]["damage"]) == 13 and weighed.get_unit(3).health == weighed_health - 26 and weighed.has_damage_buff(0) == false and weighed.has_bloody_hands(0) and weighed.has_defensive_posture(3) and weighed.flames_charges(0) == 1
	)
	var area: CardData = shoot.duplicate(true)
	area.pattern = CardData.Pattern.ALL_ENEMIES
	area.cost = 0
	var area_seed := _flames_seed([true, false, false, true])
	var volley := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], area_seed)
	_grant_flames(volley, card, 0, 0)
	var sprayed := volley.play(_put_card(volley, BattleUnit.Team.FRIENDLY, area), 0, -1)
	var volley_health: bool = volley.get_unit(3).health == volley.get_unit(3).max_health - 20 and volley.get_unit(4).health == volley.get_unit(4).max_health - 20 and volley.get_unit(5).health == volley.get_unit(5).max_health - 20
	var follow := volley.play(volley.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"a multi-target card rolls once and the extra hit reaches every survivor",
		sprayed["hits"].size() == 6 and _extra_hits(sprayed["hits"]) == 3 and sprayed["launches"].size() == 3 and volley_health and _extra_hits(follow["hits"]) == 0 and follow["hits"].size() == 1
	)
	var grave := _battle_with(content, [&"shoot"], [&"shoot"], _flames_seed([true]))
	_grant_flames(grave, card, 0, 0)
	grave.get_unit(3).health = 10
	var executed := grave.play(_put_card(grave, BattleUnit.Team.FRIENDLY, area), 0, -1)
	var corpse_extra := 0
	for hit in executed["hits"]:
		if int(hit["target_id"]) == 3 and bool(hit.get("flames", false)):
			corpse_extra += 1
	_check(
		"a target killed by the first hit is not struck again",
		grave.get_unit(3).alive == false and grave.get_unit(3).health == 0 and corpse_extra == 0 and _extra_hits(executed["hits"]) == 2 and grave.get_unit(4).health == grave.get_unit(4).max_health - 20 and grave.flames_charges(0) == 1
	)
	var blind_seed := _flames_seed([true, false])
	var blinded := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], blind_seed)
	_grant_flames(blinded, card, 0, 0)
	blinded._blind_active[0] = true
	var blind_health := blinded.get_unit(3).health
	var blind_shot := blinded.play(blinded.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var blind_whiff: bool = bool(blind_shot["hits"][0]["missed"]) and _extra_hits(blind_shot["hits"]) == 0 and blinded.get_unit(3).health == blind_health and blind_shot["hits"].size() == 1 and blinded.flames_charges(0) == 1
	blinded._blind_active.erase(0)
	var blind_follow := blinded.play(blinded.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"blind spends a charge, skips the extra hit, and does not burn the flames roll",
		blind_whiff and _extra_hits(blind_follow["hits"]) == 1 and blinded.get_unit(3).health == blind_health - 20
	)
	var daze_seed := _effect_seed([0.5, 0.2, 0.2], [true, true, false])
	var dazed_actor := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], daze_seed)
	_grant_flames(dazed_actor, card, 0, 0)
	dazed_actor._dazed[0] = true
	var daze_shot := dazed_actor.play(dazed_actor.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var daze_left := dazed_actor.flames_charges(0)
	var daze_follow := dazed_actor.play(dazed_actor.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"daze spends a charge and does not add a hit or a flames roll",
		bool(daze_shot["hits"][0]["missed"]) and _extra_hits(daze_shot["hits"]) == 0 and daze_left == 1 and _extra_hits(daze_follow["hits"]) == 1
	)
	var stir_seed := _effect_seed([0.5, 0.2, 0.2], [true, true, false])
	var stirred := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], stir_seed)
	_grant_flames(stirred, card, 0, 0)
	stirred._stir_active[5] = true
	var stir_shot := stirred.play(stirred.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 5)
	var stir_follow := stirred.play(stirred.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"stir spends a charge and the evading target takes no extra hit",
		bool(stir_shot["hits"][0]["stir_miss"]) and _extra_hits(stir_shot["hits"]) == 0 and stirred.get_unit(5).health == stirred.get_unit(5).max_health and _extra_hits(stir_follow["hits"]) == 1
	)
	var wicked := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], _flames_seed([true, false]))
	_grant_flames(wicked, card, 0, 0)
	wicked._wicked_pending[3] = 4
	var slipped := wicked.play(wicked.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var wicked_left := wicked.flames_charges(0)
	wicked._betrayal.erase(0)
	var wicked_follow := wicked.play(wicked.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 4)
	_check(
		"a wicked escape spends a charge and does not add a hit",
		bool(slipped["hits"][0].get("wicked_miss", false)) and _extra_hits(slipped["hits"]) == 0 and wicked_left == 1 and _extra_hits(wicked_follow["hits"]) == 1
	)
	var loop_seed := _flames_seed([true, true, false])
	var looped := _battle_with(content, [&"shoot", &"shoot"], [&"shoot"], loop_seed)
	_grant_flames(looped, card, 0, 0)
	var loop_first := looped.play(looped.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var loop_left := looped.flames_charges(0)
	var loop_second := looped.play(looped.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"the extra hit does not roll flames again",
		loop_first["hits"].size() == 2 and _extra_hits(loop_first["hits"]) == 1 and loop_left == 1 and loop_second["hits"].size() == 2 and _extra_hits(loop_second["hits"]) == 1 and looped.has_flames(0) == false
	)
	var once_seed := _flames_seed([true])
	var once := _battle_with(content, [&"shoot"], [&"shoot"], once_seed)
	_grant_flames(once, card, 0, 0)
	var notices := {"count": 0}
	once.card_played.connect(func(_side, _name, _actor, _target, _damage, _killed, _hits, _launches) -> void:
		notices["count"] = int(notices["count"]) + 1
	)
	var energy_before := once.energy(BattleUnit.Team.FRIENDLY)
	var hand_before := once.hand_size(BattleUnit.Team.FRIENDLY)
	var once_shot := once.play(once.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var discarded := 0
	for tossed in once._deck(BattleUnit.Team.FRIENDLY).discard_pile:
		if tossed.data.id == &"shoot":
			discarded += 1
	_check(
		"energy, discard, and the card event happen once",
		_extra_hits(once_shot["hits"]) == 1 and once.energy(BattleUnit.Team.FRIENDLY) == energy_before - 1 and once.hand_size(BattleUnit.Team.FRIENDLY) == hand_before - 1 and int(notices["count"]) == 1 and discarded == 1
	)
	var renewed := _battle_with(content, [&"shoot", &"shoot", &"shoot"], [&"shoot"], _flames_seed([false, false, true]))
	_grant_flames(renewed, card, 0, 0)
	renewed.play(renewed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var kept_cast := _grant_flames(renewed, card, 0, 0)
	var kept_charges: bool = renewed.flames_charges(0) == 1 and bool(kept_cast["hits"][0]["flames_kept"])
	renewed.play(renewed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	var renewed_last := renewed.play(renewed.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"a second play leaves the remaining charges",
		kept_charges and renewed.flames_charges(0) == 0 and _extra_hits(renewed_last["hits"]) == 0
	)
	var fallen := _battle_with(content, [&"shoot"], [&"hack"], 21)
	_grant_flames(fallen, card, 0, 0)
	fallen.get_unit(0).health = 8
	fallen.end_turn()
	var axed := fallen.play(_put_card(fallen, BattleUnit.Team.ENEMY, content.get_card(&"hack")), 3, 0)
	_check("death clears the flames", axed["killed"] == true and fallen.get_unit(0).alive == false and fallen.has_flames(0) == false)
	var ticked := _battle_with(content, [&"shoot"], [&"shoot"], 22)
	_grant_flames(ticked, card, 0, 0)
	ticked.apply_poison(0)
	ticked.get_unit(0).health = 2
	ticked.end_turn()
	ticked.end_turn()
	_check("a killing poison tick clears the flames", ticked.get_unit(0).alive == false and ticked.has_flames(0) == false)
	var hidden := _battle_with(content, [&"flames_of_solace", &"shoot"], [&"shoot"], 23)
	var enemy_has_flames := false
	for held in hidden._deck(BattleUnit.Team.ENEMY).hand:
		if held.data.display_name.find("Flames") >= 0 or held.data.display_name.find("Hack") >= 0:
			enemy_has_flames = true
	var player_side := true
	for held_card in hidden.player_hand():
		if held_card.data.side != BattleUnit.Team.FRIENDLY:
			player_side = false
	var plain := _battle_with(content, [&"shoot"], [&"shoot"], 24)
	var plain_health := plain.get_unit(3).health
	var plain_shot := plain.play(plain.first_hand_instance(BattleUnit.Team.FRIENDLY, &"shoot"), 0, 3)
	_check(
		"existing cards and hidden enemy hands stay unchanged",
		enemy_has_flames == false and player_side and plain_shot["hits"].size() == 1 and int(plain_shot["damage"]) == 10 and plain.get_unit(3).health == plain_health - 10 and plain.has_flames(0) == false and content.get_card(&"shoot").damage == 10
	)
	var mark_view := UnitView.new()
	root.add_child(mark_view)
	mark_view.setup(priced.get_unit(0))
	mark_view.sync_flames_mark(priced.has_flames(0))
	var flames_mark := mark_view.get_node("FlamesMark") as Label
	_check("the flames label uses the flames color", flames_mark.text == "Flames" and flames_mark.get_theme_color("font_color") == UnitView.FLAMES_MARK_COLOR)
	mark_view.sync_flames_mark(false)
	_check("the flames label is hidden when the buff is gone", (mark_view.get_node("FlamesMark") as Label).visible == false)
	mark_view.free()
	var packed: PackedScene = load("res://scenes/card_battle/card_battle.tscn")
	var battle_view := packed.instantiate() as CardBattleView
	root.add_child(battle_view)
	await process_frame
	await process_frame
	var live: CardBattle = battle_view._battle
	live._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	live.play(_put_card(live, BattleUnit.Team.FRIENDLY, card), 0, 0)
	await create_timer(0.8).timeout
	var log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var archer_view := battle_view._views[0] as UnitView
	var live_mark := archer_view.get_node_or_null("FlamesMark") as Label
	var archer_sprite := archer_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"the battle log, flames label, and attack clip show the buff",
		log.find("plays Flames of Solace") >= 0 and log.find("next 2 attacks") >= 0 and log.find("takes") < 0 and live_mark != null and live_mark.visible and live_mark.text == "Flames" and live_mark.get_theme_color("font_color") == UnitView.FLAMES_MARK_COLOR and archer_sprite._strike_clip == &"attack"
	)
	live._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	live._effect_rng.seed = _flames_seed([true])
	var shown := live.play(_put_card(live, BattleUnit.Team.FRIENDLY, shoot), 0, 3)
	await create_timer(0.3).timeout
	var shot_log := (battle_view.get_node("Hud").get_child(0).get_node("LogLabel") as Label).text
	var floater_text := ""
	var hob_view := battle_view._views[3] as UnitView
	if hob_view._floater != null:
		floater_text = " ".join((hob_view._floater as DamageFloater).texts())
	_check(
		"the extra hit logs once and shows a second damage number",
		_extra_hits(shown["hits"]) == 1 and shot_log.find("plays Shoot") >= 0 and shot_log.count("plays Shoot") == 1 and shot_log.find("flames strike again for 10") >= 0 and floater_text.find("10") >= 0 and floater_text.count("10") == 2
	)
	battle_view.free()
	await process_frame


func _grant_flames(battle: CardBattle, card: CardData, actor_id: int, target_id: int) -> Dictionary:
	battle._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	var outcome := battle.play(_put_card(battle, BattleUnit.Team.FRIENDLY, card), actor_id, target_id)
	battle._energy[BattleUnit.Team.FRIENDLY] = CardBattle.ENERGY_CAP
	return outcome


func _extra_hits(hits: Array) -> int:
	var count := 0
	for hit in hits:
		if bool(hit.get("flames", false)):
			count += 1
	return count


func _flames_seed(pattern: Array) -> int:
	var chances: Array = []
	for _index in pattern.size():
		chances.append(CardBattle.FLAMES_CHANCE)
	return _effect_seed(chances, pattern)


func _effect_seed(chances: Array, wants: Array) -> int:
	for candidate in 800:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var matched := true
		for index in chances.size():
			var rolled: bool = rng.randf() < float(chances[index])
			if rolled != bool(wants[index]):
				matched = false
				break
		if matched:
			return candidate
	return 1


func _betrayal_seed(pattern: Array) -> int:
	for candidate in 400:
		var flags := _chance_flags(candidate, pattern.size(), CardBattle.BETRAYAL_CHANCE)
		var matched := true
		for index in pattern.size():
			if bool(flags[index]) != bool(pattern[index]):
				matched = false
		if matched:
			return candidate
	return 1


func _wound_goblins(battle: CardBattle) -> void:
	for unit in battle.units:
		if unit.data != null and unit.data.family_id == &"goblin_infantry" and unit.alive:
			unit.health = unit.max_health - 1


func _to_next_player_turn(battle: CardBattle) -> void:
	battle.end_turn()
	_finish_enemy(battle)


func _flag_seed(pattern: Array) -> int:
	for candidate in 160:
		var flags := _chance_flags(candidate, pattern.size(), CardBattle.STIR_MISS_CHANCE)
		var matched := true
		for index in pattern.size():
			if bool(flags[index]) != bool(pattern[index]):
				matched = false
		if matched:
			return candidate
	return 1


func _roll_seed(first_miss: bool, second_miss: bool) -> int:
	for candidate in 80:
		var flags := _chance_flags(candidate, 2, CardBattle.DAZE_MISS_CHANCE)
		if bool(flags[0]) == first_miss and bool(flags[1]) == second_miss:
			return candidate
	return 1


func _put_card(battle: CardBattle, side: BattleUnit.Team, data: CardData) -> int:
	var copy := CardInstance.new()
	copy.instance_id = 5000 + battle.hand_size(side)
	copy.data = data
	battle._deck(side).hand.append(copy)
	return copy.instance_id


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
