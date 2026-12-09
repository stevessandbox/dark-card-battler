class_name MeleeLunge
extends RefCounted
## Visual step a melee sprite takes toward its target during a swing.
##
## Presentation only. The simulation position, the shadow, and the view anchor
## stay where they are. The offset is replaced on every sample, so repeated
## swings cannot pile up.

enum Ease { SMOOTH, LINEAR }


## Offset at `elapsed` seconds after the attack animation starts.
## `full` is the offset at `contact`. Extension finishes there, an optional
## `hold` keeps that offset, then recovery brings the sprite back.
## `hold` of zero recovers on the next instant, which is every unit except one
## whose presentation asks to stay extended.
static func sample(elapsed: float, contact: float, extend: float, recover: float, full: Vector2, ease: int, hold: float = 0.0) -> Vector2:
	if full.length_squared() <= 0.0000001 or contact < 0.0:
		return Vector2.ZERO
	var extend_time := minf(maxf(extend, 0.0), contact)
	var start := contact - extend_time
	var held := contact + maxf(hold, 0.0)
	var finish := held + maxf(recover, 0.0)
	if elapsed <= start or elapsed >= finish:
		return Vector2.ZERO
	if elapsed <= contact:
		var out_t := 1.0 if extend_time <= 0.0001 else (elapsed - start) / extend_time
		return full * _ease(out_t, ease)
	if elapsed <= held:
		return full
	var back_span := finish - held
	var back_t := 1.0 if back_span <= 0.0001 else (elapsed - held) / back_span
	return full * (1.0 - _ease(back_t, ease))


## View-space step from the attacker toward the target, capped by the configured
## distance and by the open gap so the sprite does not cross the target.
static func displacement(from: Vector2, to: Vector2, from_radius: float, to_radius: float, max_pixels: float, projection: BattlefieldProjection) -> Vector2:
	if max_pixels <= 0.0:
		return Vector2.ZERO
	var logical := to - from
	var distance := logical.length()
	if distance <= 0.001:
		return Vector2.ZERO
	var gap := distance - from_radius - to_radius
	if gap <= 0.0:
		return Vector2.ZERO
	var travel := minf(max_pixels, gap)
	var map := projection if projection != null else BattlefieldProjection.new()
	var origin := map.project(Vector2.ZERO)
	var visual := map.project(logical / distance * travel) - origin
	if visual.length() > max_pixels and visual.length_squared() > 0.0000001:
		visual = visual.normalized() * max_pixels
	var gap_visual := map.project(logical / distance * gap) - origin
	if gap_visual.length_squared() > 0.0000001 and visual.length() > gap_visual.length():
		visual = gap_visual
	return visual


static func _ease(amount: float, ease: int) -> float:
	var t := clampf(amount, 0.0, 1.0)
	if ease == Ease.LINEAR:
		return t
	return t * t * (3.0 - 2.0 * t)
