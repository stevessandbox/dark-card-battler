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
var ground_texture: Texture2D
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


static func draw_projected_texture(canvas: CanvasItem, projection: BattlefieldProjection, rect: Rect2, texture: Texture2D) -> void:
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
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)])
	canvas.draw_polygon(corners, colors, uvs, texture)


static func _mix(run_seed: int, encounter_id: StringName, piece_id: StringName) -> int:
	var mixed := _fold(run_seed, String(encounter_id))
	return _fold(mixed, String(piece_id))


static func _fold(value: int, text: String) -> int:
	var mixed := value
	for index in text.length():
		mixed = int((mixed * 16777619) ^ text.unicode_at(index))
	return mixed
