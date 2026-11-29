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

var run_seed: int
var rng := RandomNumberGenerator.new()
## The player's army: owned populations and deployment choices. It lives as long
## as the session, so it persists across battles and battle restarts.
var army := ArmyState.new()
## Progress through the current region's encounter map. Starts empty; GameManager
## enters the first region when a new game begins.
var campaign := CampaignState.new()


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	rng.seed = run_seed
	army.set_owned(&"footman", STARTING_FOOTMEN)
	army.set_owned(&"goblin_grunt", STARTING_GOBLINS)
	army.deploy(&"footman")
