class_name VictimIndicator
extends RefCounted
## Animated mark that replaces the Warden's gold charge symbol.
##
## It is shown only while UnitView.shows_charge_mark() is true: the stationary
## lance preparation has begun, and that charge commitment is still underway.
##
## The source sheet is 1280×1280, a 5×5 grid of 256×256 cells. Every cell is
## painted. Frame 1 is the entrance and plays once. Frames 2–25 are the loop.
## Transparent pixels are alpha 0 with black colour, so the empty margin is
## real transparency. The sheet is not modified.


const SHEET_PATH := "res://assets/animation/victim_indicator/victim_indicator.png"
const FRAME_SIZE := 256
const COLUMNS := 5
const FRAME_COUNT := 25
const PLAYBACK_FPS := 12.0
## 0.28 reduced by 5 percent.
const DISPLAY_SCALE := 0.266
## File frame 1. The loop starts on the next cell.
const ENTRANCE_FRAMES := 1
## One acquisition pulse. It does not replay with the frame loop.
const PULSE_SECONDS := 0.4
const PULSE_RISE := 0.16
const PULSE_START := 0.75
const PULSE_PEAK := 1.20
## Lowers the cell from the shared overhead slot, toward the health bar.
const DROP := 16.0


static var _frames: SpriteFrames


## Frame shown at an age measured from the moment the target was acquired.
## Index 0 plays once. Later time walks indexes 1–24 and returns to 1.
static func shown_frame(elapsed: float) -> int:
	if elapsed <= 0.0:
		return 0
	var steps := int(floor(elapsed * PLAYBACK_FPS + 0.0001))
	if steps < ENTRANCE_FRAMES:
		return 0
	var loop_count := FRAME_COUNT - ENTRANCE_FRAMES
	var loop_step := (steps - ENTRANCE_FRAMES) % loop_count
	return ENTRANCE_FRAMES + loop_step


static func in_loop(elapsed: float) -> bool:
	return elapsed * PLAYBACK_FPS + 0.0001 >= float(ENTRANCE_FRAMES)


## Scale multiplier for the acquisition pulse. 1 once the pulse has settled.
static func pulse_ratio(elapsed: float) -> float:
	if elapsed <= 0.0:
		return PULSE_START
	if elapsed >= PULSE_SECONDS:
		return 1.0
	if elapsed <= PULSE_RISE:
		var rise := elapsed / PULSE_RISE
		var opened := 1.0 - pow(1.0 - rise, 3.0)
		return lerpf(PULSE_START, PULSE_PEAK, opened)
	var fall := (elapsed - PULSE_RISE) / (PULSE_SECONDS - PULSE_RISE)
	var settled := fall * fall * (3.0 - 2.0 * fall)
	return lerpf(PULSE_PEAK, 1.0, settled)


## Centre of the cell. The shared overhead slot is then dropped toward the
## health bar. The cell bottom stays above that bar.
static func local_position(crown: float) -> Vector2:
	var height := float(FRAME_SIZE) * DISPLAY_SCALE
	return UnitView.overhead_mark_center(crown, height) + Vector2(0.0, DROP)


static func frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	var built := SpriteFrames.new()
	built.add_animation(&"entrance")
	built.set_animation_loop(&"entrance", false)
	built.set_animation_speed(&"entrance", PLAYBACK_FPS)
	var sheet := load(SHEET_PATH) as Texture2D
	for index in FRAME_COUNT:
		var column := index % COLUMNS
		var row := int(index / float(COLUMNS))
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
		region.filter_clip = true
		built.add_frame(&"entrance", region)
	_frames = built
	return built
