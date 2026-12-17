extends RefCounted
## Village Outskirts. Placeholder shapes on the fringe of the baseline field.
##
## Most scenery stands inside the north and south bands or just past the edge.
## Two roads are decorative. The north wall is data only.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"village_outskirts"
	environment.display_name = "Village Outskirts"
	environment.description = "Cottages and fences around an open field. Placeholder geometry."
	environment.terrain_id = &"dry"
	environment.arena_scale = Vector2(1.0, 1.0)
	environment.ground_padding = Vector2(0.18, 0.14)
	environment.composition_margin = Vector2(0.015, 0.02)
	environment.ground_color = Color(0.29, 0.38, 0.24, 1.0)
	environment.ground_cell_size = 64.0
	environment.ground_texture = load("res://assets/environment/solace/ground/solace_ground_placeholder.png")
	environment.roads = _roads()
	environment.road_color = Color(0.45, 0.34, 0.22, 1.0)
	environment.scenery = _scenery()
	environment.obstacles = _obstacles()
	return environment


static func _scenery() -> Array[SceneryPiece]:
	var pieces: Array[SceneryPiece] = [
		_piece(&"cottage_west", SceneryPiece.Kind.COTTAGE, Vector2(0.14, 0.10), Vector2(96.0, 52.0), 74.0, Color(0.62, 0.38, 0.24), &"north_cottages"),
		_piece(&"cottage_mid", SceneryPiece.Kind.COTTAGE, Vector2(0.50, -0.03), Vector2(110.0, 56.0), 82.0, Color(0.58, 0.34, 0.22), &"north_cottages"),
		_piece(&"cottage_east", SceneryPiece.Kind.COTTAGE, Vector2(0.86, 0.12), Vector2(90.0, 50.0), 70.0, Color(0.66, 0.42, 0.26), &"north_cottages"),
		_piece(&"fence_north", SceneryPiece.Kind.FENCE, Vector2(0.28, 0.16), Vector2(130.0, 16.0), 22.0, Color(0.4, 0.28, 0.16), &"north_fences", Vector2(0.44, 0.0), 2),
		_piece(&"tree_west", SceneryPiece.Kind.TREE, Vector2(0.08, 0.22), Vector2(36.0, 28.0), 96.0, Color(0.22, 0.4, 0.2), &"flank_trees"),
		_piece(&"tree_east", SceneryPiece.Kind.TREE, Vector2(0.92, 0.78), Vector2(40.0, 30.0), 108.0, Color(0.18, 0.36, 0.18), &"flank_trees"),
		_piece(&"ruin_south", SceneryPiece.Kind.RUIN, Vector2(0.70, 0.88), Vector2(84.0, 46.0), 36.0, Color(0.42, 0.4, 0.36), &"south_edge"),
		_piece(&"tree_south", SceneryPiece.Kind.TREE, Vector2(0.40, 1.04), Vector2(34.0, 26.0), 88.0, Color(0.2, 0.38, 0.18), &"south_edge"),
		_piece(&"tree_lane", SceneryPiece.Kind.TREE, Vector2(0.08, 0.78), Vector2(32.0, 24.0), 92.0, Color(0.24, 0.42, 0.2), &"south_edge"),
		_piece(&"rock_north_west", SceneryPiece.Kind.ROCK, Vector2(0.10, 0.20), Vector2(30.0, 18.0), 16.0, Color(0.45, 0.44, 0.4), &"inner_corners"),
		_piece(&"rock_north_east", SceneryPiece.Kind.ROCK, Vector2(0.90, 0.20), Vector2(26.0, 16.0), 14.0, Color(0.4, 0.4, 0.38), &"inner_corners"),
		_piece(&"rock_south_west", SceneryPiece.Kind.ROCK, Vector2(0.12, 0.84), Vector2(28.0, 16.0), 14.0, Color(0.42, 0.41, 0.38), &"inner_corners"),
		_piece(&"rock_south_east", SceneryPiece.Kind.ROCK, Vector2(0.88, 0.84), Vector2(24.0, 16.0), 12.0, Color(0.4, 0.39, 0.36), &"inner_corners"),
	]
	return pieces


static func _obstacles() -> Array[BattlefieldObstacle]:
	var wall := BattlefieldObstacle.new()
	wall.obstacle_id = &"north_wall"
	wall.anchor = Vector2(0.5, -0.03)
	wall.area_size = Vector2(150.0, 24.0)
	var obstacles: Array[BattlefieldObstacle] = [wall]
	return obstacles


static func _roads() -> Array[RoadSegment]:
	var roads: Array[RoadSegment] = [
		_road(Vector2(0.5, 0.5), Vector2(1.0, 0.07)),
		_road(Vector2(0.14, 0.28), Vector2(0.025, 0.36)),
	]
	return roads


static func _road(anchor: Vector2, span: Vector2) -> RoadSegment:
	var road := RoadSegment.new()
	road.anchor = anchor
	road.span = span
	return road


static func _piece(piece_id: StringName, kind: SceneryPiece.Kind, anchor: Vector2, footprint: Vector2, body_height: float, tint: Color, zone: StringName = &"", spacing: Vector2 = Vector2.ZERO, repeat_count: int = 1) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = kind
	piece.anchor = anchor
	piece.zone = zone
	piece.spacing = spacing
	piece.repeat_count = repeat_count
	piece.footprint = footprint
	piece.body_height = body_height
	piece.tint = tint
	return piece
