class_name BattlefieldGrid
extends Node2D
## Square measurement grid for the battlefield ground.
##
## Lines are spaced by BattlefieldMeasure.PIXELS_PER_TILE in logical pixels and
## start at the arena's top-left. BattlefieldProjection draws them, so a
## vertical logical line leans with the ground shear and a horizontal line stays
## level. The grid starts hidden.


const LINE_COLOR := Color(0.86, 0.9, 0.78, 0.22)
const LINE_WIDTH := 1.0

## The battle view. Untyped so this node does not depend on the battle scene type.
var view


func _draw() -> void:
	if view == null:
		return
	var ground: BattlefieldProjection = view.projection
	var arena: Rect2 = view.battle_arena()
	for segment in logical_lines(arena):
		ground.draw_line(self, segment[0], segment[1], LINE_COLOR, LINE_WIDTH)


func toggle() -> void:
	visible = not visible
	queue_redraw()


## Logical segments from the arena's top-left, one tile apart. Each segment is
## two points. The far edges are included only when they land on a tile.
static func logical_lines(arena: Rect2) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var step := BattlefieldMeasure.PIXELS_PER_TILE
	if step <= 0.0 or arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return lines
	var columns := int(floor((arena.size.x + 0.001) / step))
	var rows := int(floor((arena.size.y + 0.001) / step))
	for column in columns + 1:
		var x := arena.position.x + float(column) * step
		if x > arena.end.x + 0.001:
			break
		lines.append(PackedVector2Array([Vector2(x, arena.position.y), Vector2(x, arena.end.y)]))
	for row in rows + 1:
		var y := arena.position.y + float(row) * step
		if y > arena.end.y + 0.001:
			break
		lines.append(PackedVector2Array([Vector2(arena.position.x, y), Vector2(arena.end.x, y)]))
	return lines


## The same segments after projection.project, for tests and inspection.
static func projected_lines(arena: Rect2, ground: BattlefieldProjection) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	if ground == null:
		return lines
	for segment in logical_lines(arena):
		lines.append(PackedVector2Array([ground.project(segment[0]), ground.project(segment[1])]))
	return lines
