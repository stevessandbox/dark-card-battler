extends Node2D
## Ballista bolts for a fight that is already running.
##
## The simulation owns the shot. This node only poses the existing artwork on
## that shot's position and progress, then leaves the lodged bolt and dust
## where the shot resolved. It does not move soldiers or apply damage.


const CLOUD_SCALE := 0.383
const REMNANT_SCALE := 0.425
const CLIP_SHADER := "res://scripts/presentation/ballista_ground_clip.gdshader"
## Same mouth measured for the development preview. File 6's groove ends here.
const MUZZLE_PIXEL := Vector2(213.0, 99.0)
const FRAME_CENTER := Vector2(128.0, 128.0)
const TAIL_LOCAL := Vector2(-BallistaBolt.VISIBLE_HALF_LENGTH, 0.0)

var projection: BattlefieldProjection
var _flights: Array[Dictionary] = []
var _lodged: Array[Sprite2D] = []
var _dust: Array[BallistaImpactDust] = []
## Ground scatter for each impact. It lives on the stage, under the soldiers,
## and outlives the impact cloud. Restart and teardown remove it.
var _remnants: Node2D
## Splash mark for each bolt still in the air. It sits on the stage, under
## the soldiers and the bolt, and leaves when that shot resolves.
var _telegraph: AoeTelegraph


static func muzzle_on(view: Node2D) -> Vector2:
	if view == null or not is_instance_valid(view):
		return Vector2.INF
	var body := view.get_node_or_null("UnitSprite") as UnitBattleSprite
	if body == null:
		return Vector2.INF
	var pixel := MUZZLE_PIXEL - FRAME_CENTER
	if body.flip_h:
		pixel.x = -pixel.x
	return view.position + body.position + pixel * body.scale


## Centre, rotation, and the body point that rides the simulation track.
## `muzzle` is the live sprite mouth at release. An unusable muzzle leaves the
## tail on the simulation's own launch point.
## `tail` and `entry` are texture points from the sprite centre. `art_angle` is
## the painted shaft's angle, so a diagonal drawing still follows the tangent.
## The defaults are the bolt, which is drawn pointing right.
static func pose(shot: Projectile, ground: BattlefieldProjection, muzzle: Vector2, tail: Vector2 = TAIL_LOCAL, entry: Vector2 = BallistaBolt.ENTRY_LOCAL, art_angle: float = 0.0) -> Dictionary:
	var origin := track_point(shot, ground, 0.0)
	var correction := Vector2.ZERO
	if muzzle.is_finite():
		correction = muzzle - origin
	var along := maxf(shot.progress, 0.0)
	var slide := clampf(along, 0.0, 1.0)
	var anchor: Vector2 = track_point(shot, ground, along) + correction * (1.0 - slide)
	var facing := track_angle(shot, ground, along, correction) - art_angle
	var scale := shot.visual_scale
	var local: Vector2 = tail.lerp(entry, slide)
	var centre: Vector2 = anchor - BallistaBolt.world_offset(facing, scale, local)
	return {
		"centre": centre,
		"rotation": facing,
		"anchor": anchor,
		"scale": scale,
	}


static func track_point(shot: Projectile, ground: BattlefieldProjection, along: float) -> Vector2:
	var t := maxf(along, 0.0)
	var logical := shot.origin.lerp(shot.aim, t)
	var height := shot.elevation_at(t) if shot.trajectory == Projectile.Trajectory.ARC else 0.0
	return ground.project(logical, height)


static func track_angle(shot: Projectile, ground: BattlefieldProjection, along: float, correction: Vector2) -> float:
	var span := maxf(shot.origin.distance_to(shot.aim), 1.0)
	var fraction := minf(16.0, maxf(span * 0.05, 1.0)) / span
	var t := maxf(along, 0.0)
	var limit := maxf(shot.flight_limit, 1.0)
	var forward := t + fraction <= limit
	var other := t + fraction if forward else t - fraction
	var here: Vector2 = track_point(shot, ground, t) + correction * maxf(1.0 - t, 0.0)
	var there: Vector2 = track_point(shot, ground, other) + correction * maxf(1.0 - other, 0.0)
	var delta := (there - here) if forward else (here - there)
	if delta.length_squared() <= 0.0001:
		return 0.0
	return atan2(delta.y, delta.x)


