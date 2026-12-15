class_name UnitClip
extends Resource
## One animation on a unit presentation.
##
## Frames stay at their imported size. This only says which files to play.

@export var animation: StringName = &""
## Folder under the presentation frame root, such as "walk".
@export var folder: String = ""
## File name before the frame number. Knight walk frames are walk_02.png,
## so the prefix is "walk". Slimebug frames are slimebug_walk_01.png.
@export var file_prefix: String = ""
@export var first_frame: int = 1
@export var last_frame: int = 1
## 1-based file numbers left out of playback. The file stays on disk. Its time
## is added to the next frame that is shown, so the clip keeps the same length.
@export var skipped_frames: PackedInt32Array = PackedInt32Array()
@export var fps: float = 8.0
## Frames per second used to match this clip to the distance it travels.
## Zero uses fps. A lower fps can play a heavier cycle while this rate
## keeps the stride lock from speeding the pictures back up.
@export var distance_fps: float = 0.0
@export var loop: bool = false
## 1-based file index where a repeating section starts. Zero keeps the whole clip
## on the loop flag above. Frames before this index play once, then the frames
## from here through last_frame loop.
@export var loop_from_frame: int = 0
## 1-based frame that may release a projectile. Zero means this clip never does.
@export var release_frame: int = 0
## 1-based frame where a melee swing connects. Zero means this clip has no melee contact.
@export var contact_frame: int = 0
## Playback rate for frames after contact_frame. Zero keeps fps for the whole clip.
## The clip's combat length stays fps. Only the pictures after the strike speed up.
@export var recovery_fps: float = 0.0
## 1-based file of the drawing that reads as the blow. Zero plays this clip from
## the start. A shove seeks here; damage still plays the clip from the start.
@export var impact_frame: int = 0
## Logical pixels one cycle of this clip travels. Zero uses the presentation stride.
@export var stride_length: float = 0.0
## When set, frames are cells of one sheet named file_prefix.png in the clip folder.
## Cells are read left to right, top to bottom, from first_frame through last_frame.
## Zero keeps the numbered file_prefix_01.png files.
@export var sheet_columns: int = 0
## Pixel width and height of one sheet cell. Used only when sheet_columns is set.
@export var sheet_frame_size: int = 256
## Full res path of the sheet. Empty uses frame_root/folder/file_prefix.png.
## Set this when the sheet stays outside the animation folder.
@export var sheet_path: String = ""


func skips_frame(index: int) -> bool:
	return skipped_frames.has(index)
