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
@export var foot: Vector2 = Vector2.ZERO
## Width and depth of the ground contact, in logical pixels.
@export var footprint: Vector2 = Vector2(40.0, 24.0)
@export var body_height: float = 48.0
@export var tint: Color = Color(0.45, 0.4, 0.32, 1.0)
