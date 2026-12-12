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
## The drawn mark sits inside the cell. This scale keeps several of them readable.
const SCALE := 0.1
## Wider than the opaque mark, so neighbouring icons do not touch.
const STEP := 12.0
## Opaque pixels reach about this far below the cell centre.
const CONTENT_BELOW := 80.0
## Space from the top of the soldier to the opaque bottom of the row.
## Tall enough to clear the head and the health bar without sitting on either.
const HEAD_CLEARANCE := 32.0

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
	var stale: Array[int] = []
	for key in _by_id.keys():
		if not wanted.has(int(key)):
			stale.append(int(key))
	for id in stale:
		var gone: Sprite2D = _by_id[id]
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
	sprite.texture = _sheet(kind)
	sprite.region_rect = frame_region(0)
	sprite.set_meta("kind", kind)
	sprite.set_meta("elapsed", 0.0)
	sprite.set_meta("frame", 0)
	sprite.set_meta("stack_id", id)
	_by_id[id] = sprite
	add_child(sprite)
	return sprite


func _sheet(kind: int) -> Texture2D:
	if kind == BattleUnit.StatusStack.Kind.POISONING:
		return load(DROPLET_PATH)
	return load(FLAME_PATH)
