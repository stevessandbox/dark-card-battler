extends RefCounted
## Village Outskirts. Painted trees, bushes, rocks, ground scatter, ruins,
## fences, stone walls, cottages, a watchtower, and a few village props.
##
## Most scenery stands inside the north and south bands or just past the edge.
## Two roads are decorative. The north wall is data only.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"village_outskirts"
	environment.display_name = "Village Outskirts"
	environment.description = "Cottages, trees, and shrubs around an open field."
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
		_prop(&"cottage_west", SceneryPiece.Kind.COTTAGE, Vector2(0.22, 0.24), 160.0, 36.0, &"north_cottages", _COTTAGE_TILE, Vector2(546.0, 421.0)),
		_prop(&"watchtower", SceneryPiece.Kind.DECOR, Vector2(0.50, 0.20), 208.0, 59.0, &"north_cottages", _WATCHTOWER, Vector2(236.0, 260.0)),
		_prop(&"crates_barrel", SceneryPiece.Kind.DECOR, Vector2(0.40, 0.22), 38.0, 14.0, &"north_cottages", _CRATES, Vector2(141.0, 99.0)),
		_prop(&"well_stone", SceneryPiece.Kind.DECOR, Vector2(0.62, 0.24), 68.0, 18.0, &"north_cottages", _WELL, Vector2(164.0, 180.0)),
		_prop(&"lantern_post", SceneryPiece.Kind.DECOR, Vector2(0.58, 0.18), 62.0, 12.0, &"north_cottages", _LANTERN, Vector2(88.0, 163.0)),
		_prop(&"signpost", SceneryPiece.Kind.DECOR, Vector2(0.14, 0.34), 61.0, 12.0, &"west_edge", _SIGNPOST, Vector2(106.0, 161.0)),
		_prop(&"market_stall", SceneryPiece.Kind.DECOR, Vector2(0.78, 0.36), 62.0, 18.0, &"east_yard", _MARKET, Vector2(200.0, 163.0)),
		_prop(&"cart_sacks", SceneryPiece.Kind.DECOR, Vector2(0.88, 0.38), 49.0, 16.0, &"east_yard", _CART, Vector2(214.0, 129.0)),
		_prop(&"woodpile_shelter", SceneryPiece.Kind.DECOR, Vector2(0.70, 0.36), 51.0, 16.0, &"east_yard", _WOODPILE, Vector2(181.0, 134.0)),
		_prop(&"banner_sun", SceneryPiece.Kind.DECOR, Vector2(0.94, 0.28), 76.0, 12.0, &"east_edge", _BANNER, Vector2(81.0, 200.0)),
		_prop(&"cottage_east", SceneryPiece.Kind.COTTAGE, Vector2(0.86, 0.12), 160.0, 36.0, &"north_cottages", _COTTAGE_THATCH, Vector2(680.0, 427.0)),
		_prop(&"fence_north", SceneryPiece.Kind.FENCE, Vector2(0.28, 0.32), 31.0, 14.0, &"north_fences", _FENCE_RAILS, Vector2(290.0, 82.0), Vector2(0.44, 0.0), 2),
		_tree(&"tree_west", Vector2(0.06, 0.18), 176.0, 50.0, &"flank_trees", _TREE_GREEN, Vector2(420.0, 331.0)),
		_tree(&"tree_north", Vector2(0.70, 0.10), 172.0, 38.0, &"north_edge", _TREE_GOLDEN, Vector2(293.0, 319.0)),
		_tree(&"tree_east", Vector2(0.92, 0.78), 216.0, 40.0, &"flank_trees", _TREE_EVERGREEN, Vector2(234.0, 345.0)),
		_prop(&"ruin_south", SceneryPiece.Kind.RUIN, Vector2(0.70, 0.88), 145.0, 36.0, &"south_edge", _RUIN_GATE, Vector2(553.0, 238.0)),
		_prop(&"ruin_stone_arch", SceneryPiece.Kind.RUIN, Vector2(0.20, 0.76), 125.0, 31.0, &"west_edge", _RUIN_ARCH, Vector2(408.0, 201.0)),
		_prop(&"ruin_overgrown_wall", SceneryPiece.Kind.RUIN, Vector2(0.82, 0.62), 112.0, 30.0, &"east_edge", _RUIN_WALL, Vector2(463.0, 183.0)),
		_tree(&"tree_south", Vector2(0.40, 1.04), 188.0, 44.0, &"south_edge", _TREE_RED, Vector2(311.0, 328.0)),
		_tree(&"tree_lane", Vector2(0.08, 0.78), 176.0, 28.0, &"south_edge", _TREE_BIRCH, Vector2(219.0, 342.0)),
		_prop(&"rock_north_west", SceneryPiece.Kind.ROCK, Vector2(0.10, 0.20), 22.0, 14.0, &"inner_corners", _ROCK_CLUSTER, Vector2(118.0, 61.0)),
		_prop(&"rock_north", SceneryPiece.Kind.ROCK, Vector2(0.34, 0.08), 36.0, 18.0, &"north_edge", _ROCK_MOSSY, Vector2(117.0, 95.0)),
		_prop(&"rock_north_east", SceneryPiece.Kind.ROCK, Vector2(0.90, 0.20), 36.0, 18.0, &"inner_corners", _ROCK_FORMATION, Vector2(120.0, 97.0)),
		_prop(&"rock_south_west", SceneryPiece.Kind.ROCK, Vector2(0.12, 0.84), 28.0, 16.0, &"inner_corners", _ROCK_STONES, Vector2(137.0, 91.0)),
		_prop(&"rock_south", SceneryPiece.Kind.ROCK, Vector2(0.56, 0.94), 46.0, 20.0, &"south_edge", _ROCK_ROUNDED, Vector2(152.0, 123.0)),
		_prop(&"rock_south_east", SceneryPiece.Kind.ROCK, Vector2(0.88, 0.84), 52.0, 16.0, &"inner_corners", _ROCK_STANDING, Vector2(115.0, 133.0)),
		_prop(&"bush_green", SceneryPiece.Kind.DECOR, Vector2(0.20, 0.16), 46.0, 18.0, &"north_edge", _BUSH_GREEN, Vector2(211.0, 154.0)),
		_prop(&"bush_white", SceneryPiece.Kind.DECOR, Vector2(0.96, 0.36), 44.0, 16.0, &"east_edge", _BUSH_WHITE, Vector2(200.0, 144.0)),
		_prop(&"bush_red", SceneryPiece.Kind.DECOR, Vector2(0.18, 0.64), 44.0, 16.0, &"west_edge", _BUSH_RED, Vector2(187.0, 146.0)),
		_prop(&"bush_yellow", SceneryPiece.Kind.DECOR, Vector2(0.58, 0.96), 42.0, 16.0, &"south_edge", _BUSH_YELLOW, Vector2(188.0, 142.0)),
		_prop(&"bush_purple", SceneryPiece.Kind.DECOR, Vector2(0.80, 0.24), 48.0, 18.0, &"north_edge", _BUSH_PURPLE, Vector2(189.0, 155.0)),
		_prop(&"bush_twig", SceneryPiece.Kind.DECOR, Vector2(0.30, 0.88), 50.0, 18.0, &"south_edge", _BUSH_TWIG, Vector2(181.0, 156.0)),
		_prop(&"tuft_01", SceneryPiece.Kind.DECOR, Vector2(0.05, 0.38), 18.0, 10.0, &"west_edge", _TUFT_01, Vector2(116.0, 81.0)),
		_prop(&"tuft_02", SceneryPiece.Kind.DECOR, Vector2(0.28, 0.05), 20.0, 10.0, &"north_edge", _TUFT_02, Vector2(116.0, 83.0)),
		_prop(&"tuft_03", SceneryPiece.Kind.DECOR, Vector2(0.44, 0.05), 19.0, 10.0, &"north_edge", _TUFT_03, Vector2(113.0, 94.0)),
		_prop(&"tuft_04", SceneryPiece.Kind.DECOR, Vector2(0.82, 0.34), 22.0, 10.0, &"east_edge", _TUFT_04, Vector2(102.0, 95.0)),
		_prop(&"tuft_05", SceneryPiece.Kind.DECOR, Vector2(0.05, 0.90), 18.0, 10.0, &"south_edge", _TUFT_05, Vector2(95.0, 79.0)),
		_prop(&"tuft_06", SceneryPiece.Kind.DECOR, Vector2(0.94, 0.64), 21.0, 10.0, &"east_edge", _TUFT_06, Vector2(123.0, 92.0)),
		_prop(&"flower_white", SceneryPiece.Kind.DECOR, Vector2(0.24, 0.32), 16.0, 8.0, &"west_edge", _FLOWER_WHITE, Vector2(102.0, 70.0)),
		_prop(&"flower_yellow", SceneryPiece.Kind.DECOR, Vector2(0.62, 0.16), 18.0, 8.0, &"north_edge", _FLOWER_YELLOW, Vector2(111.0, 79.0)),
		_prop(&"flower_pink", SceneryPiece.Kind.DECOR, Vector2(0.36, 0.78), 17.0, 8.0, &"south_edge", _FLOWER_PINK, Vector2(93.0, 76.0)),
		_prop(&"flower_purple", SceneryPiece.Kind.DECOR, Vector2(0.74, 0.68), 20.0, 8.0, &"east_edge", _FLOWER_PURPLE, Vector2(103.0, 85.0)),
		_prop(&"flower_single", SceneryPiece.Kind.DECOR, Vector2(0.50, 0.80), 18.0, 8.0, &"south_edge", _FLOWER_SINGLE, Vector2(120.0, 82.0)),
		_prop(&"flower_mushrooms", SceneryPiece.Kind.DECOR, Vector2(0.98, 0.52), 20.0, 8.0, &"east_edge", _MUSHROOMS, Vector2(99.0, 84.0)),
		_prop(&"stump_flat", SceneryPiece.Kind.DECOR, Vector2(0.22, 0.94), 40.0, 16.0, &"south_edge", _STUMP_FLAT, Vector2(163.0, 109.0)),
		_prop(&"stump_rooted", SceneryPiece.Kind.DECOR, Vector2(0.84, 0.96), 38.0, 16.0, &"south_edge", _STUMP_ROOTED, Vector2(174.0, 108.0)),
		_prop(&"log_west", SceneryPiece.Kind.DECOR, Vector2(0.03, 0.66), 28.0, 12.0, &"west_edge", _LOG, Vector2(209.0, 106.0)),
		_prop(&"branch_east", SceneryPiece.Kind.DECOR, Vector2(0.97, 0.88), 32.0, 12.0, &"east_edge", _BRANCH, Vector2(209.0, 124.0)),
		_prop(&"fence_cross_gate", SceneryPiece.Kind.FENCE, Vector2(0.08, 0.42), 39.0, 14.0, &"west_edge", _FENCE_GATE, Vector2(215.0, 102.0)),
		_prop(&"fence_collapsed", SceneryPiece.Kind.FENCE, Vector2(0.48, 0.96), 37.0, 14.0, &"south_edge", _FENCE_COLLAPSED, Vector2(235.0, 98.0)),
		_prop(&"wall_broken_short", SceneryPiece.Kind.FENCE, Vector2(0.42, 0.90), 49.0, 16.0, &"south_edge", _WALL_SHORT, Vector2(280.0, 130.0)),
		_prop(&"wall_ruined_long", SceneryPiece.Kind.FENCE, Vector2(0.66, 0.98), 48.0, 16.0, &"south_edge", _WALL_LONG, Vector2(369.0, 126.0)),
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


