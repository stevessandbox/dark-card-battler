class_name BloodRoot
extends RefCounted
## One Blood Ritual eruption. The target is held in place from the moment the orb arrives.
##
## The sheet paints the root sinking. Playback runs those frames backwards, so
## the root grows out of the ground. The burst lands when the spike is fully up.
## The ticks after that are separate. The sprite then holds the raised root.


const SHEET_PATH := "res://assets/animation/dark_root_burst/dark_root_burst.png"
const CELL := 256
const COLUMNS := 5
## 1280×1024 is 5×4 cells. The last three cells are empty.
const FRAME_COUNT := 17
## 1.5× the previous 12 fps, so the spike meets the target sooner.
const PLAYBACK_FPS := 18.0
## Seconds from the buried frame to the fully raised spike.
const ERUPT_SECONDS := float(FRAME_COUNT - 1) / PLAYBACK_FPS

var id := 0
var caster_id := -1
var target_id := -1
var position := Vector2.ZERO
var burst_power := 0
var tick_power := 0
var interval := 1.0
var duration := 6.0
var elapsed := 0.0
var since := 0.0
var remaining := 0.0
var burst_done := false
var connected := false
## Successful burst and tick hits. Evaded or empty hits do not count.
var damage_hits := 0
## Set when the caster's ritual is abandoned. The root is removed without a further tick.
var cancelled := false


## Sheet cell while the root is erupting, then the raised spike.
## Cell 0 is the full root. The painted order ends on the buried frames.
static func shown_cell(elapsed: float) -> int:
	var step := int(floor(elapsed * PLAYBACK_FPS + 0.0001))
	if step >= FRAME_COUNT - 1:
		return 0
	return (FRAME_COUNT - 1) - step
