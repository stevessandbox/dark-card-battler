class_name BloodRootView
extends Node2D
## Blood Ritual roots, each planted on the target's foot.
##
## The sheet is 1280×1024, five columns of 256-pixel cells. Seventeen cells are
## painted and the last three are empty. The painted order sinks the root, so
## the cells are shown from the buried frame back to the raised spike. The
## raised spike's opaque pixels stop 26 pixels short of the cell bottom. That
## margin is removed so the visible base sits on the unit's ground anchor.
## One shared set of cells is reused for every root.


## Half again the previous 0.676 * 1.2. Uniform, so the spike keeps its shape.
const SCALE := 0.676 * 1.2 * 1.5
## Empty rows under the raised spike (cell 0, opaque bottom at y=229).
const GROUND_PAD := 26.0
## Opacity of the root where it crosses the target's drawn pixels. Outside that
## silhouette the original sprite stays fully opaque.
const OVERLAP_ALPHA := 0.375
## View pixels the painted base sits below the target's feet.
const EMERGENCE_DROP := 10.0
const _THROUGH := preload("res://scripts/presentation/root_through.gdshader")
## Y-sorted soldier layer. Used when a target view is not available.
var sort_root: Node2D
## Target id to the unit view that should hide this root behind its own body.
var unit_hosts: Dictionary = {}
## Optional lookup used by the battle view. A returned view wins over unit_hosts.
var unit_host: Callable = Callable()

var _cells: Array[AtlasTexture] = []
var _anchors: Dictionary = {}
var _veils: Dictionary = {}


func _init() -> void:
	# Unit views advance their frame at the default priority. Sampling after that
	# keeps the mask on the sprite that is about to be drawn.
	process_priority = 10


func root_count() -> int:
	return _anchors.size()


func effect_for(root_id: int) -> Sprite2D:
	if not _anchors.has(root_id):
		return null
	var anchor := _anchors[root_id] as Node2D
	if anchor == null:
		return null
	return anchor.get_node_or_null("Root") as Sprite2D


## Same cell as the rear root, drawn only through the target's silhouette.
func veil_for(root_id: int) -> Sprite2D:
	if not _veils.has(root_id):
		return null
	var anchor := _veils[root_id] as Node2D
	if anchor == null or not is_instance_valid(anchor):
		return null
	return anchor.get_node_or_null("RootVeil") as Sprite2D


## Centre of the sprite in the host parent's space. The painted base is one foot_drop below it.
func visual_center(root_id: int) -> Vector2:
	var sprite := effect_for(root_id)
	if sprite == null:
		return Vector2.ZERO
	var anchor := sprite.get_parent() as Node2D
	if anchor == null:
		return sprite.position
	var host := anchor.get_parent() as Node2D
	if host == null:
		return anchor.position + sprite.position
	return host.position + anchor.position + sprite.position


func shown_cell(root_id: int) -> int:
	var sprite := effect_for(root_id)
	if sprite == null or not sprite.texture is AtlasTexture:
		return -1
	var region := (sprite.texture as AtlasTexture).region
	return int(region.position.x / BloodRoot.CELL) + int(region.position.y / BloodRoot.CELL) * BloodRoot.COLUMNS


## Distance from the sprite centre down to the painted base, in view pixels.
static func foot_drop() -> float:
	return (float(BloodRoot.CELL) * 0.5 - GROUND_PAD) * SCALE


