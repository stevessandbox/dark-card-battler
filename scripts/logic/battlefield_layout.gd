class_name BattlefieldLayout
extends RefCounted
## Resolves a battlefield's authored fractions into logical rectangles.
##
## Combat never reads the fractions. Callers resolve an arena, a ground rect,
## a composition margin, and scenery anchors, then pass those coordinates on.
## The baseline size is a gameplay distance, not a screen size.

const BASELINE_SIZE := Vector2(1440.0, 780.0)
const BASELINE_CENTER := Vector2(640.0, 385.0)
## Authored encounter points still use absolute coordinates. A smaller field
## would leave those points outside the arena.
const MIN_SCALE := 0.85
## A surround larger than the field itself is an authoring error.
const MAX_FRACTION := 0.5


static func resolve_arena(scale: Vector2 = Vector2.ONE) -> Rect2:
	var used := Vector2(
		1.0 if scale.x <= 0.0 else maxf(scale.x, MIN_SCALE),
		1.0 if scale.y <= 0.0 else maxf(scale.y, MIN_SCALE)
	)
	var size := Vector2(BASELINE_SIZE.x * used.x, BASELINE_SIZE.y * used.y)
	return Rect2(BASELINE_CENTER - size * 0.5, size)


## Per-side logical padding. `fraction` is a share of the matching arena axis.
static func resolve_padding(arena: Rect2, fraction: Vector2) -> Vector2:
	var used := Vector2(clampf(fraction.x, 0.0, MAX_FRACTION), clampf(fraction.y, 0.0, MAX_FRACTION))
	return Vector2(used.x * arena.size.x, used.y * arena.size.y)


static func grow(rect: Rect2, padding: Vector2) -> Rect2:
	var pad := Vector2(maxf(padding.x, 0.0), maxf(padding.y, 0.0))
	return rect.grow_individual(pad.x, pad.y, pad.x, pad.y)


static func resolve_ground(arena: Rect2, fraction: Vector2) -> Rect2:
	return grow(arena, resolve_padding(arena, fraction))


## `anchor` is normalized to the arena. 0 is the west or north edge, 1 the
## opposite edge. Values outside that range sit beyond the playable field.
## `outside` pushes further away from the centre, as a fraction of each axis.
## `jitter` is the same kind of fraction and is zero unless an author sets it.
static func resolve_point(arena: Rect2, anchor: Vector2, outside: Vector2 = Vector2.ZERO, jitter: Vector2 = Vector2.ZERO, seed: int = 0) -> Vector2:
	var point := Vector2(
		lerpf(arena.position.x, arena.end.x, anchor.x),
		lerpf(arena.position.y, arena.end.y, anchor.y)
	)
	if not is_zero_approx(outside.x):
		var direction_x := -1.0 if anchor.x <= 0.5 else 1.0
		point.x += direction_x * outside.x * arena.size.x
	if not is_zero_approx(outside.y):
		var direction_y := -1.0 if anchor.y <= 0.5 else 1.0
		point.y += direction_y * outside.y * arena.size.y
	if not is_zero_approx(jitter.x) or not is_zero_approx(jitter.y):
		var random := RandomNumberGenerator.new()
		random.seed = seed
		point.x += (random.randf() * 2.0 - 1.0) * jitter.x * arena.size.x
		point.y += (random.randf() * 2.0 - 1.0) * jitter.y * arena.size.y
	return point


static func resolve_road(arena: Rect2, anchor: Vector2, span: Vector2) -> Rect2:
	if span.x <= 0.0 or span.y <= 0.0:
		return Rect2()
	var center := resolve_point(arena, anchor)
	var size := Vector2(span.x * arena.size.x, span.y * arena.size.y)
	return Rect2(center - size * 0.5, size)


static func resolve_obstacle(arena: Rect2, anchor: Vector2, area_size: Vector2) -> Rect2:
	var center := resolve_point(arena, anchor)
	return Rect2(center - area_size * 0.5, area_size)


static func seed_for(piece_id: StringName, index: int) -> int:
	return int(piece_id.hash()) + index * 997
