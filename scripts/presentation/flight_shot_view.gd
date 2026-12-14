extends Node2D
## Sprites for shots that carry their own artwork.
##
## The simulation owns the flight. This node poses that art with the same
## track, tangent, and ground clip as a Ballista bolt. A miss keeps the sprite
## lodged in the ground. A body hit removes it. A ground shot that names a
## settling range plays that range once and holds the last cell until its
## impact lifetime ends. The texture comes from the shot, so a later weapon
## can reuse this without the Archer's arrow.


const _BoltView = preload("res://scripts/presentation/ballista_shot_view.gd")
const CLIP_SHADER := "res://scripts/presentation/ballista_ground_clip.gdshader"
## Playback of a projectile sheet. Independent of how fast the shot travels.
const SHEET_FPS := 12.0
## A landed shot eases out, then the sprite is removed. Flight stays solid.
## Poison pools and slime patches are effects, so this fade does not touch them.
const LANDING_FADE := 0.35
## Bone-and-cloth sheet. The bone centre of each cell, and the painted shaft
## angle, keep the bone on the flight tangent while the cloth changes cell.
const BONE_SHEET := "res://assets/units/goblin/scumbucket/source/scumbucket_projectile.png"

var projection: BattlefieldProjection
var _flights: Array[Dictionary] = []
var _lodged: Array[Sprite2D] = []
var _debris: Array[Dictionary] = []
var _fading: Array[Dictionary] = []
var _debris_host: Node2D
static var _bone_offsets: Array[Vector2] = []
static var _bone_angles: Array[float] = []


func clear() -> void:
	for record in _flights:
		var node: Node = record["node"]
		if is_instance_valid(node):
			node.queue_free()
	for lodged in _lodged:
		if is_instance_valid(lodged):
			lodged.queue_free()
	for record in _debris:
		var pile: Node = record["node"]
		if is_instance_valid(pile):
			pile.queue_free()
	for record in _fading:
		var fading_node: Node = record["node"]
		if is_instance_valid(fading_node):
			fading_node.queue_free()
	_flights.clear()
	_lodged.clear()
	_debris.clear()
	_fading.clear()
	if _debris_host != null and is_instance_valid(_debris_host):
		_debris_host.queue_free()
		_debris_host = null


func tracks(projectile_id: int) -> bool:
	return not _record(projectile_id).is_empty()


func launch(shot: Projectile, muzzle: Vector2 = Vector2.INF) -> void:
	if shot == null or shot.sprite_path.is_empty() or tracks(shot.id):
		return
	var sprite := _sprite(shot)
	sprite.name = "FlightShot"
	sprite.z_index = 1
	add_child(sprite)
	var record := {"id": shot.id, "node": sprite, "path": shot.sprite_path, "muzzle": muzzle, "elapsed": 0.0}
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
	var lodged := Sprite2D.new()
	lodged.name = "LodgedShot"
	lodged.centered = true
	lodged.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lodged.texture = flying.texture
	lodged.region_enabled = flying.region_enabled
	lodged.region_rect = flying.region_rect
	lodged.scale = flying.scale
	lodged.position = flying.position
	lodged.rotation = flying.rotation
	lodged.z_index = 0
	lodged.material = _clip_for(shot)
	add_child(lodged)
	_lodged.append(lodged)
	_drop(shot.id)
	flying.queue_free()


## A body hit drops the flying sprite. A ground hit with no resting range fades
## in place. A ground landing with a settling range plays that range. Anything
## else lodges. The fade starts only once the shot has already landed.
func complete(shot: Projectile) -> void:
	if shot == null or not tracks(shot.id):
		return
	if shot.struck_id >= 0:
		release(shot)
		return
	if shot.hit and _has_settle(shot) and shot.sheet_rest_count <= 0:
		_begin_landing_fade(shot)
		return
	if _has_settle(shot) and shot.arrived and (not shot.hit or shot.sheet_rest_count > 0):
		_begin_debris(shot)
		return
	resolve(shot)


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


func present(shots: Array, delta: float = 0.0) -> void:
	var index := 0
	while index < _flights.size():
		var record: Dictionary = _flights[index]
		var shot := _shot(shots, int(record["id"]))
		if shot != null and shot.active:
			if _has_sheet(shot):
				record["elapsed"] = float(record["elapsed"]) + maxf(delta, 0.0)
			_pose(record, shot)
			index += 1
		elif shot != null:
			complete(shot)
		else:
			var node: Node = record["node"]
			if is_instance_valid(node):
				node.queue_free()
			_flights.remove_at(index)
	_advance_debris(delta)
	_advance_fading(delta)


