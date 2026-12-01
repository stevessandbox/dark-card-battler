class_name BattlefieldObstacle
extends Resource
## A gameplay obstacle declared by an environment.
##
## Stored so a later milestone can block movement. The simulation does not read
## these yet, and decorative scenery does not create them.

@export var obstacle_id: StringName
## Normalized centre. Resolved into `area` with the arena.
@export var anchor: Vector2 = Vector2(0.5, 0.5)
## Logical width and height. Not a fraction of the arena.
@export var area_size: Vector2 = Vector2.ZERO
## Logical ground rectangle. Not a visual sprite.
@export var area: Rect2 = Rect2()
