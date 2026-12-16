class_name CardBattle
extends RefCounted
## Staged card fight. No nodes and no real-time simulation.
## A unit's position changes only when Wicked Thoughts flees a Goblin.
##
## Each side has its own deck. Damage is the number written on the card.
## One turn is one side: refill energy to the cap, draw up to the hand limit,
## then play any number of legal cards. The enemy hand stays out of the
## display API. draw_ids() and remove_from_draw() stay available for a later
## campaign event that runs before the fight is shown.


signal card_played(side: BattleUnit.Team, card_name: String, actor_id: int, target_id: int, damage: int, killed: bool, hits: Array, launches: Array)
signal turn_started(side: BattleUnit.Team)
signal poison_ticked(ticks: Array)
signal bleed_ticked(ticks: Array)
signal battle_ended(result: Result)

enum Result { ONGOING, VICTORY, DEFEAT }

const ENERGY_CAP := 3
const HAND_LIMIT := 5
const COPIES_PER_CARD := 6
## Working prototype. Each stack deals this much at the start of the victim's side turn.
const POISON_DAMAGE := 2
## Working prototype. A stack ticks this many of the victim's side turns, then expires.
const POISON_TURNS := 3
## Working prototype, from the Mental Deficiency description. Each stack deals this much.
const BLEED_DAMAGE := 3
## Working prototype. A Bleeding stack ticks this many of the victim's side turns, then expires.
const BLEED_TURNS := 3
## Mental Deficiency. The next damaging card from that unit deals this multiple of its printed damage.
const NEXT_DAMAGE_FACTOR := 1.5
## Daze. The affected unit's next damaging card misses when the effect roll falls under this.
const DAZE_MISS_CHANCE := 0.5
## Stir. Each incoming damaging card misses Scumbucket when the effect roll falls under this.
const STIR_MISS_CHANCE := 0.5
## Defensive Posture. Direct enemy card damage is multiplied by this, once, then rounded.
const DEFENSIVE_POSTURE_FACTOR := 0.9
## Player-side turns the posture lasts, counting the turn it is played.
const DEFENSIVE_POSTURE_TURNS := 5
## Bloody Hands. Card damage is multiplied by this once, after a one-shot damage buff and before posture.
const BLOODY_HANDS_FACTOR := 1.2
## Enemy-side turns the bonus lasts, counting the turn it is played.
const BLOODY_HANDS_TURNS := 2
## Wicked Thoughts. The debuffed attacker redirects one damaging card when the effect roll falls under this.
const BETRAYAL_CHANCE := 0.1
## Flames of Solace. After a damaging card lands, one extra hit when the effect roll falls under this.
const FLAMES_CHANCE := 0.2
## Damaging attacks covered by one play. A miss still spends one. A second play does not refill them.
const FLAMES_CHARGES := 2
## How far an escaping Goblin stands behind the comrade, away from the opposing side.
const WICKED_BEHIND := 56.0

var units: Array[BattleUnit] = []
var result := Result.ONGOING
var acting: BattleUnit.Team = BattleUnit.Team.FRIENDLY
var seed := 0

var _rng := RandomNumberGenerator.new()
## Poison and Hamstring rolls. Deck shuffling uses `_rng`, so a test can replay this seed.
var _effect_rng := RandomNumberGenerator.new()
var _decks: Dictionary = {}
var _energy: Dictionary = {}
## Will miss the next side turn that has not started yet.
var _hamstring_pending: Dictionary = {}
## Missing the side turn that is underway. Cleared when that turn ends.
var _hamstring_skipping: Dictionary = {}
## Unit ids whose next damaging card deals NEXT_DAMAGE_FACTOR. One use, then removed.
var _next_damage_buff: Dictionary = {}
## One pending miss chance per unit. A second application leaves the same pending effect.
var _dazed: Dictionary = {}
## Remaining player-side turns of Defensive Posture, keyed by unit id.
## A second play leaves the remaining count alone. It does not stack the reduction.
var _defensive_posture: Dictionary = {}
## Blind waiting for the unit's next side turn. A second application leaves this in place.
var _blind_pending: Dictionary = {}
## Blind for the side turn underway. Cleared when that turn ends.
var _blind_active: Dictionary = {}
## Stir waiting for the next player turn. A second play leaves this in place.
var _stir_pending: Dictionary = {}
## Stir for the player turn underway. Cleared when that player turn ends.
var _stir_active: Dictionary = {}
## Remaining enemy-side turns of Bloody Hands, keyed by unit id.
## A second play leaves the remaining count. It does not stack the bonus.
var _bloody_hands: Dictionary = {}
## Goblin waiting to flee the first damaging card that targets him. The value is the caster's unit id.
## A second play leaves the existing mark and caster.
var _wicked_pending: Dictionary = {}
## Attacker waiting to betray one damaging card. The value is the Wicked Thoughts caster.
## A second escape leaves the existing debuff.
var _betrayal: Dictionary = {}
## Remaining damaging attacks that may strike twice, keyed by unit id.
## A second play leaves the remaining count. It does not raise the chance.
var _flames: Dictionary = {}
var _next_instance_id := 1