## Places one root per living target and drops the rest. The painted base sits
## EMERGENCE_DROP below the target's feet. The anchor is parented under that unit, just before the
## body, so the whole spike stays behind its own target and in that unit's
## y-sort slot. A lower z index would draw the spike behind every soldier,
## including ones standing farther from the camera. Where the target's current
## frame is opaque, the same cell is drawn again at OVERLAP_ALPHA.
func present(roots: Array, ground: BattlefieldProjection = null) -> void:
	var projection := ground if ground != null else BattlefieldProjection.new()
	_ensure_cells()
	var living := {}
	for entry in roots:
		var root := entry as BloodRoot
		if root == null:
			continue
		living[root.id] = true
		var sprite := _ensure(root.id)
		var cell := BloodRoot.shown_cell(root.elapsed)
		sprite.texture = _cells[cell]
		sprite.position = Vector2(0.0, -foot_drop() + EMERGENCE_DROP)
		var anchor := sprite.get_parent() as Node2D
		var host := _host_for(root.target_id)
		_attach(anchor, host)
		var on_unit := host != self and host != sort_root
		if on_unit:
			anchor.position = Vector2.ZERO
			anchor.z_index = 0
			anchor.z_as_relative = true
			var body := host.get_node_or_null("UnitSprite") as Node2D
			anchor.show_behind_parent = body == null
			if body != null and anchor.get_index() > body.get_index():
				host.move_child(anchor, body.get_index())
			_place_veil(root.id, host, body, sprite)
		else:
			_hide_veil(root.id)
			anchor.position = projection.project(root.position)
			anchor.z_index = UnitView.Z_ALIVE
			anchor.z_as_relative = true
			anchor.show_behind_parent = false
	var stale: Array[int] = []
	for root_id in _anchors.keys():
		stale.append(int(root_id))
	for root_id in stale:
		if living.has(root_id):
			continue
		_drop(root_id)


func _process(_delta: float) -> void:
	for root_id in _veils.keys():
		var veil := veil_for(int(root_id))
		if veil == null or not veil.visible:
			continue
		var anchor := veil.get_parent() as Node2D
		if anchor == null:
			continue
		var host := anchor.get_parent() as Node2D
		var rear := effect_for(int(root_id))
		if host == null or rear == null:
			continue
		var body := host.get_node_or_null("UnitSprite") as Node2D
		_sync_veil(veil, body, rear)


func _ensure_cells() -> void:
	if not _cells.is_empty():
		return
	var sheet := load(BloodRoot.SHEET_PATH) as Texture2D
	for index in BloodRoot.FRAME_COUNT:
		var column := index % BloodRoot.COLUMNS
		var row := int(float(index) / float(BloodRoot.COLUMNS))
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * BloodRoot.CELL, row * BloodRoot.CELL, BloodRoot.CELL, BloodRoot.CELL)
		_cells.append(region)


func _host_for(target_id: int) -> Node2D:
	if unit_host.is_valid():
		var found: Variant = unit_host.call(target_id)
		if found is Node2D and is_instance_valid(found):
			return found
	if unit_hosts.has(target_id):
		var listed := unit_hosts[target_id] as Node2D
		if listed != null and is_instance_valid(listed):
			return listed
	if sort_root != null and is_instance_valid(sort_root):
		return sort_root
	return self


func _attach(anchor: Node2D, host: Node2D) -> void:
	if anchor.get_parent() == host:
		return
	if anchor.get_parent() == null:
		host.add_child(anchor)
	else:
		anchor.reparent(host)


func _ensure(root_id: int) -> Sprite2D:
	if _anchors.has(root_id):
		var stored: Variant = _anchors[root_id]
		if is_instance_valid(stored):
			return (stored as Node2D).get_node("Root") as Sprite2D
		# The previous battle's unit view freed this anchor. The next root can
		# reuse the same id, so the dead node must not stay in the map.
		_anchors.erase(root_id)
	var anchor := Node2D.new()
	anchor.name = "RootAnchor%d" % root_id
	anchor.z_as_relative = true
	var sprite := Sprite2D.new()
	sprite.name = "Root"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SCALE, SCALE)
	anchor.add_child(sprite)
	_anchors[root_id] = anchor
	return sprite


