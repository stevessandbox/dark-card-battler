class_name EnvironmentPresentation
extends RefCounted
## Resolved visuals for one battlefield. Built from a BattlefieldEnvironment.
##
## BattleView paints these in LAYER_ORDER. Scenery is not a flat pass: those
## pieces are nodes in the y-sorted soldier layer, so a body can stand in front
## of a cottage. Combat never reads this object.
##
## A texture replaces the primitive for that surface only. Empty optional
## layers are skipped. Variant choice uses a local mix of the run seed, the
## encounter id and the piece id. It does not touch the session RNG.

const LAYER_ORDER: Array[StringName] = [
	&"background",
	&"ground",
	&"terrain",
	&"scenery",
	&"entities",
	&"atmosphere",
]

var background_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var background_texture: Texture2D
var ground_rect: Rect2 = Rect2()
var ground_color: Color = Color(0.29, 0.38, 0.24, 1.0)
var ground_cell_size: float = 64.0
var ground_texture: Texture2D
var ground_cell_textures: Array[Texture2D] = []
var ground_cell_regions: Array[Rect2] = []
var road_rects: Array[Rect2] = []
var road_color: Color = Color(0.45, 0.34, 0.22, 1.0)
var road_textures: Array[Texture2D] = []
var scenery: Array[SceneryPiece] = []
var surface_conditions: Array[SurfaceCondition] = []
var weather: WeatherState = null
var atmosphere_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var atmosphere_texture: Texture2D


func has_background() -> bool:
	return background_color.a > 0.0 or background_texture != null


func has_atmosphere() -> bool:
	return atmosphere_color.a > 0.0 or atmosphere_texture != null


## A signed fraction in -1..1. `channel` keeps position, rotation, scale and
## texture choice from collapsing onto the same number. No random generator.
static func unit_signed(run_seed: int, encounter_id: StringName, piece_id: StringName, channel: StringName) -> float:
	var mixed := _mix(run_seed, encounter_id, StringName("%s:%s" % [piece_id, channel]))
	var span := 1000003
	return float(posmod(mixed, span)) / float(span - 1) * 2.0 - 1.0


## Index into a variant list. The same seed, encounter and piece always match.
## A list of one or none does not vary. This does not use RandomNumberGenerator.
static func variant_index(run_seed: int, encounter_id: StringName, piece_id: StringName, count: int) -> int:
	if count <= 1:
		return 0
	return posmod(_mix(run_seed, encounter_id, piece_id), count)


static func draw_projected_texture(canvas: CanvasItem, projection: BattlefieldProjection, rect: Rect2, texture: Texture2D, uv_rect: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> void:
	if canvas == null or projection == null or texture == null:
		return
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var corners := PackedVector2Array([
		projection.project(rect.position),
		projection.project(Vector2(rect.end.x, rect.position.y)),
		projection.project(rect.end),
		projection.project(Vector2(rect.position.x, rect.end.y)),
	])
	var colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var uvs := PackedVector2Array([
		uv_rect.position,
		Vector2(uv_rect.end.x, uv_rect.position.y),
		uv_rect.end,
		Vector2(uv_rect.position.x, uv_rect.end.y),
	])
	canvas.draw_polygon(corners, colors, uvs, texture)


## Cells covering `bounds`, starting at its top-left. The last column and row
## are shorter when the bounds are not a multiple of the cell size.
static func ground_cells(bounds: Rect2, cell_size: float) -> Array[Rect2]:
	var cells: Array[Rect2] = []
	var step := cell_size if cell_size > 1.0 else 64.0
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return cells
	var columns := maxi(int(ceil((bounds.size.x - 0.001) / step)), 1)
	var rows := maxi(int(ceil((bounds.size.y - 0.001) / step)), 1)
	for row in rows:
		for column in columns:
			var origin := bounds.position + Vector2(float(column) * step, float(row) * step)
			if origin.x >= bounds.end.x - 0.001 or origin.y >= bounds.end.y - 0.001:
				continue
			var size := Vector2(minf(step, bounds.end.x - origin.x), minf(step, bounds.end.y - origin.y))
			if size.x <= 0.001 or size.y <= 0.001:
				continue
			cells.append(Rect2(origin, size))
	return cells


## UV of one cell inside a texture region. A partial cell crops the region.
## `region` defaults to the whole texture. Coordinates stay in UV space.
static func cell_uv(cell: Rect2, cell_size: float, region: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> Rect2:
	var step := cell_size if cell_size > 1.0 else 64.0
	var span := Vector2(cell.size.x / step, cell.size.y / step)
	return Rect2(region.position, Vector2(region.size.x * span.x, region.size.y * span.y))


## Half a logical pixel of overlap so projected edges do not leave a crack.
const CELL_OVERLAP := 0.5


## Paints `bounds` as projected cells. A cell texture list, when set, replaces
## the repeating texture. Otherwise `regions` pick UV rectangles from it.
static func draw_ground_grid(canvas: CanvasItem, projection: BattlefieldProjection, bounds: Rect2, cell_size: float, texture: Texture2D, cell_textures: Array[Texture2D] = [], cell_regions: Array[Rect2] = []) -> void:
	if canvas == null or projection == null:
		return
	if texture == null and cell_textures.is_empty():
		return
	var step := cell_size if cell_size > 1.0 else 64.0
	var cells := ground_cells(bounds, step)
	if cells.is_empty():
		return
	var columns := 1
	while columns < cells.size() and is_equal_approx(cells[columns].position.y, cells[0].position.y):
		columns += 1
	var rows := int(ceil(float(cells.size()) / float(columns)))
	for index in cells.size():
		var row := int(index / columns)
		var column := index % columns
		var cell: Rect2 = cells[index]
		var used := texture
		var region := Rect2(0.0, 0.0, 1.0, 1.0)
		if not cell_textures.is_empty():
			var chosen := cell_textures[index % cell_textures.size()]
			if chosen != null:
				used = chosen
		elif not cell_regions.is_empty():
			region = cell_regions[index % cell_regions.size()]
		if used == null:
			continue
		var left := CELL_OVERLAP if column > 0 else 0.0
		var right := CELL_OVERLAP if column + 1 < columns else 0.0
		var up := CELL_OVERLAP if row > 0 else 0.0
		var down := CELL_OVERLAP if row + 1 < rows else 0.0
		var drawn := Rect2(cell.position - Vector2(left, up), cell.size + Vector2(left + right, up + down))
		var uv := cell_uv(cell, step, region)
		uv.position -= Vector2(left / step * region.size.x, up / step * region.size.y)
		uv.size += Vector2((left + right) / step * region.size.x, (up + down) / step * region.size.y)
		draw_projected_texture(canvas, projection, drawn, used, uv)


static func _mix(run_seed: int, encounter_id: StringName, piece_id: StringName) -> int:
	var mixed := _fold(run_seed, String(encounter_id))
	return _fold(mixed, String(piece_id))


static func _fold(value: int, text: String) -> int:
	var mixed := value
	for index in text.length():
		mixed = int((mixed * 16777619) ^ text.unicode_at(index))
	return mixed
