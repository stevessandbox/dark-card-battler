class_name RitualVolley
extends RefCounted
## The orbs launched for one Blood Ritual, and the moment their roots may start.
##
## Targets are chosen once, when the invocation skulls light. The orbs do not
## pick someone else if those enemies move. Roots wait until the cast has
## finished and every orb has either arrived or been cancelled.


## Invocation frame 3 at 10 fps. That is the first frame where the three skulls glow.
const LAUNCH_SECONDS := 0.3
const FADE_SECONDS := 0.28
const MIN_FLIGHT := 0.48
const MAX_FLIGHT := 2.45
const SPEEDS: Array[float] = [455.0, 340.0]
const PHASES: Array[float] = [0.4, 2.2]
const FREQUENCIES: Array[float] = [6.4, 9.1]
const AMPLITUDES: Array[float] = [28.0, 17.0]

var caster_id := -1
var committed := false
var roots_spawned := false
var orbs: Array[RitualOrb] = []


static func flight_seconds(distance: float, index: int) -> float:
	var speed := float(SPEEDS[posmod(index, SPEEDS.size())])
	return clampf(distance / maxf(speed, 1.0), MIN_FLIGHT, MAX_FLIGHT)


## Every orb has arrived or given up, and the invocation has already finished.
func ready_for_roots() -> bool:
	if not committed or roots_spawned:
		return false
	for orb in orbs:
		if not orb.ending:
			return false
	return true
