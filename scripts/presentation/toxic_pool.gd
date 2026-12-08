class_name ToxicPool
extends RefCounted
## Looping toxic pool. The sheet is the whole effect: sludge, ripples, bubbles
## and vapour. An ability decides damage, radius, duration and immunity, and
## only borrows these frames.


const SHEET_PATH := "res://assets/animation/toxic_pool/toxic_pool.png"
const FRAME_SIZE := 256
const COLUMNS := 5
## The sheet is 5×5. The last four cells are empty, so the loop uses the 21 painted frames.
const FRAME_COUNT := 21
const PLAYBACK_FPS := 8.0
## Texture pixels from the frame centre to the furthest clearly opaque pixel.
## This fits the picture. It is not a damage radius.
const POOL_REACH := 125.62
## Seconds to grow from the start scale to full size. Ease-out, then held.
const EXPAND_SECONDS := 0.8
## 18% of the final scale. Inside the approved 15–20% start.
const START_RATIO := 0.18


## Share of the final scale at a clock time. Ease-out, then held at full size.
## `elapsed` is simulation time, so a tactical pause holds the growth.
static func expansion_ratio(elapsed: float) -> float:
	if elapsed <= 0.0:
		return START_RATIO
	if elapsed + 0.0000001 >= EXPAND_SECONDS:
		return 1.0
	var t := elapsed / EXPAND_SECONDS
	var eased := 1.0 - pow(1.0 - t, 3.0)
	return lerpf(START_RATIO, 1.0, eased)


## Frame index for a clock. The sheet loops in row-major order.
static func frame_index(elapsed: float, fps: float = PLAYBACK_FPS) -> int:
	var rate := fps if fps > 0.0 else PLAYBACK_FPS
	var index := int(floor(elapsed * rate)) % FRAME_COUNT
	if index < 0:
		index += FRAME_COUNT
	return index


static func frames() -> SpriteFrames:
	var built := SpriteFrames.new()
	built.add_animation(&"pool")
	built.set_animation_loop(&"pool", true)
	built.set_animation_speed(&"pool", PLAYBACK_FPS)
	var sheet := load(SHEET_PATH) as Texture2D
	for index in FRAME_COUNT:
		var column := index % COLUMNS
		var row := int(index / float(COLUMNS))
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
		built.add_frame(&"pool", region)
	return built
