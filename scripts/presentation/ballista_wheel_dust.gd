class_name BallistaWheelDust
extends Node2D
## Short puffs under the Ballista's wheels while it is walking.
##
## The source sheet is one cloud that grows and breaks up. Both wheels share
## one playback clock, so a pair starts on the same frame and stays there.
## The pair finishes even if the engine stops. A stationary engine, including
## one that is firing, does not start another.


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
## The near tire covers a puff centred on the contact. This puff is shifted
## toward the open side and forward of that contact, and drawn larger, so the
## cloud spreads out from under the tire. The wheel stays in front of it.
## The far puff keeps the shared scale and its own contact.
const NEAR_EMERGE := Vector2(-13.0, 9.0)
const NEAR_PUFF_SCALE := 0.26
## Firing recoil kicks a short cloud back from each contact. Faster than the
## walk puff, so the burst is already breaking up while the engine is still sliding.
const RECOIL_FPS := 32.0
const RECOIL_SPREAD := 7.0

var _spawned := 0
## One clock for both wheels. The first pair waits the old near-wheel delay.
var _cooldown := 0.35
var _elapsed := 0.0
var _puffs: Array[AnimatedSprite2D] = []
var _recoil_spawned := 0
var _recoil_elapsed := 0.0
var _recoil_latched := false
var _recoil_puffs: Array[AnimatedSprite2D] = []
static var _shared: SpriteFrames


func puff_count() -> int:
	return _puffs.size()


func spawned_count() -> int:
	return _spawned


func recoil_count() -> int:
	return _recoil_puffs.size()


func recoil_spawned_count() -> int:
	return _recoil_spawned


func follow(unit: BattleUnit, body: UnitBattleSprite, delta: float) -> void:
	_advance(delta)
	_advance_recoil(delta)
	if unit == null or body == null or not unit.alive:
		return
	_watch_recoil(unit, body)
	if body.animation != &"walk" or not body.is_playing() or body.is_striking():
		return
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	_cooldown = INTERVAL
	_elapsed = 0.0
	for index in WHEELS.size():
		var pixel := WHEELS[index]
		var puff_scale := PUFF_SCALE
		if index == 0:
			pixel += NEAR_EMERGE
			puff_scale = NEAR_PUFF_SCALE
		_spawn(body, pixel, puff_scale)


func _spawn(body: UnitBattleSprite, pixel: Vector2, puff_scale: float) -> void:
	var puff := AnimatedSprite2D.new()
	puff.name = "Puff"
	puff.centered = true
	puff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	puff.sprite_frames = shared_frames()
	puff.animation = &"puff"
	# The parent sits one step behind the machine. A second negative index
	# would put the puff behind the opaque battlefield fill.
	puff.z_index = 0
	puff.scale = Vector2(puff_scale, puff_scale)
	puff.position = wheel_point(body, pixel)
	puff.frame = 0
	add_child(puff)
	_puffs.append(puff)
	_spawned += 1
	_seat(puff)


## One pair per shot, on the rising edge of the firing slide. A knock that
## cancels the attack is not a firing recoil, and a later tick of the same
## slide does not throw another pair.
func _watch_recoil(unit: BattleUnit, body: UnitBattleSprite) -> void:
	if not unit.shove_active:
		_recoil_latched = false
		return
	if _recoil_latched or not body.is_striking():
		return
	_recoil_latched = true
	_recoil_elapsed = 0.0
	for puff in _recoil_puffs:
		if is_instance_valid(puff):
			puff.queue_free()
	_recoil_puffs.clear()
	var back := recoil_shift(unit.shove_direction, _projection())
	for index in WHEELS.size():
		var puff_scale := PUFF_SCALE
		if index == 0:
			puff_scale = NEAR_PUFF_SCALE
		_spawn_recoil(body, WHEELS[index], puff_scale, back, index)


func _spawn_recoil(body: UnitBattleSprite, pixel: Vector2, puff_scale: float, back: Vector2, index: int) -> void:
	var puff := AnimatedSprite2D.new()
	puff.name = "RecoilNear" if index == 0 else "RecoilFar"
	puff.centered = true
	puff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	puff.sprite_frames = shared_frames()
	puff.animation = &"puff"
	puff.z_index = 0
	puff.scale = Vector2(puff_scale, puff_scale)
	puff.position = wheel_point(body, pixel) + back
	puff.frame = 0
	add_child(puff)
	_recoil_puffs.append(puff)
	_recoil_spawned += 1
	_seat(puff)


func _advance_recoil(delta: float) -> void:
	if _recoil_puffs.is_empty():
		return
	_recoil_elapsed += maxf(delta, 0.0)
	var index := int(floor(_recoil_elapsed * RECOIL_FPS))
	if index >= shared_frames().get_frame_count(&"puff"):
		for puff in _recoil_puffs:
			if is_instance_valid(puff):
				puff.queue_free()
		_recoil_puffs.clear()
		return
	for puff in _recoil_puffs:
		if not is_instance_valid(puff):
			continue
		puff.frame = index
		_seat(puff)


func _projection() -> BattlefieldProjection:
	var host := get_parent() as UnitView
	if host == null:
		return null
	return host.projection


## View-space step backward along the firing slide. Zero when there is no direction.
static func recoil_shift(direction: Vector2, projection: BattlefieldProjection) -> Vector2:
	if direction.length_squared() < 0.0001:
		return Vector2.ZERO
	var step := direction.normalized() * RECOIL_SPREAD
	if projection == null:
		return step
	return projection.project(step) - projection.project(Vector2.ZERO)


func _advance(delta: float) -> void:
	if _puffs.is_empty():
		return
	_elapsed += maxf(delta, 0.0)
	var index := int(floor(_elapsed * PLAYBACK_FPS))
	if index >= shared_frames().get_frame_count(&"puff"):
		for puff in _puffs:
			if is_instance_valid(puff):
				puff.queue_free()
		_puffs.clear()
		return
	for puff in _puffs:
		if not is_instance_valid(puff):
			continue
		puff.frame = index
		_seat(puff)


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
