class_name GoldenOrbView
extends Node2D
## Painted orbs that leave the Shaman's skulls and mark Blood Ritual targets.
##
## The sheet is 1402×1122. Twenty frames sit on a 280-pixel grid, five columns
## by four rows, with a two-pixel margin on the right and bottom. The orb swells
## and shrinks, so the frames loop. A shader tints that sheet, so another spell
## can reuse the flight and the light by assigning different colours. Each orb
## carries its own point light. The sprite itself does not receive that light,
## so the painted core stays readable.


const SHEET_PATH := "res://assets/animation/golden_orb/golden_orb.png"
const CELL := 280
const COLUMNS := 5
const FRAME_COUNT := 20
const PLAYBACK_FPS := 12.0
const SCALE := 0.5
## The two skulls in the raised hand, measured on the first frame where they bleed.
const SKULLS: Array[Vector2] = [Vector2(198, 113), Vector2(215, 121)]
const CELL_CENTER := 128.0
## Crimson used by the Goblin Shaman. Assign these before present() for another colour.
const ORB_COLOR := Color(0.82, 0.09, 0.13)
const HIGHLIGHT_COLOR := Color(1.0, 0.9, 0.88)
const LIGHT_COLOR := Color(0.9, 0.18, 0.2)
const GLOW_COLOR := Color(0.86, 0.12, 0.16)
const LIGHT_ENERGY := 0.72
const LIGHT_TEXTURE_SCALE := 5.5
## How long the target's coloured lift takes to fade once its root starts.
const GLOW_FADE_SECONDS := 0.45

var orb_color: Color = ORB_COLOR
var highlight_color: Color = HIGHLIGHT_COLOR
var light_color: Color = LIGHT_COLOR
var glow_color: Color = GLOW_COLOR

var _cells: Array[AtlasTexture] = []
var _anchors: Dictionary = {}
var _orb_shader: Shader
var _glow_shader: Shader
var _glow_for: Dictionary = {}
var _glow_sprite: Dictionary = {}
var _saved_material: Dictionary = {}
var _light_texture: Texture2D
## Orbs that have already started their target's hit clip. One play per orb.
var _arrival_played: Dictionary = {}


func orb_count() -> int:
	return _anchors.size()


func effect_for(target_id: int) -> Sprite2D:
	if not _anchors.has(target_id):
		return null
	var anchor := _anchors[target_id] as Node2D
	if anchor == null:
		return null
	return anchor.get_node_or_null("Orb") as Sprite2D


func light_for(target_id: int) -> PointLight2D:
	var sprite := effect_for(target_id)
	if sprite == null:
		return null
	return sprite.get_node_or_null("Glow") as PointLight2D


## Screen offset from the feet to one raised skull. Facing left mirrors it.
static func launch_offset(index: int, visual_scale: float, ground_offset: float, face_left: bool) -> Vector2:
	var skull := SKULLS[posmod(index, SKULLS.size())]
	var scale := maxf(visual_scale, 0.01)
	var x := (skull.x - CELL_CENTER) * scale
	if face_left:
		x = -x
	var y := -ground_offset * scale + (skull.y - CELL_CENTER) * scale
	return Vector2(x, y)


func present(volleys: Array, units: Array, views: Array, roots: Array, ground: BattlefieldProjection = null) -> void:
	var projection := ground if ground != null else BattlefieldProjection.new()
	_ensure_cells()
	var living := {}
	for entry in volleys:
		var volley := entry as RitualVolley
		if volley == null:
			continue
		var caster := _unit(units, volley.caster_id)
		for orb in volley.orbs:
			if orb.ending and orb.end_elapsed >= RitualVolley.FADE_SECONDS:
				continue
			living[orb.target_id] = true
			var sprite := _ensure(orb.target_id)
			var frame := int(floor(orb.elapsed * PLAYBACK_FPS + 0.0001)) % FRAME_COUNT
			sprite.texture = _cells[frame]
			var anchor := sprite.get_parent() as Node2D
			anchor.position = _visual_position(orb, caster, projection)
			var alpha := 1.0
			if orb.ending:
				alpha = 1.0 - clampf(orb.end_elapsed / RitualVolley.FADE_SECONDS, 0.0, 1.0)
			sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
			_apply_orb_material(sprite)
			var light := sprite.get_node_or_null("Glow") as PointLight2D
			if light != null:
				var pulse := 0.86 + 0.14 * sin(orb.elapsed * 5.2 + orb.phase)
				light.energy = LIGHT_ENERGY * pulse * alpha
				light.color = light_color
	var stale: Array[int] = []
	for key in _anchors.keys():
		stale.append(int(key))
	for target_id in stale:
		if living.has(target_id):
			continue
		_drop(target_id)
	_apply_glow(views, _glow_amounts(volleys, roots))
	_play_arrival_hits(volleys, views)


