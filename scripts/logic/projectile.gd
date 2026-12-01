class_name Projectile
extends RefCounted
## One ranged shot. Pure logic: a straight flight in logical coordinates.
## It does not follow its target and it does not collide with anyone else.
## The simulation decides whether the aimed soldier is still there on arrival.

var id := 0
var source_id := -1
var team: BattleUnit.Team = BattleUnit.Team.FRIENDLY
var target_id := -1
var position := Vector2.ZERO
## Point the shot was aimed at, captured when it was launched.
var aim := Vector2.ZERO
var direction := Vector2.RIGHT
var speed := 0.0
## Damage rolled at launch. Applied only if this shot arrives and hits.
var damage := 0
var remaining_lifetime := 0.0
var active := true
## True when the shot reached its aim point. A lifetime expiry leaves this false.
var arrived := false
var hit := false


func advance(dt: float) -> bool:
	if not active:
		return false
	remaining_lifetime -= dt
	if _step_toward(aim, speed, dt):
		active = false
		arrived = true
		return true
	if remaining_lifetime <= 0.0:
		remaining_lifetime = 0.0
		active = false
		arrived = false
		return true
	return false


func _step_toward(goal: Vector2, travel_speed: float, dt: float) -> bool:
	var offset := goal - position
	var distance := offset.length()
	var step := maxf(travel_speed, 0.0) * dt
	if distance <= step or distance <= 0.001:
		position = goal
		if distance > 0.001:
			direction = offset / distance
		return true
	direction = offset / distance
	position += direction * step
	return false
