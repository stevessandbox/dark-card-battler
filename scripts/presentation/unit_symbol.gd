class_name UnitSymbol
extends Control
## Compact stand-in for one unit family. A UnitData.icon replaces the drawing
## when artwork is assigned. Nothing here is encounter or combat state.

const SIZE := Vector2(36, 36)

var _unit: UnitData
var _on_field := false
var _in_reserve := false


func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(unit: UnitData) -> void:
	_unit = unit
	queue_redraw()


func set_status(on_field: bool, in_reserve: bool) -> void:
	_on_field = on_field
	_in_reserve = in_reserve
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.1, 0.11, 0.14, 1))
	if _unit != null and _unit.icon != null:
		draw_texture_rect(_unit.icon, rect.grow(-3), false)
	elif _unit != null:
		_draw_family(rect)
	var border := Color(1, 1, 1, 0.28)
	if _on_field:
		border = Color(0.45, 0.9, 0.5, 1)
	elif _in_reserve:
		border = Color(0.95, 0.78, 0.28, 1)
	draw_rect(rect, border, false, 2.0)
	if _on_field:
		draw_rect(Rect2(size.x - 9, size.y - 9, 6, 6), Color(0.45, 0.9, 0.5))
	elif _in_reserve:
		draw_circle(Vector2(size.x - 7, size.y - 7), 3.0, Color(0.95, 0.78, 0.28))
	elif _unit != null:
		var grip := Color(1, 1, 1, 0.4)
		draw_line(Vector2(5, 11), Vector2(5, size.y - 11), grip, 1.5)
		draw_line(Vector2(8, 11), Vector2(8, size.y - 11), grip, 1.5)


func _draw_family(rect: Rect2) -> void:
	var center := rect.size * 0.5
	var color := _unit.placeholder_color
	var family := String(_unit.id)
	if family == "footman":
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-8, -11),
			center + Vector2(8, -11),
			center + Vector2(10, -1),
			center + Vector2(0, 12),
			center + Vector2(-10, -1),
		]), color)
		draw_line(center + Vector2(0, -8), center + Vector2(0, 7), Color(0.92, 0.95, 1), 2.0)
	elif family == "goblin_grunt":
		var ear := color.darkened(0.15)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-8, -2),
			center + Vector2(-13, -10),
			center + Vector2(-3, -6),
		]), ear)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(8, -2),
			center + Vector2(13, -10),
			center + Vector2(3, -6),
		]), ear)
		draw_circle(center + Vector2(0, 2), 8.0, color)
		draw_circle(center + Vector2(-3, 1), 1.3, Color(0.08, 0.12, 0.05))
		draw_circle(center + Vector2(3, 1), 1.3, Color(0.08, 0.12, 0.05))
	elif family == "knight":
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, -12),
			center + Vector2(9, 0),
			center + Vector2(0, 12),
			center + Vector2(-9, 0),
		]), color)
		draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(0.95, 0.95, 0.9), 2.0)
		draw_line(center + Vector2(-4, 0), center + Vector2(4, 0), Color(0.95, 0.95, 0.9), 2.0)
	elif family == "veteran":
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-8, -10),
			center + Vector2(8, -10),
			center + Vector2(8, 8),
			center + Vector2(-8, 8),
		]), color)
		draw_line(center + Vector2(-4, -6), center + Vector2(-4, 4), Color(0.9, 0.92, 0.95), 2.0)
		draw_line(center + Vector2(4, -6), center + Vector2(4, 4), Color(0.9, 0.92, 0.95), 2.0)
	elif family == "warden":
		draw_line(center + Vector2(0, -12), center + Vector2(0, 12), color, 3.0)
		draw_line(center + Vector2(-7, -4), center + Vector2(7, -4), color, 3.0)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-6, 2),
			center + Vector2(6, 2),
			center + Vector2(7, 10),
			center + Vector2(-7, 10),
		]), color)
	elif family == "ravager":
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, -12),
			center + Vector2(8, 10),
			center + Vector2(-8, 10),
		]), color)
		draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(0.95, 0.85, 0.7), 2.0)
	else:
		draw_circle(center, 9.0, color)
		var letter := _unit.display_name.substr(0, 1)
		if letter == "":
			letter = family.substr(0, 1)
		var font := ThemeDB.fallback_font
		draw_string(font, center + Vector2(-5, 5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.05))
