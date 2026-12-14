extends Node2D
## One small icon per Burning or Poisoning stack, in a row above the soldier.
##
## The sheets are 1280 square, five columns of 256-pixel cells. Frames 0-20
## are drawn. Cells 21-24 are empty, so the loop stops at 21. Nothing in the
## file names a frame rate. 12 fps matches the other 256-pixel battlefield sheet.
## The droplet's frames already carry its small vertical drift.

const FLAME_PATH := "res://assets/animation/flickering_flame/flickering_flame.png"
const DROPLET_PATH := "res://assets/animation/poison_droplet/poison_droplet.png"
const COLUMNS := 5
const CELL := 256
const FRAME_COUNT := 21
const FRAME_FPS := 12.0
## Full cell drawn at the shared overhead height. The droplet and flame keep their shape.
const SCALE := OverheadIndicator.HEIGHT / float(CELL)
## Same gap, relative to the old 0.1 scale, so neighbours still clear one another.
const STEP := 12.0 * SCALE / 0.1
## Opaque pixels reach about this far below the cell centre.
const CONTENT_BELOW := 80.0
## Opaque bottom of the row. The health bar's top is 10px above the crown,
## so 18px leaves the icons 8px above that bar.
const HEAD_CLEARANCE := 18.0
## Gap between the icon cell and its tooltip, in screen pixels. Matches the Blind eye.
const TIP_GAP := 10.0

var _by_id: Dictionary = {}


static func frame_index(elapsed: float) -> int:
	return posmod(int(floor(elapsed * FRAME_FPS + 0.0001)), FRAME_COUNT)


static func frame_region(frame: int) -> Rect2:
	var index := posmod(frame, FRAME_COUNT)
	var column := index % COLUMNS
	var row := int(float(index) / float(COLUMNS))
	return Rect2(column * CELL, row * CELL, CELL, CELL)


## Cell centre for the row. The soldier's crown is the top of the body.
## The row hangs above that point, on the unit, not on the health bar.
static func row_center_y(crown: float) -> float:
	return -crown - HEAD_CLEARANCE - CONTENT_BELOW * SCALE


func sync(unit: BattleUnit, delta: float, crown: float) -> void:
	var wanted: Array[int] = []
	if unit != null and unit.alive:
		var burning_count := _kind_count(unit, BattleUnit.StatusStack.Kind.BURNING)
		var poisoning_count := _kind_count(unit, BattleUnit.StatusStack.Kind.POISONING)
		for entry in unit.status_stacks:
			var stack := entry as BattleUnit.StatusStack
			if stack == null:
				continue
			if stack.kind != BattleUnit.StatusStack.Kind.BURNING and stack.kind != BattleUnit.StatusStack.Kind.POISONING:
				continue
			var id := stack.get_instance_id()
			wanted.append(id)
			var sprite := _icon_for(id, stack.kind)
			var elapsed := float(sprite.get_meta("elapsed")) + maxf(delta, 0.0)
			sprite.set_meta("elapsed", elapsed)
			var frame := frame_index(elapsed)
			sprite.set_meta("frame", frame)
			sprite.region_rect = frame_region(frame)
			var stacks := burning_count if stack.kind == BattleUnit.StatusStack.Kind.BURNING else poisoning_count
			_present_icon(sprite, stack, stacks)
			OverheadIndicator.advance(sprite, true, delta)
	if unit == null or not unit.alive:
		_drop_all()
		return
	var stale: Array[int] = []
	for key in _by_id.keys():
		if not wanted.has(int(key)):
			stale.append(int(key))
	for id in stale:
		var gone: Sprite2D = _by_id[id]
		if OverheadIndicator.advance(gone, false, delta):
			_by_id.erase(id)
			gone.free()
	var count := wanted.size()
	var center_y := row_center_y(crown)
	for index in count:
		var sprite: Sprite2D = _by_id[wanted[index]]
		var along := float(index) - float(count - 1) * 0.5
		sprite.position = Vector2(along * STEP, center_y)


func icon_count() -> int:
	return _by_id.size()


func _drop_all() -> void:
	for key in _by_id.keys():
		var sprite: Sprite2D = _by_id[key]
		_by_id.erase(key)
		if is_instance_valid(sprite):
			sprite.free()


func icon_kinds() -> Array[int]:
	var kinds: Array[int] = []
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite == null:
			continue
		kinds.append(int(sprite.get_meta("kind")))
	return kinds


func icon_positions() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite != null:
			points.append(sprite.position)
	return points


func icon_frames() -> Array[int]:
	var frames: Array[int] = []
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite != null:
			frames.append(int(sprite.get_meta("frame")))
	return frames