static func prototype_ids(side: BattleUnit.Team) -> Array[StringName]:
	var pair: Array[StringName] = [&"hack", &"fling", &"bucket_violence", &"mental_deficiency", &"sand_in_the_eye", &"stir", &"bloody_hands", &"wicked_thoughts"]
	if side == BattleUnit.Team.FRIENDLY:
		pair = [&"shoot", &"strike", &"hamstring", &"daze", &"defensive_posture", &"flames_of_solace", &"prodigal_shot", &"slash"]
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


## True when this living unit has at least one card-battle Poison stack.
## The real-time poison clock is not running.
func is_poisoned(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and poison_count(unit_id) > 0


func poison_count(unit_id: int) -> int:
	return _poison_entries(get_unit(unit_id)).size()


## Remaining side turns for each Poison stack, oldest first.
func poison_durations(unit_id: int) -> Array:
	return _durations(unit_id, BattleUnit.StatusStack.Kind.POISONING)


## One independent stack. Immune and dead units refuse it. An existing stack keeps its own duration.
func apply_poison(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive or unit.poison_immune:
		return false
	return unit.add_status_stack(BattleUnit.StatusStack.Kind.POISONING, POISON_DAMAGE, float(POISON_TURNS), 1.0, 0.0)


func is_bleeding(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and bleed_count(unit_id) > 0


func bleed_count(unit_id: int) -> int:
	return _entries(get_unit(unit_id), BattleUnit.StatusStack.Kind.BLEEDING).size()


## Remaining side turns for each Bleeding stack, oldest first.
func bleed_durations(unit_id: int) -> Array:
	return _durations(unit_id, BattleUnit.StatusStack.Kind.BLEEDING)


## One independent stack. Dead units refuse it. An existing stack keeps its own duration.
func apply_bleed(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive:
		return false
	return unit.add_status_stack(BattleUnit.StatusStack.Kind.BLEEDING, BLEED_DAMAGE, float(BLEED_TURNS), 1.0, 0.0)


## True when this living Goblin's damaging cards deal 20% more.
func has_bloody_hands(unit_id: int) -> bool:
	return bloody_hands_turns(unit_id) > 0


## Enemy-side turns left, counting the current one. Zero when the unit is dead or unmarked.
func bloody_hands_turns(unit_id: int) -> int:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive or not _bloody_hands.has(unit_id):
		return 0
	return int(_bloody_hands[unit_id])


## True while this living Goblin will flee the next damaging card that targets him.
func is_skittish(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and _wicked_pending.has(unit_id)


## Unit id of the Goblin who played Wicked Thoughts for this pending escape. -1 when there is none.
func wicked_caster(unit_id: int) -> int:
	if not is_skittish(unit_id):
		return -1
	return int(_wicked_pending[unit_id])


## True while this living unit may turn on the Goblin who made him doubt.
func has_betrayal(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and _betrayal.has(unit_id)


## Unit id stored on "I don't think so!". -1 when this unit has no such debuff.
func betrayal_caster(unit_id: int) -> int:
	if not has_betrayal(unit_id):
		return -1
	return int(_betrayal[unit_id])


## True when every living Goblin is below maximum health. Dead Goblins are ignored.
func bloody_hands_ready() -> bool:
	var found := false
	for unit in units:
		if not _is_goblin(unit) or not unit.alive:
			continue
		found = true
		if unit.health >= unit.max_health:
			return false
	return found


## The hand button uses this. Bloody Hands is disabled until every living Goblin is wounded.
func can_play(card: CardInstance) -> bool:
	if card == null or card.data == null:
		return false
	if card.data.grants_bloody_hands and not bloody_hands_ready():
		return false
	return not eligible_actors(card).is_empty()


## One 20% increase. Halfway values round away from zero, as boosted_damage does.
## Printed card damage is not an input this function writes back.
static func bloody_hands_damage(amount: int) -> int:
	if amount <= 0:
		return 0
	return int(round(float(amount) * BLOODY_HANDS_FACTOR))


## True when this living Solace unit may strike twice on a damaging attack.
func has_flames(unit_id: int) -> bool:
	return flames_charges(unit_id) > 0


## Damaging attacks still covered. Zero when the unit is dead or unmarked.
func flames_charges(unit_id: int) -> int:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive or not _flames.has(unit_id):
		return 0
	return int(_flames[unit_id])


## True when this living unit's next damaging card is increased by half.
func has_damage_buff(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and _next_damage_buff.has(unit_id)


## Printed card damage, or that damage plus half. Halfway values round away from zero.
static func boosted_damage(base: int) -> int:
	if base <= 0:
		return 0
	return int(round(float(base) * NEXT_DAMAGE_FACTOR))


## True from the moment Stir is played until the defended player turn ends.
func is_stirring(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive:
		return false
	return _stir_pending.has(unit_id) or _stir_active.has(unit_id)


## True only during the player turn Stir is defending.
func stir_is_active(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive:
		return false
	return _stir_active.has(unit_id)


## True when this living unit is waiting to be blinded, or is blinded for the turn underway.
func is_blinded(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive:
		return false
	return _blind_pending.has(unit_id) or _blind_active.has(unit_id)


## True when this living unit's next damaging card may miss.
func is_dazed(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	return unit != null and unit.alive and _dazed.has(unit_id)


## True when this living Solace unit takes less damage from enemy attack cards.
func has_defensive_posture(unit_id: int) -> bool:
	return defensive_posture_turns(unit_id) > 0


## Player-side turns left, counting the current one. Zero when the unit is dead or unmarked.
func defensive_posture_turns(unit_id: int) -> int:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive or not _defensive_posture.has(unit_id):
		return 0
	return int(_defensive_posture[unit_id])


## One reduction of direct card damage. Halfway values round away from zero, as boosted_damage does.
## Printed card damage is not an input this function writes back.
static func reduced_damage(amount: int) -> int:
	if amount <= 0:
		return 0
	return int(round(float(amount) * DEFENSIVE_POSTURE_FACTOR))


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


func is_hamstrung(unit_id: int) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or not unit.alive:
		return false
	return _hamstring_pending.has(unit_id) or _hamstring_skipping.has(unit_id)


## Units that cannot act on the side turn underway.
func skipping_ids() -> Array:
	var ids: Array = []
	for unit_id in _hamstring_skipping.keys():
		ids.append(int(unit_id))
	ids.sort()
	return ids


func end_turn() -> void:
	if result != Result.ONGOING:
		return
	for unit_id in _hamstring_skipping.keys():
		_hamstring_pending.erase(unit_id)
	_hamstring_skipping.clear()
	_blind_active.clear()
	_stir_active.clear()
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
		if not can_play(card):
			continue
		if chosen == null or _choice_before(card, chosen):
			chosen = card
	if chosen == null:
		return {}
	var actors := eligible_actors(chosen)
	if actors.is_empty():
		return {}
	if chosen.data.pattern == CardData.Pattern.SELF or chosen.data.pattern == CardData.Pattern.ALL_ALLIES:
		return {
			"instance_id": chosen.instance_id,
			"actor_id": actors[0].id,
			"target_id": actors[0].id,
		}
	if chosen.data.pattern == CardData.Pattern.ALLY:
		var ally := _lowest_goblin(actors[0].team)
		if ally == null:
			return {}
		return {
			"instance_id": chosen.instance_id,
			"actor_id": actors[0].id,
			"target_id": ally.id,
		}
	var targets := living(BattleUnit.Team.FRIENDLY)
	if targets.is_empty():
		return {}
	return {
		"instance_id": chosen.instance_id,
		"actor_id": actors[0].id,
		"target_id": targets[0].id,
	}


func play(instance_id: int, actor_id: int, target_id: int, second_id: int = -1) -> Dictionary:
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
	if card.data.grants_bloody_hands and not bloody_hands_ready():
		failed["reason"] = "wounded"
		return failed
	var actor := get_unit(actor_id)
	if not _can_act(actor, card.data):
		failed["reason"] = "actor"
		return failed
	var victims: Array[BattleUnit] = _pair_victims(card.data, target_id, second_id) if card.data.pattern == CardData.Pattern.PAIR else _victims(card.data, actor, target_id)
	if victims.is_empty():
		failed["reason"] = "target"
		return failed
	_energy[acting] = energy(acting) - card.data.cost
	deck.discard(deck.take_from_hand(instance_id))
	var base := maxi(0, card.data.damage)
	# One roll for the whole card. A miss, a dead caster, or a non-damaging card does not redirect.
	var redirected := false
	if base > 0 and _betrayal.has(actor.id):
		var caster_id := int(_betrayal[actor.id])
		_betrayal.erase(actor.id)
		var caster := get_unit(caster_id)
		if _effect_rng.randf() < BETRAYAL_CHANCE and caster != null and caster.alive:
			var turned: Array[BattleUnit] = []
			turned.append(caster)
			victims = turned
			redirected = true
	# A redirected card does not flee again, so one play cannot chain escapes.
	var escapes := {}
	if base > 0 and not redirected:
		escapes = _trigger_wicked_escapes(actor, victims)
	# Blind is certain and does not roll. It leaves Daze and a damage buff untouched.
	var blind_block := base > 0 and _blind_active.has(actor.id)
	# Daze is rolled and spent before a damage buff. A miss skips the buff and every on-hit effect.
	var missed := false
	if blind_block:
		missed = true
	elif base > 0 and is_dazed(actor.id):
		missed = _effect_rng.randf() < DAZE_MISS_CHANCE
		_clear_daze(actor.id)
	if missed:
		# A blinded or dazed attack was still attempted. It spends a charge and does not roll.
		if base > 0:
			_spend_flames(actor.id)
		var missed_hits: Array = []
		for target in victims:
			var missed_hit := {"target_id": target.id, "damage": 0, "killed": false, "poisoned": false, "hamstrung": false, "self_bleed": false, "buff_spent": false, "missed": true, "dazed": false, "blind_miss": blind_block, "redirected": redirected}
			if escapes.has(target.id):
				_write_escape(missed_hit, escapes[target.id])
			missed_hits.append(missed_hit)
		var missed_target := target_id
		if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
			missed_target = -1
		elif not missed_hits.is_empty():
			missed_target = int(missed_hits[0]["target_id"])
		var missed_outcome := {
			"ok": true,
			"reason": "",
			"card_id": card.data.id,
			"card_name": card.data.display_name,
			"actor_id": actor.id,
			"target_id": missed_target,
			"damage": 0,
			"killed": false,
			"hits": missed_hits,
			"launches": [],
		}
		card_played.emit(acting, card.data.display_name, actor.id, missed_target, 0, false, missed_hits, [])
		_check_result()
		return missed_outcome
	var spent_buff := base > 0 and has_damage_buff(actor.id)
	# Printed damage, then a guaranteed critical, then the one-shot buff, then Bloody Hands. Posture is per target.
	var dealt := base
	var critical := base > 0 and card.data.guaranteed_critical
	if critical:
		dealt = boosted_damage(dealt)
	if spent_buff:
		dealt = boosted_damage(dealt)
	if has_bloody_hands(actor.id):
		dealt = bloody_hands_damage(dealt)
	var hits: Array = []
	var launches: Array = []
	var any_killed := false
	var connected := false
	for target in victims:
		if escapes.has(target.id):
			var fled := {"target_id": target.id, "damage": 0, "killed": false, "poisoned": false, "hamstrung": false, "self_bleed": false, "buff_spent": false, "missed": true, "dazed": false, "stir_miss": false, "redirected": false}
			_write_escape(fled, escapes[target.id])
			hits.append(fled)
			if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
				launches.append(target.id)
			continue
		# One roll for this card against this defender. Blind and Daze already returned above.
		var stir_miss := dealt > 0 and _stir_active.has(target.id) and _effect_rng.randf() < STIR_MISS_CHANCE
		if stir_miss:
			hits.append({"target_id": target.id, "damage": 0, "killed": false, "poisoned": false, "hamstrung": false, "self_bleed": false, "buff_spent": false, "missed": true, "dazed": false, "stir_miss": true})
			if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
				launches.append(target.id)
			continue
		var blow := _apply_strike(target, dealt, spent_buff, card.data, redirected, critical)
		any_killed = any_killed or bool(blow["killed"])
		if int(blow["damage"]) > 0 or dealt == 0:
			connected = true
		hits.append(blow)
		if card.data.pattern == CardData.Pattern.ALL_ENEMIES:
			launches.append(target.id)
	# One roll for the card, after the first pass. A miss or a dead target does not roll.
	# The extra pass uses the same dealt value and cannot roll or spend a charge again.
	if base > 0 and has_flames(actor.id):
		_spend_flames(actor.id)
		var survivors: Array[BattleUnit] = []
		for landed in hits:
			if bool(landed.get("missed", false)):
				continue
			var struck := get_unit(int(landed["target_id"]))
			if struck != null and struck.alive:
				survivors.append(struck)
		if not survivors.is_empty() and _effect_rng.randf() < FLAMES_CHANCE:
			for living_target in survivors:
				var extra := _apply_strike(living_target, dealt, spent_buff, card.data, redirected, critical)
				extra["flames"] = true
				any_killed = any_killed or bool(extra["killed"])
				hits.append(extra)
	if spent_buff and connected and dealt > 0:
		_clear_damage_buff(actor.id)
	if actor.alive and card.data.bleed_self:
		apply_bleed(actor.id)
		if not hits.is_empty():
			hits[0]["self_bleed"] = true
	if actor.alive and card.data.next_damage_boost:
		_next_damage_buff[actor.id] = true
	if card.data.grants_stir:
		for target in victims:
			if not target.alive:
				continue
			var kept := _stir_pending.has(target.id) or _stir_active.has(target.id)
			if not kept:
				_stir_pending[target.id] = true
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["stirred"] = true
					hit["stir_kept"] = kept
	if card.data.applies_blind:
		for target in victims:
			if not target.alive:
				continue
			var kept := _blind_pending.has(target.id) or _blind_active.has(target.id)
			if not kept:
				_blind_pending[target.id] = true
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["blinded"] = true
					hit["blind_kept"] = kept
	if card.data.applies_daze:
		for target in victims:
			if target.alive:
				_dazed[target.id] = true
				for hit in hits:
					if int(hit["target_id"]) == target.id:
						hit["dazed"] = true
	if card.data.grants_wicked_thoughts:
		for target in victims:
			if not target.alive or not _is_goblin(target):
				continue
			var kept := _wicked_pending.has(target.id)
			if not kept:
				_wicked_pending[target.id] = actor.id
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["wicked"] = true
					hit["wicked_kept"] = kept
	if card.data.grants_bloody_hands:
		for target in victims:
			if not target.alive or not _is_goblin(target):
				continue
			var kept := _bloody_hands.has(target.id)
			if not kept:
				_bloody_hands[target.id] = BLOODY_HANDS_TURNS
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["bloody"] = true
					hit["bloody_kept"] = kept
	if card.data.grants_flames:
		for target in victims:
			if not target.alive or _is_goblin(target):
				continue
			var kept := _flames.has(target.id)
			if not kept:
				_flames[target.id] = FLAMES_CHARGES
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["flames_grant"] = true
					hit["flames_kept"] = kept
	if card.data.grants_defensive_posture:
		for target in victims:
			if not target.alive:
				continue
			var kept := _defensive_posture.has(target.id)
			if not kept:
				_defensive_posture[target.id] = DEFENSIVE_POSTURE_TURNS
			for hit in hits:
				if int(hit["target_id"]) == target.id:
					hit["posture"] = true
					hit["posture_kept"] = kept
	var reported_target := target_id
	if card.data.pattern == CardData.Pattern.ALL_ENEMIES or card.data.pattern == CardData.Pattern.ALL_ALLIES or redirected:
		reported_target = -1
	elif not hits.is_empty():
		reported_target = int(hits[0]["target_id"])
	var reported_damage := int(hits[0]["damage"]) if not hits.is_empty() else dealt
	var outcome := {
		"ok": true,
		"reason": "",
		"card_id": card.data.id,
		"card_name": card.data.display_name,
		"actor_id": actor.id,
		"target_id": reported_target,
		"damage": reported_damage,
		"killed": any_killed,
		"hits": hits,
		"launches": launches,
	}
	card_played.emit(acting, card.data.display_name, actor.id, reported_target, reported_damage, any_killed, hits, launches)
	_check_result()
	return outcome


func _start_side(side: BattleUnit.Team) -> void:
	acting = side
	_energy[side] = ENERGY_CAP
	_deck(side).draw_up_to(HAND_LIMIT, _rng)
	var ailments := _tick_ailments(side)
	_decay_defensive_posture(side)
	_decay_bloody_hands(side)
	_arm_blind(side)
	_arm_stir(side)
	_hamstring_skipping.clear()
	for unit in living(side):
		if _hamstring_pending.has(unit.id):
			_hamstring_skipping[unit.id] = true
	turn_started.emit(side)
	var poison_ticks: Array = ailments["poison"]
	var bleed_ticks: Array = ailments["bleed"]
	if not poison_ticks.is_empty():
		poison_ticked.emit(poison_ticks)
	if not bleed_ticks.is_empty():
		bleed_ticked.emit(bleed_ticks)
	_check_result()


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
	if _hamstring_skipping.has(unit.id):
		return false
	if data.grants_bloody_hands and not bloody_hands_ready():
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


## One or two distinct living enemies. A repeated, dead, or friendly id rejects the whole play.
func _pair_victims(data: CardData, first_id: int, second_id: int) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	var ids: Array[int] = []
	if first_id >= 0:
		ids.append(first_id)
	if second_id >= 0:
		if second_id == first_id:
			return found
		ids.append(second_id)
	for id in ids:
		var target := get_unit(id)
		if target == null or not target.alive or target.team == acting or not _role_allows(data, target):
			return []
		found.append(target)
	return found


func _victims(data: CardData, actor: BattleUnit, target_id: int) -> Array[BattleUnit]:
	var found: Array[BattleUnit] = []
	if data.pattern == CardData.Pattern.SELF:
		if actor != null and actor.alive:
			found.append(actor)
		return found
	if data.pattern == CardData.Pattern.ALL_ALLIES:
		return living(acting)
	if data.pattern == CardData.Pattern.ALLY:
		var ally := get_unit(target_id)
		if ally == null or not ally.alive or ally.team != acting:
			return found
		if data.grants_flames:
			if not _is_goblin(ally):
				found.append(ally)
			return found
		if _is_goblin(ally):
			found.append(ally)
		return found
	if data.pattern == CardData.Pattern.ALL_ENEMIES:
		var opposing := BattleUnit.Team.ENEMY if acting == BattleUnit.Team.FRIENDLY else BattleUnit.Team.FRIENDLY
		return living(opposing)
	var target := get_unit(target_id)
	if target != null and target.alive and target.team != acting and _role_allows(data, target):
		found.append(target)
	return found


func _role_allows(data: CardData, target: BattleUnit) -> bool:
	if not data.melee_only:
		return true
	if target.data == null:
		return false
	return target.data.combat_role != &"ranged"


## One roll per living enemy, in id order. Immune units take the damage and are not marked.
## A killing blow does not leave a poison stack. The roll itself is still taken first.
func _roll_poison(target: BattleUnit, data: CardData) -> bool:
	if data.poison_chance <= 0.0 or target.poison_immune:
		return false
	var rolled := _effect_rng.randf() < data.poison_chance
	if rolled:
		apply_poison(target.id)
	return rolled


## One roll per hit. A killing blow does not leave the stack. Chance 0 never rolls.
func _roll_bleed(target: BattleUnit, data: CardData) -> bool:
	if data.bleed_chance <= 0.0:
		return false
	var rolled := _effect_rng.randf() < data.bleed_chance
	if rolled:
		apply_bleed(target.id)
	return rolled


## Printed damage, buffs, and posture are already in dealt. This pass rolls on-hit effects once.
func _apply_strike(target: BattleUnit, dealt: int, spent_buff: bool, data: CardData, redirected: bool, critical: bool = false) -> Dictionary:
	var poisoned := _roll_poison(target, data)
	var bled := _roll_bleed(target, data)
	var hamstrung := _roll_hamstring(target, data)
	var taken := dealt
	if dealt > 0 and has_defensive_posture(target.id):
		taken = reduced_damage(dealt)
	target.health = maxi(0, target.health - taken)
	var killed := target.health == 0
	if killed:
		target.alive = false
		_strip_turn_stacks(target)
		_clear_hamstring(target.id)
		_clear_damage_buff(target.id)
		_clear_daze(target.id)
		_clear_defensive_posture(target.id)
		_clear_blind(target.id)
		_clear_stir(target.id)
		_clear_bloody_hands(target.id)
		_clear_wicked(target.id)
		_clear_flames(target.id)
		poisoned = false
		bled = false
		hamstrung = false
	return {
		"target_id": target.id,
		"damage": taken,
		"killed": killed,
		"poisoned": poisoned,
		"bled": bled,
		"hamstrung": hamstrung,
		"self_bleed": false,
		"buff_spent": spent_buff and dealt > 0,
		"missed": false,
		"dazed": false,
		"stir_miss": false,
		"redirected": redirected,
		"flames": false,
		"critical": critical,
	}


## Start of this side's turn. Poison and Bleeding each deal their own total once.
## A stack applied on the other side's turn waits until this call. Dead units are cleared and not damaged.
func _tick_ailments(side: BattleUnit.Team) -> Dictionary:
	var poison_ticks: Array = []
	var bleed_ticks: Array = []
	for unit in units:
		if unit.team != side or unit.alive:
			continue
		_strip_turn_stacks(unit)
		_clear_damage_buff(unit.id)
		_clear_daze(unit.id)
		_clear_defensive_posture(unit.id)
		_clear_blind(unit.id)
		_clear_stir(unit.id)
		_clear_bloody_hands(unit.id)
		_clear_wicked(unit.id)
		_clear_flames(unit.id)
	for unit in living(side):
		var poison_stacks := _entries(unit, BattleUnit.StatusStack.Kind.POISONING)
		var bleed_stacks := _entries(unit, BattleUnit.StatusStack.Kind.BLEEDING)
		var poison_dealt := _stack_damage(poison_stacks)
		var bleed_dealt := _stack_damage(bleed_stacks)
		if poison_dealt == 0 and bleed_dealt == 0:
			continue
		unit.health = maxi(0, unit.health - poison_dealt - bleed_dealt)
		var killed := unit.health == 0
		if killed:
			unit.alive = false
			_strip_turn_stacks(unit)
			_clear_hamstring(unit.id)
		else:
			if poison_dealt > 0:
				_decay_kind(unit, BattleUnit.StatusStack.Kind.POISONING)
			if bleed_dealt > 0:
				_decay_kind(unit, BattleUnit.StatusStack.Kind.BLEEDING)
		if killed:
			_clear_damage_buff(unit.id)
			_clear_daze(unit.id)
			_clear_defensive_posture(unit.id)
			_clear_blind(unit.id)
			_clear_stir(unit.id)
			_clear_bloody_hands(unit.id)
			_clear_wicked(unit.id)
			_clear_flames(unit.id)
		if poison_dealt > 0:
			poison_ticks.append({"unit_id": unit.id, "damage": poison_dealt, "killed": killed, "stacks": poison_count(unit.id)})
		if bleed_dealt > 0:
			bleed_ticks.append({"unit_id": unit.id, "damage": bleed_dealt, "killed": killed, "stacks": bleed_count(unit.id)})
	return {"poison": poison_ticks, "bleed": bleed_ticks}


func _stack_damage(stacks: Array) -> int:
	var dealt := 0
	for entry in stacks:
		var stack := entry as BattleUnit.StatusStack
		if stack != null:
			dealt += stack.damage
	return dealt


func _decay_kind(unit: BattleUnit, kind: int) -> void:
	var index := unit.status_stacks.size() - 1
	while index >= 0:
		var stack := unit.status_stacks[index] as BattleUnit.StatusStack
		if stack != null and stack.kind == kind:
			stack.remaining -= 1.0
			if stack.remaining <= 0.0:
				unit.status_stacks.remove_at(index)
		index -= 1


func _poison_entries(unit: BattleUnit) -> Array:
	return _entries(unit, BattleUnit.StatusStack.Kind.POISONING)


func _durations(unit_id: int, kind: int) -> Array:
	var turns: Array = []
	for stack in _entries(get_unit(unit_id), kind):
		turns.append(int(stack.remaining))
	return turns


func _entries(unit: BattleUnit, kind: int) -> Array:
	var found: Array = []
	if unit == null:
		return found
	for entry in unit.status_stacks:
		var stack := entry as BattleUnit.StatusStack
		if stack != null and stack.kind == kind:
			found.append(stack)
	return found


func _strip_turn_stacks(unit: BattleUnit) -> void:
	_strip_kind(unit, BattleUnit.StatusStack.Kind.POISONING)
	_strip_kind(unit, BattleUnit.StatusStack.Kind.BLEEDING)


func _strip_kind(unit: BattleUnit, kind: int) -> void:
	if unit == null:
		return
	var index := unit.status_stacks.size() - 1
	while index >= 0:
		var stack := unit.status_stacks[index] as BattleUnit.StatusStack
		if stack != null and stack.kind == kind:
			unit.status_stacks.remove_at(index)
		index -= 1


## A successful roll marks the next side turn. A mark that is already waiting is left as it is.
func _roll_hamstring(target: BattleUnit, data: CardData) -> bool:
	if data.hamstring_chance <= 0.0:
		return _hamstring_pending.has(target.id)
	var rolled := _effect_rng.randf() < data.hamstring_chance
	if rolled and not _hamstring_pending.has(target.id):
		_hamstring_pending[target.id] = true
	return rolled or _hamstring_pending.has(target.id)


func _clear_damage_buff(unit_id: int) -> void:
	_next_damage_buff.erase(unit_id)


func _clear_daze(unit_id: int) -> void:
	_dazed.erase(unit_id)


func _arm_stir(side: BattleUnit.Team) -> void:
	if side != BattleUnit.Team.FRIENDLY:
		return
	var ready: Array = []
	for unit_id in _stir_pending.keys():
		var unit := get_unit(int(unit_id))
		if unit != null and unit.alive:
			ready.append(int(unit_id))
	for unit_id in ready:
		_stir_pending.erase(unit_id)
		_stir_active[unit_id] = true


func _clear_stir(unit_id: int) -> void:
	_stir_pending.erase(unit_id)
	_stir_active.erase(unit_id)


func _arm_blind(side: BattleUnit.Team) -> void:
	var ready: Array = []
	for unit_id in _blind_pending.keys():
		var unit := get_unit(int(unit_id))
		if unit != null and unit.alive and unit.team == side:
			ready.append(int(unit_id))
	for unit_id in ready:
		_blind_pending.erase(unit_id)
		_blind_active[unit_id] = true


func _clear_blind(unit_id: int) -> void:
	_blind_pending.erase(unit_id)
	_blind_active.erase(unit_id)


## Spend one player-side turn. The turn the card is played has already started, so it is not spent here.
func _decay_defensive_posture(side: BattleUnit.Team) -> void:
	if side != BattleUnit.Team.FRIENDLY:
		return
	for unit_id in _defensive_posture.keys():
		var unit := get_unit(int(unit_id))
		if unit == null or not unit.alive:
			_defensive_posture.erase(unit_id)
			continue
		var left := int(_defensive_posture[unit_id]) - 1
		if left <= 0:
			_defensive_posture.erase(unit_id)
		else:
			_defensive_posture[unit_id] = left


func _clear_defensive_posture(unit_id: int) -> void:
	_defensive_posture.erase(unit_id)


## Spend one enemy-side turn. The turn the card is played has already started, so it is not spent here.
func _decay_bloody_hands(side: BattleUnit.Team) -> void:
	if side != BattleUnit.Team.ENEMY:
		return
	for unit_id in _bloody_hands.keys():
		var unit := get_unit(int(unit_id))
		if unit == null or not unit.alive:
			_bloody_hands.erase(unit_id)
			continue
		var left := int(_bloody_hands[unit_id]) - 1
		if left <= 0:
			_bloody_hands.erase(unit_id)
		else:
			_bloody_hands[unit_id] = left


func _clear_bloody_hands(unit_id: int) -> void:
	_bloody_hands.erase(unit_id)


func _lowest_goblin(side: BattleUnit.Team) -> BattleUnit:
	var best: BattleUnit = null
	for unit in living(side):
		if _is_goblin(unit) and (best == null or unit.id < best.id):
			best = unit
	return best


## Flee every skittish Goblin this card actually targets. One card, one escape each.
func _trigger_wicked_escapes(actor: BattleUnit, victims: Array[BattleUnit]) -> Dictionary:
	var escapes := {}
	for target in victims:
		if _wicked_pending.has(target.id):
			escapes[target.id] = _trigger_wicked(actor, target)
	return escapes


func _trigger_wicked(actor: BattleUnit, target: BattleUnit) -> Dictionary:
	var caster_id := int(_wicked_pending[target.id])
	_wicked_pending.erase(target.id)
	var origin := target.position
	var destination := origin
	var comrade := _escape_comrade(target)
	var moved := false
	if comrade != null:
		destination = _behind_comrade(comrade)
		var step := destination - origin
		if step.length_squared() > 1.0:
			target.facing = step.normalized()
		target.position = destination
		moved = true
	if actor != null and actor.alive and not _betrayal.has(actor.id):
		_betrayal[actor.id] = caster_id
	return {"moved": moved, "from": origin, "to": destination, "comrade_id": comrade.id if comrade != null else -1, "caster_id": caster_id}


func _write_escape(hit: Dictionary, escape: Dictionary) -> void:
	hit["wicked_miss"] = true
	hit["escape_moved"] = bool(escape["moved"])
	hit["escape_from"] = escape["from"]
	hit["escape_to"] = escape["to"]
	hit["comrade_id"] = int(escape["comrade_id"])


## Closest living friendly Goblin strictly above half health. Ties use the lower unit id.
func _escape_comrade(unit: BattleUnit) -> BattleUnit:
	var best: BattleUnit = null
	var best_distance := 0.0
	for other in units:
		if other.id == unit.id or not other.alive or other.team != unit.team or not _is_goblin(other):
			continue
		if float(other.health) <= float(other.max_health) * 0.5:
			continue
		var gap := unit.position.distance_to(other.position)
		if best == null or gap < best_distance or (is_equal_approx(gap, best_distance) and other.id < best.id):
			best = other
			best_distance = gap
	return best


func _behind_comrade(comrade: BattleUnit) -> Vector2:
	var opposing := BattleUnit.Team.FRIENDLY if comrade.team == BattleUnit.Team.ENEMY else BattleUnit.Team.FRIENDLY
	var anchor := comrade.position.x
	var count := 0
	var sum := 0.0
	for foe in living(opposing):
		sum += foe.position.x
		count += 1
	if count > 0:
		anchor = sum / float(count)
	var step := WICKED_BEHIND if comrade.position.x >= anchor else -WICKED_BEHIND
	return comrade.position + Vector2(step, 0.0)


func _clear_wicked(unit_id: int) -> void:
	_wicked_pending.erase(unit_id)
	_betrayal.erase(unit_id)


func _clear_flames(unit_id: int) -> void:
	_flames.erase(unit_id)


func _spend_flames(unit_id: int) -> void:
	if not _flames.has(unit_id):
		return
	var left := int(_flames[unit_id]) - 1
	if left <= 0:
		_flames.erase(unit_id)
	else:
		_flames[unit_id] = left


func _is_goblin(unit: BattleUnit) -> bool:
	return unit != null and unit.data != null and unit.data.family_id == &"goblin_infantry"


func _clear_hamstring(unit_id: int) -> void:
	_hamstring_pending.erase(unit_id)
	_hamstring_skipping.erase(unit_id)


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
