extends RefCounted
## Village Outskirts blockout. Placeholder shapes only.
##
## A .tres of the same id in this folder replaces this builder. Scenery here is
## decorative. The north wall is the only gameplay obstacle, and nothing reads
## it during combat yet.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"village_outskirts"
	environment.display_name = "Village Outskirts"
	environment.description = "Cottages, a dirt road, and the edge of a village. Placeholder geometry."
	environment.terrain_id = &"dry"
	environment.ground_rect = Rect2(-180.0, -140.0, 1720.0, 1120.0)
	# The northern cottages stand inside the arena. This margin keeps a band of
	# the outskirts ground, including the ground in front of those cottages, in
	# the default frame before the camera grows out to the screen.
	environment.composition_margin = 128.0
	environment.ground_color = Color(0.29, 0.38, 0.24, 1.0)
	environment.road_rect = Rect2(40.0, 348.0, 1200.0, 84.0)
	environment.road_color = Color(0.45, 0.34, 0.22, 1.0)
	environment.scenery = _scenery()
	environment.obstacles = _obstacles()
	return environment


static func _scenery() -> Array[SceneryPiece]:
	var pieces: Array[SceneryPiece] = [
		_piece(&"cottage_west", SceneryPiece.Kind.COTTAGE, Vector2(230.0, 168.0), Vector2(96.0, 52.0), 74.0, Color(0.62, 0.38, 0.24)),
		_piece(&"cottage_mid", SceneryPiece.Kind.COTTAGE, Vector2(640.0, 156.0), Vector2(110.0, 56.0), 82.0, Color(0.58, 0.34, 0.22)),
		_piece(&"cottage_east", SceneryPiece.Kind.COTTAGE, Vector2(1040.0, 174.0), Vector2(90.0, 50.0), 70.0, Color(0.66, 0.42, 0.26)),
		_piece(&"ruin_south", SceneryPiece.Kind.RUIN, Vector2(860.0, 630.0), Vector2(84.0, 46.0), 36.0, Color(0.42, 0.4, 0.36)),
		_piece(&"tree_west", SceneryPiece.Kind.TREE, Vector2(150.0, 260.0), Vector2(36.0, 28.0), 96.0, Color(0.22, 0.4, 0.2)),
		_piece(&"tree_east", SceneryPiece.Kind.TREE, Vector2(1160.0, 290.0), Vector2(40.0, 30.0), 108.0, Color(0.18, 0.36, 0.18)),
		_piece(&"tree_south", SceneryPiece.Kind.TREE, Vector2(180.0, 600.0), Vector2(34.0, 26.0), 88.0, Color(0.2, 0.38, 0.18)),
		_piece(&"tree_lane", SceneryPiece.Kind.TREE, Vector2(1120.0, 610.0), Vector2(32.0, 24.0), 92.0, Color(0.24, 0.42, 0.2)),
		_piece(&"fence_north_left", SceneryPiece.Kind.FENCE, Vector2(460.0, 300.0), Vector2(130.0, 16.0), 22.0, Color(0.4, 0.28, 0.16)),
		_piece(&"fence_north_right", SceneryPiece.Kind.FENCE, Vector2(820.0, 300.0), Vector2(130.0, 16.0), 22.0, Color(0.4, 0.28, 0.16)),
		_piece(&"fence_south", SceneryPiece.Kind.FENCE, Vector2(520.0, 500.0), Vector2(150.0, 16.0), 22.0, Color(0.38, 0.26, 0.14)),
		_piece(&"rock_west", SceneryPiece.Kind.ROCK, Vector2(260.0, 460.0), Vector2(30.0, 18.0), 16.0, Color(0.45, 0.44, 0.4)),
		_piece(&"rock_east", SceneryPiece.Kind.ROCK, Vector2(1000.0, 470.0), Vector2(26.0, 16.0), 14.0, Color(0.4, 0.4, 0.38)),
	]
	return pieces


static func _obstacles() -> Array[BattlefieldObstacle]:
	var wall := BattlefieldObstacle.new()
	wall.obstacle_id = &"north_wall"
	wall.area = Rect2(560.0, 188.0, 150.0, 24.0)
	var obstacles: Array[BattlefieldObstacle] = [wall]
	return obstacles


static func _piece(piece_id: StringName, kind: SceneryPiece.Kind, foot: Vector2, footprint: Vector2, body_height: float, tint: Color) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = kind
	piece.foot = foot
	piece.footprint = footprint
	piece.body_height = body_height
	piece.tint = tint
	return piece