func _place_veil(root_id: int, host: Node2D, body: Node2D, rear: Sprite2D) -> void:
	if not (body is AnimatedSprite2D):
		_hide_veil(root_id)
		return
	var veil := _ensure_veil(root_id)
	var anchor := veil.get_parent() as Node2D
	_attach(anchor, host)
	anchor.visible = true
	anchor.position = Vector2.ZERO
	anchor.z_index = 0
	anchor.z_as_relative = true
	anchor.show_behind_parent = false
	var slot := body.get_index() + 1
	if anchor.get_index() < body.get_index():
		slot = body.get_index()
	slot = clampi(slot, 0, host.get_child_count() - 1)
	if anchor.get_index() != slot:
		host.move_child(anchor, slot)
	_sync_veil(veil, body, rear)


func _sync_veil(veil: Sprite2D, body: Node2D, rear: Sprite2D) -> void:
	var frame := _frame_texture(body as AnimatedSprite2D)
	if frame == null or rear == null:
		veil.visible = false
		return
	veil.visible = true
	veil.texture = rear.texture
	veil.scale = rear.scale
	veil.position = rear.position
	veil.modulate = Color.WHITE
	var mat := veil.material as ShaderMaterial
	var atlas := frame
	var region := Rect2(Vector2.ZERO, frame.get_size())
	if frame is AtlasTexture:
		var cut := frame as AtlasTexture
		atlas = cut.atlas
		region = cut.region
	var sprite := body as AnimatedSprite2D
	var inv := sprite.get_global_transform().affine_inverse()
	mat.set_shader_parameter("silhouette", atlas)
	mat.set_shader_parameter("atlas_size", atlas.get_size())
	mat.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	mat.set_shader_parameter("inv_x", inv.x)
	mat.set_shader_parameter("inv_y", inv.y)
	mat.set_shader_parameter("inv_origin", inv.origin)
	mat.set_shader_parameter("sprite_offset", sprite.offset)
	mat.set_shader_parameter("flip", 1.0 if sprite.flip_h else 0.0)
	mat.set_shader_parameter("overlap", OVERLAP_ALPHA)


func _frame_texture(body: AnimatedSprite2D) -> Texture2D:
	if body == null or body.sprite_frames == null:
		return null
	var anim := body.animation
	if anim == &"" or not body.sprite_frames.has_animation(anim):
		return null
	var count := body.sprite_frames.get_frame_count(anim)
	if count <= 0:
		return null
	return body.sprite_frames.get_frame_texture(anim, clampi(body.frame, 0, count - 1))


func _ensure_veil(root_id: int) -> Sprite2D:
	if _veils.has(root_id):
		var stored: Variant = _veils[root_id]
		if is_instance_valid(stored):
			return (stored as Node2D).get_node("RootVeil") as Sprite2D
		_veils.erase(root_id)
	var anchor := Node2D.new()
	anchor.name = "RootVeilAnchor%d" % root_id
	anchor.z_as_relative = true
	anchor.visible = false
	var sprite := Sprite2D.new()
	sprite.name = "RootVeil"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SCALE, SCALE)
	var mat := ShaderMaterial.new()
	mat.shader = _THROUGH
	sprite.material = mat
	anchor.add_child(sprite)
	_veils[root_id] = anchor
	return sprite


func _hide_veil(root_id: int) -> void:
	var veil := veil_for(root_id)
	if veil == null:
		return
	veil.visible = false
	var anchor := veil.get_parent() as Node2D
	if anchor != null:
		anchor.visible = false


func _drop(root_id: int) -> void:
	if _veils.has(root_id):
		var veil_node: Variant = _veils[root_id]
		_veils.erase(root_id)
		if is_instance_valid(veil_node):
			(veil_node as Node).free()
	if not _anchors.has(root_id):
		return
	var stored: Variant = _anchors[root_id]
	_anchors.erase(root_id)
	if is_instance_valid(stored):
		(stored as Node).free()


## Frees every root sprite while it is still alive. Restart does this before
## the target views are deleted, because those views are the sprites' parents.
func clear() -> void:
	var ids: Array[int] = []
	for key in _anchors.keys():
		ids.append(int(key))
	for root_id in ids:
		_drop(root_id)


func _exit_tree() -> void:
	clear()
