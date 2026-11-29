class_name BattleView
extends Node2D
## Shows a BattleSimulation: owns it, feeds it time, and mirrors it on screen.
##
## Display only. It never decides anything about the fight; it creates one
## UnitView per simulated soldier and plays cosmetic effects when the simulation
## reports attacks, hits and deaths.

signal battle_ended(result: BattleSimulation.Result)

const UNIT_VIEW_SCENE: PackedScene = preload("res://scenes/battle/unit_view.tscn")

const GROUND_COLOR := Color(0.17, 0.22, 0.17)
const BORDER_COLOR := Color(0.32, 0.4, 0.32)
const CENTER_LINE_COLOR := Color(1.0, 1.0, 1.0, 0.08)

## Pause before the fight starts, so you can see the starting formations. Only
## delays when time is fed to the simulation; it changes nothing about the fight.
const START_DELAY := 1.0

@onready var _units_root: Node2D = %Units

var _simulation: BattleSimulation
var _encounter: MapNodeData
var _start_delay_remaining := 0.0
## Index == unit id.
var _views: Array[UnitView] = []


func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	restart()


## Keeps the fixed 1280x720 design area (and so the arena) centred when the window
## is wider or taller than 16:9: the "expand" stretch aspect adds room instead of
## black bars, anchored top-left. Only moves this view; the arena's own
## coordinates, which the simulation uses, never change.
func _update_layout() -> void:
	position = DisplaySettings.design_offset(get_viewport_rect().size)


func _process(delta: float) -> void:
	if _simulation == null:
		return
	if _start_delay_remaining > 0.0:
		_start_delay_remaining -= delta
		return
	_simulation.advance(delta)


## Throws the current battle away and starts a fresh one. Safe at any time.
func restart() -> void:
	for view in _views:
		view.queue_free()
	_views.clear()
	_start_delay_remaining = START_DELAY

	# Restart always rebuilds from the session's current army and never changes it,
	# so populations and deployment choices survive every restart. The enemies come
	# from the campaign's current Battle/Boss node; without one the fixed first
	# battle's goblins are used. With no session (the scene was opened on its own)
	# fall back to the fixed first battle.
	var session := GameManager.session
	_encounter = get_encounter()
	if session != null and _encounter != null:
		_simulation = BattleSetup.create_encounter_battle(GameData, session.army, _encounter)
	elif session != null:
		_simulation = BattleSetup.create_battle(GameData, session.army)
	else:
		_simulation = BattleSetup.create_first_battle(GameData)
	_simulation.unit_attacked.connect(_on_unit_attacked)
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_simulation.unit_died.connect(_on_unit_died)
	_simulation.battle_ended.connect(_on_battle_ended)

	for unit in _simulation.units:
		var view: UnitView = UNIT_VIEW_SCENE.instantiate()
		_units_root.add_child(view)
		view.setup(unit)
		_views.append(view)
	queue_redraw()


func get_simulation() -> BattleSimulation:
	return _simulation


## The campaign encounter being fought, or null when this battle is not part of
## the campaign (opened on its own, or the current node is not a fight).
func get_encounter() -> MapNodeData:
	var session := GameManager.session
	if session == null:
		return null
	var current := session.campaign.get_current_node()
	if current == null or current.type == MapNodeData.Type.CAMP:
		return null
	return current


func _draw() -> void:
	if _simulation == null:
		return
	var arena := _simulation.arena
	draw_rect(arena, GROUND_COLOR)
	draw_rect(arena, BORDER_COLOR, false, 2.0)
	var center_x := arena.get_center().x
	draw_line(Vector2(center_x, arena.position.y), Vector2(center_x, arena.end.y), CENTER_LINE_COLOR, 2.0)


func _on_unit_attacked(attacker_id: int, target_id: int) -> void:
	_views[attacker_id].play_attack()
	# Cosmetic only: tell the victim which way to recoil (always emitted just
	# before unit_damaged for the same hit).
	var away := _simulation.units[target_id].position - _simulation.units[attacker_id].position
	_views[target_id].set_recoil_direction(away.normalized())


func _on_unit_damaged(unit_id: int, amount: int) -> void:
	_views[unit_id].play_hit(amount)


func _on_unit_died(unit_id: int) -> void:
	_views[unit_id].play_death()


func _on_battle_ended(result: BattleSimulation.Result) -> void:
	battle_ended.emit(result)
