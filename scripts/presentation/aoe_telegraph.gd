class_name AoeTelegraph
extends Node2D
## Painted landing mark for a committed splash.
##
## The simulation still owns the shot. This node only draws the rough circle
## on the ground point it was given, and takes it away when that shot ends.
## It does not move soldiers or choose a target.


const TEXTURE_PATH := "res://assets/art/white_x_target_marker.png"
## Painted centre and outer ink of the rough circle, in texture pixels.
## The canvas is 1536 by 1024. Corners are already clear, so the file is used
## as painted. The circle is a little wider than it is tall.
const PAINTED_CENTER := Vector2(760.0, 514.5)
const PAINTED_RADIUS := 536.0
const CANVAS_CENTER := Vector2(768.0, 512.0)
## White paint would hide the soldiers under a solid disc. This keeps the
## brush readable and lets the bodies show through.
const INK_ALPHA := 0.78
## Opening fade. The mark stays at full ink until the shot actually lands.
const FADE_SECONDS := 0.2
## Fade after impact, overlapping the impact dust. Not started early.
const FADE_OUT_SECONDS := 0.25

var projection: BattlefieldProjection
var _zones: Array[Dictionary] = []
var _texture: Texture2D


func zone_count() -> int:
	return _zones.size()


func has_zone(zone_id: int) -> bool:
	return not _zone(zone_id).is_empty()


func marker_position(zone_id: int) -> Vector2:
	var zone := _zone(zone_id)
	if zone.is_empty():
		return Vector2.INF
	var sprite: Sprite2D = zone["node"]
	return sprite.position


## Where the outer ink sits, one logical radius to the right of the mark.
func marker_edge(zone_id: int) -> Vector2:
	var zone := _zone(zone_id)
	if zone.is_empty():
		return Vector2.INF
	var sprite: Sprite2D = zone["node"]
	return sprite.transform * Vector2(PAINTED_RADIUS, 0.0)


func marker_alpha(zone_id: int) -> float:
	var zone := _zone(zone_id)
	if zone.is_empty():
		return -1.0
	var sprite: Sprite2D = zone["node"]
	return sprite.modulate.a


## Draws or keeps the mark while the shot is in the air. Opacity follows the
## opening fade only. Impact does not change it; begin_fade() does.
func show_zone(zone_id: int, point: Vector2, radius: float, delta: float = 0.0) -> void:
	if radius <= 0.0 or projection == null:
		hide_zone(zone_id)
		return
	var zone := _zone(zone_id)
	var sprite: Sprite2D
	if zone.is_empty():
		sprite = Sprite2D.new()
		sprite.name = "LandingZone"
		sprite.centered = true
		sprite.texture = _ink()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.offset = CANVAS_CENTER - PAINTED_CENTER
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
		sprite.z_index = 0
		add_child(sprite)
		zone = {"id": zone_id, "node": sprite, "point": point, "radius": radius, "age": 0.0, "leaving": false}
		_zones.append(zone)
	else:
		sprite = zone["node"]
		zone["point"] = point
		zone["radius"] = radius
		if not zone["leaving"]:
			zone["age"] = float(zone["age"]) + maxf(delta, 0.0)
	_place(sprite, point, radius)
	if zone["leaving"]:
		return
	sprite.modulate.a = INK_ALPHA * _fade_weight(float(zone["age"]), FADE_SECONDS)


## The shot has landed. Dust can start on this same moment. The mark then
## eases out and is removed when that fade finishes.
func begin_fade(zone_id: int) -> void:
	var zone := _zone(zone_id)
	if zone.is_empty() or zone["leaving"]:
		return
	zone["leaving"] = true
	zone["leave"] = 0.0
	var sprite: Sprite2D = zone["node"]
	zone["held"] = sprite.modulate.a


## Spends time on marks that are already leaving. In-flight marks are updated
## by show_zone(), so this does not start a fade on its own.
func advance(delta: float) -> void:
	var step := maxf(delta, 0.0)
	var finished: Array[int] = []
	for zone in _zones:
		if not zone["leaving"]:
			continue
		zone["leave"] = float(zone["leave"]) + step
		var sprite: Sprite2D = zone["node"]
		var remain := 1.0 - _fade_weight(float(zone["leave"]), FADE_OUT_SECONDS)
		sprite.modulate.a = float(zone["held"]) * remain
		if float(zone["leave"]) >= FADE_OUT_SECONDS - 0.0001:
			finished.append(int(zone["id"]))
	for zone_id in finished:
		hide_zone(zone_id)


func hide_zone(zone_id: int) -> void:
	for index in _zones.size():
		if int(_zones[index]["id"]) != zone_id:
			continue
		var sprite: Node = _zones[index]["node"]
		if is_instance_valid(sprite):
			sprite.queue_free()
		_zones.remove_at(index)
		return


func clear() -> void:
	for zone in _zones:
		var sprite: Node = zone["node"]
		if is_instance_valid(sprite):
			sprite.queue_free()
	_zones.clear()


func _fade_weight(span: float, window: float) -> float:
	var t := clampf(span / window, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _place(sprite: Sprite2D, point: Vector2, radius: float) -> void:
	var origin := projection.project(point, 0.0)
	var right := projection.project(point + Vector2(radius, 0.0), 0.0) - origin
	var down := projection.project(point + Vector2(0.0, radius), 0.0) - origin
	var span := maxf(PAINTED_RADIUS, 1.0)
	sprite.transform = Transform2D(right / span, down / span, origin)


func _ink() -> Texture2D:
	if _texture == null:
		_texture = load(TEXTURE_PATH)
	return _texture


func _zone(zone_id: int) -> Dictionary:
	for zone in _zones:
		if int(zone["id"]) == zone_id:
			return zone
	return {}
