class_name GroundCanvas
extends Node2D
## Textured battlefield ground. Drawn behind the battle view's own canvas, so
## roads and the arena line stay above it and soldiers stay above those.
##
## Filtering is set here, on this node only. Character sprites are not children
## of it, so their nearest sampling is unchanged.


var projection: BattlefieldProjection
var visible_rect := Rect2()
var ground_rect := Rect2()
var fill := Color(0.17, 0.22, 0.17, 1.0)
var background_color := Color(0.0, 0.0, 0.0, 0.0)
var background_texture: Texture2D
var ground_texture: Texture2D
var cell_size := 64.0
var cell_textures: Array[Texture2D] = []
var cell_regions: Array[Rect2] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	show_behind_parent = true


func present(next_projection: BattlefieldProjection, next_visible: Rect2, next_ground: Rect2, next_fill: Color, next_background: Color, next_background_texture: Texture2D, next_texture: Texture2D, next_cell_size: float, next_cell_textures: Array[Texture2D], next_cell_regions: Array[Rect2]) -> void:
	var changed := projection != next_projection
	changed = changed or not visible_rect.is_equal_approx(next_visible)
	changed = changed or not ground_rect.is_equal_approx(next_ground)
	changed = changed or fill != next_fill
	changed = changed or background_color != next_background
	changed = changed or background_texture != next_background_texture
	changed = changed or ground_texture != next_texture
	changed = changed or not is_equal_approx(cell_size, next_cell_size)
	changed = changed or cell_textures != next_cell_textures
	changed = changed or cell_regions != next_cell_regions
	if not changed:
		return
	projection = next_projection
	visible_rect = next_visible
	ground_rect = next_ground
	fill = next_fill
	background_color = next_background
	background_texture = next_background_texture
	ground_texture = next_texture
	cell_size = next_cell_size
	cell_textures = next_cell_textures
	cell_regions = next_cell_regions
	queue_redraw()


func _draw() -> void:
	if projection == null:
		return
	var extent := visible_rect if visible_rect.size.x > 0.0 and visible_rect.size.y > 0.0 else ground_rect
	if extent.size.x <= 0.0 or extent.size.y <= 0.0:
		return
	if background_color.a > 0.0:
		projection.draw_rect(self, extent, background_color)
	if background_texture != null:
		EnvironmentPresentation.draw_projected_texture(self, projection, extent, background_texture)
	projection.draw_rect(self, extent, fill)
	if ground_rect.size.x <= 0.0 or ground_rect.size.y <= 0.0:
		return
	EnvironmentPresentation.draw_ground_grid(self, projection, ground_rect, cell_size, ground_texture, cell_textures, cell_regions)