const _TREE_GREEN: Texture2D = preload("res://assets/environment/solace/vegetation/trees/tree_deciduous_green.png")
const _TREE_GOLDEN: Texture2D = preload("res://assets/environment/solace/vegetation/trees/tree_deciduous_golden.png")
const _TREE_RED: Texture2D = preload("res://assets/environment/solace/vegetation/trees/tree_deciduous_red.png")
const _TREE_BIRCH: Texture2D = preload("res://assets/environment/solace/vegetation/trees/tree_birch.png")
const _TREE_EVERGREEN: Texture2D = preload("res://assets/environment/solace/vegetation/trees/tree_evergreen.png")
const _BUSH_GREEN: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_leafy_green.png")
const _BUSH_WHITE: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_flower_white.png")
const _BUSH_RED: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_berry_red.png")
const _BUSH_YELLOW: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_flower_yellow.png")
const _BUSH_PURPLE: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_flower_purple.png")
const _BUSH_TWIG: Texture2D = preload("res://assets/environment/solace/vegetation/bushes/bush_twig.png")
const _ROCK_CLUSTER: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_cluster_small.png")
const _ROCK_MOSSY: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_boulder_mossy.png")
const _ROCK_FORMATION: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_formation.png")
const _ROCK_STONES: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_stones.png")
const _ROCK_STANDING: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_standing.png")
const _ROCK_ROUNDED: Texture2D = preload("res://assets/environment/solace/vegetation/rocks/rock_boulder_rounded.png")
const _TUFT_01: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_01.png")
const _TUFT_02: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_02.png")
const _TUFT_03: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_03.png")
const _TUFT_04: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_04.png")
const _TUFT_05: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_05.png")
const _TUFT_06: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/grass_tuft_06.png")
const _FLOWER_WHITE: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/flowers_white.png")
const _FLOWER_YELLOW: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/flowers_yellow.png")
const _FLOWER_PINK: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/flowers_pink.png")
const _FLOWER_PURPLE: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/flowers_purple.png")
const _FLOWER_SINGLE: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/flower_single.png")
const _MUSHROOMS: Texture2D = preload("res://assets/environment/solace/vegetation/ground_cover/mushrooms.png")
const _STUMP_FLAT: Texture2D = preload("res://assets/environment/solace/vegetation/wood/stump_flat.png")
const _STUMP_ROOTED: Texture2D = preload("res://assets/environment/solace/vegetation/wood/stump_rooted.png")
const _LOG: Texture2D = preload("res://assets/environment/solace/vegetation/wood/log_fallen.png")
const _BRANCH: Texture2D = preload("res://assets/environment/solace/vegetation/wood/branch_fallen.png")
const _COTTAGE_TILE: Texture2D = preload("res://assets/environment/solace/buildings/cottages/cottage_timber_roof_tile.png")
const _COTTAGE_THATCH: Texture2D = preload("res://assets/environment/solace/buildings/cottages/cottage_thatched_roof.png")
const _RUIN_ARCH: Texture2D = preload("res://assets/environment/solace/buildings/ruins/ruin_stone_arch.png")
const _RUIN_GATE: Texture2D = preload("res://assets/environment/solace/buildings/ruins/ruin_broken_gate.png")
const _RUIN_WALL: Texture2D = preload("res://assets/environment/solace/buildings/ruins/ruin_overgrown_wall.png")
const _FENCE_RAILS: Texture2D = preload("res://assets/environment/solace/buildings/fences/fence_rails.png")
const _FENCE_GATE: Texture2D = preload("res://assets/environment/solace/buildings/fences/fence_cross_gate.png")
const _FENCE_COLLAPSED: Texture2D = preload("res://assets/environment/solace/buildings/fences/fence_collapsed.png")
const _WALL_SHORT: Texture2D = preload("res://assets/environment/solace/buildings/walls/wall_broken_short.png")
const _WALL_LONG: Texture2D = preload("res://assets/environment/solace/buildings/walls/wall_ruined_long.png")
const _WATCHTOWER: Texture2D = preload("res://assets/environment/solace/buildings/watchtower/watchtower.png")
const _CRATES: Texture2D = preload("res://assets/environment/solace/props/storage/crates_barrel.png")
const _WELL: Texture2D = preload("res://assets/environment/solace/props/well/well_stone.png")
const _LANTERN: Texture2D = preload("res://assets/environment/solace/props/lighting/lantern_post.png")
const _SIGNPOST: Texture2D = preload("res://assets/environment/solace/props/signage/signpost.png")
const _MARKET: Texture2D = preload("res://assets/environment/solace/props/market/market_stall.png")
const _CART: Texture2D = preload("res://assets/environment/solace/props/storage/cart_sacks.png")
const _WOODPILE: Texture2D = preload("res://assets/environment/solace/props/storage/woodpile_shelter.png")
const _BANNER: Texture2D = preload("res://assets/environment/solace/props/signage/banner_sun.png")


## Width follows the sprite aspect so the painted tree is not stretched.
static func _tree(piece_id: StringName, anchor: Vector2, body_height: float, depth: float, zone: StringName, texture: Texture2D, pixels: Vector2) -> SceneryPiece:
	return _prop(piece_id, SceneryPiece.Kind.TREE, anchor, body_height, depth, zone, texture, pixels)


## Width follows the sprite aspect so the painted prop is not stretched.
static func _prop(piece_id: StringName, kind: SceneryPiece.Kind, anchor: Vector2, body_height: float, depth: float, zone: StringName, texture: Texture2D, pixels: Vector2, spacing: Vector2 = Vector2.ZERO, repeat_count: int = 1) -> SceneryPiece:
	var piece := _piece(piece_id, kind, anchor, Vector2(body_height * pixels.x / pixels.y, depth), body_height, Color.WHITE, zone, spacing, repeat_count)
	piece.texture = texture
	return piece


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
