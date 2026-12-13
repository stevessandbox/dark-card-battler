class_name RitualOrb
extends RefCounted
## One golden orb locked to the enemy it was launched at.


var target_id := -1
var slot := 0
## Shaman's ground position when the orb launched. It does not follow him after that.
var origin := Vector2.ZERO
## Latest ground position of the locked target. Stays put if that target dies.
var aim := Vector2.ZERO
var elapsed := 0.0
var duration := 0.48
var phase := 0.0
var frequency := 6.4
var amplitude := 28.0
## True once the orb has arrived, or the target died on the way.
var ending := false
## True only when it reached a living target. A death does not count.
var arrived := false
var end_elapsed := 0.0
## True once this orb has opened its own root, or been closed without one.
var released := false


## Ground point along the wavering flight. The ends sit on the origin and the aim.
func sample(from: Vector2, to: Vector2) -> Vector2:
	var span := maxf(duration, 0.0001)
	var travel := 1.0 if ending else clampf(elapsed / span, 0.0, 1.0)
	var base := from.lerp(to, travel)
	var delta := to - from
	var side := Vector2(-delta.y, delta.x)
	if side.length_squared() <= 0.0001:
		side = Vector2.UP
	else:
		side = side.normalized()
	var envelope := sin(PI * travel)
	var primary := sin(elapsed * frequency + phase) * amplitude
	var secondary := sin(elapsed * frequency * 1.73 + phase * 1.4) * amplitude * 0.4
	return base + side * (primary + secondary) * envelope
