class_name RitualVolley
extends RefCounted
## The orbs launched for one Blood Ritual, and the moment each target's roots may start.
##
## Targets are chosen once, when the orbs launch. An orb does not pick someone
## else if that enemy moves. Each arrived orb opens its own root immediately.
## It does not wait for the other orb.


## Invocation frame 20 at 12 fps. The last kneeling frame before he stands, with the skulls still bleeding.
const LAUNCH_SECONDS := 20.0 / 12.0
const FADE_SECONDS := 0.28
const MIN_FLIGHT := 0.48
const MAX_FLIGHT := 2.45
const SPEEDS: Array[float] = [455.0, 340.0]
const PHASES: Array[float] = [0.4, 2.2]
const FREQUENCIES: Array[float] = [6.4, 9.1]
const AMPLITUDES: Array[float] = [28.0, 17.0]

var caster_id := -1
var committed := false
var orbs: Array[RitualOrb] = []


static func flight_seconds(distance: float, index: int) -> float:
	var speed := float(SPEEDS[posmod(index, SPEEDS.size())])
	return clampf(distance / maxf(speed, 1.0), MIN_FLIGHT, MAX_FLIGHT)