static func _glow_amounts(volleys: Array, roots: Array) -> Dictionary:
	var amounts := {}
	for entry in volleys:
		var volley := entry as RitualVolley
		if volley == null:
			continue
		for orb in volley.orbs:
			if orb.arrived:
				amounts[orb.target_id] = 1.0
	for entry in roots:
		var root := entry as BloodRoot
		if root == null:
			continue
		if root.elapsed >= GLOW_FADE_SECONDS:
			amounts.erase(root.target_id)
			continue
		amounts[root.target_id] = 1.0 - root.elapsed / GLOW_FADE_SECONDS
	return amounts


## Starts the target's hit clip on the first presentation after that orb arrives.
func _play_arrival_hits(volleys: Array, views: Array) -> void:
	var seen := {}
	for entry in volleys:
		var volley := entry as RitualVolley
		if volley == null:
			continue
		for orb in volley.orbs:
			var key := orb.get_instance_id()
			seen[key] = true
			if not orb.arrived or _arrival_played.has(key):
				continue
			_arrival_played[key] = true
			_play_target_hit(views, orb.target_id)
	var stale: Array[int] = []
	for key in _arrival_played.keys():
		stale.append(int(key))
	for key in stale:
		if seen.has(key):
			continue
		_arrival_played.erase(key)


func _play_target_hit(views: Array, target_id: int) -> void:
	for entry in views:
		var view := entry as UnitView
		if view == null or not is_instance_valid(view):
			continue
		if view.battle_unit_id() != target_id:
			continue
		view.play_ritual_arrival()
		return


func _visual_position(orb: RitualOrb, caster: BattleUnit, projection: BattlefieldProjection) -> Vector2:
	var travel := 1.0 if orb.ending or orb.duration <= 0.0001 else clampf(orb.elapsed / orb.duration, 0.0, 1.0)
	var skull := Vector2.ZERO
	if caster != null and caster.data != null:
		var presentation := UnitBattleSprite.presentation_for(caster.data.id)
		if presentation != null:
			skull = launch_offset(orb.slot, presentation.visual_scale, presentation.ground_offset, caster.facing.x < 0.0)
	skull *= 1.0 - smoothstep(0.0, 0.42, travel)
	return projection.project(orb.sample(orb.origin, orb.aim)) + skull


func _unit(units: Array, unit_id: int) -> BattleUnit:
	for entry in units:
		var unit := entry as BattleUnit
		if unit != null and unit.id == unit_id:
			return unit
	return null


func _ensure_cells() -> void:
	if not _cells.is_empty():
		return
	var sheet := load(SHEET_PATH) as Texture2D
	for index in FRAME_COUNT:
		var column := index % COLUMNS
		var row := int(float(index) / float(COLUMNS))
		var region := AtlasTexture.new()
		region.atlas = sheet
		region.region = Rect2(column * CELL, row * CELL, CELL, CELL)
		_cells.append(region)


func _ensure(target_id: int) -> Sprite2D:
	if _anchors.has(target_id):
		return (_anchors[target_id] as Node2D).get_node("Orb") as Sprite2D
	var anchor := Node2D.new()
	anchor.name = "OrbAnchor%d" % target_id
	var sprite := Sprite2D.new()
	sprite.name = "Orb"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SCALE, SCALE)
	# The painted orb stays separate from the soft light around it.
	sprite.light_mask = 0
	var light := PointLight2D.new()
	light.name = "Glow"
	light.color = light_color
	light.energy = LIGHT_ENERGY
	light.blend_mode = Light2D.BLEND_MODE_ADD
	light.texture = _soft_light()
	light.texture_scale = LIGHT_TEXTURE_SCALE
	light.shadow_enabled = false
	light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.add_child(light)
	anchor.add_child(sprite)
	add_child(anchor)
	_anchors[target_id] = anchor
	return sprite


