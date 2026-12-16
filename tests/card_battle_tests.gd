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
	var player_cards := texts.find("Hack") < 0 and texts.find("Fling") < 0 and (texts.find("Shoot") >= 0 or texts.find("Strike") >= 0 or texts.find("Hamstring") >= 0 or texts.find("Daze") >= 0)
	var hud := battle_view.get_node("Hud").get_child(0)
	var energy := (hud.get_node("EnergyLabel") as Label).text
	_check("the scene plants six soldiers and only the player hand", units == 6 and buttons == 5 and player_cards and energy == "Energy 3 / 3")
	(hud.get_node("HandBar/HandRow/EndTurnButton") as Button).pressed.emit()
	await create_timer(4.5).timeout
	var log := (hud.get_node("LogLabel") as Label).text
	var after := (hud.get_node("EnergyLabel") as Label).text
	var showed_card := log.find("plays Hack") >= 0 or log.find("plays Fling") >= 0 or log.find("plays Bucket Violence") >= 0 or log.find("plays Mental Deficiency") >= 0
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
