class_name VictimIndicatorView
extends Node2D
## The Warden's charge mark, drawn with the victim-indicator sheet.
##
## A mark exists only while that enemy's unit view reports shows_charge_mark().
## Ordinary attack targets do not qualify. The sprite is a child of the
## target's status node, so it follows the body and uses the overhead anchor.
## Frame 1 plays when the mark appears. Frames 2–25 then loop until the charge
## commitment ends.


var _sprites: Dictionary = {}
var _ages: Dictionary = {}


func mark_count() -> int:
	return _sprites.size()


func mark_for(unit_id: int) -> AnimatedSprite2D:
	if not _sprites.has(unit_id):
		return null
	var sprite: AnimatedSprite2D = _sprites[unit_id]
	if not is_instance_valid(sprite):
		return null
	return sprite


func frame_of(unit_id: int) -> int:
	var sprite := mark_for(unit_id)
	if sprite == null:
		return -1
	return sprite.frame


func in_loop(unit_id: int) -> bool:
	if not _ages.has(unit_id):
		return false
	return VictimIndicator.in_loop(float(_ages[unit_id]))


func clear() -> void:
	var ids: Array[int] = []
	for unit_id in _sprites.keys():
		ids.append(int(unit_id))
	for unit_id in ids:
		_drop(unit_id)


## `delta` is presentation time. Pass 0 while the battle is paused so the
## loop holds its frame. This does not read or write combat state.
func present(views: Array, delta: float) -> void:
	var wanted := {}
	for entry in views:
		var view := entry as UnitView
		if view == null or not is_instance_valid(view) or view.battle_unit_id() < 0:
			continue
		if not view.shows_charge_mark():
			continue
		wanted[view.battle_unit_id()] = view
	var stale: Array[int] = []
	for unit_id in _sprites.keys():
		if not wanted.has(unit_id):
			stale.append(int(unit_id))
	for unit_id in stale:
		_drop(unit_id)
	for unit_id in wanted.keys():
		_place(wanted[unit_id], delta)


func _place(view: UnitView, delta: float) -> void:
	var victim_id := view.battle_unit_id()
	var host := _host(view)
	var sprite := mark_for(victim_id)
	var age := 0.0
	if sprite == null or sprite.get_parent() != host:
		_drop(victim_id)
		sprite = _create(host)
		_sprites[victim_id] = sprite
		_ages[victim_id] = 0.0
	else:
		age = float(_ages[victim_id])
	age += maxf(delta, 0.0)
	_ages[victim_id] = age
	sprite.frame = VictimIndicator.shown_frame(age)
	sprite.position = VictimIndicator.local_position(view.body_crown())
	var shown := VictimIndicator.DISPLAY_SCALE * VictimIndicator.pulse_ratio(age)
	sprite.scale = Vector2(shown, shown)


func _host(view: UnitView) -> Node:
	var status := view.get_node_or_null("Status")
	if status != null:
		return status
	return view


func _create(host: Node) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.name = "VictimIndicator"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = VictimIndicator.frames()
	sprite.animation = &"entrance"
	sprite.speed_scale = 0.0
	sprite.z_index = 1
	sprite.modulate = Color.WHITE
	sprite.stop()
	host.add_child(sprite)
	return sprite


func _drop(unit_id: int) -> void:
	var sprite: AnimatedSprite2D = _sprites.get(unit_id)
	_sprites.erase(unit_id)
	_ages.erase(unit_id)
	if sprite != null and is_instance_valid(sprite):
		sprite.free()
