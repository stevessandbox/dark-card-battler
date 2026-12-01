class_name BattlefieldObstacle
extends Resource
## A gameplay obstacle declared by an environment.
##
## Stored so a later milestone can block movement. The simulation does not read
## these yet, and decorative scenery does not create them.

@export var obstacle_id: StringName
## Logical ground rectangle. Not a visual sprite.
@export var area: Rect2 = Rect2()
