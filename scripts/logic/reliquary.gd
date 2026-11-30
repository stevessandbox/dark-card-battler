class_name Reliquary
extends RefCounted
## The Black Reliquary. Pure logic: no nodes, no scenes, no colors or icons.
##
## A spin spends Provisions and rolls one symbol id per reel from the machine's
## strip, using the session RNG. Matching ids decide recruit counts; each
## showing of a symbol adds its own Provisions reward. The cost and the grants
## are applied together, and only when every soldier fits under the population
## cap. A result that does not fit is not charged and grants nothing, but the
## roll is kept (the RNG has already moved) so the same result cannot be rolled
## again for free by restoring the seed.
##
## `content` is anything with get_reel_symbol(id), normally the GameData autoload.

const OUTCOME_THREE := &"three_of_a_kind"
const OUTCOME_PAIR := &"pair"
const OUTCOME_MIXED := &"mixed"


## Whether a spin can be started. Does not roll and does not look at the cap:
## the cap depends on the result, which does not exist until the reels stop.
static func check(session: GameSession, machine: ReliquaryData, content: Object) -> ReliquarySpin.Result:
	if session == null or not _valid_machine(machine, content):
		return ReliquarySpin.Result.INVALID
	if session.provisions < machine.spin_cost:
		return ReliquarySpin.Result.NOT_ENOUGH_PROVISIONS
	return ReliquarySpin.Result.OK


## Rolls, prices and grants. On any failure other than a too-large result, the
## session and its RNG are unchanged. A too-large result leaves the RNG advanced
## and the session otherwise unchanged, and still carries the symbol ids.
static func spin(session: GameSession, machine: ReliquaryData, content: Object) -> ReliquarySpin:
	var spin := ReliquarySpin.new()
	var gate := check(session, machine, content)
	if gate != ReliquarySpin.Result.OK:
		spin.result = gate
		return spin
	spin.symbol_ids = roll(session.rng, machine)
	_fill_rewards(spin, machine, content)
	_commit(session, machine, spin)
	return spin


## One symbol id per reel, drawn independently from the shared strip.
static func roll(rng: RandomNumberGenerator, machine: ReliquaryData) -> Array[StringName]:
	var symbols: Array[StringName] = []
	var last := machine.symbol_ids.size() - 1
	for _reel in machine.reel_count:
		symbols.append(machine.symbol_ids[rng.randi_range(0, last)])
	return symbols


## Rewards for a known set of symbol ids. Does not read or change a session.
static func resolve(symbol_ids: Array[StringName], machine: ReliquaryData, content: Object) -> ReliquarySpin:
	var spin := ReliquarySpin.new()
	spin.symbol_ids = symbol_ids.duplicate()
	_fill_rewards(spin, machine, content)
	return spin


static func _fill_rewards(spin: ReliquarySpin, machine: ReliquaryData, content: Object) -> void:
	spin.unit_grants = {}
	spin.provisions_gained = 0
	spin.outcome_id = &""
	if machine == null or content == null or spin.symbol_ids.is_empty():
		spin.result = ReliquarySpin.Result.INVALID
		return

	var counts := {}
	var order: Array[StringName] = []
	for symbol_id in spin.symbol_ids:
		if not counts.has(symbol_id):
			counts[symbol_id] = 0
			order.append(symbol_id)
		counts[symbol_id] += 1

	var largest := 0
	for symbol_id in order:
		var symbol: ReelSymbolData = content.get_reel_symbol(symbol_id)
		if symbol == null:
			spin.result = ReliquarySpin.Result.INVALID
			spin.unit_grants = {}
			spin.provisions_gained = 0
			spin.outcome_id = &""
			return
		var count: int = counts[symbol_id]
		largest = maxi(largest, count)
		if symbol.unit_id != &"":
			var quantity := _quantity_for(machine, count)
			spin.unit_grants[symbol.unit_id] = int(spin.unit_grants.get(symbol.unit_id, 0)) + quantity
		if symbol.provisions > 0:
			spin.provisions_gained += symbol.provisions * count

	if largest >= 3:
		spin.outcome_id = OUTCOME_THREE
	elif largest == 2:
		spin.outcome_id = OUTCOME_PAIR
	else:
		spin.outcome_id = OUTCOME_MIXED
	spin.result = ReliquarySpin.Result.OK


static func _commit(session: GameSession, machine: ReliquaryData, spin: ReliquarySpin) -> void:
	if spin.result != ReliquarySpin.Result.OK:
		return
	if session.provisions < machine.spin_cost:
		spin.result = ReliquarySpin.Result.NOT_ENOUGH_PROVISIONS
		return
	for unit_id in spin.unit_grants:
		var quantity: int = spin.unit_grants[unit_id]
		if not session.army.is_available(unit_id) or quantity > session.army.room_for(unit_id):
			spin.result = ReliquarySpin.Result.WOULD_EXCEED_CAP
			return
	session.provisions -= machine.spin_cost
	session.provisions += spin.provisions_gained
	for unit_id in spin.unit_grants:
		session.army.change_owned(unit_id, int(spin.unit_grants[unit_id]))


static func _quantity_for(machine: ReliquaryData, count: int) -> int:
	if count >= 3:
		return machine.three_quantity
	if count == 2:
		return machine.pair_quantity
	return machine.single_quantity


static func _valid_machine(machine: ReliquaryData, content: Object) -> bool:
	if machine == null or content == null:
		return false
	if machine.reel_count < 1 or machine.symbol_ids.is_empty() or machine.spin_cost < 0:
		return false
	if machine.three_quantity < 1 or machine.pair_quantity < 1 or machine.single_quantity < 1:
		return false
	for symbol_id in machine.symbol_ids:
		var symbol: ReelSymbolData = content.get_reel_symbol(symbol_id)
		if not _valid_symbol(symbol):
			return false
	return true


static func _valid_symbol(symbol: ReelSymbolData) -> bool:
	if symbol == null or symbol.provisions < 0:
		return false
	if symbol.unit_id == &"":
		return symbol.provisions > 0
	return ArmyState.new().is_available(symbol.unit_id)