func flight_count() -> int:
	return _flights.size()


func flight_rotation(index: int) -> float:
	return _flight_node(index).rotation


func flight_position(index: int) -> Vector2:
	return _flight_node(index).position


func flight_scale(index: int) -> float:
	return _flight_node(index).scale.x


## Centre of a larger sprite whose tip pixel stays on the flight-scale tip.
## Equal scales leave the posed centre where the flight scale already put it.
static func centre_around_tip(centre: Vector2, rotation: float, flight_scale: float, draw_scale: float, entry: Vector2) -> Vector2:
	var shown := draw_scale if draw_scale > 0.0 else flight_scale
	if is_equal_approx(shown, flight_scale):
		return centre
	var tip := centre + BallistaBolt.world_offset(rotation, flight_scale, entry)
	return tip - BallistaBolt.world_offset(rotation, shown, entry)


func flight_texture(index: int) -> String:
	var texture := _flight_node(index).texture
	if texture == null:
		return ""
	return texture.resource_path


func flight_region(index: int) -> Rect2:
	var sprite := _flight_node(index)
	if not sprite.region_enabled:
		return Rect2()
	return sprite.region_rect


func lodged_region(index: int) -> Rect2:
	var sprite := _lodged[index]
	if not sprite.region_enabled:
		return Rect2()
	return sprite.region_rect


func lodged_texture(index: int) -> String:
	var texture := _lodged[index].texture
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
	var frame := _shown_frame(record, shot)
	var art := shot.sprite_art_angle
	var pivot := Vector2.ZERO
	if _uses_bone(shot):
		art = bone_angle(frame)
		pivot = bone_offset(frame)
	var placed: Dictionary = _BoltView.pose(shot, projection, muzzle, shot.sprite_tail, shot.sprite_entry, art)
	var flight_scale := float(placed["scale"])
	var draw_scale := shot.drawn_scale if shot.drawn_scale > 0.0 else flight_scale
	var facing := float(placed["rotation"])
	sprite.position = centre_around_tip(placed["centre"], facing, flight_scale, draw_scale, shot.sprite_entry)
	sprite.position -= pivot.rotated(facing) * draw_scale
	sprite.rotation = facing
	sprite.scale = Vector2(draw_scale, draw_scale)
	sprite.visible = true
	if _has_sheet(shot) and sprite.texture != null:
		var size := Vector2i(sprite.texture.get_width(), sprite.texture.get_height())
		sprite.region_rect = sheet_region(shot.sprite_sheet_columns, shot.sprite_sheet_rows, frame, size)


## One cell of a projectile sheet. Frame 0 is the top-left cell.
static func sheet_region(columns: int, rows: int, frame: int, texture_size: Vector2i) -> Rect2:
	var across := maxi(columns, 1)
	var down := maxi(rows, 1)
	var count := across * down
	var index := posmod(frame, count)
	var cell_w := int(texture_size.x / float(across))
	var cell_h := int(texture_size.y / float(down))
	var column := index % across
	var row := int(float(index) / float(across))
	return Rect2(column * cell_w, row * cell_h, cell_w, cell_h)


func _sheet_index(elapsed: float, shot: Projectile) -> int:
	var count := shot.sprite_sheet_columns * shot.sprite_sheet_rows
	if count <= 1:
		return 0
	var loop_count := shot.sheet_loop_count if shot.sheet_loop_count > 0 else count
	var start := clampi(shot.sheet_loop_start, 0, count - 1)
	loop_count = mini(loop_count, count - start)
	if loop_count <= 1:
		return start
	return start + posmod(int(floor(elapsed * SHEET_FPS + 0.0001)), loop_count)


func _shown_frame(record: Dictionary, shot: Projectile) -> int:
	if bool(record.get("settling", false)):
		var ticks := int(floor(float(record["elapsed"]) * SHEET_FPS + 0.0001))
		if shot.sheet_rest_count > 0 and ticks >= shot.sheet_settle_count:
			var into := ticks - shot.sheet_settle_count
			return shot.sheet_rest_start + posmod(into, shot.sheet_rest_count)
		var span := maxi(shot.sheet_settle_count, 1)
		return shot.sheet_settle_start + mini(ticks, span - 1)
	return _sheet_index(float(record["elapsed"]), shot)


func _has_settle(shot: Projectile) -> bool:
	return _has_sheet(shot) and shot.sheet_settle_start >= 0 and shot.sheet_settle_count > 0


