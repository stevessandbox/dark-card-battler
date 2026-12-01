class_name BattlefieldEnvironment
extends Resource
## Presentation and optional obstacle data for one battlefield.
##
## Identified by id. Not a GameData category and not a unit definition.
## Ground, roads, and scenery are drawn by the battle view. Obstacles are data
## only until a later milestone teaches soldiers about them.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var terrain_id: StringName = &"dry"
@export var ground_rect: Rect2 = Rect2()
## Minimum logical padding around the combat arena included in the default camera frame.
## The frame may grow further to match the screen, but never past ground_rect.
@export var composition_margin: float = 0.0
@export var ground_color: Color = Color(0.29, 0.38, 0.24, 1.0)
@export var road_rect: Rect2 = Rect2()
@export var road_color: Color = Color(0.45, 0.34, 0.22, 1.0)
@export var scenery: Array[SceneryPiece] = []
@export var obstacles: Array[BattlefieldObstacle] = []


func scenery_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for piece in scenery:
		if piece != null:
			ids.append(piece.piece_id)
	return ids


func obstacle_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for obstacle in obstacles:
		if obstacle != null:
			ids.append(obstacle.obstacle_id)
	return ids
