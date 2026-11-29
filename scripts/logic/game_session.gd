class_name GameSession
extends RefCounted
## Pure-logic state for a single playthrough.
##
## Must not reference nodes, scenes or UI so it stays testable and independent
## of presentation. Future run state (party, gold, stage, ...) belongs here or
## in logic classes owned by it.

var run_seed: int
var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	rng.seed = run_seed
