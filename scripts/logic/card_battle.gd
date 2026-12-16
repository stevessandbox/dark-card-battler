class_name CardBattle
extends RefCounted
## Staged card fight. No nodes, no movement, and no real-time simulation.
##
## Each side has its own deck. Damage is the number written on the card.
## One turn is one side: refill energy to the cap, draw up to the hand limit,
## then play any number of legal cards. The enemy hand stays out of the
## display API. draw_ids() and remove_from_draw() stay available for a later
## campaign event that runs before the fight is shown.


signal card_played(side: BattleUnit.Team, card_name: String, actor_id: int, target_id: int, damage: int, killed: bool, hits: Array, launches: Array)
signal turn_started(side: BattleUnit.Team)
signal battle_ended(result: Result)

enum Result { ONGOING, VICTORY, DEFEAT }

const ENERGY_CAP := 3
const HAND_LIMIT := 5
const COPIES_PER_CARD := 6

var units: Array[BattleUnit] = []
var result := Result.ONGOING
var acting: BattleUnit.Team = BattleUnit.Team.FRIENDLY
var seed := 0

var _rng := RandomNumberGenerator.new()
## Poison rolls only. Deck shuffling uses `_rng`, so a poison test can replay this seed.
var _effect_rng := RandomNumberGenerator.new()
var _decks: Dictionary = {}
var _energy: Dictionary = {}
var _poisoned: Dictionary = {}
var _next_instance_id := 1


static func prototype_ids(side: BattleUnit.Team) -> Array[StringName]:
	var pair: Array[StringName] = [&"hack", &"fling", &"bucket_violence"]
	if side == BattleUnit.Team.FRIENDLY:
		pair = [&"shoot", &"strike"]
	var ids: Array[StringName] = []
	for _copy in COPIES_PER_CARD:
		for card_id in pair:
			ids.append(card_id)
	return ids


func begin(content: Object, battle_seed: int, player_ids: Array[StringName] = [], enemy_ids: Array[StringName] = []) -> void:
	seed = battle_seed
	_rng.seed = battle_seed
	_effect_rng.seed = battle_seed
	_build_units(content)
	var friendly_ids := player_ids if not player_ids.is_empty() else prototype_ids(BattleUnit.Team.FRIENDLY)
	var hostile_ids := enemy_ids if not enemy_ids.is_empty() else prototype_ids(BattleUnit.Team.ENEMY)
	_decks[BattleUnit.Team.FRIENDLY] = _make_deck(content, BattleUnit.Team.FRIENDLY, friendly_ids)
	_decks[BattleUnit.Team.ENEMY] = _make_deck(content, BattleUnit.Team.ENEMY, hostile_ids)
	_energy[BattleUnit.Team.FRIENDLY] = 0
	_energy[BattleUnit.Team.ENEMY] = 0
	# Opening hands exist before the first side turn spends or draws again.
	_deck(BattleUnit.Team.FRIENDLY).draw_up_to(HAND_LIMIT, _rng)
	_deck(BattleUnit.Team.ENEMY).draw_up_to(HAND_LIMIT, _rng)
	_start_side(BattleUnit.Team.FRIENDLY)


func energy(side: BattleUnit.Team) -> int:
	return int(_energy.get(side, 0))


## The only hand the battle view may show.
func hand_size(side: BattleUnit.Team) -> int:
	return _deck(side).hand.size()


func player_hand() -> Array[CardInstance]:
	var shown: Array[CardInstance] = []
	for card in _deck(BattleUnit.Team.FRIENDLY).hand:
		shown.append(card)
	return shown


func first_hand_instance(side: BattleUnit.Team, card_id: StringName) -> int:
	for card in _deck(side).hand:
		if card.data.id == card_id:
			return card.instance_id
	return -1


func enemy_draw_ids() -> Array[StringName]:
	return _deck(BattleUnit.Team.ENEMY).draw_ids()


