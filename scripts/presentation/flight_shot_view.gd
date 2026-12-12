extends Node2D
## Sprites for shots that carry their own artwork.
##
## The simulation owns the flight. This node poses that art with the same
## track, tangent, and ground clip as a Ballista bolt. A miss keeps the sprite
## lodged in the ground. A body hit removes it. It does not spawn dust, debris,
## or a splash mark. The texture comes from the shot, so a later weapon can
## reuse this without the Archer's arrow.


const _BoltView = preload("res://scripts/presentation/ballista_shot_view.gd")
const CLIP_SHADER := "res://scripts/presentation/ballista_ground_clip.gdshader"

var projection: BattlefieldProjection
var _flights: Array[Dictionary] = []
var _lodged: Array[Sprite2D] = []


func clear() -> void:
	for record in _flights:
		var node: Node = record["node"]
		if is_instance_valid(node):
			node.queue_free()
	for lodged in _lodged:
		if is_instance_valid(lodged):
			lodged.queue_free()
	_flights.clear()
	_lodged.clear()


func tracks(projectile_id: int) -> bool:
	return not _record(projectile_id).is_empty()


func launch(shot: Projectile, muzzle: Vector2 = Vector2.INF) -> void:
	if shot == null or shot.sprite_path.is_empty() or tracks(shot.id):
		return
	var sprite := _sprite(shot.sprite_path)
	sprite.name = "FlightShot"
	sprite.z_index = 1
	add_child(sprite)
	var record := {"id": shot.id, "node": sprite, "path": shot.sprite_path, "muzzle": muzzle}
	_flights.append(record)
	_pose(record, shot)


func resolve(shot: Projectile) -> void:
	if shot == null:
		return
	var record := _record(shot.id)
	if record.is_empty():
		return
	_pose(record, shot)
	var flying: Sprite2D = record["node"]
	var lodged := _sprite(String(record["path"]))
	lodged.name = "LodgedShot"
	lodged.scale = flying.scale
	lodged.position = flying.position
	lodged.rotation = flying.rotation
	lodged.z_index = 0
	lodged.material = _clip_for(shot)
	add_child(lodged)
	_lodged.append(lodged)
	_drop(shot.id)
	flying.queue_free()


## A body hit is spent. The sprite goes with it. A miss still uses resolve().
func release(shot: Projectile) -> void:
	if shot == null:
		return
	var record := _record(shot.id)
	if record.is_empty():
		return
	var flying: Node = record["node"]
	if is_instance_valid(flying):
		flying.queue_free()
	_drop(shot.id)


func present(shots: Array) -> void:
	var index := 0
	while index < _flights.size():
		var record: Dictionary = _flights[index]
		var shot := _shot(shots, int(record["id"]))
		if shot != null and shot.active:
			_pose(record, shot)
			index += 1
		elif shot != null and shot.struck_id >= 0:
			release(shot)
		elif shot != null:
			resolve(shot)
		else:
			var node: Node = record["node"]
			if is_instance_valid(node):
				node.queue_free()
			_flights.remove_at(index)


func flight_count() -> int:
	return _flights.size()


func flight_rotation(index: int) -> float:
	return _flight_node(index).rotation


func flight_texture(index: int) -> String:
	var texture := _flight_node(index).texture
	if texture == null:
		return ""
	return texture.resource_path


func lodged_count() -> int:
	return _lodged.size()


func lodged_rotation(index: int) -> float:
	return _lodged[index].rotation


func lodged_ground_y(index: int) -> float:
	var material := _lodged[index].material as ShaderMaterial
	if material == null:
		return 0.0
	return float(material.get_shader_parameter("ground_y"))


func _pose(record: Dictionary, shot: Projectile) -> void:
	var sprite: Sprite2D = record["node"]
	var muzzle: Vector2 = record["muzzle"] if record.has("muzzle") else Vector2.INF
	var placed: Dictionary = _BoltView.pose(shot, projection, muzzle, shot.sprite_tail, shot.sprite_entry, shot.sprite_art_angle)
	sprite.position = placed["centre"]
	sprite.rotation = placed["rotation"]
	sprite.scale = Vector2(placed["scale"], placed["scale"])
	sprite.visible = true


func _sprite(path: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = true
	sprite.texture = load(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


## 1 keeps the upper side of the ground line. -1 keeps the lower side, which
## is where the shaft sits when the tip is traveling up the screen.
static func clip_sign_for(arrival_angle: float) -> float:
	return -1.0 if sin(arrival_angle) < 0.0 else 1.0


func _clip_for(shot: Projectile) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(CLIP_SHADER)
	var ground_y := 0.0
	if projection != null:
		ground_y = projection.project(shot.position, 0.0).y
	material.set_shader_parameter("ground_y", ground_y)
	if shot.directional_clip and projection != null:
		var arrival := _BoltView.track_angle(shot, projection, shot.progress, Vector2.ZERO)
		material.set_shader_parameter("clip_sign", clip_sign_for(arrival))
	return material


func _drop(projectile_id: int) -> void:
	for index in _flights.size():
		if int(_flights[index]["id"]) == projectile_id:
			_flights.remove_at(index)
			return


func _record(projectile_id: int) -> Dictionary:
	for record in _flights:
		if int(record["id"]) == projectile_id:
			return record
	return {}


func _flight_node(index: int) -> Sprite2D:
	return _flights[index]["node"]


func _shot(shots: Array, projectile_id: int) -> Projectile:
	for item in shots:
		var shot := item as Projectile
		if shot != null and shot.id == projectile_id:
			return shot
	return null
