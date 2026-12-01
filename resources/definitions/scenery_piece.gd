class_name SceneryPiece
extends Resource
## One decorative object on a battlefield. Presentation only.
##
## `foot` is the logical ground point the object stands on. `body_height` is
## how far the artwork rises above that point, in view pixels. Nothing here
## blocks soldiers.

enum Kind { COTTAGE, TREE, ROCK, FENCE, RUIN, DECOR }

@export var piece_id: StringName
@export var kind: Kind = Kind.DECOR
## Normalized to the arena. (0, 0) is the north-west corner, (1, 1) the
## south-east. Values outside 0–1 stand beyond the playable field.
## `foot` is filled when the layout is resolved; authors set `anchor`.
@export var anchor: Vector2 = Vector2(0.5, 0.5)
@export var zone: StringName = &""
## Extra copies, stepped by this fraction of the arena. 1 keeps a single piece.
@export var spacing: Vector2 = Vector2.ZERO
@export var repeat_count: int = 1
## Pushes the piece further outside the arena, as a fraction of each axis.
@export var outside_distance: Vector2 = Vector2.ZERO
## Deterministic offset as a fraction of the arena. Zero leaves the anchor exact.
@export var jitter: Vector2 = Vector2.ZERO
@export var foot: Vector2 = Vector2.ZERO
## Width and depth of the ground contact, in logical units.
@export var footprint: Vector2 = Vector2(40.0, 24.0)
@export var body_height: float = 48.0
@export var tint: Color = Color(0.45, 0.4, 0.32, 1.0)
## Optional art. `texture` is used when `texture_variants` is empty.
## Variants are chosen when the presentation is resolved, never at random.
@export var texture: Texture2D
@export var texture_variants: Array[Texture2D] = []
## Filled on the resolved copy. Authors leave this empty.
var selected_texture: Texture2D


## The texture for this piece, or null to keep the primitive.
## `piece_id` must already include a repeat suffix when the piece was copied.
func choose_texture(run_seed: int, encounter_id: StringName) -> Texture2D:
	if texture_variants.is_empty():
		return texture
	var index := EnvironmentPresentation.variant_index(run_seed, encounter_id, piece_id, texture_variants.size())
	return texture_variants[index]