func remove_enemy_draw_card(card_id: StringName) -> bool:
	return _deck(BattleUnit.Team.ENEMY).remove_from_draw(card_id)


## True when this living unit was marked Poisoned by a card. The real-time poison clock is not running.
func is_poisoned(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and bool(_poisoned.get(unit_id, false))


func get_unit(unit_id: int) -> BattleUnit:
	for unit in units:
		if unit.id == unit_id:
			return unit
	return null


func living(side: BattleUnit.Team) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	for unit in units:
		if unit.alive and unit.team == side:
			found.append(unit)
	found.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.id < b.id)
	return found


func eligible_actors(card: CardInstance) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	if card == null or card.data == null:
		return found
	for unit in living(acting):
		if _can_act(unit, card.data):
			found.append(unit)
	return found


func end_turn() -> void:
	if result != Result.ONGOING:
		return
	var next := BattleUnit.Team.ENEMY if acting == BattleUnit.Team.FRIENDLY else BattleUnit.Team.FRIENDLY
	_start_side(next)


## Lowest cost, then lowest card id, then lowest copy. Actor and target use the lowest unit id.
func enemy_choice() -> Dictionary:
	if result != Result.ONGOING or acting != BattleUnit.Team.ENEMY:
		return {}
	var chosen: CardInstance = null
	for card in _deck(BattleUnit.Team.ENEMY).hand:
		if energy(BattleUnit.Team.ENEMY) < card.data.cost:
			continue
		if eligible_actors(card).is_empty():
			continue
		if chosen == null or _choice_before(card, chosen):
			chosen = card
	if chosen == null:
		return {}
	var actors := eligible_actors(chosen)
	var targets := living(BattleUnit.Team.FRIENDLY)
	if actors.is_empty() or targets.is_empty():
		return {}
	return {
		"instance_id": chosen.instance_id,
		"actor_id": actors[0].id,
		"target_id": targets[0].id,
	}


func play(instance_id: int, actor_id: int, target_id: int) -> Dictionary:
	var failed := _failure()
	if result != Result.ONGOING:
		failed["reason"] = "battle over"
		return failed
	var deck := _deck(acting)
	var card: CardInstance = null
	for held in deck.hand:
		if held.instance_id == instance_id:
			card = held
			break
	if card == null:
		failed["reason"] = "not in hand"
		return failed
	if energy(acting) < card.data.cost:
		failed["reason"] = "energy"
		return failed
	var actor := get_unit(actor_id)
	if not _can_act(actor, card.data):
		failed["reason"] = "actor"
		return failed
	var victims := _victims(card.data, target_id)
	if victims.is_empty():
		failed["reason"] = "target"
		return failed
	_energy[acting] = energy(acting) - card.data.cost
	deck.discard(deck.take_from_hand(instance_id))
	var dealt := maxi(0, card.data.damage)
	var hits: Array = []
	var launches: Array = []
	var any_killed := false
	for target in victims:
		var poisoned := _roll_poison(target, card.data)
		target.health = maxi(0, target.health - dealt)
		var killed := target.health == 0
		if killed:
			target.alive = false
			_poisoned.erase(target.id)
			poisoned = false
		any_killed = any_killed or killed
		hits.append({"target_id": target.id, "damage": dealt, "killed": killed, "poisoned": poisoned})
		if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
			launches.append(target.id)
	var reported_target := target_id
	if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
		reported_target = -1
	elif not hits.is_empty():
		reported_target = int(hits[0]["target_id"])
	var outcome := {
		"ok": true,
		"reason": "",
		"card_id": card.data.id,
		"card_name": card.data.display_name,
		"actor_id": actor.id,
		"target_id": reported_target,
		"damage": dealt,
		"killed": any_killed,
		"hits": hits,
		"launches": launches,
	}
	card_played.emit(acting, card.data.display_name, actor.id, reported_target, dealt, any_killed, hits, launches)
	_check_result()
	return outcome


