class_name Projectile
extends RefCounted
## One ranged shot. Pure logic, in ground coordinates.
##
## A direct shot walks a straight line at `speed`. An arcing shot lerps from
## `origin` to `aim` over `travel_duration`. Height and spin are queries for
## the view. They are not added to `position`. A body-collision shot samples
## its tip, ahead of that ground point along the arc.
## The shot does not follow its target.

enum Trajectory { DIRECT, ARC }
enum Impact { UNIT, GROUND }

var id := 0
var source_id := -1
var team: BattleUnit.Team = BattleUnit.Team.FRIENDLY
var target_id := -1
var position := Vector2.ZERO
## Ground point the shot was aimed at, captured when it was launched.
var aim := Vector2.ZERO
## Ground point where an arc started. Direct shots leave this unused.
var origin := Vector2.ZERO
var direction := Vector2.RIGHT
var speed := 0.0
var trajectory: Trajectory = Trajectory.DIRECT
var impact: Impact = Impact.UNIT
## 0 at launch, 1 at the destination. Direct shots leave this at 0.
var progress := 0.0
var travel_duration := 0.0
var arc_height := 0.0
var launch_height := 0.0
## Height of the aimed point. 0 ends on the ground, as a bolt or a glob does.
## An arrow chooses this once, between the target's knee and head.
var impact_height := 0.0
## Progress toward `aim` at which the arrow is already at `impact_height`.
## 1 keeps the old bow, which only meets that height at the aim point.
var impact_reach := 1.0
## Progress toward `aim` where the same arc meets the ground. 1 lands on the aim.
## A body aim continues past the aim instead of holding its height and dropping.
var flight_limit := 1.0
## Lodged art keeps whichever side of the ground line the shaft arrives on.
var directional_clip := false
var spin_speed := 0.0
var visual_scale := 1.0
## Drawn size. Zero draws at visual_scale. The tip and the collision head stay put.
var drawn_scale := 0.0
## Presentation sprite copied from the profile. Empty keeps the placeholder.
var sprite_path := ""
var sprite_art_angle := 0.0
var sprite_tail := Vector2.ZERO
var sprite_entry := Vector2.ZERO
var sprite_muzzle := Vector2.ZERO
## Stops on the first enemy body the tip meets. Friends are ignored.
var body_collision := false
## Copied from the profile. Empty on an ordinary shot.
var ammo_id: StringName = &""
## Optional frame sheet. The flight view plays it while the shot is airborne.
var sprite_sheet := ""
var sprite_sheet_columns := 0
var sprite_sheet_rows := 0
## Airborne loop. A count of 0 plays every cell. Settle plays once on a miss.
var sheet_loop_start := 0
var sheet_loop_count := 0
var sheet_settle_start := -1
var sheet_settle_count := 0
var sheet_rest_start := -1
var sheet_rest_count := 0
## Radius of the poison pool this landing leaves. Zero leaves none.
var poison_radius := 0.0
## The body the tip struck. -1 when the shot never met one.
var struck_id := -1
var impact_radius := 0.0
var impact_lifetime := 0.0
## Copied from the profile. Zero on either one means this shot has no splash.
var splash_radius := 0.0
var splash_scale := 0.0
## Base slides copied from the profile. Zero does not move anyone.
var knockback := 0.0
var splash_knockback := 0.0
## Bodies larger than this are not shoved. Colossal keeps every size.
var knockback_limit: int = UnitData.SizeClass.COLOSSAL
var flight_time := 0.0
## Simulation time when an arc landed. Negative until then.
var impact_elapsed := -1.0
## Damage rolled at launch. Applied only if this shot arrives and hits.
var damage := 0
## Copied from the attacker's ability when the shot is launched.
## A chance of 0 never poisons, whatever the other fields say.
var poison_chance := 0.0
var poison_damage := 0
var poison_duration := 0.0
var poison_interval := 1.0
## Copied from the profile. Kind NONE never applies a stack.
var status_kind := 0
var status_chance := 0.0
var status_damage := 0
var status_duration := 0.0
var status_interval := 1.0
var status_slow := 0.0
## Set when a hit actually rolls Burning or Poisoning. A miss or a killing blow leaves these clear.
var status_checked := false
var status_applied := false
var status_tick := -1
var remaining_lifetime := 0.0
var active := true
## True when the shot reached its aim point. A lifetime expiry leaves this false.
var arrived := false
var hit := false


func advance(dt: float) -> bool:
	if not active:
		return false
	if trajectory == Trajectory.ARC:
		return _advance_arc(dt)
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


## Height above the ground point. Zero on the ground, including a miss.
func visual_elevation() -> float:
	if trajectory != Trajectory.ARC:
		return 0.0
	return elevation_at(progress)


## Height along the arc. The bow meets `impact_height` at `impact_reach`.
## The same parabola then keeps going until it reaches the ground at `flight_limit`.
func elevation_at(along: float) -> float:
	var reach := clampf(impact_reach, 0.05, 1.0)
	var u := maxf(along, 0.0) / reach
	var height := lerpf(launch_height, impact_height, u) + 4.0 * arc_height * u * (1.0 - u)
	return maxf(height, 0.0)


