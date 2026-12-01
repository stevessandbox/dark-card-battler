class_name SceneryView
extends Node2D
## Draws one scenery piece. The node origin is the projected foot, so a
## y-sorted parent orders it with soldiers by the ground contact. The body
## rises straight up in view space and is not sheared with the ground.

var piece: SceneryPiece
var projection: BattlefieldProjection = BattlefieldProjection.new()


func setup(next_piece: SceneryPiece, shared: BattlefieldProjection) -> void:
	piece = next_piece
	projection = shared
	z_index = 1
	_place()
	queue_redraw()


func _process(_delta: float) -> void:
	_place()


func _place() -> void:
	if piece == null or projection == null:
		return
	position = projection.project(piece.foot)


## Upright artwork above the foot. The top is negative local Y.
func body_rect() -> Rect2:
	if piece == null:
		return Rect2()
	var scale := piece.visual_scale
	var width := maxf(piece.footprint.x * scale, 8.0)
	return Rect2(Vector2(-width * 0.5, -piece.body_height * scale), Vector2(width, piece.body_height * scale))


func _draw() -> void:
	if piece == null:
		return
	if piece.selected_texture != null:
		if not is_zero_approx(piece.rotation_degrees):
			draw_set_transform(Vector2.ZERO, deg_to_rad(piece.rotation_degrees), Vector2.ONE)
		draw_texture_rect(piece.selected_texture, body_rect(), false)
		return
	var shadow := _footprint_points()
	if shadow.size() >= 3:
		draw_colored_polygon(shadow, Color(piece.tint.r, piece.tint.g, piece.tint.b, 0.35))
	if not is_zero_approx(piece.rotation_degrees):
		draw_set_transform(Vector2.ZERO, deg_to_rad(piece.rotation_degrees), Vector2.ONE)
	match piece.kind:
		SceneryPiece.Kind.TREE:
			_draw_tree()
		SceneryPiece.Kind.FENCE:
			_draw_fence()
		SceneryPiece.Kind.ROCK:
			_draw_rock()
		SceneryPiece.Kind.RUIN:
			_draw_building(0.45)
		_:
			_draw_building(1.0)


func _footprint_points() -> PackedVector2Array:
	var half := piece.footprint * 0.5 * piece.visual_scale
	var origin := projection.project(piece.foot)
	var yaw: float = 0.0 if is_zero_approx(piece.rotation_degrees) else deg_to_rad(piece.rotation_degrees)
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	]
	var points := PackedVector2Array()
	for corner in corners:
		var turned := corner
		if not is_zero_approx(yaw):
			turned = corner.rotated(yaw)
		points.append(projection.project(piece.foot + turned) - origin)
	return points


func _draw_building(height_scale: float) -> void:
	var body := body_rect()
	body.size.y *= height_scale
	body.position.y = -body.size.y
	draw_rect(body, piece.tint)
	var roof := PackedVector2Array([
		Vector2(body.position.x - 6.0, body.position.y),
		Vector2(body.position.x + body.size.x * 0.5, body.position.y - 18.0),
		Vector2(body.end.x + 6.0, body.position.y),
	])
	draw_colored_polygon(roof, piece.tint.darkened(0.25))


func _draw_tree() -> void:
	var trunk := Rect2(Vector2(-6.0, -piece.body_height * 0.45), Vector2(12.0, piece.body_height * 0.45))
	draw_rect(trunk, Color(0.32, 0.22, 0.12))
	draw_circle(Vector2(0.0, -piece.body_height * 0.62), piece.footprint.x * 0.85, piece.tint)


func _draw_fence() -> void:
	var body := body_rect()
	draw_line(Vector2(body.position.x, -piece.body_height * 0.55), Vector2(body.end.x, -piece.body_height * 0.55), piece.tint, 3.0)
	var posts := 4
	for index in posts:
		var x := body.position.x + body.size.x * float(index) / float(posts - 1)
		draw_line(Vector2(x, 0.0), Vector2(x, -piece.body_height), piece.tint.darkened(0.15), 3.0)


func _draw_rock() -> void:
	draw_circle(Vector2(0.0, -piece.body_height * 0.45), piece.footprint.x * 0.45, piece.tint)
