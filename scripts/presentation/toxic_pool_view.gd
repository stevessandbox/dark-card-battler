class_name ToxicPoolView
extends Node2D
## One toxic-pool sprite per death pool.
##
## The sprite uses the dedicated cauldron-spill sheet. Its size follows the
## effect's current radius, and its frame follows the effect's simulation age,
## so expansion, animation and lifetime all freeze when the battle is paused.
## It sits on the ground, behind soldiers and health bars.


var _projection: BattlefieldProjection
var _sprites: Dictionary = {}
var _frames: SpriteFrames


func effect_for(effect_id: int) -> AnimatedSprite2D:
	if not _sprites.has(effect_id):
		return null
	return _sprites[effect_id]


## Shows one sprite per active toxic pool and removes the rest.
func present(effects: Array, ground: BattlefieldProjection = null) -> void:
	if ground != null:
		_projection = ground
	elif _projection == null:
		_projection = BattlefieldProjection.new()
	var living := {}
	for effect in effects:
		if effect == null or effect.type != EnvironmentalEffect.Type.TOXIC_POOL or not effect.active:
			continue
		living[effect.id] = effect
		_place(effect)
	var stale: Array[int] = []
	for effect_id in _sprites.keys():
		if not living.has(effect_id):
			stale.append(int(effect_id))
	for effect_id in stale:
		var sprite: AnimatedSprite2D = _sprites[effect_id]
		_sprites.erase(effect_id)
		sprite.free()


func _place(effect: EnvironmentalEffect) -> void:
	var sprite := _ensure(effect.id)
	var span := _projection.project_radius(effect.radius)
	sprite.position = _projection.project(effect.position)
	sprite.scale = Vector2(span.x, span.y) / ToxicPool.POOL_REACH
	sprite.modulate = Color.WHITE
	sprite.frame = ToxicPool.frame_index(effect.age, ToxicPool.PLAYBACK_FPS)


func _ensure(effect_id: int) -> AnimatedSprite2D:
	if _sprites.has(effect_id):
		return _sprites[effect_id]
	if _frames == null:
		_frames = ToxicPool.frames()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "ToxicPool%d" % effect_id
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = _frames
	sprite.animation = &"pool"
	sprite.stop()
	add_child(sprite)
	_sprites[effect_id] = sprite
	return sprite
