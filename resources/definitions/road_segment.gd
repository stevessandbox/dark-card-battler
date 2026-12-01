class_name RoadSegment
extends Resource
## One stretch of decorative road, normalized to the battlefield arena.
##
## `anchor` is the centre. `span` is width and height as fractions of the arena.
## A zero span is not drawn. Roads are presentation only.

@export var anchor: Vector2 = Vector2(0.5, 0.5)
@export var span: Vector2 = Vector2.ZERO
## Optional art stretched across the resolved rectangle. Null keeps the colour.
@export var texture: Texture2D