func icon_textures() -> Array[String]:
	var paths: Array[String] = []
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite != null and sprite.texture != null:
			paths.append(sprite.texture.resource_path)
	return paths


func _icon_for(id: int, kind: int) -> Sprite2D:
	if _by_id.has(id):
		return _by_id[id]
	var sprite := Sprite2D.new()
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.scale = Vector2(SCALE, SCALE)
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	sprite.texture = _sheet(kind)
	sprite.region_rect = frame_region(0)
	sprite.set_meta("kind", kind)
	sprite.set_meta("elapsed", 0.0)
	sprite.set_meta("frame", 0)
	sprite.set_meta("stack_id", id)
	_by_id[id] = sprite
	add_child(sprite)
	_build_tip(sprite)
	return sprite


func _sheet(kind: int) -> Texture2D:
	if kind == BattleUnit.StatusStack.Kind.POISONING:
		return load(DROPLET_PATH)
	return load(FLAME_PATH)


func _kind_count(unit: BattleUnit, kind: int) -> int:
	var count := 0
	for entry in unit.status_stacks:
		var stack := entry as BattleUnit.StatusStack
		if stack != null and stack.kind == kind:
			count += 1
	return count


## The icon keeps its sheet and scale. The tooltip is a child, drawn back up to
## screen size. The hover control stays inside this icon's own cell.
func _build_tip(sprite: Sprite2D) -> void:
	var hover := Control.new()
	hover.name = "Hover"
	hover.mouse_filter = Control.MOUSE_FILTER_STOP
	hover.z_index = 2
	var sheet := hit_rect()
	hover.position = sheet.position
	hover.size = sheet.size
	hover.mouse_entered.connect(_show_tip.bind(sprite))
	hover.mouse_exited.connect(_hide_tip.bind(sprite))
	sprite.add_child(hover)
	var tip := StatusTooltip.new()
	tip.name = "Tooltip"
	tip.visible = false
	tip.z_index = 1
	tip.scale = Vector2.ONE / SCALE
	tip.mouse_exited.connect(_hide_tip.bind(sprite))
	tip.layout_changed.connect(_on_tip_layout.bind(sprite))
	sprite.add_child(tip)
	_place_tip(sprite)


## Local hit rect. Narrower than the transparent cell, so neighbours meet at the midpoint
## and the top stops where the picture marks begin. The drawn sprite is unchanged.
static func hit_rect() -> Rect2:
	var cell := _cell_rect()
	var width := minf(cell.size.x, STEP / SCALE)
	var mark_bottom := UnitView.BAR_GAP + UnitView.BAR_SIZE.y + UnitView.STATUS_BAR_GAP + UnitView.STATUS_STACK_LIFT
	var cell_top := HEAD_CLEARANCE + CONTENT_BELOW * SCALE + OverheadIndicator.HEIGHT * 0.5
	var top_inset := maxf(0.0, cell_top - mark_bottom) / SCALE
	return Rect2(Vector2(-width * 0.5, cell.position.y + top_inset), Vector2(width, cell.size.y - top_inset))


func _present_icon(sprite: Sprite2D, stack: BattleUnit.StatusStack, stack_count: int) -> void:
	var tip := sprite.get_node_or_null("Tooltip") as StatusTooltip
	if tip == null:
		return
	if tip.present(stack.as_application(stack_count)) and tip.visible:
		_place_tip(sprite)


func _show_tip(sprite: Sprite2D) -> void:
	var tip := sprite.get_node_or_null("Tooltip") as StatusTooltip
	if tip == null:
		return
	OverheadIndicator.close_other_tooltips(tip)
	tip.visible = true
	tip.note_hover(true)
	_place_tip(sprite)


func _hide_tip(sprite: Sprite2D) -> void:
	var tip := sprite.get_node_or_null("Tooltip") as StatusTooltip
	if tip == null or not tip.visible:
		return
	if OverheadIndicator.pointer_inside(tip):
		return
	tip.note_hover(false)
	tip.visible = false


func _on_tip_layout(sprite: Sprite2D) -> void:
	var tip := sprite.get_node_or_null("Tooltip") as StatusTooltip
	if tip == null or not tip.visible:
		return
	_place_tip(sprite)


func _place_tip(sprite: Sprite2D) -> void:
	var tip := sprite.get_node_or_null("Tooltip") as Control
	if tip == null:
		return
	var minimum := tip.get_combined_minimum_size()
	tip.size = minimum
	var top := -float(CELL) * 0.5
	tip.position = Vector2(-minimum.x * 0.5 / SCALE, top - (TIP_GAP + minimum.y) / SCALE)


static func _cell_rect() -> Rect2:
	return Rect2(-Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL))
