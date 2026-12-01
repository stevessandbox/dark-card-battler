class_name GameSession
extends RefCounted
## Pure-logic state for a single playthrough.
##
## Must not reference nodes, scenes or UI so it stays testable and independent
## of presentation. Future run state (party, provisions, stage, ...) belongs here or
## in logic classes owned by it.

## Placeholder starting army (matches the original first battle).
const STARTING_FOOTMEN := 3
const STARTING_GOBLINS := 5
## Placeholder starting Provisions.
const STARTING_PROVISIONS := 60
## Provisions earned for winning an encounter, by node type. Camps pay nothing.
const BATTLE_REWARD := 15
const BOSS_REWARD := 30

enum TradeResult { OK, INVALID_OFFER, UNKNOWN_UNIT, NOT_ENOUGH_PROVISIONS, WOULD_EXCEED_CAP }

var run_seed: int
var rng := RandomNumberGenerator.new()
## The player's army: owned populations and deployment choices. It lives as long
## as the session, so it persists across battles and battle restarts.
var army := ArmyState.new()
## Progress through the current region's encounter map. Starts empty; GameManager
## enters the first region when a new game begins.
var campaign := CampaignState.new()
## Provisions to trade with vendors. Never negative.
var provisions: int = STARTING_PROVISIONS
## Highest battle token already written into this army. A repeat, or any older
## battle, changes nothing. Tokens increase as battles are created.
var _committed_population_token := -1


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	rng.seed = run_seed
	army.set_owned(&"footman", STARTING_FOOTMEN)
	army.set_owned(&"goblin_grunt", STARTING_GOBLINS)
	army.deploy(&"footman")


## Says whether a vendor trade can be made right now, changing nothing.
## A bundle that would push the population past the cap is rejected outright
## (never trimmed), so the player can never pay for soldiers who do not arrive.
func check_trade(offer: VendorOffer) -> TradeResult:
	if offer == null or offer.quantity < 1 or offer.cost < 0:
		return TradeResult.INVALID_OFFER
	if not army.is_available(offer.unit_id):
		return TradeResult.UNKNOWN_UNIT
	if provisions < offer.cost:
		return TradeResult.NOT_ENOUGH_PROVISIONS
	if offer.quantity > army.room_for(offer.unit_id):
		return TradeResult.WOULD_EXCEED_CAP
	return TradeResult.OK


## Trades Provisions for a bundle of soldiers: everything is validated first, then
## Provisions and population change together. On any failure neither changes.
## Deployment is never touched, so new soldiers wait in reserve unless their type
## is already deployed (in which case the whole larger population fights).
func trade(offer: VendorOffer) -> TradeResult:
	var result := check_trade(offer)
	if result != TradeResult.OK:
		return result
	provisions -= offer.cost
	army.change_owned(offer.unit_id, offer.quantity)
	return TradeResult.OK


## What winning an encounter of this node's type pays: 15 for a battle, 30 for a
## boss, nothing for a camp or anything else.
func reward_for(map_node: MapNodeData) -> int:
	if map_node == null:
		return 0
	match map_node.type:
		MapNodeData.Type.BATTLE:
			return BATTLE_REWARD
		MapNodeData.Type.BOSS:
			return BOSS_REWARD
		_:
			return 0


## The ONE place an encounter is finished and paid. It marks the current node
## resolved and, only if that really happened just now, adds the node's reward to
## the Provisions. Returns the amount paid (0 for camps, for a node that was
## already resolved, or when there is no current node). Because a node can only
## move from unresolved to resolved once, a reward can never be granted twice, no
## matter how often this is called or how the encounter is retried or revisited.
## Defeat never calls this, so a lost battle pays nothing.
## Writes one finished battle's friendly survivors into the army. Types that
## never entered are left alone. The same token, and any older battle, is
## ignored. Returns false when nothing was written.
func commit_battle_population(token: int, survivors: Dictionary, entered: Dictionary) -> bool:
	if token < 0 or token <= _committed_population_token:
		return false
	_committed_population_token = token
	for key in entered.keys():
		var unit_id := StringName(key)
		var sent: int = int(entered[key])
		var lived: int = int(survivors.get(key, 0))
		var casualties: int = maxi(0, sent - lived)
		if casualties <= 0:
			continue
		army.set_owned(unit_id, army.get_owned(unit_id) - casualties)
	return true


## Transforms `quantity` source soldiers through a recipe. On any failure the
## army, its deployment, and Provisions stay as they were.
func evolve(recipe: EvolutionRecipe, quantity: int) -> UnitEvolution.Result:
	return UnitEvolution.apply(self, recipe, quantity)


## Transforms as many source soldiers as capacity, cost, and deployment allow.
func evolve_all(recipe: EvolutionRecipe) -> UnitEvolution.Result:
	return UnitEvolution.apply_all(self, recipe)


func resolve_current_encounter() -> int:
	var map_node := campaign.get_current_node()
	if map_node == null or not campaign.resolve_current():
		return 0
	var reward := reward_for(map_node)
	provisions += reward
	return reward
