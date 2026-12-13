class_name DamageFloater
extends Node2D
## One shared rising-number painter. Each soldier view owns one.
## The entries are reused, so a crowded fight does not allocate a node per hit.

const DURATION := 0.62
const RISE := 22.0
const CRITICAL_RISE := 32.0
const FONT_SIZE := 16
const CRITICAL_FONT_SIZE := 20
const MAX_SHOWN := 4
const STAGGER := 11.0
const NUMBER_COLOR := Color(0.97, 0.96, 0.92)
const CRITICAL_COLOR := Color(1.0, 0.86, 0.15)
## Smaller and quieter than a damage number. Same rise-and-fade lifetime.
const MISS_COLOR := Color(0.78, 0.77, 0.74)
const MISS_FONT_SIZE := 12
const MISS_RISE := 12.0

var _pool: Array[Dictionary] = []
var _active: Array[Dictionary] = []


func spawn(amount: int, is_critical: bool = false) -> void:
	if amount <= 0:
		return
	var entry := _take()
	entry["text"] = str(amount)
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = is_critical
	entry["miss"] = false
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


## A direct attack failed its hit check. Uses the same slot and lifetime as a number.
func spawn_miss() -> void:
	var entry := _take()
	entry["text"] = "MISS"
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = true
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


func texts() -> PackedStringArray:
	var shown := PackedStringArray()
	for entry in _active:
		shown.append(String(entry["text"]))
	return shown


func critical_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in _active:
		flags.append(bool(entry["critical"]))
	return flags


func miss_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in _active:
		flags.append(bool(entry.get("miss", false)))
	return flags


func _process(delta: float) -> void:
	if _active.is_empty():
		return
	var changed := false
	for index in range(_active.size() - 1, -1, -1):
		var age := float(_active[index]["age"]) + delta
		_active[index]["age"] = age
		changed = true
		if age >= DURATION:
			_pool.append(_active[index])
			_active.remove_at(index)
	if changed:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for entry in _active:
		var critical := bool(entry["critical"])
		var miss := bool(entry.get("miss", false))
		var ratio := clampf(float(entry["age"]) / DURATION, 0.0, 1.0)
		var rise := MISS_RISE if miss else (CRITICAL_RISE if critical else RISE)
		var size := MISS_FONT_SIZE if miss else (CRITICAL_FONT_SIZE if critical else FONT_SIZE)
		var at := Vector2(float(entry["shift"]) - 18.0, -rise * ratio)
		var ink := MISS_COLOR if miss else (CRITICAL_COLOR if critical else NUMBER_COLOR)
		var color := Color(ink, 1.0 - ratio * ratio)
		var outline := Color(0.05, 0.04, 0.03, color.a)
		var text := String(entry["text"])
		var width := 44.0 if critical else 36.0
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 4, outline)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
		if critical:
			draw_string(font, at + Vector2(1.0, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


func _take() -> Dictionary:
	if _pool.is_empty():
		return {"text": "", "age": 0.0, "shift": 0.0, "critical": false, "miss": false}
	var reused: Dictionary = _pool.pop_back()
	return reused