func clear() -> void:
	for record in _flights:
		var node: Node = record["node"]
		if is_instance_valid(node):
			node.queue_free()
	for lodged in _lodged:
		if is_instance_valid(lodged):
			lodged.queue_free()
	for dust in _dust:
		if is_instance_valid(dust):
			dust.queue_free()
	_drop_remnants()
	_drop_telegraph()
	_flights.clear()
	_lodged.clear()
	_dust.clear()


func tracks(projectile_id: int) -> bool:
	return not _record(projectile_id).is_empty()


func launch(shot: Projectile, muzzle: Vector2) -> void:
	if shot == null or tracks(shot.id):
		return
	var bolt := BallistaBolt.new()
	bolt.name = "BallistaBolt"
	bolt.z_index = 1
	add_child(bolt)
	var record := {"id": shot.id, "node": bolt, "muzzle": muzzle}
	_flights.append(record)
	_pose(record, shot)
	_show_landing(shot)


func resolve(shot: Projectile) -> void:
	if shot == null:
		return
	var record := _record(shot.id)
	if record.is_empty():
		return
	_pose(record, shot)
	var bolt: BallistaBolt = record["node"]
	var lodged := Sprite2D.new()
	lodged.name = "LodgedBolt"
	lodged.centered = true
	lodged.texture = load(BallistaBolt.TEXTURE_PATH)
	lodged.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var scale := shot.visual_scale
	lodged.scale = Vector2(scale, scale)
	lodged.position = bolt.position
	lodged.rotation = bolt.rotation
	lodged.z_index = 0
	lodged.material = _clip_for(shot.position)
	add_child(lodged)
	_lodged.append(lodged)
	var dust := BallistaImpactDust.new()
	dust.name = "ImpactDust"
	dust.z_index = 3
	dust.anchor = shot.position
	dust.anchor_height = 0.0
	dust.preview_scale = CLOUD_SCALE
	dust.projection = projection
	add_child(dust)
	dust.start()
	_dust.append(dust)
	_leave_remnant(shot.position)
	if shot.arrived:
		_fade_landing(shot.id)
	else:
		_hide_landing(shot.id)
	_drop(shot.id)
	bolt.queue_free()


func present(shots: Array, delta: float) -> void:
	var index := 0
	while index < _flights.size():
		var record: Dictionary = _flights[index]
		var shot := _shot(shots, int(record["id"]))
		if shot != null and shot.active:
			_pose(record, shot)
			_show_landing(shot, delta)
			index += 1
		elif shot != null:
			resolve(shot)
		else:
			var node: Node = record["node"]
			if is_instance_valid(node):
				node.queue_free()
			_hide_landing(int(record["id"]))
			_flights.remove_at(index)
	var spent: Array[BallistaImpactDust] = []
	for dust in _dust:
		if not is_instance_valid(dust):
			continue
		dust.advance(delta)
		if not dust.playing():
			spent.append(dust)
	for dust in spent:
		_dust.erase(dust)
		dust.queue_free()
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.advance(delta)


func flight_count() -> int:
	return _flights.size()


func flight_centre(index: int) -> Vector2:
	return _flight_node(index).position


func flight_rotation(index: int) -> float:
	return _flight_node(index).rotation


func flight_scale(index: int) -> float:
	return _flight_node(index).visual_scale


func flight_anchor(index: int) -> Vector2:
	return _flight_node(index).get_meta("anchor", Vector2.ZERO)


func lodged_count() -> int:
	return _lodged.size()


func lodged_position(index: int) -> Vector2:
	return _lodged[index].position


func lodged_rotation(index: int) -> float:
	return _lodged[index].rotation


func lodged_scale(index: int) -> float:
	return _lodged[index].scale.x


func lodged_ground_y(index: int) -> float:
	var material := _lodged[index].material as ShaderMaterial
	if material == null:
		return 0.0
	return float(material.get_shader_parameter("ground_y"))


func dust_count() -> int:
	return _dust.size()


func dust_scale(index: int) -> float:
	return _dust[index].preview_scale


