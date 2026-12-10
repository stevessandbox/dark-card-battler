class_name BallistaWheelDust
extends Node2D
## Short puffs under the Ballista's wheels while it is walking.
##
## The source sheet is one cloud that grows and breaks up. Each puff plays
## that whole sheet once, small, then finishes even if the engine stops.
## A stationary engine, including one that is firing, does not start another.


const SHEET_PATH := "res://assets/units/solace_human/ballista/source/ballista_wheel_dust_original.png"
const PUFF_SCALE := 0.18
const PLAYBACK_FPS := 12.0
const INTERVAL := 1.7
const FRAME_CENTER := Vector2(128.0, 128.0)
## Texture pixels where the wheels meet the ground, facing right.
## The near tire, enlarged and lowered, bottoms on row 232 with its contact
## centred at x=159. The puff sits three pixels above that ink. The far tire
## is unchanged and still meets the ground around x=200, row 225.
const WHEELS: Array[Vector2] = [Vector2(159.0, 229.0), Vector2(200.0, 225.0)]
## The near puff is centred on the contact, so the enlarged tire covers it.
## Shift that puff toward the open side of the tire. The far puff stays put.
const NEAR_EMERGE := Vector2(-30.0, 0.0)

var _spawned := 0
var _cooldowns: Array[float] = [0.35, 1.2]
var _puffs: Array[AnimatedSprite2D] = []
static var _shared: SpriteFrames


func puff_count() -> int:
	return _puffs.size()


func spawned_count() -> int:
	return _spawned


func follow(unit: BattleUnit, body: UnitBattleSprite, delta: float) -> void:
	_advance(delta)
	if unit == null or body == null or not unit.alive:
		return
	if body.animation != &"walk" or not body.is_playing() or body.is_striking():
		return
	for index in WHEELS.size():
		_cooldowns[index] -= delta
		if _cooldowns[index] > 0.0:
			continue
		_cooldowns[index] = INTERVAL
		var pixel := WHEELS[index]
		if index == 0:
			pixel += NEAR_EMERGE
		_spawn(body, pixel)


func _spawn(body: UnitBattleSprite, pixel: Vector2) -> void:
	var puff := AnimatedSprite2D.new()
	puff.name = "Puff"
	puff.centered = true
	puff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	puff.sprite_frames = shared_frames()
	puff.animation = &"puff"
	# The parent sits one step behind the machine. A second negative index
	# would put the puff behind the opaque battlefield fill.
	puff.z_index = 0
	puff.scale = Vector2(PUFF_SCALE, PUFF_SCALE)
	puff.position = wheel_point(body, pixel)
	puff.set_meta("elapsed", 0.0)
	add_child(puff)
	_puffs.append(puff)
	_spawned += 1
	_seat(puff)


func _advance(delta: float) -> void:
	var spent: Array[AnimatedSprite2D] = []
	for puff in _puffs:
		if not is_instance_valid(puff):
			continue
		var elapsed := float(puff.get_meta("elapsed")) + maxf(delta, 0.0)
		puff.set_meta("elapsed", elapsed)
		var index := int(floor(elapsed * PLAYBACK_FPS))
		if index >= shared_frames().get_frame_count(&"puff"):
			spent.append(puff)
			continue
		puff.frame = index
		_seat(puff)
	for puff in spent:
		_puffs.erase(puff)
		puff.queue_free()


func _seat(puff: AnimatedSprite2D) -> void:
	var region := puff.sprite_frames.get_frame_texture(&"puff", puff.frame) as AtlasTexture
	if region == null:
		return
	puff.offset = Vector2(0.0, -region.region.size.y * 0.5)


func _ready() -> void:
	z_index = -1


## View-space point where this texture pixel sits on the posed sprite.
static func wheel_point(body: UnitBattleSprite, pixel: Vector2) -> Vector2:
	var local := pixel - FRAME_CENTER
	if body.flip_h:
		local.x = -local.x
	return body.position + local * body.scale


static func shared_frames() -> SpriteFrames:
	if _shared != null:
		return _shared
	var built := SpriteFrames.new()
	built.add_animation(&"puff")
	built.set_animation_loop(&"puff", false)
	built.set_animation_speed(&"puff", PLAYBACK_FPS)
	var sheet := load(SHEET_PATH) as Texture2D
	for region in _regions():
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = region
		built.add_frame(&"puff", atlas)
	_shared = built
	return built


static func _regions() -> Array[Rect2]:
	var columns: Array[Rect2] = [
		Rect2(8, 0, 300, 1),
		Rect2(320, 0, 299, 1),
		Rect2(633, 0, 298, 1),
		Rect2(951, 0, 294, 1),
	]
	var rows: Array[Vector2] = [
		Vector2(129, 137),
		Vector2(369, 210),
		Vector2(670, 224),
		Vector2(1043, 211),
	]
	var regions: Array[Rect2] = []
	for row in rows:
		for column in columns:
			regions.append(Rect2(column.position.x, row.x, column.size.x, row.y))
	return regions
