class_name UnitPresentation
extends Resource
## How one unit type is drawn. Combat never reads this.
##
## Source art stays at its imported size. visual_scale changes the on-screen
## size. ground_offset is the texture-pixel distance from the sprite centre
## down to the soles, so scaling moves around the feet. body radius on the
## unit definition is the gameplay footprint and is not used here.

@export var unit_id: StringName = &""
@export var frame_root: String = ""
## On-screen size relative to the imported frame. 0.5 draws a 256 px frame at 128 px.
@export var visual_scale: float = 0.5
## Texture pixels from the sprite centre to the soles.
@export var ground_offset: float = 128.0
## Ground shadow at visual_scale 1, in pixels. The sprite scale multiplies it.
## Width and height describe the ellipse under the feet. A texture, when set,
## replaces that ellipse and is drawn with the same offset, scale and facing.
@export var shadow_width: float = 96.0
@export var shadow_height: float = 22.0
@export var shadow_offset: Vector2 = Vector2(0.0, 4.0)
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.32)
@export var shadow_texture: Texture2D
## Visual melee step toward the target. Zero leaves the sprite planted.
## Combat never reads these. Only a unit with a distance set plays MeleeLunge.
@export_group("Melee Lunge")
@export var melee_lunge_distance: float = 0.0
## Seconds spent reaching full extension. The peak is the attack clip's contact
## frame, moved earlier by melee_lunge_lead_frames.
@export var melee_lunge_extend: float = 0.12
## Attack frames before the contact frame when the step is fully extended.
## Zero keeps the peak on the contact frame.
@export var melee_lunge_lead_frames: int = 0
## Attack frames to stay fully extended before stepping back. Zero steps back
## as soon as the peak is reached.
@export var melee_lunge_hold_frames: int = 0
## Seconds spent returning to the planted sprite position after the hold.
@export var melee_lunge_recover: float = 0.18
## 0 is smoothstep. 1 is linear. See MeleeLunge.Ease.
@export_enum("Smooth", "Linear") var melee_lunge_ease: int = 0
@export_group("")
## Logical pixels covered by one full walk cycle.
@export var stride_length: float = 48.0
## Speed of a committed charge as the rider reaches the target, in logical
## pixels per second. Separate from the catalog move speed. 0 uses the gallop
## clip's own cadence when that clip exists.
@export var charge_speed: float = 0.0
## Speed at the moment the gallop leaves the stationary lance intro. The pace
## rises from here to charge_speed across the gap left to the target. 0 keeps
## the whole run at charge_speed.
@export var charge_launch_speed: float = 0.0
## Playback rate of the stationary lance intro and of the gallop as it launches,
## in frames per second. 0 keeps the gallop locked to travel speed and plays the
## lance at its authored frame rate.
@export var charge_animation_fps: float = 0.0
## Playback rate of the gallop and the lance as the rider reaches the target.
## The cadence rises from charge_animation_fps across the same gap as the pace.
## 0 keeps the launch rate for the whole run. The intro stays at the launch rate.
@export var charge_impact_animation_fps: float = 0.0
## Centre distance at which this unit commits to a charge. 0 never starts one.
## Leaving this circle does not cancel a charge that has already begun.
## The lance still lands at weapon reach.
@export var charge_acquire_distance: float = 0.0
## Below this speed, in logical pixels per second, the soldier stands idle.
@export var stop_speed: float = 8.0
## How far behind the fighting point the artwork and its shadow sit, in logical
## pixels. 0 keeps the drawing centred on the body. A mounted sprite uses this
## so the horse's chest, not the middle of the picture, meets the enemy.
@export var visual_rear_offset: float = 0.0
## Legacy presentation data. It no longer chooses the hit reaction: ordinary
## damage always jolts, and a significant impact plays the hit clip. Kept so
## existing presentation resources still load.
@export var hit_animation_threshold: int = 10
## Kept so older presentation resources still load. The view no longer reads it.
@export var hit_uses_animation: bool = false
## When true, death stays full size and opaque and holds the last death frame.
## Left false, the unit keeps the shared fade-and-shrink.
@export var death_holds_frame: bool = false
## The drawn frames face the opposite way from the other units. Facing still
## turns her with everyone else; only the artwork is mirrored.
@export var mirror_artwork: bool = false
@export var clips: Array[UnitClip] = []


func clip(animation_name: StringName) -> UnitClip:
	for entry in clips:
		if entry != null and entry.animation == animation_name:
			return entry
	return null


func has_clip(animation_name: StringName) -> bool:
	return clip(animation_name) != null