func dust_anchor(index: int) -> Vector2:
	return _dust[index].anchor


func dust_playing(index: int) -> bool:
	return _dust[index].playing()


func telegraph_count() -> int:
	if _telegraph == null or not is_instance_valid(_telegraph):
		return 0
	return _telegraph.zone_count()


func telegraph_position(zone_id: int) -> Vector2:
	if _telegraph == null or not is_instance_valid(_telegraph):
		return Vector2.INF
	return _telegraph.marker_position(zone_id)


func telegraph_edge(zone_id: int) -> Vector2:
	if _telegraph == null or not is_instance_valid(_telegraph):
		return Vector2.INF
	return _telegraph.marker_edge(zone_id)


func telegraph_alpha(zone_id: int) -> float:
	if _telegraph == null or not is_instance_valid(_telegraph):
		return -1.0
	return _telegraph.marker_alpha(zone_id)


func remnant_count() -> int:
	if _remnants == null or not is_instance_valid(_remnants):
		return 0
	var count := 0
	for child in _remnants.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion():
			count += 1
	return count


func remnant_position(index: int) -> Vector2:
	return _remnants.get_child(index).position


func _exit_tree() -> void:
	_drop_remnants()
	_drop_telegraph()


func _leave_remnant(impact: Vector2) -> void:
	var host := _remnant_host()
	if host == null or projection == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = "ImpactRemnant"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 0
	var atlas := AtlasTexture.new()
	atlas.atlas = load(BallistaImpactDust.SHEET_PATH)
	atlas.region = BallistaImpactDust.REMNANT_REGION
	sprite.texture = atlas
	sprite.scale = Vector2(REMNANT_SCALE, REMNANT_SCALE)
	sprite.position = projection.project(impact + BallistaImpactDust.VISUAL_DROP, 0.0) + BallistaImpactDust.remnant_shift(REMNANT_SCALE)
	host.add_child(sprite)


func _remnant_host() -> Node2D:
	if _remnants != null and is_instance_valid(_remnants):
		return _remnants
	var stage := get_parent()
	if stage == null:
		return null
	_remnants = Node2D.new()
	_remnants.name = "ImpactRemnants"
	# Same layer as the pools: after the battlefield fill, before soldiers.
	_remnants.z_index = 0
	stage.add_child(_remnants)
	return _remnants


func _show_landing(shot: Projectile, delta: float = 0.0) -> void:
	if shot == null or shot.splash_radius <= 0.0 or projection == null:
		return
	var mark := _landing_host()
	if mark == null:
		return
	mark.projection = projection
	mark.show_zone(shot.id, shot.aim, shot.splash_radius, delta)


func _fade_landing(projectile_id: int) -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.begin_fade(projectile_id)


func _hide_landing(projectile_id: int) -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.hide_zone(projectile_id)


func _landing_host() -> AoeTelegraph:
	if _telegraph != null and is_instance_valid(_telegraph):
		return _telegraph
	var host := get_parent()
	if host == null:
		return null
	_telegraph = AoeTelegraph.new()
	_telegraph.name = "AoeTelegraph"
	_telegraph.projection = projection
	# Under the soldiers. The bolt node itself stays above them.
	_telegraph.z_index = 0
	host.add_child(_telegraph)
	return _telegraph


func _drop_telegraph() -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.clear()
		_telegraph.queue_free()
	_telegraph = null


func _drop_remnants() -> void:
	if _remnants != null and is_instance_valid(_remnants):
		_remnants.queue_free()
	_remnants = null


func _pose(record: Dictionary, shot: Projectile) -> void:
	var bolt: BallistaBolt = record["node"]
	var placed: Dictionary = pose(shot, projection, record["muzzle"])
	bolt.position = placed["centre"]
	bolt.rotation = placed["rotation"]
	bolt.set_visual_scale(placed["scale"])
	bolt.visible = true
	bolt.set_meta("anchor", placed["anchor"])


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


func _flight_node(index: int) -> BallistaBolt:
	return _flights[index]["node"]


func _shot(shots: Array, projectile_id: int) -> Projectile:
	for item in shots:
		var shot := item as Projectile
		if shot != null and shot.id == projectile_id:
			return shot
	return null
