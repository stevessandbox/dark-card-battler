class_name HobgoblinSandSpray
extends Node2D
## Sand kicked forward and upward by the Hobgoblin's sword scoop.
##
## The grains follow the blade, which faces screen-right until the sprite is
## flipped. They are not aimed at a target. The scoop meets the ground at
## cell 8 and pushes hardest on cells 9 and 10. Cells are the sprite frame
## numbers on the Sand Throw clip. The puff ends with
## that push and does not ride the follow-through.


const CELL_CENTER := Vector2(128.0, 128.0)
## Texture pixel at the front of the blade, facing right, where the scoop leaves the sword.
const SCOOP := Vector2(158.0, 226.0)
const EMIT_FIRST := 8
const EMIT_LAST := 10
## Pulls the rising scoop back down before the puff ends.
const GRAVITY := 460.0
const MAX_MOTES := 360
## Warm sandy orange from the scoop, plus the two lighter grains in that same sand.
const SAND := Color(0.988235, 0.611765, 0.227451, 0.96)
const SAND_LIGHT := Color(0.996078, 0.780392, 0.352941, 0.94)
const SAND_PALE := Color(0.996078, 0.882353, 0.450980, 0.92)

var _motes: Array[SandMote] = []
var _bank := 0.0
var _reached_y := 0.0
var _reached := false


func mote_count() -> int:
	return _motes.size()


## Highest point any mote of this swing has reached. Larger means lower on screen.
func reached_y() -> float:
	return _reached_y


func spread_x() -> float:
	return _span(true)


func spread_y() -> float:
	return _span(false)


func _span(horizontal: bool) -> float:
	if _motes.is_empty():
		return 0.0
	var least := _motes[0].position.x if horizontal else _motes[0].position.y
	var most := least
	for mote in _motes:
		var value := mote.position.x if horizontal else mote.position.y
		least = minf(least, value)
		most = maxf(most, value)
	return most - least


func leading_x(facing_left: bool) -> float:
	if _motes.is_empty():
		return 0.0
	var edge := _motes[0].position.x
	for mote in _motes:
		if facing_left:
			edge = minf(edge, mote.position.x)
		else:
			edge = maxf(edge, mote.position.x)
	return edge


func centroid() -> Vector2:
	if _motes.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for mote in _motes:
		sum += mote.position
	return sum / float(_motes.size())


func clear() -> void:
	_motes.clear()
	_bank = 0.0
	_reached = false
	_reached_y = 0.0
	queue_redraw()


func follow(unit: BattleUnit, body: UnitBattleSprite, delta: float) -> void:
	_advance(delta)
	if unit == null or body == null or not unit.alive:
		clear()
		return
	if body.animation != &"sand_throw" or not body.is_playing():
		_bank = 0.0
		return
	var frame := body.frame
	if frame < EMIT_FIRST or frame > EMIT_LAST:
		_bank = 0.0
		return
	_emit(body, delta, frame)


func _advance(delta: float) -> void:
	if _motes.is_empty():
		return
	var kept: Array[SandMote] = []
	for mote in _motes:
		mote.life -= delta
		if mote.life <= 0.0:
			continue
		mote.velocity.y += GRAVITY * delta
		mote.position += mote.velocity * delta
		if not _reached or mote.position.y < _reached_y:
			_reached = true
			_reached_y = mote.position.y
		kept.append(mote)
	_motes = kept
	queue_redraw()


func _emit(body: UnitBattleSprite, delta: float, frame: int) -> void:
	var rate := 160.0
	if frame == 9 or frame == 10:
		rate = 1280.0
	elif frame == 8:
		rate = 680.0
	_bank += rate * delta
	var spawned := 0
	while _bank >= 1.0 and _motes.size() < MAX_MOTES and spawned < 72:
		_bank -= 1.0
		spawned += 1
		_motes.append(_make(body))


func _make(body: UnitBattleSprite) -> SandMote:
	var mote := SandMote.new()
	var nose := Vector2.LEFT if body.flip_h else Vector2.RIGHT
	var scale := absf(body.scale.x)
	var tex := SCOOP + Vector2(randf_range(-26.0, 26.0), randf_range(-10.0, 10.0))
	var local := Vector2((tex.x - CELL_CENTER.x) * nose.x, tex.y - CELL_CENTER.y) * scale
	mote.position = body.position + local
	# The sword sweeps forward and up. The fan is wider than the last scoop,
	# and screen-up stays negative so a flipped sprite still rises.
	var climb := randf_range(0.55, 1.35)
	var speed := randf_range(340.0, 520.0)
	mote.velocity = Vector2(nose.x * cos(climb) * speed, -sin(climb) * speed)
	mote.span = randf_range(0.11, 0.16)
	mote.life = mote.span
	mote.fragment = randf() < 0.36
	mote.size = randf_range(4.6, 6.6) if mote.fragment else randf_range(2.8, 4.3)
	mote.color = _sand(mote.fragment)
	return mote


func _sand(fragment: bool) -> Color:
	var roll := randf()
	if fragment:
		return SAND if roll < 0.72 else SAND_LIGHT
	if roll < 0.55:
		return SAND
	if roll < 0.82:
		return SAND_LIGHT
	return SAND_PALE


func _draw() -> void:
	for mote in _motes:
		var fade := 1.0
		if mote.span > 0.0:
			var remaining := clampf(mote.life / mote.span, 0.0, 1.0)
			if remaining < 0.45:
				fade = remaining / 0.45
		var color := Color(mote.color.r, mote.color.g, mote.color.b, mote.color.a * fade)
		var half := mote.size * 0.5
		draw_rect(Rect2(mote.position - Vector2(half, half), Vector2(mote.size, mote.size)), color)


func _exit_tree() -> void:
	_motes.clear()


class SandMote extends RefCounted:
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var life := 0.0
	var span := 0.0
	var color := Color.WHITE
	var size := 1.0
	var fragment := false