func _uses_bone(shot: Projectile) -> bool:
	return shot != null and shot.sprite_sheet == BONE_SHEET


func debris_count() -> int:
	return _debris.size()


func debris_alpha(index: int) -> float:
	return (_debris[index]["node"] as CanvasItem).modulate.a


func fading_count() -> int:
	return _fading.size()


func fading_alpha(index: int) -> float:
	return (_fading[index]["node"] as CanvasItem).modulate.a


func debris_position(index: int) -> Vector2:
	return (_debris[index]["node"] as Sprite2D).position


func debris_rotation(index: int) -> float:
	return (_debris[index]["node"] as Sprite2D).rotation


func debris_scale(index: int) -> float:
	return (_debris[index]["node"] as Sprite2D).scale.x


func debris_id(index: int) -> int:
	return int(_debris[index]["id"])


func debris_region(index: int) -> Rect2:
	var sprite := _debris[index]["node"] as Sprite2D
	if not sprite.region_enabled:
		return Rect2()
	return sprite.region_rect


func debris_parent_name() -> String:
	if _debris.is_empty():
		return ""
	var sprite: Node = _debris[0]["node"]
	if sprite.get_parent() == null:
		return ""
	return sprite.get_parent().name


## Cell offset of the bone centre, and the painted shaft angle.
## Both come from the sheet, so the cloth can move without dragging the bone.
static func bone_offset(frame: int) -> Vector2:
	_prepare_bone()
	return _bone_offsets[clampi(frame, 0, _bone_offsets.size() - 1)]


static func bone_angle(frame: int) -> float:
	_prepare_bone()
	return _bone_angles[clampi(frame, 0, _bone_angles.size() - 1)]


static func _prepare_bone() -> void:
	if not _bone_offsets.is_empty():
		return
	var offsets: Array[Vector2] = [
		Vector2(-0.4, -17.8), Vector2(-0.2, -21.5), Vector2(0.0, -25.7), Vector2(-0.9, -29.0), Vector2(1.2, -33.7),
		Vector2(3.1, -36.7), Vector2(3.4, -37.1), Vector2(0.8, -36.1), Vector2(3.2, -34.8), Vector2(4.4, -30.8),
		Vector2(6.9, -24.6), Vector2(7.4, -15.9), Vector2(4.1, 30.3), Vector2(-3.3, 26.2), Vector2(1.6, 24.3),
		Vector2(9.1, 27.9), Vector2(9.3, 38.7), Vector2(9.0, 36.4), Vector2(6.7, 38.5), Vector2(5.9, 38.5),
		Vector2(8.1, 38.4), Vector2(8.2, 38.4), Vector2(8.2, 38.4), Vector2(8.2, 38.4), Vector2(8.2, 38.4),
	]
	var degrees: Array[float] = [
		-23.0, -24.9, -25.7, -26.2, -25.2, -23.5, -21.1, -17.2, -12.6, -7.1,
		-2.7, 1.4, 1.7, -2.7, -5.4, -5.6, -6.2, -5.8, -5.8, -5.8, -5.7, -5.6, -5.6, -5.6, -5.6,
	]
	for index in offsets.size():
		_bone_offsets.append(offsets[index])
		_bone_angles.append(deg_to_rad(degrees[index]))


func _begin_debris(shot: Projectile) -> void:
	var record := _record(shot.id)
	if record.is_empty():
		return
	var sprite: Sprite2D = record["node"]
	var host := _ensure_debris_host()
	if host != null and sprite.get_parent() != host:
		sprite.reparent(host, true)
	sprite.z_index = 0
	record["shot"] = shot
	record["elapsed"] = 0.0
	record["settling"] = true
	record["held"] = false
	record["life"] = shot.impact_lifetime
	record["fading"] = false
	record["fade"] = 0.0
	sprite.modulate.a = 1.0
	_drop(shot.id)
	_debris.append(record)
	# One pose, at the impact. Later frames only change the cell.
	_pose(record, shot)
	if shot.sheet_rest_count > 0:
		record["flight_rotation"] = sprite.rotation


