class_name WeatherState
extends RefCounted
## The weather resolved for one encounter. Not terrain and not a surface patch.
##
## Empty configuration resolves to Clear. Resolution does not use the battle RNG.
## Intensity, direction and duration are available for a later simulation.

enum Kind { CLEAR, RAIN, FOG, SNOW, BLIZZARD, ASHFALL, WIND, STORM }

var kind: Kind = Kind.CLEAR
var intensity: float = 0.0
var direction: Vector2 = Vector2.ZERO
var duration: float = 0.0


static func resolve(run_seed: int, encounter_id: StringName, options: Array[WeatherOption]) -> WeatherState:
	var state := WeatherState.new()
	var total := 0
	for option in options:
		if option == null:
			continue
		total += maxi(option.weight, 1)
	if total <= 0:
		return state
	var pick := EnvironmentPresentation.variant_index(run_seed, encounter_id, &"weather", total)
	var cursor := 0
	for option in options:
		if option == null:
			continue
		var weight := maxi(option.weight, 1)
		if pick < cursor + weight:
			state.kind = option.kind
			state.intensity = option.intensity
			state.direction = option.direction
			state.duration = option.duration
			return state
		cursor += weight
	return state
