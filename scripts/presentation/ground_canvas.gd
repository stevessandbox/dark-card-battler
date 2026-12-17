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
var surface_grass: Array[Texture2D] = []
var surface_dirt: Array[Texture2D] = []
var surface_mud: Array[Texture2D] = []
var surface_cobble: Array[Texture2D] = []
var surface_roads: Array[Rect2] = []
var surface_mud_rects: Array[Rect2] = []
var surface_cobble_rects: Array[Rect2] = []
var _surface: _ContinuousSurface
var _surface_material: ShaderMaterial


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	show_behind_parent = true
	var shader: Shader = load("res://assets/environment/solace/ground/solace_ground.gdshader")
	_surface_material = ShaderMaterial.new()
	_surface_material.shader = shader
	_surface = _ContinuousSurface.new()
	_surface.name = "ContinuousSurface"
	_surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_surface.material = _surface_material
	_surface.host = self
	add_child(_surface)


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
	_apply_surface()
	queue_redraw()
	if _surface != null:
		_surface.queue_redraw()


func set_surface(grass: Array[Texture2D], dirt: Array[Texture2D], mud: Array[Texture2D], cobble: Array[Texture2D], roads: Array[Rect2], mud_rects: Array[Rect2], cobble_rects: Array[Rect2]) -> void:
	if surface_grass == grass and surface_dirt == dirt and surface_mud == mud and surface_cobble == cobble and surface_roads == roads and surface_mud_rects == mud_rects and surface_cobble_rects == cobble_rects:
		return
	surface_grass = grass
	surface_dirt = dirt
	surface_mud = mud
	surface_cobble = cobble
	surface_roads = roads
	surface_mud_rects = mud_rects
	surface_cobble_rects = cobble_rects
	_apply_surface()
	if _surface != null:
		_surface.visible = _has_surface()
		_surface.queue_redraw()


func _has_surface() -> bool:
	return surface_grass.size() >= 2 and surface_dirt.size() >= 2 and not surface_mud.is_empty() and not surface_cobble.is_empty()


func _apply_surface() -> void:
	if _surface_material == null:
		return
	if not _has_surface():
		return
	_surface_material.set_shader_parameter("grass_a", surface_grass[0])
	_surface_material.set_shader_parameter("grass_b", surface_grass[min(1, surface_grass.size() - 1)])
	_surface_material.set_shader_parameter("dirt_core", surface_dirt[0])
	_surface_material.set_shader_parameter("dirt_edge", surface_dirt[min(4, surface_dirt.size() - 1)])
	_surface_material.set_shader_parameter("mud_tex", surface_mud[min(3, surface_mud.size() - 1)])
	_surface_material.set_shader_parameter("cobble_tex", surface_cobble[min(2, surface_cobble.size() - 1)])
	_surface_material.set_shader_parameter("ground_origin", ground_rect.position)
	_surface_material.set_shader_parameter("ground_size", ground_rect.size)
	_surface_material.set_shader_parameter("road_a", _rect_uniform(surface_roads, 0))
	_surface_material.set_shader_parameter("road_b", _rect_uniform(surface_roads, 1))
	_surface_material.set_shader_parameter("mud_a", _rect_uniform(surface_mud_rects, 0))
	_surface_material.set_shader_parameter("mud_b", _rect_uniform(surface_mud_rects, 1))
	_surface_material.set_shader_parameter("cobble_a", _rect_uniform(surface_cobble_rects, 0))
	_surface_material.set_shader_parameter("cobble_b", _rect_uniform(surface_cobble_rects, 1))


func _rect_uniform(rects: Array[Rect2], index: int) -> Vector4:
	if index >= rects.size():
		return Vector4.ZERO
	var rect := rects[index]
	return Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)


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
		if _surface != null:
			_surface.visible = false
		return
	if _has_surface():
		if _surface != null:
			_surface.visible = true
			_surface.queue_redraw()
		return
	if _surface != null:
		_surface.visible = false
	EnvironmentPresentation.draw_ground_grid(self, projection, ground_rect, cell_size, ground_texture, cell_textures, cell_regions)


class _ContinuousSurface extends Node2D:
	var host: GroundCanvas

	func _draw() -> void:
		if host == null or host.projection == null:
			return
		if host.ground_rect.size.x <= 0.0 or host.ground_rect.size.y <= 0.0:
			return
		var texture := host.surface_grass[0] if not host.surface_grass.is_empty() else host.ground_texture
		EnvironmentPresentation.draw_projected_texture(self, host.projection, host.ground_rect, texture)