func _soft_light() -> Texture2D:
	if _light_texture != null:
		return _light_texture
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var center := Vector2(31.5, 31.5)
	for y in 64:
		for x in 64:
			var falloff := clampf(1.0 - Vector2(x, y).distance_to(center) / 31.5, 0.0, 1.0)
			var bright := falloff * falloff
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, bright * (0.28 + 0.72 * falloff)))
	_light_texture = ImageTexture.create_from_image(image)
	return _light_texture


func _apply_glow(views: Array, amounts: Dictionary) -> void:
	var seen := {}
	for entry in views:
		var view := entry as UnitView
		if view == null or not is_instance_valid(view):
			continue
		var unit_id := view.battle_unit_id()
		if not amounts.has(unit_id):
			continue
		var sprite := view.get_node_or_null("UnitSprite") as CanvasItem
		if sprite == null:
			continue
		seen[unit_id] = true
		_set_glow(sprite, unit_id, float(amounts[unit_id]))
	var leftover: Array[int] = []
	for key in _glow_for.keys():
		leftover.append(int(key))
	for unit_id in leftover:
		if seen.has(unit_id):
			continue
		_clear_glow(unit_id)


func _set_glow(sprite: CanvasItem, unit_id: int, amount: float) -> void:
	if amount <= 0.001:
		_clear_glow(unit_id)
		return
	if _glow_shader == null:
		_glow_shader = load("res://scripts/presentation/ritual_glow.gdshader") as Shader
	if not _glow_for.has(unit_id):
		_saved_material[unit_id] = sprite.material
		var material := ShaderMaterial.new()
		material.shader = _glow_shader
		sprite.material = material
		_glow_for[unit_id] = material
		_glow_sprite[unit_id] = sprite
	var active := _glow_for[unit_id] as ShaderMaterial
	if active == null:
		return
	if sprite.material != active:
		sprite.material = active
	active.set_shader_parameter("glow_color", glow_color)
	active.set_shader_parameter("glow_amount", amount)


func _apply_orb_material(sprite: Sprite2D) -> void:
	if _orb_shader == null:
		_orb_shader = load("res://scripts/presentation/ritual_orb.gdshader") as Shader
	var material := sprite.material as ShaderMaterial
	if material == null or material.shader != _orb_shader:
		material = ShaderMaterial.new()
		material.shader = _orb_shader
		sprite.material = material
	material.set_shader_parameter("orb_color", orb_color)
	material.set_shader_parameter("highlight_color", highlight_color)


func _clear_glow(unit_id: int) -> void:
	if not _glow_for.has(unit_id):
		return
	var stored: Variant = _glow_sprite.get(unit_id)
	var saved: Variant = _saved_material.get(unit_id, null)
	_glow_for.erase(unit_id)
	_glow_sprite.erase(unit_id)
	_saved_material.erase(unit_id)
	# The unit view owns this sprite. Restart frees that view, so the reference
	# can already be gone. A cast of the dead sprite is the error to avoid.
	if not is_instance_valid(stored):
		return
	var sprite := stored as CanvasItem
	if sprite != null and sprite.material is ShaderMaterial:
		var restored: Material = null
		if saved != null and is_instance_valid(saved):
			restored = saved as Material
		sprite.material = restored


func _drop(target_id: int) -> void:
	if not _anchors.has(target_id):
		return
	var stored: Variant = _anchors[target_id]
	_anchors.erase(target_id)
	if is_instance_valid(stored):
		(stored as Node).free()


## Drops every orb, light and target glow while those nodes are still alive.
func clear() -> void:
	var ids: Array[int] = []
	for key in _anchors.keys():
		ids.append(int(key))
	for target_id in ids:
		_drop(target_id)
	var glowing: Array[int] = []
	for key in _glow_for.keys():
		glowing.append(int(key))
	for unit_id in glowing:
		_clear_glow(unit_id)
	_arrival_played.clear()


func _exit_tree() -> void:
	clear()
