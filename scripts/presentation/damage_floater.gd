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
## Same size as DODGE, in yellow. Rise, fade, and lifetime stay with the floater.
const MISS_COLOR := Color(1.0, 0.92, 0.1)
const MISS_FONT_SIZE := 13
const MISS_RISE := 12.0
## A defender avoided a hit that would have landed. Blue, and the same size as MISS.
const DODGE_COLOR := Color(0.45, 0.78, 0.95)
const DODGE_FONT_SIZE := 13
const DODGE_RISE := 18.0
## Divine Healing. Green, including a literal +0 when nothing was restored.
const HEAL_COLOR := Color(0.4, 0.92, 0.45)
## Card-battle Poison. A plain number, green, and the same rise as an ordinary hit.
const POISON_COLOR := Color(0.45, 0.95, 0.4)
## Card-battle Bleeding. A plain number, red, and the same rise as an ordinary hit.
const BLEED_COLOR := Color(0.95, 0.22, 0.2)
const HEAL_FONT_SIZE := 16
const HEAL_RISE := 22.0
## Last Testament swallowed the whole hit. Gold, and not a health number.
const ABSORB_COLOR := Color(1.0, 0.78, 0.32)
const ABSORB_FONT_SIZE := 16
const ABSORB_RISE := 26.0
const ABSORB_WIDTH := 132.0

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
	entry["dodge"] = false
	entry["heal"] = false
	entry["absorb"] = false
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
	entry["dodge"] = false
	entry["heal"] = false
	entry["absorb"] = false
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


## A direct hit was avoided by the defender. Same slot and lifetime as a number.
func spawn_dodge() -> void:
	var entry := _take()
	entry["text"] = "DODGE"
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = false
	entry["dodge"] = true
	entry["heal"] = false
	entry["absorb"] = false
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


## HP restored by Divine Healing. Zero is shown as +0.
func spawn_heal(amount: int) -> void:
	var entry := _take()
	entry["text"] = "+%d" % maxi(amount, 0)
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = false
	entry["dodge"] = false
	entry["heal"] = true
	entry["absorb"] = false
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


## Card-battle Poison damage. The number is the tick, drawn in green.
func spawn_poison(amount: int) -> void:
	if amount <= 0:
		return
	var entry := _take()
	entry["text"] = str(amount)
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = false
	entry["dodge"] = false
	entry["heal"] = false
	entry["absorb"] = false
	entry["poison"] = true
	entry["bleed"] = false
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


func poison_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in _active:
		flags.append(bool(entry.get("poison", false)))
	return flags


## Card-battle Bleeding damage. The number is the tick, drawn in red.
func spawn_bleed(amount: int) -> void:
	if amount <= 0:
		return
	var entry := _take()
	entry["text"] = str(amount)
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = false
	entry["dodge"] = false
	entry["heal"] = false
	entry["absorb"] = false
	entry["poison"] = false
	entry["bleed"] = true
	_active.append(entry)
	while _active.size() > MAX_SHOWN:
		_pool.append(_active.pop_front())
	queue_redraw()


func bleed_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in _active:
		flags.append(bool(entry.get("bleed", false)))
	return flags


## The barrier absorbed this entire hit. Health did not change.
func spawn_absorb(amount: int) -> void:
	if amount <= 0:
		return
	var entry := _take()
	entry["text"] = "ABSORB (%d)" % amount
	entry["age"] = 0.0
	entry["shift"] = float(_active.size() % 3 - 1) * STAGGER
	entry["critical"] = false
	entry["miss"] = false
	entry["dodge"] = false
	entry["heal"] = false
	entry["absorb"] = true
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


func dodge_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in _active:
		flags.append(bool(entry.get("dodge", false)))
	return flags


func _process(delta: float) -> void:
	if _active.is_empty():
		return
	var motion := delta
	var battle := BattleHost.find(self)
	if battle != null:
		motion = battle.combat_delta(delta)
	var changed := false
	for index in range(_active.size() - 1, -1, -1):
		var age := float(_active[index]["age"]) + motion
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
		var dodge := bool(entry.get("dodge", false))
		var heal := bool(entry.get("heal", false))
		var absorb := bool(entry.get("absorb", false))
		var poison := bool(entry.get("poison", false))
		var bleed := bool(entry.get("bleed", false))
		var ratio := clampf(float(entry["age"]) / DURATION, 0.0, 1.0)
		var rise := ABSORB_RISE if absorb else (HEAL_RISE if heal or poison or bleed else (DODGE_RISE if dodge else (MISS_RISE if miss else (CRITICAL_RISE if critical else RISE))))
		var size := ABSORB_FONT_SIZE if absorb else (HEAL_FONT_SIZE if heal or poison or bleed else (DODGE_FONT_SIZE if dodge else (MISS_FONT_SIZE if miss else (CRITICAL_FONT_SIZE if critical else FONT_SIZE))))
		var width := ABSORB_WIDTH if absorb else (48.0 if heal or poison or bleed else (64.0 if dodge else (56.0 if miss else (44.0 if critical else 36.0))))
		var at := Vector2(float(entry["shift"]) - (width * 0.5 if absorb else (28.0 if miss else 18.0)), -rise * ratio)
		var ink := ABSORB_COLOR if absorb else (BLEED_COLOR if bleed else (POISON_COLOR if poison else (HEAL_COLOR if heal else (DODGE_COLOR if dodge else (MISS_COLOR if miss else (CRITICAL_COLOR if critical else NUMBER_COLOR))))))
		var color := Color(ink, 1.0 - ratio * ratio)
		var outline := Color(0.05, 0.04, 0.03, color.a)
		var text := String(entry["text"])
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 4, outline)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
		if critical:
			draw_string(font, at + Vector2(1.0, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


func _take() -> Dictionary:
	if _pool.is_empty():
		return {"text": "", "age": 0.0, "shift": 0.0, "critical": false, "miss": false, "dodge": false, "heal": false, "absorb": false, "poison": false, "bleed": false}
	var reused: Dictionary = _pool.pop_back()
	reused["poison"] = false
	reused["bleed"] = false
	return reused
