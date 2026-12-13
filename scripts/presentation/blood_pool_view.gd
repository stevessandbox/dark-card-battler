class_name BloodPoolView
extends Node2D
## One blood pool under a rooted unit. It grows when that root's damage lands.
##
## The sheet is 1280×1280, five columns of 256-pixel cells, and all 25 cells are
## painted. Frame 0 is the full pool. Later frames shrink it away. The pool
## opens on the smallest frame, eases toward the full frame once per successful
## hit, and plays forward from whatever size it reached when the root ends.
## The pool is visual only.


const SHEET_PATH := "res://assets/animation/blood_pool/blood_pool.png"
const CELL := 256
const COLUMNS := 5
const FRAME_COUNT := 25
## Forward playback while the pool shrinks away after the root ends.
const PLAYBACK_FPS := 12.0
## How long one damage step takes to ease in. A hit does not pop to the next size.
const GROW_STEP_SECONDS := 0.22
## Full pool. Another 30 percent above 0.375 * 1.7, about 0.829. Uniform, and never larger.
const SCALE := 0.375 * 1.7 * 1.3
## Draws with the soldiers, a few pixels behind the feet it sits under.
const DEPTH_BIAS := -4.0
const OPACITY := 0.85

## Y-sorted soldier layer. Empty in a headless test, which keeps the anchors here.
var sort_root: Node2D

var _cells: Array[AtlasTexture] = []
var _anchors: Dictionary = {}
var _states: Dictionary = {}


func pool_count() -> int:
	return _anchors.size()


func effect_for(root_id: int) -> Sprite2D:
	if not _anchors.has(root_id):
		return null
	var anchor := _anchors[root_id] as Node2D
	if anchor == null:
		return null
	return anchor.get_node_or_null("Pool") as Sprite2D


func shown_frame(root_id: int) -> int:
	if not _states.has(root_id):
		return -1
	return int((_states[root_id] as Dictionary)["frame"])


## Burst plus one pulse per tick interval. The current ritual fills on seven hits.
static func hits_to_fill(root: BloodRoot) -> int:
	if root == null or root.interval <= 0.0001:
		return 1
	return 1 + int(round(root.duration / root.interval))


## 0 is the smallest pool. 1 is frame 0, the full pool, at SCALE.
static func frame_for_growth(growth: float) -> int:
	var clamped := clampf(growth, 0.0, 1.0)
	return int(round(float(FRAME_COUNT - 1) * (1.0 - clamped)))


## Forward playback from the frame the pool had when the root disappeared.
static func shrink_frame(start_frame: int, age: float) -> int:
	var step := int(floor(maxf(0.0, age) * PLAYBACK_FPS + 0.0001))
	return mini(FRAME_COUNT - 1, maxi(0, start_frame) + step)


static func shrink_finished(start_frame: int, age: float) -> bool:
	var span := (FRAME_COUNT - 1) - clampi(start_frame, 0, FRAME_COUNT - 1)
	var step := int(floor(maxf(0.0, age) * PLAYBACK_FPS + 0.0001))
	return step > span


## Roots that have landed gain a pool at the ground point captured on the burst.
## A root that disappears shrinks its pool, then the sprite is removed.
func present(roots: Array, sim_elapsed: float, ground: BattlefieldProjection = null) -> void:
	var projection := ground if ground != null else BattlefieldProjection.new()
	_ensure_cells()
	var living := {}
	for entry in roots:
		var root := entry as BloodRoot
		if root == null or not root.burst_done or not root.connected:
			continue
		living[root.id] = true
		var state := _state_for(root)
		var span := hits_to_fill(root)
		var goal := clampf(float(root.damage_hits) / float(span), 0.0, 1.0)
		_ease_growth(state, goal, sim_elapsed, span)
		state["frame"] = frame_for_growth(float(state["shown"]))
		state["phase"] = "grow"
		_show(root.id, state, projection)
	var finished: Array[int] = []
	for key in _states.keys():
		var root_id := int(key)
		if living.has(root_id):
			continue
		var state: Dictionary = _states[root_id]
		if str(state["phase"]) != "shrink":
			state["phase"] = "shrink"
			state["shrink_from"] = int(state["frame"])
			state["shrink_at"] = sim_elapsed
		var start_frame := int(state["shrink_from"])
		var age := maxf(0.0, sim_elapsed - float(state["shrink_at"]))
		if shrink_finished(start_frame, age):
			finished.append(root_id)
			continue
		state["frame"] = shrink_frame(start_frame, age)
		_show(root_id, state, projection)
	for root_id in finished:
		_drop(root_id)


func _state_for(root: BloodRoot) -> Dictionary:
	if _states.has(root.id):
		return _states[root.id]
	var created := {
		"position": root.position,
		"frame": FRAME_COUNT - 1,
		"phase": "grow",
		"shown": 0.0,
		"seen": 0.0,
		"seen_set": false,
		"shrink_from": FRAME_COUNT - 1,
		"shrink_at": 0.0,
	}
	_states[root.id] = created
	return created


func _ease_growth(state: Dictionary, goal: float, sim_elapsed: float, span: int) -> void:
	var shown := float(state["shown"])
	var dt := 0.0
	if bool(state["seen_set"]):
		dt = maxf(0.0, sim_elapsed - float(state["seen"]))
	state["seen"] = sim_elapsed
	state["seen_set"] = true
	var step := 1.0 / float(maxi(span, 1))
	var speed := step / GROW_STEP_SECONDS
	state["shown"] = move_toward(shown, goal, speed * dt)


func _show(root_id: int, state: Dictionary, projection: BattlefieldProjection) -> void:
	var sprite := _ensure(root_id)
	var frame := clampi(int(state["frame"]), 0, FRAME_COUNT - 1)
	sprite.texture = _cells[frame]
	var anchor := sprite.get_parent() as Node2D
	var visual := projection.project(state["position"])
	anchor.position = visual + Vector2(0.0, DEPTH_BIAS)
	sprite.position = Vector2(0.0, -DEPTH_BIAS)


func _ensure(root_id: int) -> Sprite2D:
	if _anchors.has(root_id):
		var stored: Variant = _anchors[root_id]
		if is_instance_valid(stored):
			return (stored as Node2D).get_node("Pool") as Sprite2D
		_anchors.erase(root_id)
		_states.erase(root_id)
	var anchor := Node2D.new()
	anchor.name = "PoolAnchor%d" % root_id
	anchor.z_index = UnitView.Z_ALIVE
	anchor.z_as_relative = true
	var sprite := Sprite2D.new()
	sprite.name = "Pool"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SCALE, SCALE)
	sprite.modulate = Color(1.0, 1.0, 1.0, OPACITY)
	anchor.add_child(sprite)
	var host := sort_root if sort_root != null else self
	host.add_child(anchor)
	_anchors[root_id] = anchor
	return sprite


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


func _drop(root_id: int) -> void:
	_states.erase(root_id)
	if not _anchors.has(root_id):
		return
	var stored: Variant = _anchors[root_id]
	_anchors.erase(root_id)
	if is_instance_valid(stored):
		(stored as Node).free()


## Frees every pool while it is still alive. The anchors live under the soldier
## layer, which restart does not delete, so they have to be released here.
func clear() -> void:
	var ids: Array[int] = []
	for key in _anchors.keys():
		ids.append(int(key))
	for root_id in ids:
		_drop(root_id)
	_states.clear()


func _exit_tree() -> void:
	clear()
