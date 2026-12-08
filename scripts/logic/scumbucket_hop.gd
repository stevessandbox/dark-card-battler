class_name ScumbucketHop
## Scumbucket's approved walk cycle. Logic only: no nodes and no sprites.
##
## Frames are 1-based on the sheet and 0-based in the functions below.
##   1–4    planted anticipation, no travel
##   5–11   airborne, all of the travel
##   12     landing, no travel
##   13–17  planted recovery, no travel
## After frame 17 the settled pose holds for RECOVERY_SECONDS, still with no travel.
## Over one full cycle the body covers move_speed * cycle_seconds.


const FPS := 11.0
const FRAME_COUNT := 17
const AIR_FIRST := 4
const AIR_LAST := 10
const RECOVERY_SECONDS := 0.12


static func applies(unit: BattleUnit) -> bool:
	return unit != null and unit.data != null and unit.data.id == &"scumbucket"


static func anim_seconds() -> float:
	return float(FRAME_COUNT) / FPS


static func cycle_seconds() -> float:
	return anim_seconds() + RECOVERY_SECONDS


static func air_seconds() -> float:
	return float(AIR_LAST - AIR_FIRST + 1) / FPS


static func air_speed(travel_speed: float) -> float:
	return travel_speed * cycle_seconds() / air_seconds()


static func in_air(elapsed: float) -> bool:
	var air_start := float(AIR_FIRST) / FPS
	var air_end := float(AIR_LAST + 1) / FPS
	return elapsed >= air_start and elapsed < air_end


static func phase_end(elapsed: float) -> float:
	var air_start := float(AIR_FIRST) / FPS
	var air_end := float(AIR_LAST + 1) / FPS
	var anim_end := anim_seconds()
	if elapsed < air_start:
		return air_start
	if elapsed < air_end:
		return air_end
	if elapsed < anim_end:
		return anim_end
	return cycle_seconds()


static func frame_index(elapsed: float) -> int:
	if elapsed < 0.0 or elapsed >= anim_seconds():
		return FRAME_COUNT - 1 if elapsed >= anim_seconds() else 0
	return mini(int(elapsed * FPS + 0.0001), FRAME_COUNT - 1)
