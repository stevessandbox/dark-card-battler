extends RefCounted
## A wide clearing. The fighting height matches the baseline, so a column
## holds the same number of ranks. Four trees stand in the corners; the rest
## stay in the woods beyond the arena.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"forest_clearing"
	environment.display_name = "Forest Clearing"
	environment.description = "A wide open clearing ringed by trees. Placeholder geometry."
	environment.terrain_id = &"dry"
	environment.arena_scale = Vector2(1.15, 1.0)
	environment.ground_padding = Vector2(0.42, 0.36)
	environment.composition_margin = Vector2(0.03, 0.035)
	environment.ground_color = Color(0.16, 0.28, 0.16, 1.0)
	environment.road_anchor = Vector2(0.5, 0.5)
	environment.road_span = Vector2(1.0, 0.04)
	environment.road_color = Color(0.34, 0.28, 0.18, 1.0)
	environment.scenery = _scenery()
	return environment


static func _scenery() -> Array[SceneryPiece]:
	var pieces: Array[SceneryPiece] = [
		_tree(&"tree_north", Vector2(0.15, -0.04), Vector2(0.35, 0.0), 3, &"north_trees"),
		_tree(&"tree_south", Vector2(0.2, 1.05), Vector2(0.3, 0.0), 3, &"south_trees"),
		_tree(&"tree_west", Vector2(-0.045, 0.3), Vector2(0.0, 0.4), 2, &"west_trees"),
		_tree(&"tree_east", Vector2(1.045, 0.28), Vector2(0.0, 0.44), 2, &"east_trees"),
		_tree(&"tree_clearing_nw", Vector2(0.08, 0.14), Vector2.ZERO, 1, &"clearing_corners"),
		_tree(&"tree_clearing_ne", Vector2(0.92, 0.14), Vector2.ZERO, 1, &"clearing_corners"),
		_tree(&"tree_clearing_sw", Vector2(0.08, 0.86), Vector2.ZERO, 1, &"clearing_corners"),
		_tree(&"tree_clearing_se", Vector2(0.92, 0.86), Vector2.ZERO, 1, &"clearing_corners"),
	]
	return pieces


static func _tree(piece_id: StringName, anchor: Vector2, spacing: Vector2, repeat_count: int, zone: StringName) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = SceneryPiece.Kind.TREE
	piece.anchor = anchor
	piece.zone = zone
	piece.spacing = spacing
	piece.repeat_count = repeat_count
	piece.footprint = Vector2(36.0, 28.0)
	piece.body_height = 100.0
	piece.tint = Color(0.18, 0.36, 0.16, 1.0)
	return piece
