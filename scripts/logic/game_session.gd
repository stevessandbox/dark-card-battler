class_name GameSession
extends RefCounted
## Pure-logic state for a single playthrough.
##
## Must not reference nodes, scenes or UI so it stays testable and independent
## of presentation. Future run state (party, gold, stage, ...) belongs here or
## in logic classes owned by it.

## Placeholder starting army (matches the original first battle).
const STARTING_FOOTMEN := 3
const STARTING_GOBLINS := 5
## Placeholder starting gold. Gold is only spent for now; nothing earns it yet.
const STARTING_GOLD := 60

enum PurchaseResult { OK, INVALID_OFFER, UNKNOWN_UNIT, NOT_ENOUGH_GOLD, WOULD_EXCEED_CAP }

var run_seed: int
var rng := RandomNumberGenerator.new()
## The player's army: owned populations and deployment choices. It lives as long
## as the session, so it persists across battles and battle restarts.
var army := ArmyState.new()
## Progress through the current region's encounter map. Starts empty; GameManager
## enters the first region when a new game begins.
var campaign := CampaignState.new()
## Gold to spend at vendors. Never negative.
var gold: int = STARTING_GOLD


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	rng.seed = run_seed
	army.set_owned(&"footman", STARTING_FOOTMEN)
	army.set_owned(&"goblin_grunt", STARTING_GOBLINS)
	army.deploy(&"footman")


## Says whether a vendor bundle can be bought right now, changing nothing.
## A bundle that would push the population past the cap is rejected outright
## (never trimmed), so the player can never pay for soldiers who do not arrive.
func check_purchase(offer: VendorOffer) -> PurchaseResult:
	if offer == null or offer.quantity < 1 or offer.price < 0:
		return PurchaseResult.INVALID_OFFER
	if not army.is_available(offer.unit_id):
		return PurchaseResult.UNKNOWN_UNIT
	if gold < offer.price:
		return PurchaseResult.NOT_ENOUGH_GOLD
	if offer.quantity > army.room_for(offer.unit_id):
		return PurchaseResult.WOULD_EXCEED_CAP
	return PurchaseResult.OK


## Buys a bundle: everything is validated first, then gold and population change
## together. On any failure neither changes. Deployment is never touched, so new
## soldiers wait in reserve unless their type is already deployed (in which case
## the whole larger population fights, as always).
func buy(offer: VendorOffer) -> PurchaseResult:
	var result := check_purchase(offer)
	if result != PurchaseResult.OK:
		return result
	gold -= offer.price
	army.change_owned(offer.unit_id, offer.quantity)
	return PurchaseResult.OK