func _start_side(side: BattleUnit.Team) -> void:
	acting = side
	_energy[side] = ENERGY_CAP
	_deck(side).draw_up_to(HAND_LIMIT, _rng)
	turn_started.emit(side)


func _check_result() -> void:
	if result != Result.ONGOING:
		return
	if living(BattleUnit.Team.FRIENDLY).is_empty():
		result = Result.DEFEAT
	elif living(BattleUnit.Team.ENEMY).is_empty():
		result = Result.VICTORY
	else:
		return
	battle_ended.emit(result)


func _can_act(unit: BattleUnit, data: CardData) -> bool:
	if unit == null or data == null or not unit.alive or unit.team != acting:
		return false
	if data.side != acting:
		return false
	if data.eligible_unit_ids.is_empty():
		return true
	return data.eligible_unit_ids.has(unit.data.id)


func _choice_before(card: CardInstance, other: CardInstance) -> bool:
	if card.data.cost != other.data.cost:
		return card.data.cost < other.data.cost
	var card_name := String(card.data.id)
	var other_name := String(other.data.id)
	if card_name != other_name:
		return card_name < other_name
	return card.instance_id < other.instance_id


func _victims(data: CardData, target_id: int) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	if data.pattern == CardData.Pattern.ALL_ENEMIES:
		var opposing := BattleUnit.Team.ENEMY if acting == BattleUnit.Team.FRIENDLY else BattleUnit.Team.FRIENDLY
		return living(opposing)
	var target := get_unit(target_id)
	if target != null and target.alive and target.team != acting:
		found.append(target)
	return found


## One roll per living enemy, in id order. Immune units take the damage and are not marked.
## A killing blow does not leave a poison mark. The roll itself is still taken first.
func _roll_poison(target: BattleUnit, data: CardData) -> bool:
	if data.poison_chance <= 0.0 or target.poison_immune:
		return false
	var rolled := _effect_rng.randf() < data.poison_chance
	if rolled:
		_poisoned[target.id] = true
	return rolled


func _failure() -> Dictionary:
	return {"ok": false, "reason": "", "card_id": &"", "card_name": "", "actor_id": -1, "target_id": -1, "damage": 0, "killed": false, "hits": [], "launches": []}


func _deck(side: BattleUnit.Team) -> CardDeck:
	return _decks[side] as CardDeck


func _make_deck(content: Object, side: BattleUnit.Team, card_ids: Array[StringName]) -> CardDeck:
	var deck := CardDeck.new()
	deck.side = side
	for card_id in card_ids:
		var data: CardData = content.get_card(card_id)
		if data == null or data.side != side:
			continue
		var copy := CardInstance.new()
		copy.instance_id = _next_instance_id
		_next_instance_id += 1
		copy.data = data
		deck.draw_pile.append(copy)
	deck.shuffle(_rng)
	return deck


func _build_units(content: Object) -> void:
	units.clear()
	var roster := [
		{"id": &"archer", "team": BattleUnit.Team.FRIENDLY, "ability": &"shoot", "at": Vector2(280, 280)},
		{"id": &"archer", "team": BattleUnit.Team.FRIENDLY, "ability": &"shoot", "at": Vector2(280, 490)},
		{"id": &"knight", "team": BattleUnit.Team.FRIENDLY, "ability": &"strike", "at": Vector2(400, 385)},
		{"id": &"hobgoblin", "team": BattleUnit.Team.ENEMY, "ability": &"strike", "at": Vector2(900, 280)},
		{"id": &"hobgoblin", "team": BattleUnit.Team.ENEMY, "ability": &"strike", "at": Vector2(900, 490)},
		{"id": &"scumbucket", "team": BattleUnit.Team.ENEMY, "ability": &"sludge", "at": Vector2(1040, 385)},
	]
	for index in roster.size():
		var entry: Dictionary = roster[index]
		var data: UnitData = content.get_unit(entry["id"])
		var ability: AbilityData = content.get_ability(entry["ability"])
		units.append(BattleUnit.new(index, data, ability, entry["team"], entry["at"]))
