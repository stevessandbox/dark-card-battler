class_name FireBomb
extends RefCounted
## A launched bomb. Terrain decides whether it rolls and burns or stops and fuses.
## The battle simulation only advances it and applies the burst it reports.

enum Phase { FLIGHT, ROLL, SLIDE, FUSE, EXPLODED }

var id := 0
var profile: FireBombProfile
var position := Vector2.ZERO
## Where it was aimed.
var landing := Vector2.ZERO
## Where the burst actually happens.
var impact := Vector2.ZERO
var phase: Phase = Phase.FLIGHT
var persistent_fire := true
var fuse_remaining := 0.0
var exploded_at := -1.0
var _direction := Vector2.RIGHT


static func launch(bomb_id: int, from: Vector2, target: Vector2, bomb_profile: FireBombProfile, ground: TerrainData.Kind) -> FireBomb:
	var bomb := FireBomb.new()
	bomb.id = bomb_id
	bomb.profile = bomb_profile
	bomb.position = from
	bomb.landing = target
	var travel := target - from
	bomb._direction = travel.normalized() if travel.length_squared() > 0.0001 else Vector2.RIGHT
	var snow: bool = ground == TerrainData.Kind.SNOW
	bomb.persistent_fire = not snow
	var extra := bomb_profile.snow_slide_distance if snow else bomb_profile.roll_distance
	bomb.impact = target + bomb._direction * extra
	bomb.fuse_remaining = bomb_profile.fuse_duration
	return bomb


func telegraphed() -> bool:
	return phase != Phase.EXPLODED


func danger_radius() -> float:
	if profile == null:
		return 0.0
	return profile.explosion_radius + profile.evade_margin


## One simulation step. Returns true on the tick the bomb bursts.
func advance(dt: float) -> bool:
	if phase == Phase.EXPLODED or profile == null:
		return false
	match phase:
		Phase.FLIGHT:
			if _step_toward(landing, profile.travel_speed, dt):
				phase = Phase.SLIDE if not persistent_fire else Phase.ROLL
		Phase.ROLL:
			if _step_toward(impact, profile.roll_speed, dt):
				phase = Phase.EXPLODED
				return true
		Phase.SLIDE:
			if _step_toward(impact, profile.roll_speed, dt):
				phase = Phase.FUSE
		Phase.FUSE:
			fuse_remaining -= dt
			if fuse_remaining <= 0.0:
				fuse_remaining = 0.0
				phase = Phase.EXPLODED
				return true
	return false


func _step_toward(goal: Vector2, speed: float, dt: float) -> bool:
	var offset := goal - position
	var distance := offset.length()
	var step := maxf(speed, 0.0) * dt
	if distance <= step or distance <= 0.001:
		position = goal
		return true
	position += offset / distance * step
	return false
