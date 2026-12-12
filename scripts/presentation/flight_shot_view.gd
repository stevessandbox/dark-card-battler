extends Node2D
## Sprites for shots that carry their own artwork.
##
## The simulation owns the flight. This node poses that art with the same
## track, tangent, and ground clip as a Ballista bolt, then leaves the sprite
## lodged. It does not spawn dust, debris, or a splash mark. The texture comes
## from the shot, so a later weapon can reuse this without the Archer's arrow.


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
	lodged.material = _clip_for(shot.position)
	add_child(lodged)
	_lodged.append(lodged)
	_drop(shot.id)
	flying.queue_free()


## Leaves the arrow in the struck body, following that body as it moves.
## The head is pushed along the shaft so it sits inside the footprint.
## No ground clip: a miss still uses resolve().
func lodge_in_body(shot: Projectile, host: Node2D, embed_length: float) -> void:
	if shot == null or host == null:
		return
	var record := _record(shot.id)
	if record.is_empty():
		return
	_pose(record, shot)
	var flying: Sprite2D = record["node"]
	var lodged := _sprite(String(record["path"]))
	lodged.name = "LodgedShot"
	lodged.scale = flying.scale
	lodged.rotation = flying.rotation
	lodged.z_index = 0
	var sink := Vector2(cos(lodged.rotation), sin(lodged.rotation)) * embed_length
	lodged.position = host.to_local(flying.global_position) + sink
	host.add_child(lodged)
	_lodged.append(lodged)
	_drop(shot.id)
	flying.queue_free()


func present(shots: Array) -> void:
	var index := 0
	while index < _flights.size():
		var record: Dictionary = _flights[index]
		var shot := _shot(shots, int(record["id"]))
		if shot != null and shot.active:
			_pose(record, shot)
			index += 1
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


## True when this lodged sprite is parented to a body and has no ground clip.
func lodged_in_body(index: int) -> bool:
	var lodged := _lodged[index]
	return lodged.material == null and lodged.get_parent() != self


func lodged_global_position(index: int) -> Vector2:
	return _lodged[index].global_position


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


func _clip_for(impact: Vector2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(CLIP_SHADER)
	var ground_y := 0.0
	if projection != null:
		ground_y = projection.project(impact, 0.0).y
	material.set_shader_parameter("ground_y", ground_y)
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
