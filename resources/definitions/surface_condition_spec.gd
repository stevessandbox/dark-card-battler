class_name SurfaceConditionSpec
extends Resource
## One authored surface patch, normalized to the arena.
##
## `area_size` and `position_variation` are logical units. Zero variation leaves
## the patch on `anchor`.

@export var kind: SurfaceCondition.Kind = SurfaceCondition.Kind.PUDDLE
@export var anchor: Vector2 = Vector2(0.5, 0.5)
@export var area_size: Vector2 = Vector2(48.0, 32.0)
@export var position_variation: Vector2 = Vector2.ZERO
@export var intensity: float = 1.0