func _advance_debris(delta: float) -> void:
	var index := 0
	while index < _debris.size():
		var record: Dictionary = _debris[index]
		var shot: Projectile = record["shot"]
		if bool(record.get("fading", false)):
			record["fade"] = float(record["fade"]) + maxf(delta, 0.0)
			if _apply_landing_fade(record):
				_debris.remove_at(index)
				continue
			index += 1
			continue
		record["elapsed"] = float(record["elapsed"]) + maxf(delta, 0.0)
		var life := float(record["life"])
		if life <= 0.0:
			life = float(maxi(shot.sheet_settle_count, 1)) / SHEET_FPS
		if float(record["elapsed"]) >= life:
			record["fading"] = true
			record["fade"] = float(record["elapsed"]) - life
			record["elapsed"] = life
			record["held"] = true
			if _apply_landing_fade(record):
				_debris.remove_at(index)
				continue
			index += 1
			continue
		if shot != null and is_instance_valid(record["node"]) and not bool(record.get("held", false)):
			var frame := _shown_frame(record, shot)
			_show_frame(record["node"], shot, frame)
			_settle_resting_vessel(record, shot)
			var last := shot.sheet_settle_start + shot.sheet_settle_count - 1
			if shot.sheet_rest_count <= 0 and frame >= last:
				record["held"] = true
		index += 1


## The impact frames already paint the pot falling onto its side, opening upward.
## Flight may follow the arc. The crash eases back to that painted rest, then stops.
func _settle_resting_vessel(record: Dictionary, shot: Projectile) -> void:
	if shot.sheet_rest_count <= 0 or bool(record.get("settled", false)) or not record.has("flight_rotation"):
		return
	var ticks := int(floor(float(record["elapsed"]) * SHEET_FPS + 0.0001))
	var span := maxi(shot.sheet_settle_count, 1)
	var sprite: Sprite2D = record["node"]
	sprite.rotation = lerp_angle(float(record["flight_rotation"]), 0.0, clampf(float(ticks) / float(span), 0.0, 1.0))
	if ticks >= span:
		sprite.rotation = 0.0
		record["settled"] = true


## A ground hit that does not play a resting rag still leaves the landed
## drawing, then eases it out. It is not debris and it does not replay the settle.
func _begin_landing_fade(shot: Projectile) -> void:
	var record := _record(shot.id)
	if record.is_empty():
		return
	var sprite: CanvasItem = record["node"]
	sprite.modulate.a = 1.0
	_drop(shot.id)
	_fading.append({"node": sprite, "fade": 0.0})


func _advance_fading(delta: float) -> void:
	var index := 0
	while index < _fading.size():
		var record: Dictionary = _fading[index]
		record["fade"] = float(record["fade"]) + maxf(delta, 0.0)
		if _apply_landing_fade(record):
			_fading.remove_at(index)
			continue
		index += 1


## True once the sprite has finished easing out and has been freed.
func _apply_landing_fade(record: Dictionary) -> bool:
	var node: CanvasItem = record["node"]
	var fade := float(record["fade"])
	if not is_instance_valid(node) or fade >= LANDING_FADE:
		if is_instance_valid(node):
			node.queue_free()
		return true
	var along := clampf(fade / LANDING_FADE, 0.0, 1.0)
	node.modulate.a = 1.0 - smoothstep(0.0, 1.0, along)
	return false


func _ensure_debris_host() -> Node2D:
	if _debris_host != null and is_instance_valid(_debris_host):
		return _debris_host
	var stage := get_parent()
	if stage == null:
		return null
	_debris_host = Node2D.new()
	_debris_host.name = "SludgeDebris"
	# With the ground pools: after the battlefield fill, before the soldiers.
	_debris_host.z_index = 0
	stage.add_child(_debris_host)
	stage.move_child(_debris_host, 0)
	return _debris_host


func _exit_tree() -> void:
	if _debris_host != null and is_instance_valid(_debris_host):
		_debris_host.queue_free()
		_debris_host = null


func _show_frame(sprite: Sprite2D, shot: Projectile, frame: int) -> void:
	if sprite.texture == null:
		return
	var size := Vector2i(sprite.texture.get_width(), sprite.texture.get_height())
	sprite.region_rect = sheet_region(shot.sprite_sheet_columns, shot.sprite_sheet_rows, frame, size)


func _has_sheet(shot: Projectile) -> bool:
	return shot != null and not shot.sprite_sheet.is_empty() and shot.sprite_sheet_columns > 0 and shot.sprite_sheet_rows > 0


func _sprite(shot: Projectile) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _has_sheet(shot):
		sprite.texture = load(shot.sprite_sheet)
		sprite.region_enabled = true
		if sprite.texture != null:
			var size := Vector2i(sprite.texture.get_width(), sprite.texture.get_height())
			sprite.region_rect = sheet_region(shot.sprite_sheet_columns, shot.sprite_sheet_rows, 0, size)
	else:
		sprite.texture = load(shot.sprite_path)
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
