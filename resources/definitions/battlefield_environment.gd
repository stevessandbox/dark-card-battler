class_name BattlefieldEnvironment
extends Resource
## Layout and presentation data for one battlefield.
##
## Identified by id. Not a GameData category and not a unit definition.
## The battle view paints resolved_presentation() and does not special-case an
## environment by name. Obstacles are data only until a later milestone teaches
## soldiers about them. Textures are optional; empty means the primitive.

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var terrain_id: StringName = &"dry"
## Multiplier of the baseline arena. Width and height are independent.
## The resolved rectangle is gameplay data. This resource is not read by the simulation.
@export var arena_scale: Vector2 = Vector2.ONE
## Physical ground added on each side, as a fraction of the matching arena axis.
@export var ground_padding: Vector2 = Vector2(0.29, 0.28)
## Band the default camera keeps visible around the arena. Independent of the ground.
@export var composition_margin: Vector2 = Vector2(0.035, 0.06)
@export var ground_color: Color = Color(0.29, 0.38, 0.24, 1.0)
## Logical width and height of one ground cell. The grid starts at the padded
## ground's top-left, not at the world origin. Rendering only. Combat ignores it.
@export var ground_cell_size: float = 64.0
## One texture repeated on every cell. The flat colour remains the fallback.
@export var ground_texture: Texture2D
## When non-empty, cell (row, column) uses this list in row-major order, repeating.
## Empty keeps `ground_texture` on every cell.
@export var ground_cell_textures: Array[Texture2D] = []
## UV rectangles into `ground_texture`, one per cell, row-major, repeating.
## Used only when `ground_cell_textures` is empty. Empty means the whole texture.
@export var ground_cell_regions: Array[Rect2] = []
## Continuous surface. When the grass pair is set, the view blends these in
## world space instead of drawing one isolated texture per cell.
var surface_grass: Array[Texture2D] = []
var surface_dirt: Array[Texture2D] = []
var surface_mud: Array[Texture2D] = []
var surface_cobble: Array[Texture2D] = []
var surface_roads: Array[Rect2] = []
var surface_mud_rects: Array[Rect2] = []
var surface_cobble_rects: Array[Rect2] = []
## Distant layer behind the ground. Skipped when the colour is clear and the texture is empty.
@export var background_color: Color = Color(0.0, 0.0, 0.0, 0.0)
@export var background_texture: Texture2D
## Screen weather above the field. Skipped when the colour is clear and the texture is empty.
@export var atmosphere_color: Color = Color(0.0, 0.0, 0.0, 0.0)
@export var atmosphere_texture: Texture2D
## Optional single road, used when `roads` is empty.
@export var road_anchor: Vector2 = Vector2(0.5, 0.5)
@export var road_span: Vector2 = Vector2.ZERO
@export var road_texture: Texture2D
## Independently placed road stretches. When this is non-empty it replaces the single road.
@export var roads: Array[RoadSegment] = []
@export var road_color: Color = Color(0.45, 0.34, 0.22, 1.0)
@export var scenery: Array[SceneryPiece] = []
## Local ground patches. Empty leaves the field visually unchanged.
@export var surface_specs: Array[SurfaceConditionSpec] = []
@export var obstacles: Array[BattlefieldObstacle] = []


func resolved_arena() -> Rect2:
	return BattlefieldLayout.resolve_arena(arena_scale)


func resolved_margin() -> Vector2:
	return BattlefieldLayout.resolve_padding(resolved_arena(), composition_margin)


func resolved_ground() -> Rect2:
	return BattlefieldLayout.resolve_ground(resolved_arena(), ground_padding)


func resolved_roads() -> Array[Rect2]:
	var arena := resolved_arena()
	var rects: Array[Rect2] = []
	for road in roads:
		if road == null:
			continue
		var rect := BattlefieldLayout.resolve_road(arena, road.anchor, road.span)
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			rects.append(rect)
	if not rects.is_empty():
		return rects
	var single := BattlefieldLayout.resolve_road(arena, road_anchor, road_span)
	if single.size.x > 0.0 and single.size.y > 0.0:
		rects.append(single)
	return rects


## Layers the battle view can paint. `run_seed` and `encounter_id` choose scenery
## textures only. They do not move anchors or touch the simulation RNG.
func resolved_presentation(run_seed: int = 0, encounter_id: StringName = &"") -> EnvironmentPresentation:
	var presentation := EnvironmentPresentation.new()
	presentation.background_color = background_color
	presentation.background_texture = background_texture
	presentation.ground_rect = resolved_ground()
	presentation.ground_color = ground_color
	presentation.ground_cell_size = ground_cell_size
	presentation.ground_texture = ground_texture
	presentation.ground_cell_textures = ground_cell_textures
	presentation.ground_cell_regions = ground_cell_regions
	presentation.road_color = road_color
	presentation.atmosphere_color = atmosphere_color
	presentation.atmosphere_texture = atmosphere_texture
	var arena := resolved_arena()
	for road in roads:
		if road == null:
			continue
		var rect := BattlefieldLayout.resolve_road(arena, road.anchor, road.span)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		presentation.road_rects.append(rect)
		presentation.road_textures.append(road.texture)
	if presentation.road_rects.is_empty():
		var single := BattlefieldLayout.resolve_road(arena, road_anchor, road_span)
		if single.size.x > 0.0 and single.size.y > 0.0:
			presentation.road_rects.append(single)
			presentation.road_textures.append(road_texture)
	for piece in resolved_scenery():
		piece.selected_texture = piece.choose_texture(run_seed, encounter_id)
		piece.apply_variation(run_seed, encounter_id)
		presentation.scenery.append(piece)
	presentation.surface_conditions = SurfaceCondition.resolve(arena, surface_specs, run_seed, encounter_id)
	presentation.weather = WeatherState.resolve(run_seed, encounter_id, [])
	return presentation


func resolved_road() -> Rect2:
	var rects := resolved_roads()
	if rects.is_empty():
		return Rect2()
	return rects[0]


func resolved_scenery() -> Array[SceneryPiece]:
	var arena := resolved_arena()
	var resolved: Array[SceneryPiece] = []
	for piece in scenery:
		if piece == null:
			continue
		var copies := maxi(piece.repeat_count, 1)
		for index in copies:
			var copy := piece.duplicate() as SceneryPiece
			var anchor := piece.anchor + piece.spacing * float(index)
			copy.foot = BattlefieldLayout.resolve_point(arena, anchor, piece.outside_distance, piece.jitter, BattlefieldLayout.seed_for(piece.piece_id, index))
			if copies > 1:
				copy.piece_id = StringName("%s_%d" % [String(piece.piece_id), index])
			resolved.append(copy)
	return resolved


func resolved_obstacles() -> Array[BattlefieldObstacle]:
	var arena := resolved_arena()
	var resolved: Array[BattlefieldObstacle] = []
	for obstacle in obstacles:
		if obstacle == null:
			continue
		var copy := obstacle.duplicate() as BattlefieldObstacle
		if obstacle.area_size != Vector2.ZERO:
			copy.area = BattlefieldLayout.resolve_obstacle(arena, obstacle.anchor, obstacle.area_size)
		resolved.append(copy)
	return resolved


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
