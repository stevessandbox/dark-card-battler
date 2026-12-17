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
	environment.roads = _roads()
	environment.road_color = Color(0.45, 0.34, 0.22, 1.0)
	_assign_ground(environment)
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


const TILE_ROOT := "res://assets/environment/solace/ground/tiles/"


## Grass fills the field. Dirt follows the roads, with grassy dirt on the edges.
## A few mud and cobble patches break the grass up. The choice is presentation only.
static func _assign_ground(environment: BattlefieldEnvironment) -> void:
	var grass := _load_row("grass")
	var dirt := _load_row("dirt")
	var mud := _load_row("mud")
	var cobble := _load_row("cobblestone")
	environment.ground_texture = grass[0]
	var weighted: Array[Texture2D] = [
		grass[0], grass[0], grass[1], grass[1], grass[2],
		grass[0], grass[3], grass[1], grass[4], grass[5],
	]
	var arena := environment.resolved_arena()
	var mud_areas: Array[Rect2] = [
		BattlefieldLayout.resolve_road(arena, Vector2(0.30, 0.74), Vector2(0.10, 0.08)),
		BattlefieldLayout.resolve_road(arena, Vector2(0.72, 0.66), Vector2(0.08, 0.06)),
	]
	var cobble_areas: Array[Rect2] = [
		BattlefieldLayout.resolve_road(arena, Vector2(0.50, 0.18), Vector2(0.16, 0.08)),
		BattlefieldLayout.resolve_road(arena, Vector2(0.82, 0.22), Vector2(0.08, 0.06)),
	]
	var cells := EnvironmentPresentation.ground_cells(environment.resolved_ground(), environment.ground_cell_size)
	var columns := 1
	while columns < cells.size() and is_equal_approx(cells[columns].position.y, cells[0].position.y):
		columns += 1
	var assigned: Array[Texture2D] = []
	for index in cells.size():
		var cell: Rect2 = cells[index]
		var pick := _cell_pick(index % columns, int(index / columns))
		var tex: Texture2D = weighted[pick % weighted.size()]
		if _cover(cell, cobble_areas) > 0.35:
			tex = cobble[pick % cobble.size()]
		elif _cover(cell, mud_areas) > 0.35:
			tex = mud[pick % mud.size()]
		elif _cover(cell, environment.resolved_roads()) > 0.55:
			tex = dirt[pick % 3]
		elif _cover(cell, environment.resolved_roads()) > 0.12:
			tex = dirt[3 + pick % 3]
		assigned.append(tex)
	environment.ground_cell_textures = assigned
	environment.surface_grass = grass
	environment.surface_dirt = dirt
	environment.surface_mud = mud
	environment.surface_cobble = cobble
	environment.surface_roads = environment.resolved_roads()
	environment.surface_mud_rects = mud_areas
	environment.surface_cobble_rects = cobble_areas


static func _load_row(kind: String) -> Array[Texture2D]:
	var tiles: Array[Texture2D] = []
	for number in range(1, 7):
		tiles.append(load(TILE_ROOT + "%s_%02d.png" % [kind, number]))
	return tiles


static func _cell_pick(column: int, row: int) -> int:
	var mixed := column * 374761393 + row * 668265263
	mixed = (mixed ^ (mixed >> 13)) * 1274126177
	return absi(mixed)


static func _cover(cell: Rect2, areas: Array[Rect2]) -> float:
	var area := cell.size.x * cell.size.y
	if area <= 0.0:
		return 0.0
	var best := 0.0
	for patch in areas:
		var overlap := cell.intersection(patch)
		if overlap.size.x <= 0.0 or overlap.size.y <= 0.0:
			continue
		best = maxf(best, overlap.size.x * overlap.size.y / area)
	return best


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