## Rise over one unit of progress. Ground distance converts this into a tangent.
## Zero once the arc has met the ground, which is the whole flight for a bolt.
func elevation_slope(along: float) -> float:
	var t := maxf(along, 0.0)
	var reach := clampf(impact_reach, 0.05, 1.0)
	if t >= maxf(flight_limit, 1.0):
		return 0.0
	var u := t / reach
	var rise := (impact_height - launch_height) + 4.0 * arc_height * (1.0 - 2.0 * u)
	return rise / reach


## Where this arc returns to the ground, in progress toward `aim`.
## A ground aim lands at 1. A body aim continues past the target on the same bow.
func solve_ground_progress() -> float:
	var reach := clampf(impact_reach, 0.05, 1.0)
	var bow := 4.0 * arc_height
	if bow <= 0.001:
		var drop := launch_height - impact_height
		if drop <= 0.001:
			return 1.0
		return maxf(launch_height / drop * reach, 1.0)
	var linear := impact_height - launch_height + bow
	var disc := linear * linear + 4.0 * bow * launch_height
	var u := (linear + sqrt(maxf(disc, 0.0))) / (2.0 * bow)
	return maxf(u * reach, 1.0)


## Ground position of the arrowhead. Without a sprite this is `position`.
func tip_position() -> Vector2:
	return position + direction * _tip_ground_lead()


## Height of the arrowhead above the ground.
func tip_height() -> float:
	return visual_elevation() + _tip_height_lead()


## Earliest fraction along a tip segment that meets a vertical body.
## -1 when the segment misses. `body_height` is measured up from the ground.
static func sweep_time(from: Vector2, from_height: float, to: Vector2, to_height: float, centre: Vector2, radius: float, body_height: float) -> float:
	var delta := to - from
	var offset := from - centre
	var reach := maxf(radius, 0.0)
	var enter := 0.0
	var leave := 1.0
	var span := delta.length_squared()
	if span <= 0.0000001:
		if offset.length_squared() > reach * reach:
			return -1.0
	else:
		var curve := 2.0 * offset.dot(delta)
		var level := offset.length_squared() - reach * reach
		var disc := curve * curve - 4.0 * span * level
		if disc < 0.0:
			return -1.0
		var root := sqrt(disc)
		var open := (-curve - root) / (2.0 * span)
		var shut := (-curve + root) / (2.0 * span)
		if shut < 0.0 or open > 1.0:
			return -1.0
		enter = maxf(open, 0.0)
		leave = minf(shut, 1.0)
	var climb := to_height - from_height
	var low := 0.0
	var high := 1.0
	if absf(climb) <= 0.0000001:
		if from_height < 0.0 or from_height > body_height:
			return -1.0
	else:
		var floor_t := (0.0 - from_height) / climb
		var crown_t := (body_height - from_height) / climb
		var lo := minf(floor_t, crown_t)
		var hi := maxf(floor_t, crown_t)
		if hi < 0.0 or lo > 1.0:
			return -1.0
		low = maxf(lo, 0.0)
		high = minf(hi, 1.0)
	var start := maxf(enter, low)
	var finish := minf(leave, high)
	if start > finish:
		return -1.0
	return start


func _tip_ground_lead() -> float:
	var along := _tip_split()
	return along.x


func _tip_height_lead() -> float:
	return _tip_split().y


## How far the head sits ahead of the track point, split into ground and height.
func _tip_split() -> Vector2:
	if sprite_path.is_empty():
		return Vector2.ZERO
	var along := clampf(progress, 0.0, 1.0)
	var ahead := sprite_tail.distance_to(sprite_entry) * visual_scale * (1.0 - along)
	if ahead <= 0.0:
		return Vector2.ZERO
	var span := 1.0
	var slope := 0.0
	if trajectory == Trajectory.ARC:
		span = maxf(origin.distance_to(aim), 1.0)
		slope = elevation_slope(along)
	var length := maxf(sqrt(span * span + slope * slope), 0.001)
	return Vector2(ahead * span / length, ahead * slope / length)


## Screen tumble for the view. Not a facing used by collision.
func visual_rotation() -> float:
	if trajectory != Trajectory.ARC:
		return 0.0
	var along := clampf(progress, 0.0, 1.0)
	var slope := elevation_slope(along)
	var span := maxf(origin.distance_to(aim), 1.0)
	return atan2(slope, span) + spin_speed * flight_time


func _advance_arc(dt: float) -> bool:
	remaining_lifetime -= dt
	flight_time += dt
	var duration := maxf(travel_duration, 0.0001)
	var limit := maxf(flight_limit, 1.0)
	progress = minf(limit, progress + dt / duration)
	var travel := aim - origin
	if travel.length_squared() > 0.0001:
		direction = travel / travel.length()
	position = origin.lerp(aim, progress)
	if progress >= limit:
		position = origin.lerp(aim, limit)
		progress = limit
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
