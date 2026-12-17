class_name BattleView
extends Node2D
## Battlefield. Preparation keeps its own placed formations and only draws
## previews. A drag draws the formation under the cursor and commits it on
## release when BattleSetup would accept that centre. Start Battle copies the
## committed positions into a new simulation and, after the usual one-second
## delay, lets that simulation run itself.
##
## Which types may take part is encounter state on _roster. A type becomes
## selected when it is placed, or when a roster drag is released back on the
## roster to hold it in reserve. Pulling a formation back off the field
## deselects it. The roster locks when combat starts. A selected type still in
## reserve can then be called in from the friendly edge, once, as a whole.
##
## Placement and reinforcements never change ArmyState. The drag preview is
## drawn here and never creates simulation units.

signal battle_ended(result: BattleSimulation.Result)
## Presentation only. Empty when the pointer leaves every deployed soldier.
signal formation_hovered(unit_id: StringName)
## A click on a deployed formation that did not move it.
signal formation_clicked(unit_id: StringName)
## A roster press that was released without moving, still over the roster.
signal roster_clicked(unit_id: StringName)

const UNIT_VIEW_SCENE: PackedScene = preload("res://scenes/battle/unit_view.tscn")
const _BallistaShots = preload("res://scripts/presentation/ballista_shot_view.gd")
const _FlightShots = preload("res://scripts/presentation/flight_shot_view.gd")

const GROUND_COLOR := Color(0.17, 0.22, 0.17)
const BORDER_COLOR := Color(0.32, 0.4, 0.32)
const CENTER_LINE_COLOR := Color(1.0, 1.0, 1.0, 0.08)
const PREVIEW_ENEMY := Color(0.85, 0.35, 0.3)
## Resting copy of a formation while it is being moved.
const PREVIEW_GHOST_ALPHA := 0.28
## Follows the cursor when the drop would be rejected.
const PREVIEW_INVALID_ALPHA := 0.32
## Ring around a drop BattleSetup would accept.
const PREVIEW_VALID_RING := Color(0.75, 1.0, 0.8, 0.95)
const OBJECTIVE_COLOR := Color(0.72, 0.55, 0.9)
const OBJECTIVE_BROKEN_COLOR := Color(0.28, 0.24, 0.32)
const OBJECTIVE_RING_COLOR := Color(0.9, 0.85, 0.55)
const PROTECT_BODY := Color(0.62, 0.42, 0.22)
const PROTECT_WHEEL := Color(0.22, 0.16, 0.12)
const SNOW_GROUND := Color(0.72, 0.8, 0.86)
const WARNING_COLOR := Color(0.95, 0.82, 0.25, 0.9)
const BURN_COLOR := Color(0.95, 0.42, 0.12, 0.45)
const POISON_COLOR := Color(0.35, 0.75, 0.28, 0.4)
const SLIME_COLOR := Color(0.38, 0.46, 0.16, 0.72)
const SLIME_DARK := Color(0.28, 0.22, 0.1, 0.8)
const BOMB_COLOR := Color(0.96, 0.42, 0.08)
const BOMB_CORE_COLOR := Color(1.0, 0.92, 0.55)
const BOMB_OUTLINE_COLOR := Color(0.18, 0.05, 0.02)
const PROJECTILE_COLOR := Color(0.96, 0.86, 0.28, 1)
## Large enough to follow across the field, and distinct from a soldier's body.
const BOMB_RADIUS := 13.0
const BLAST_COLOR := Color(1.0, 0.85, 0.4, 0.55)
## A release this close to where the drag started is a click, not a move.
const CLICK_SLOP := 6.0
## Ground mark for a Move command. Warm, so it is not the selection ring.
const MOVE_MARK_COLOR := Color(0.96, 0.74, 0.28, 0.95)
## How long the arrival flash stays before a finished order may fade.
const MOVE_MARK_ACK := 0.4
const MOVE_MARK_FADE := 0.35
## Planted banner for a Defend order. The picture is tall, so this is the
## opaque height on the field. Width follows the picture.
const DEFEND_MARKER_TEXTURE: Texture2D = preload("res://assets/art/location_marker.png")
const DEFEND_MARKER_HEIGHT := 84.0
const DEFAULT_VIEWPORT_SETTINGS: BattlefieldViewportSettings = preload("res://resources/presentation/default_battlefield_viewport.tres")

## Pause before the fight starts, so you can see the starting formations. Only
## delays when time is fed to the simulation; it changes nothing about the fight.
const START_DELAY := 1.0
## Shared impact used by both development hazard fields.
const TRIAL_IMPACT := Vector2(760.0, 385.0)

@onready var _stage: Node2D = $Stage
@onready var _camera: Camera2D = %BattlefieldCamera
@onready var _units_root: Node2D = %Units
var _hazards: HazardCanvas
var _slime_trails: Node2D
var _ballista_shots
var _flight_shots
var _blood_rain: BloodRainView
var _blood_roots: BloodRootView
var _golden_orbs: GoldenOrbView
var _blood_pools: BloodPoolView
var _toxic_pools: ToxicPoolView
var _victim_indicators: VictimIndicatorView
var _panning := false
## Right button is a click until the pointer leaves CLICK_SLOP, then a camera drag.
var _right_down := false
var _right_press := Vector2.ZERO
var _right_dragged := false
## Alt was held when this right-click began. A drag still never issues an order.
var _right_alt := false
## One banner per distinct Defend destination. Children of the unit layer.
var _defend_markers: Array[Node2D] = []
var _defend_marker_used := Rect2()
var _defend_marker_measured := false
## Pointer is over a banner. Presentation only.
var _defend_hover_on := false
var _defend_hover_at := Vector2.ZERO
## Ground point of the latest Move, and the orders that retire the mark.
var _move_mark_on := false
var _move_mark := Vector2.ZERO
var _move_mark_age := 0.0
var _move_mark_fade := 0.0
var _move_mark_leaving := false
var _move_watch: Array = []
## Logical ground to view space. Identity settings match the simulation's pixels.
var projection := BattlefieldProjection.new()
## Preview dots from the last draw, in view space.
var projected_preview_points := PackedVector2Array()
## Projected objective centre from the last draw. Valid when objective_has_visual is set.
var objective_visual_position := Vector2.ZERO
var objective_has_visual := false

var _simulation: BattleSimulation
var _encounter: MapNodeData
## Empty during a campaign fight. Set for a development hazard field.
var _trial_id: StringName = &""
## Business Gobber field only. C makes her next landed hit Charm, then the
## chance returns to the catalog value so later hits stay at 30 percent.
var _field_charm_armed := false
var _charm_log: Label
var _charm_lines: PackedStringArray = PackedStringArray()
var _start_delay_remaining := 0.0
var _started := false
## Speed restored by Resume. Pause does not clear it, and 0 is not a choice.
var _chosen_speed := 1.0
## unit id -> centre of that type's formation block. Empty when the fight opens.
var _centers: Dictionary = {}
var _roster_drag: StringName = &""
var _formation_drag: StringName = &""
var _drag_origin := Vector2.ZERO
var _center_origin := Vector2.ZERO
## Latest cursor in logical battlefield coordinates. Visual input is unprojected
## before it is stored. The preview is not drawn until the pointer has moved
## (or an existing formation has been grabbed).
var _drag_cursor := Vector2.ZERO
var _drag_has_cursor := false
var _return_zone: Control
## Index == unit id. Empty during preparation.
var _views: Array[UnitView] = []
## Types chosen for this encounter. Cleared by restart(); not part of the army.
var _roster := BattleRoster.new()
## unit id -> formation id. Encounter only. A newly selected type starts on Line.
const DEFAULT_FORMATION := &"line"
var _formation_ids: Dictionary = {}
## True only after this view has copied the session preparation. Exit and
## restart write back only once this is set, so an unbound view cannot replace
## a saved field with an empty one.
var _preparation_bound := false
var _bound_encounter: StringName = &""
var _bound_generation := 0
var _hovered_type: StringName = &""
## Counts calls that are about to place a type. A zero-owned type returns
## before this increases, so it never reaches the placement check.
var placement_attempts := 0
var viewport_settings: BattlefieldViewportSettings
## Negative left component means "use the settings resource".
var _screen_insets := Vector4(-1.0, -1.0, -1.0, -1.0)
## Set when the player zooms or pans, so a resize does not snap back to the fit.
var _view_customized := false
var _environment: BattlefieldEnvironment
var _presentation: EnvironmentPresentation
var _ground: GroundCanvas
var _atmosphere: AtmosphereCanvas
var _scenery: Array[Node] = []
var _grid: BattlefieldGrid
var _range: BattlefieldRange
## G shows the measurement grid. Development scenes turn this on. The campaign does not.
var _development_grid := false
## R shows the selected soldier's strike ring. Off until a development scene asks.
var _range_enabled := false
var _selected_id := -1
## Friendly soldiers the player has clicked. Independent of the development range pick.
var _selection := BattleSelection.new()
var _selection_armed := false
var _selection_press := Vector2.ZERO
## Frame pictures sampled while picking a soldier. Keyed by the texture.
var _frame_images: Dictionary = {}


func _ready() -> void:
	_ground = GroundCanvas.new()
	_ground.name = "GroundCanvas"
	add_child(_ground)
	_ensure_viewport_settings()
	_hazards = HazardCanvas.new()
	_hazards.name = "Hazards"
	_hazards.view = self
	# Same layer as living soldiers, and later in the tree, so the bomb
	# paints over bodies without climbing above the rest of the screen.
	_hazards.z_index = 1
	_stage.add_child(_hazards)
	_slime_trails = Node2D.new()
	_slime_trails.name = "SlimeTrails"
	# Under the soldiers. Each ribbon is the shared procedural trail.
	_slime_trails.z_index = 0
	_stage.add_child(_slime_trails)
	_stage.move_child(_slime_trails, 0)
	_ballista_shots = _BallistaShots.new()
	_ballista_shots.name = "BallistaShots"
	# Above the soldiers and the hazard marks, still on the stage the camera frames.
	_ballista_shots.z_index = 2
	_ballista_shots.projection = projection
	_stage.add_child(_ballista_shots)
	_flight_shots = _FlightShots.new()
	_flight_shots.name = "FlightShots"
	_flight_shots.z_index = 2
	_flight_shots.projection = projection
	_stage.add_child(_flight_shots)
	_blood_rain = BloodRainView.new()
	_blood_rain.name = "BloodRain"
	_blood_rain.view = self
	# Same layer as the stage, and the first child, so the pool paints after the
	# battlefield fill and before soldiers. A negative z_index draws behind that
	# opaque ground and the rain disappears. Living soldiers use z_index 1.
	_blood_rain.z_index = 0
	_stage.add_child(_blood_rain)
	_stage.move_child(_blood_rain, 0)
	_blood_roots = BloodRootView.new()
	_blood_roots.name = "BloodRoots"
	# Each root is parented under its target, behind that body. The same sprite is drawn again only where that body is opaque.
	_blood_roots.sort_root = _units_root
	_blood_roots.unit_host = Callable(self, "_root_unit_host")
	_blood_roots.z_index = 0
	_stage.add_child(_blood_roots)
	_stage.move_child(_blood_roots, _units_root.get_index())
	_golden_orbs = GoldenOrbView.new()
	_golden_orbs.name = "GoldenOrbs"
	# Above the soldiers so the orb reads clearly. Its light still falls on them.
	_golden_orbs.orb_color = GoldenOrbView.ORB_COLOR
	_golden_orbs.highlight_color = GoldenOrbView.HIGHLIGHT_COLOR
	_golden_orbs.light_color = GoldenOrbView.LIGHT_COLOR
	_golden_orbs.glow_color = GoldenOrbView.GLOW_COLOR
	_golden_orbs.z_index = 2
	_stage.add_child(_golden_orbs)
	_blood_pools = BloodPoolView.new()
	_blood_pools.name = "BloodPools"
	# Anchors are parented into the y-sorted soldiers. This node only owns the sheet.
	_blood_pools.sort_root = _units_root
	_blood_pools.z_index = 0
	_stage.add_child(_blood_pools)
	_toxic_pools = ToxicPoolView.new()
	_toxic_pools.name = "ToxicPools"
	_toxic_pools.z_index = 0
	_stage.add_child(_toxic_pools)
	_stage.move_child(_toxic_pools, 0)
	_victim_indicators = VictimIndicatorView.new()
	_victim_indicators.name = "VictimIndicators"
	_stage.add_child(_victim_indicators)
	_grid = BattlefieldGrid.new()
	_grid.name = "BattlefieldGrid"
	_grid.view = self
	_grid.visible = false
	_grid.z_index = 0
	_stage.add_child(_grid)
	_stage.move_child(_grid, _units_root.get_index())
	_range = BattlefieldRange.new()
	_range.name = "BattlefieldRange"
	_range.view = self
	_range.visible = false
	_range.z_index = 0
	_stage.add_child(_range)
	_stage.move_child(_range, _units_root.get_index())
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	reset_view()
	restart()
	_load_session_preparation()
	_preparation_bound = true


func _exit_tree() -> void:
	if _preparation_bound:
		_store_session_preparation()


func set_return_zone(zone: Control) -> void:
	_return_zone = zone


## Keeps the fixed 1280x720 design area centred when the window is wider or taller
## than 16:9. This moves the whole battlefield widget. The camera pans and zooms
## inside the stage and does not use this offset. A resize refits only while the
## player has not taken the camera.
func _update_layout() -> void:
	position = DisplaySettings.design_offset(get_viewport_rect().size)
	if _view_customized:
		_apply_camera_limits()
		_clamp_camera()
	else:
		_apply_automatic_frame()


func _ensure_viewport_settings() -> void:
	if viewport_settings == null:
		viewport_settings = DEFAULT_VIEWPORT_SETTINGS.duplicate()


func set_screen_insets(insets: Vector4) -> void:
	_ensure_viewport_settings()
	_screen_insets = insets
	if _view_customized:
		_clamp_camera()
	else:
		_apply_automatic_frame()


func available_viewport() -> Rect2:
	_ensure_viewport_settings()
	return viewport_settings.available_rect(_screen_size(), _screen_insets)


func presentation_screen_size() -> Vector2:
	return _screen_size()


func has_custom_view() -> bool:
	return _view_customized


func current_environment() -> BattlefieldEnvironment:
	return _environment


func set_environment(environment: BattlefieldEnvironment) -> void:
	_environment = environment
	if environment == null:
		_presentation = null
	else:
		_presentation = environment.resolved_presentation(presentation_seed(), presentation_identity())
		_presentation.weather = _resolved_weather()
	_rebuild_scenery()
	_rebuild_atmosphere()
	queue_redraw()
	if _grid != null:
		_grid.queue_redraw()
	if not _view_customized:
		_apply_automatic_frame()


func presentation_seed() -> int:
	var session := GameManager.session
	if session == null:
		return 0
	return session.run_seed


## Encounter id, or the development trial id when this battle is not a campaign fight.
func presentation_identity() -> StringName:
	if _encounter != null and _encounter.id != &"":
		return _encounter.id
	if _trial_id != &"":
		return _trial_id
	return &""


func _resolved_weather() -> WeatherState:
	var options: Array[WeatherOption] = []
	if _encounter != null:
		options = _encounter.weather_options
	return WeatherState.resolve(presentation_seed(), presentation_identity(), options)


## Points the camera at the projected arena inside the available viewport.
## Does not move this widget. Clears a player pan or zoom.
func reset_view() -> void:
	_ensure_viewport_settings()
	_view_customized = false
	_camera.enabled = true
	_camera.position_smoothing_enabled = false
	_apply_automatic_frame()


func _screen_size() -> Vector2:
	var size := get_viewport_rect().size
	if size.x < 2.0 or size.y < 2.0:
		return Vector2(1280.0, 720.0)
	return size


## Fits the projected arena into the HUD-safe rect. That rect already includes the
## single frame gap, so the composition margin is not reserved again.
func _apply_automatic_frame() -> void:
	if _camera == null:
		return
	_ensure_viewport_settings()
	var content := projected_arena_bounds()
	var available := available_viewport()
	var zoom := viewport_settings.fit_zoom(content, available, false)
	_camera.zoom = Vector2(zoom, zoom)
	_camera.position = viewport_settings.framed_camera_position(content, available, _screen_size(), zoom)
	_apply_camera_limits()
	_clamp_camera()


func _apply_camera_limits() -> void:
	var bounds := projected_ground_bounds().merge(projected_arena_bounds())
	_camera.limit_left = int(floor(bounds.position.x))
	_camera.limit_top = int(floor(bounds.position.y))
	_camera.limit_right = int(ceil(bounds.end.x))
	_camera.limit_bottom = int(ceil(bounds.end.y))


func _framed_position(zoom: float) -> Vector2:
	return viewport_settings.framed_camera_position(projected_arena_bounds(), available_viewport(), _screen_size(), zoom)


func battle_arena() -> Rect2:
	return _framing_environment().resolved_arena()


func projected_arena_bounds() -> Rect2:
	return BattlefieldViewportSettings.projected_bounds(battle_arena(), projection)


## Visual bounds of the environment ground. The pan range.
func projected_ground_bounds() -> Rect2:
	return BattlefieldViewportSettings.projected_bounds(_framing_environment().resolved_ground(), projection)


## Arena plus composition margin. The automatic camera keeps this inside the safe area.
func protected_bounds() -> Rect2:
	_ensure_viewport_settings()
	var environment := _framing_environment()
	return viewport_settings.protected_frame(environment.resolved_arena(), environment.resolved_margin(), environment.resolved_ground(), projection)


## The fitted picture: arena, composition margin, then the viewport's aspect.
func composition_bounds() -> Rect2:
	_ensure_viewport_settings()
	var environment := _framing_environment()
	return viewport_settings.composed_frame(environment.resolved_arena(), environment.resolved_margin(), environment.resolved_ground(), projection, available_viewport())


## The smallest zoom that still shows the whole projected arena.
## Manual zoom uses this instead of a fixed floor, so the first step cannot jump.
func zoom_floor() -> float:
	_ensure_viewport_settings()
	return viewport_settings.fit_zoom(projected_arena_bounds(), available_viewport(), false)


func _framing_environment() -> BattlefieldEnvironment:
	if _environment != null:
		return _environment
	return BattlefieldEnvironments.plain_ground()


func camera_position() -> Vector2:
	return _camera.position


func view_zoom() -> float:
	return _camera.zoom.x


func set_view_zoom(value: float) -> void:
	_ensure_viewport_settings()
	var zoom := clampf(value, zoom_floor(), viewport_settings.max_zoom)
	_camera.zoom = Vector2(zoom, zoom)
	_view_customized = true
	_clamp_camera()


func pan_view(world_delta: Vector2) -> void:
	_camera.position += world_delta
	_view_customized = true
	_clamp_camera()


## Screen pixel to a ground point. The widget's design offset cancels out of the
## camera transform, so only the camera position and zoom are involved.
func logical_from_screen(screen: Vector2, viewport_size: Vector2) -> Vector2:
	return projection.unproject(_visual_from_screen(screen, viewport_size))


func screen_from_logical(logical: Vector2, viewport_size: Vector2 = Vector2.ZERO) -> Vector2:
	var visual := projection.project(logical)
	var size := viewport_size if viewport_size != Vector2.ZERO else get_viewport_rect().size
	return (visual - _camera.position) * _camera.zoom.x + size * 0.5


func _visual_from_screen(screen: Vector2, viewport_size: Vector2 = Vector2.ZERO) -> Vector2:
	var size := viewport_size if viewport_size != Vector2.ZERO else get_viewport_rect().size
	var zoom := _camera.zoom.x if not is_zero_approx(_camera.zoom.x) else 1.0
	return (screen - size * 0.5) / zoom + _camera.position


func _clamp_camera() -> void:
	if _camera == null or viewport_settings == null:
		return
	var bounds := projected_ground_bounds().merge(projected_arena_bounds())
	var zoom := _camera.zoom.x if not is_zero_approx(_camera.zoom.x) else 1.0
	var half := _screen_size() / zoom * 0.5
	var preferred := _framed_position(zoom)
	_camera.position.x = _clamp_axis(_camera.position.x, bounds.position.x, bounds.end.x, half.x, preferred.x)
	_camera.position.y = _clamp_axis(_camera.position.y, bounds.position.y, bounds.end.y, half.y, preferred.y)
	var size := _screen_size()
	var available := available_viewport()
	var arena := projected_arena_bounds()
	_camera.position.x = _keep_arena_on_axis(_camera.position.x, arena.position.x, arena.end.x, available.position.x, available.end.x, size.x, zoom)
	_camera.position.y = _keep_arena_on_axis(_camera.position.y, arena.position.y, arena.end.y, available.position.y, available.end.y, size.y, zoom)


func _clamp_axis(value: float, min_edge: float, max_edge: float, half: float, preferred: float) -> float:
	var low := min_edge + half
	var high := max_edge - half
	if low > high:
		return preferred
	return clampf(value, minf(low, preferred), maxf(high, preferred))


## Keeps the playable arena inside the HUD-safe view when that view is large
## enough. When the player has zoomed in, the view cannot cover the arena, so
## pan may move across it but cannot leave the arena entirely.
func _keep_arena_on_axis(camera_axis: float, content_min: float, content_max: float, view_min: float, view_max: float, screen_extent: float, zoom: float) -> float:
	var safe := zoom if not is_zero_approx(zoom) else 1.0
	var contain_min := content_max - (view_max - screen_extent * 0.5) / safe
	var contain_max := content_min - (view_min - screen_extent * 0.5) / safe
	if contain_min <= contain_max + 1.0:
		return clampf(camera_axis, minf(contain_min, contain_max), maxf(contain_min, contain_max))
	var overlap_min := content_min - (view_max - screen_extent * 0.5) / safe
	var overlap_max := content_max - (view_min - screen_extent * 0.5) / safe
	if overlap_min > overlap_max:
		return camera_axis
	return clampf(camera_axis, overlap_min, overlap_max)


func _pointer_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null


## Status pictures and their panels are not menus. The wheel still zooms there.
## Any other control, such as a button, keeps the wheel.
func _wheel_blocked_by(control: Control) -> bool:
	var node: Node = control
	while node != null:
		if node is StatusTooltip:
			return false
		if node.name == "Hover" and node.get_parent() != null and node.get_parent().get_node_or_null("Tooltip") is StatusTooltip:
			return false
		node = node.get_parent()
	return control != null


func _handle_camera_input(event: InputEvent) -> bool:
	if is_dragging():
		return false
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not button.pressed or _wheel_blocked_by(get_viewport().gui_get_hovered_control()):
				return false
			var old_zoom := view_zoom()
			var step := viewport_settings.zoom_step if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / viewport_settings.zoom_step
			var new_zoom := clampf(old_zoom * step, zoom_floor(), viewport_settings.max_zoom)
			if is_equal_approx(old_zoom, new_zoom):
				return true
			var size := get_viewport_rect().size
			var focal := (button.position - size * 0.5) / old_zoom + _camera.position
			_camera.zoom = Vector2(new_zoom, new_zoom)
			var shifted := (button.position - size * 0.5) / new_zoom + _camera.position
			_camera.position += focal - shifted
			_view_customized = true
			_clamp_camera()
			return true
		if button.button_index == MOUSE_BUTTON_RIGHT:
			if button.pressed:
				if _pointer_over_ui():
					return false
				_right_down = true
				_right_press = button.position
				_right_dragged = false
				_right_alt = button.alt_pressed
				_panning = false
				_selection_armed = false
				return true
			if _right_down or _panning:
				var dragged := _right_dragged or _panning or button.position.distance_to(_right_press) > CLICK_SLOP
				_right_down = false
				_panning = false
				_right_dragged = false
				if not dragged and not _pointer_over_ui():
					_command_at_screen(button.position)
				return true
			return false
	if event is InputEventMouseMotion and (_panning or _right_down):
		var motion := event as InputEventMouseMotion
		if _right_down and motion.position.distance_to(_right_press) > CLICK_SLOP:
			_right_dragged = true
			_panning = true
		if _panning:
			var zoom := view_zoom() if not is_zero_approx(view_zoom()) else 1.0
			pan_view(-motion.relative / zoom)
		return true
	return false


func _process(delta: float) -> void:
	_present_ground()
	if _development_grid:
		_refresh_development_range()
	advance_battle(delta)
	_present_move_marker(delta)
	_sync_attack_marks()
	_sync_defend_markers()
	var motion := combat_delta(delta)
	_present_ballista_shots(motion)
	_present_flight_shots(motion)


## Frame time scaled by the simulation speed. Zero while the battle is paused.
## Nodes outside a running battle keep the frame delta they were given.
func combat_delta(frame_delta: float) -> float:
	if _simulation != null and _simulation.paused:
		return 0.0
	if _simulation == null:
		return frame_delta
	return frame_delta * _simulation.speed


func simulation_speed() -> float:
	if _simulation == null:
		return 1.0
	return _simulation.speed


func simulation_paused() -> bool:
	return _simulation != null and _simulation.paused


## True while the fight can still move soldiers. A finished battle reports no.
func battle_is_ongoing() -> bool:
	return _simulation != null and _simulation.result == BattleSimulation.Result.ONGOING


## Ticks consumed by the latest advance. -1 before the battle is running.
func simulation_steps() -> int:
	if _simulation == null or not _started:
		return -1
	return _simulation.steps_this_frame


## Feeds the pre-fight delay, then the simulation. Reinforcements are refused
## while the delay is still counting down. A call that finishes the delay does
## not also run a tick; the next call does.
func advance_battle(delta: float) -> void:
	if not _started or _simulation == null:
		return
	_sync_selection_visuals()
	_simulation.steps_this_frame = 0
	if _start_delay_remaining > 0.0:
		if not _simulation.paused:
			_start_delay_remaining = maxf(0.0, _start_delay_remaining - delta)
		_refresh_hazards()
		_present_victim_indicators(combat_delta(delta))
		return
	_simulation.advance(delta)
	_release_field_charm_if_spent()
	if _simulation.objective != null or not _simulation.bombs.is_empty() or not _simulation.effects.is_empty() or not _simulation.projectiles.is_empty():
		queue_redraw()
		_refresh_hazards()
	if _blood_rain != null:
		_blood_rain.present(_simulation.elapsed, _simulation.blood_rains, projection)
		_blood_rain.queue_redraw()
	if _blood_roots != null:
		_blood_roots.present(_simulation.blood_roots, projection)
	if _golden_orbs != null:
		_golden_orbs.present(_simulation.ritual_volleys, _simulation.units, _views, _simulation.blood_roots, projection)
	if _blood_pools != null:
		_blood_pools.present(_simulation.blood_roots, _simulation.elapsed, projection)
	if _toxic_pools != null:
		_toxic_pools.present(_simulation.effects, projection)
	_present_slime_trails()
	_present_victim_indicators(combat_delta(delta))


## Parents each living Slimebug ribbon under the field and projects it with the soldiers.
func _root_unit_host(target_id: int) -> Node2D:
	if target_id < 0 or target_id >= _views.size():
		return null
	var view := _views[target_id]
	if view == null or not is_instance_valid(view):
		return null
	return view


func _present_slime_trails() -> void:
	if _slime_trails == null or _simulation == null:
		return
	var keep: Dictionary = {}
	for unit_id in _simulation.slime_trails:
		var trail = _simulation.slime_trails[unit_id]
		if trail == null or not is_instance_valid(trail):
			continue
		keep[trail.get_instance_id()] = true
		if trail.get_parent() != _slime_trails:
			_slime_trails.add_child(trail)
		trail.projection = projection
		trail.z_index = 0
	var leftover: Array[Node] = []
	for child in _slime_trails.get_children():
		if not keep.has(child.get_instance_id()):
			leftover.append(child)
	for child in leftover:
		_slime_trails.remove_child(child)


func _present_victim_indicators(delta: float) -> void:
	if _victim_indicators == null or _simulation == null:
		return
	_victim_indicators.present(_views, delta)


func is_preparing() -> bool:
	return not _started


func has_placements() -> bool:
	return not _centers.is_empty()


func is_placed(unit_id: StringName) -> bool:
	return _centers.has(unit_id)


func preview_positions(unit_id: StringName) -> PackedVector2Array:
	if not _centers.has(unit_id):
		return PackedVector2Array()
	return _points_for(unit_id, _centers[unit_id])


## Soldier positions of the formation following the cursor. Empty when nothing
## is being dragged. Does not read or write the committed layout.
func drag_preview_positions() -> PackedVector2Array:
	var unit_id := _drag_unit_id()
	if not _drag_has_cursor or unit_id == &"":
		return PackedVector2Array()
	return _points_for(unit_id, _preview_center())


func is_dragging() -> bool:
	return _drag_unit_id() != &""


## True when releasing now would commit the preview. False outside the friendly
## half, when the block would overlap, or when nothing is being dragged.
func is_drag_preview_valid() -> bool:
	var unit_id := _drag_unit_id()
	if not _drag_has_cursor or unit_id == &"":
		return false
	return _preview_is_valid(unit_id, _preview_center(), _drag_cursor)


func is_type_selected(unit_id: StringName) -> bool:
	return _roster.is_selected(unit_id)


func has_type_entered(unit_id: StringName) -> bool:
	return _roster.has_entered(unit_id)


func is_roster_locked() -> bool:
	return _roster.is_locked()


func can_select_type(unit_id: StringName) -> bool:
	if _started or GameManager.session == null:
		return false
	if GameManager.session.army.get_owned(unit_id) <= 0:
		return false
	return _roster.can_select(unit_id)


## Adds an owned type to this encounter. Does not place it and does not change
## how many soldiers are owned.
func select_type(unit_id: StringName) -> bool:
	if not can_select_type(unit_id):
		return false
	if not _roster.select(unit_id):
		return false
	if not _formation_ids.has(unit_id):
		_formation_ids[unit_id] = DEFAULT_FORMATION
	return true


func formation_of(unit_id: StringName) -> StringName:
	return _formation_ids.get(unit_id, &"")


## Display name of one unit type. Formation labels use this, never the family name.
func type_label(unit_id: StringName) -> String:
	var unit_data := GameData.get_unit(unit_id)
	return unit_data.display_name if unit_data != null else String(unit_id)


## Remembers a formation for a selected type. A type already on the field keeps
## its previous shape when the new one would leave the friendly half or overlap.
func set_formation(unit_id: StringName, formation_id: StringName) -> bool:
	if _started or not _roster.is_selected(unit_id) or GameManager.session == null:
		return false
	var chosen := GameData.get_formation(formation_id)
	if chosen == null:
		return false
	if _formation_ids.get(unit_id) == formation_id:
		return true
	var previous: StringName = _formation_ids.get(unit_id, &"")
	_formation_ids[unit_id] = formation_id
	if _centers.has(unit_id) and not BattleSetup.layout_fits(GameManager.session.army, _centers, _formation_resources(), battle_arena()):
		if previous == &"":
			_formation_ids.erase(unit_id)
		else:
			_formation_ids[unit_id] = previous
		return false
	_commit_preparation()
	queue_redraw()
	return true


## Drops a type from this encounter. A formation of that type leaves the field
## with it. Refuses once combat has started, so the locked roster stays put.
func deselect_type(unit_id: StringName) -> bool:
	if _started or not _roster.is_selected(unit_id):
		return false
	if _centers.has(unit_id):
		_centers.erase(unit_id)
		queue_redraw()
	var removed := _roster.deselect(unit_id)
	if removed:
		_commit_preparation()
	return removed


## True when this type may walk in from the friendly edge right now.
func can_reinforce(unit_id: StringName) -> bool:
	if not _started or _simulation == null or _start_delay_remaining > 0.0:
		return false
	if _simulation.result != BattleSimulation.Result.ONGOING:
		return false
	if GameManager.session == null or GameManager.session.army.get_owned(unit_id) <= 0:
		return false
	if _roster.has_entered(unit_id):
		return false
	if _roster.is_selected(unit_id):
		return _roster.can_enter(unit_id)
	return _roster.count() < BattleRoster.MAX_TYPES


## Brings in every owned soldier of a selected type that has not entered yet.
## They spawn on the friendly edge. Soldiers already fighting are left alone,
## and each new soldier gets a UnitView before this function returns.
func reinforce(unit_id: StringName) -> bool:
	if not can_reinforce(unit_id):
		return false
	if not _roster.is_selected(unit_id) and not _roster.include_for_reinforcement(unit_id):
		return false
	if not _formation_ids.has(unit_id):
		_formation_ids[unit_id] = DEFAULT_FORMATION
	var added := BattleSetup.add_reinforcements(_simulation, GameData, GameManager.session.army, unit_id, _formation_data(unit_id))
	if added <= 0:
		return false
	_attach_views_from(_simulation.units.size() - added)
	return _roster.commit_entry(unit_id)


## Starts a drag from a roster row. An unselected type can be dragged when the
## encounter still has a free type slot. A type already on the field cannot.
func begin_roster_drag(unit_id: StringName) -> bool:
	if _started or _centers.has(unit_id) or GameManager.session == null:
		return false
	if GameManager.session.army.get_owned(unit_id) <= 0:
		return false
	if not _roster.is_selected(unit_id) and not can_select_type(unit_id):
		return false
	_roster_drag = unit_id
	_formation_drag = &""
	_drag_has_cursor = false
	queue_redraw()
	return true


func pointer_down(visual_position: Vector2) -> void:
	if _started or _roster_drag != &"":
		return
	var logical := projection.unproject(visual_position)
	_formation_drag = _type_at(logical)
	_drag_origin = logical
	_center_origin = _centers.get(_formation_drag, Vector2.ZERO)
	if _formation_drag != &"":
		_drag_cursor = logical
		_drag_has_cursor = true
		queue_redraw()


func pointer_move(visual_position: Vector2) -> void:
	if _started or _drag_unit_id() == &"":
		return
	_drag_cursor = projection.unproject(visual_position)
	_drag_has_cursor = true
	queue_redraw()


## Ends the active drag. A roster drop on the friendly half places that type.
## Releasing a formation over the roster sends it back. Returns true when the
## preparation layout changed.
func pointer_up(visual_position: Vector2, over_roster: bool) -> bool:
	var logical := projection.unproject(visual_position)
	var changed := false
	if _roster_drag != &"":
		var unit_id := _roster_drag
		var stationary := not _drag_has_cursor
		if not over_roster and _preview_is_valid(unit_id, logical, logical):
			changed = drop_from_roster(unit_id, logical)
		elif over_roster:
			changed = hold_in_reserve(unit_id)
		_clear_drag()
		if stationary and over_roster:
			roster_clicked.emit(unit_id)
		return changed
	if _formation_drag != &"":
		var unit_id := _formation_drag
		var moved := logical.distance_to(_drag_origin) > CLICK_SLOP
		if over_roster:
			changed = return_to_roster(unit_id)
		elif moved:
			var center := _center_origin + (logical - _drag_origin)
			if _preview_is_valid(unit_id, center, logical):
				changed = _move_formation(unit_id, center)
		else:
			formation_clicked.emit(unit_id)
		_clear_drag()
		return changed
	return false


## Places an owned type that is not yet on the field. The formation is centred
## on `drop_center`. A successful drop selects the type. A drop that does not
## fit leaves selection as it was. Ownership is not changed.
func drop_from_roster(unit_id: StringName, drop_center: Vector2) -> bool:
	if _started or _centers.has(unit_id) or GameManager.session == null:
		return false
	if GameManager.session.army.get_owned(unit_id) <= 0:
		return false
	var already_selected := _roster.is_selected(unit_id)
	if not already_selected and not select_type(unit_id):
		return false
	placement_attempts += 1
	var updated: Dictionary = BattleSetup.try_place_center(GameManager.session.army, _centers, unit_id, drop_center, _formation_resources(), battle_arena())
	if not updated.has(unit_id) or updated[unit_id] != drop_center:
		if not already_selected:
			deselect_type(unit_id)
		return false
	_centers = updated
	_commit_preparation()
	queue_redraw()
	return true


## Selects a type that is not on the field, so it can be called in later.
## A type that is already selected stays selected. Does not place anyone.
func hold_in_reserve(unit_id: StringName) -> bool:
	if _started or _centers.has(unit_id) or _roster.is_selected(unit_id):
		return false
	return select_type(unit_id)


func return_to_roster(unit_id: StringName) -> bool:
	if _started or not _centers.has(unit_id):
		return false
	_centers.erase(unit_id)
	_roster.deselect(unit_id)
	_commit_preparation()
	queue_redraw()
	return true


## Clears the field back to an empty preparation. Does not change the army.
func restart() -> void:
	var trial := _trial_id
	_clear_views()
	_clear_scenery()
	_environment = null
	_presentation = null
	_rebuild_atmosphere()
	_started = false
	_simulation = null
	_centers.clear()
	_roster.reset()
	_formation_ids.clear()
	if trial == &"" and _preparation_bound and GameManager.session != null:
		var session := GameManager.session
		session.preparation = BattlePreparation.new(_bound_encounter)
		session.preparation_generation += 1
		_bound_generation = session.preparation_generation
	_clear_drag()
	_start_delay_remaining = 0.0
	_trial_id = &""
	_chosen_speed = 1.0
	_encounter = get_encounter()
	queue_redraw()
	if trial != &"":
		begin_trial(trial)
	else:
		_apply_environment_choice()


## Copies the prepared formations into a simulation and, after START_DELAY,
## lets it run. Refuses to start with nobody on the field.
func start_battle() -> bool:
	if _started or not _preparation_bound or GameManager.session == null:
		return false
	_store_session_preparation()
	var prepared := GameManager.session.preparation
	if prepared == null or prepared.unit_ids().is_empty():
		return false
	var field := _field_from_preparation(prepared)
	_centers = field["centers"]
	_started = true
	_clear_drag()
	_start_delay_remaining = START_DELAY
	_encounter = get_encounter()
	_development_grid = false
	set_grid_visible(false)

	var session := GameManager.session
	var centres: Dictionary = field["centers"]
	var formations: Dictionary = field["formations"]
	if _encounter != null:
		_simulation = BattleSetup.create_prepared_battle(GameData, session.army, centres, _encounter.enemy_id, _encounter.enemy_count, _encounter.enemy_stat_multiplier, formations, _encounter.enemy_formation_id, _encounter.reinforcement_waves, _encounter.reserve_stacks, _encounter.counter_response_delay, _encounter.objective, _encounter.terrain_id, _encounter.enemy_doctrine, battle_arena())
		if _encounter.type == MapNodeData.Type.BOSS:
			_simulation.protect_enemies_from_charm()
	else:
		_simulation = BattleSetup.create_prepared_battle(GameData, session.army, centres, &"goblin", BattleSetup.FIRST_BATTLE_GOBLINS, 1.0, formations, &"", [], [], 8.0, null, &"", "", battle_arena())
	_connect_simulation()
	_reset_battle_clock()

	var entering: Array[StringName] = field["entering"]
	_roster.lock_in(entering)
	_attach_views_from(0)
	queue_redraw()
	return true


func get_simulation() -> BattleSimulation:
	return _simulation


## The speed Resume will use. Never zero. Pause leaves this value in place.
func battle_speed() -> float:
	return _chosen_speed


func is_battle_paused() -> bool:
	return _simulation != null and _simulation.paused


## Selects 0.5×, 1×, 1.5×, or 2×. A change while paused does not resume the fight.
func set_battle_speed(value: float) -> void:
	_chosen_speed = _play_speed(value)
	if _simulation == null:
		return
	if _simulation.paused:
		_simulation.speed = _chosen_speed
	else:
		_simulation.set_speed(_chosen_speed)


func set_battle_paused(want: bool) -> void:
	if _simulation == null or not _started:
		return
	if want:
		if _simulation.speed > 0.0:
			_chosen_speed = _play_speed(_simulation.speed)
		_simulation.paused = true
		if _simulation.speed <= 0.0:
			_simulation.speed = _chosen_speed
		return
	_simulation.set_speed(_chosen_speed)


func _reset_battle_clock() -> void:
	_chosen_speed = 1.0
	if _simulation != null:
		_simulation.set_speed(1.0)


func _play_speed(value: float) -> float:
	var options: Array[float] = [0.5, 1.0, 1.5, 2.0]
	var chosen := options[0]
	var nearest := absf(value - chosen)
	for option in options:
		var gap := absf(value - option)
		if gap < nearest:
			nearest = gap
			chosen = option
	return chosen


## Starts a loaded trial, or one of the eight development fields.
## An unknown id leaves the current battle alone. Restart builds the same field again.
func begin_trial(trial_id: StringName) -> void:
	var defined: TrialData = null
	var simulation: BattleSimulation = null
	if BattleSetup.is_scripted_development_trial(trial_id):
		simulation = BattleSetup.create_scripted_development_trial(GameData, trial_id, TRIAL_IMPACT)
	else:
		defined = GameData.get_trial(trial_id)
		if defined == null or not defined.validate(GameData).is_empty():
			return
		simulation = BattleSetup.create_defined_trial(GameData, defined)
	if simulation == null:
		return
	_clear_views()
	_clear_scenery()
	_environment = null
	_presentation = null
	_rebuild_atmosphere()
	_started = true
	_centers.clear()
	_roster.reset()
	_formation_ids.clear()
	_clear_drag()
	_trial_id = trial_id
	_field_charm_armed = false
	_charm_lines = PackedStringArray()
	_refresh_charm_log()
	_encounter = null
	_start_delay_remaining = START_DELAY
	_simulation = simulation
	_selected_id = -1
	_connect_simulation()
	_reset_battle_clock()
	_attach_views_from(0)
	_apply_environment_choice()
	_use_development_grid()
	_refresh_development_range()
	queue_redraw()
	_refresh_hazards()


## Presents a simulation this view did not build. Development scenes use it so
## a test field can launch without a campaign trial id. Restart Battle on the
## game scene does not rebuild this field; the development scene does.
func begin_simulation(simulation: BattleSimulation) -> void:
	if simulation == null:
		return
	_clear_views()
	_clear_scenery()
	_environment = null
	_presentation = null
	_rebuild_atmosphere()
	_started = true
	_centers.clear()
	_roster.reset()
	_formation_ids.clear()
	_clear_drag()
	_trial_id = &""
	_encounter = null
	_start_delay_remaining = START_DELAY
	_simulation = simulation
	_selected_id = -1
	_connect_simulation()
	_reset_battle_clock()
	_attach_views_from(0)
	_apply_environment_choice()
	_use_development_grid()
	_refresh_development_range()
	queue_redraw()
	_refresh_hazards()


func running_trial() -> StringName:
	return _trial_id


func _connect_simulation() -> void:
	_simulation.unit_attacked.connect(_on_unit_attacked)
	_simulation.unit_invoked.connect(_on_unit_invoked)
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_simulation.attack_missed.connect(_on_attack_missed)
	_simulation.unit_dodged.connect(_on_unit_dodged)
	_simulation.unit_healed.connect(_on_unit_healed)
	_simulation.heal_flashed.connect(_on_heal_flashed)
	_simulation.heal_numbered.connect(_on_heal_numbered)
	_simulation.charm_traced.connect(_on_charm_traced)
	_simulation.ritual_damaged.connect(_on_ritual_damaged)
	_simulation.unit_shoved.connect(_on_unit_shoved)
	_simulation.unit_died.connect(_on_unit_died)
	_simulation.battle_ended.connect(_on_battle_ended)
	_simulation.enemy_wave_arrived.connect(_on_enemy_wave_arrived)
	_simulation.objective_damaged.connect(_on_objective_changed)
	_simulation.objective_destroyed.connect(_on_objective_destroyed)
	_simulation.projectile_launched.connect(_on_projectile_changed)
	_simulation.projectile_resolved.connect(_on_projectile_changed)
	_simulation.projectile_launched.connect(_on_ballista_launched)
	_simulation.projectile_resolved.connect(_on_ballista_resolved)
	_simulation.projectile_launched.connect(_on_flight_launched)
	_simulation.projectile_resolved.connect(_on_flight_resolved)


## The campaign encounter being fought, or null when this battle is not part of
## the campaign (opened on its own, or the current node is not a fight).
## Village trial, then a loaded trial's environment, then the encounter, then plain ground.
## terrain_id is not read here.
func _apply_environment_choice() -> void:
	var chosen: BattlefieldEnvironment = null
	if _trial_id == &"village_outskirts":
		chosen = BattlefieldEnvironments.get_environment(&"village_outskirts")
	elif _trial_id != &"" and not BattleSetup.is_scripted_development_trial(_trial_id):
		var defined := GameData.get_trial(_trial_id)
		if defined != null and defined.environment_id != &"":
			chosen = BattlefieldEnvironments.get_environment(defined.environment_id)
	elif _encounter != null and _encounter.environment_id != &"":
		chosen = BattlefieldEnvironments.get_environment(_encounter.environment_id)
	if chosen == null:
		chosen = BattlefieldEnvironments.plain_ground()
	set_environment(chosen)


func get_encounter() -> MapNodeData:
	var session := GameManager.session
	if session == null:
		return null
	var current := session.campaign.get_current_node()
	if current == null or current.type == MapNodeData.Type.CAMP:
		return null
	return current


## Lets G show the grid and R show a selected strike ring. The campaign never calls this.
func enable_development_grid() -> void:
	_development_grid = true


## The Ballista trial can toggle the measurement grid. Every other battle hides it.
func _use_development_grid() -> void:
	var allow := _trial_id == &"ballista_battle"
	_development_grid = allow
	if not allow:
		_range_enabled = false
		_selected_id = -1
		set_grid_visible(false)


func grid_visible() -> bool:
	return _grid != null and _grid.visible


func set_grid_visible(shown: bool) -> void:
	if _grid == null:
		return
	_grid.visible = shown
	_grid.queue_redraw()


func range_indicator_visible() -> bool:
	return _range != null and _range.visible


func set_range_indicator_enabled(shown: bool) -> void:
	_range_enabled = shown
	_refresh_development_range()


func development_selected_id() -> int:
	var unit := development_selected_unit()
	return unit.id if unit != null else -1


func development_selected_unit() -> BattleUnit:
	if _simulation == null or _selected_id < 0:
		return null
	var unit := _simulation.get_unit(_selected_id)
	if unit == null or not unit.alive:
		return null
	return unit


func _refresh_development_range() -> void:
	if _range == null:
		return
	if _selected_id >= 0 and development_selected_unit() == null:
		_selected_id = -1
	var show := _development_grid and _range_enabled and _selected_id >= 0
	_range.visible = show
	if show:
		_range.queue_redraw()


func _select_development_unit(logical: Vector2) -> void:
	if _simulation == null:
		_selected_id = -1
	else:
		_selected_id = BattlefieldRange.pick(_simulation.units, logical)
	_refresh_development_range()


func selected_soldier_ids() -> Array[int]:
	return _selection.ids()


func selection_mark_on(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= _views.size():
		return false
	var view := _views[unit_id]
	return view != null and view.soldier_selected()


## Left click on the battlefield. Shift toggles one soldier. Ctrl selects his
## formation. Ctrl+Shift toggles that formation. An enemy click is ignored.
## An unmodified click on empty ground clears the selection.
func apply_soldier_click(logical: Vector2, shift: bool, control: bool) -> void:
	if _simulation == null:
		return
	var unit_id := _soldier_at(logical)
	if unit_id < 0:
		if not shift and not control:
			_selection.clear()
		_sync_selection_visuals()
		return
	var unit := _simulation.get_unit(unit_id)
	if unit == null or unit.team != BattleUnit.Team.FRIENDLY:
		return
	var members := _living_formation_ids(unit)
	if control and shift:
		_selection.toggle_many(members)
	elif control:
		_selection.replace_with(members)
	elif shift:
		_selection.toggle_one(unit.id)
	else:
		_selection.replace_with([unit.id])
	_sync_selection_visuals()


func _living_formation_ids(unit: BattleUnit) -> Array:
	if unit.group_id < 0 or _simulation == null or unit.group_id >= _simulation.groups.size():
		return [unit.id]
	var group := _simulation.groups[unit.group_id]
	var members: Array[int] = []
	for member_id in group.member_ids:
		var member := _simulation.get_unit(int(member_id))
		if member != null and member.alive and member.team == BattleUnit.Team.FRIENDLY:
			members.append(member.id)
	if members.is_empty():
		return [unit.id]
	return members


func move_marker_active() -> bool:
	return _move_mark_on


func move_marker_at() -> Vector2:
	return _move_mark


## Right-click. A living enemy is an Attack. Empty ground is a Move, or a
## Defend when Alt was held on the press. A friendly soldier is neither.
func _command_at_screen(screen: Vector2) -> void:
	if _simulation == null or not _started or not battle_is_ongoing():
		return
	if _pointer_over_ui():
		return
	var logical := logical_from_screen(screen, get_viewport_rect().size)
	var unit_id := _soldier_at(logical)
	if unit_id >= 0:
		var unit := _simulation.get_unit(unit_id)
		if unit != null and unit.alive and unit.team != BattleUnit.Team.FRIENDLY:
			issue_attack(unit_id)
		return
	if _right_alt:
		issue_defend(logical)
		return
	issue_ground_move(logical)


## Orders the current selection to Move. A complete Disciplined formation moves
## its anchor. Anyone else gets an individual override. Flexible soldiers keep
## their slot offsets around the clicked point, because a formation order does
## not steer a Flexible group. The selection is left as it is.
func issue_ground_move(logical: Vector2) -> bool:
	if _simulation == null or not _started or not battle_is_ongoing():
		return false
	_selection.retain_valid(_simulation.units)
	if _selection.is_empty():
		return false
	var grouped := {}
	var loose: Array[int] = []
	for unit_id in _selection.ids():
		var unit := _simulation.get_unit(unit_id)
		if unit == null or not unit.alive or unit.team != BattleUnit.Team.FRIENDLY:
			continue
		if unit.group_id < 0 or unit.group_id >= _simulation.groups.size():
			loose.append(unit.id)
			continue
		if not grouped.has(unit.group_id):
			grouped[unit.group_id] = []
		var bucket: Array = grouped[unit.group_id]
		bucket.append(unit.id)
	var watch: Array = []
	var wrote := false
	for key in grouped.keys():
		var group_id := int(key)
		var chosen: Array = grouped[key]
		var group: FormationGroup = _simulation.groups[group_id]
		if _formation_moves_as_body(group, chosen):
			if _simulation.set_formation_order(group_id, BattleOrder.Kind.MOVE, logical):
				wrote = true
				watch.append({"formation": true, "group_id": group_id, "at": logical})
			continue
		if group.doctrine == EngagementDoctrine.Kind.FLEXIBLE:
			var points := _spread_move_points(group, chosen, logical)
			for member_id in chosen:
				var dest: Vector2 = points[member_id]
				if _simulation.set_unit_order(int(member_id), BattleOrder.Kind.MOVE, dest):
					wrote = true
					watch.append({"formation": false, "unit_id": int(member_id), "at": dest})
			continue
		for member_id in chosen:
			if _simulation.set_unit_order(int(member_id), BattleOrder.Kind.MOVE, logical):
				wrote = true
				watch.append({"formation": false, "unit_id": int(member_id), "at": logical})
	for unit_id in loose:
		if _simulation.set_unit_order(unit_id, BattleOrder.Kind.MOVE, logical):
			wrote = true
			watch.append({"formation": false, "unit_id": unit_id, "at": logical})
	if not wrote:
		return false
	_sync_attack_marks()
	_sync_defend_markers()
	_move_mark = logical
	_move_mark_on = true
	_move_mark_age = 0.0
	_move_mark_fade = 0.0
	_move_mark_leaving = false
	_move_watch = watch
	queue_redraw()
	return true


## Orders the current selection to Attack that enemy. A complete Disciplined
## formation gets one formation order. Everyone else gets an individual override.
## Flexible groups are not given a formation order. The selection stays.
func issue_attack(target_id: int) -> bool:
	if _simulation == null or not _started or not battle_is_ongoing():
		return false
	_selection.retain_valid(_simulation.units)
	if _selection.is_empty():
		return false
	var target := _simulation.get_unit(target_id)
	if target == null or not target.alive or target.team == BattleUnit.Team.FRIENDLY:
		return false
	var grouped := {}
	var loose: Array[int] = []
	for unit_id in _selection.ids():
		var unit := _simulation.get_unit(unit_id)
		if unit == null or not unit.alive or unit.team != BattleUnit.Team.FRIENDLY:
			continue
		if unit.group_id < 0 or unit.group_id >= _simulation.groups.size():
			loose.append(unit.id)
			continue
		if not grouped.has(unit.group_id):
			grouped[unit.group_id] = []
		var bucket: Array = grouped[unit.group_id]
		bucket.append(unit.id)
	var wrote := false
	for key in grouped.keys():
		var group_id := int(key)
		var chosen: Array = grouped[key]
		var group: FormationGroup = _simulation.groups[group_id]
		if _formation_moves_as_body(group, chosen):
			if _simulation.set_formation_order(group_id, BattleOrder.Kind.ATTACK, Vector2.ZERO, target.id):
				wrote = true
			continue
		for member_id in chosen:
			if _simulation.set_unit_order(int(member_id), BattleOrder.Kind.ATTACK, Vector2.ZERO, target.id):
				wrote = true
	for unit_id in loose:
		if _simulation.set_unit_order(unit_id, BattleOrder.Kind.ATTACK, Vector2.ZERO, target.id):
			wrote = true
	if not wrote:
		return false
	_move_mark_on = false
	_move_watch = []
	_sync_attack_marks()
	_sync_defend_markers()
	queue_redraw()
	return true


## Orders the current selection to Defend this ground point. A complete
## Disciplined formation gets one formation order. Everyone else gets an
## individual override at that same point. Flexible groups are not given a
## formation order. The selection stays.
func issue_defend(logical: Vector2) -> bool:
	if _simulation == null or not _started or not battle_is_ongoing():
		return false
	_selection.retain_valid(_simulation.units)
	if _selection.is_empty():
		return false
	var grouped := {}
	var loose: Array[int] = []
	for unit_id in _selection.ids():
		var unit := _simulation.get_unit(unit_id)
		if unit == null or not unit.alive or unit.team != BattleUnit.Team.FRIENDLY:
			continue
		if unit.group_id < 0 or unit.group_id >= _simulation.groups.size():
			loose.append(unit.id)
			continue
		if not grouped.has(unit.group_id):
			grouped[unit.group_id] = []
		var bucket: Array = grouped[unit.group_id]
		bucket.append(unit.id)
	var wrote := false
	for key in grouped.keys():
		var group_id := int(key)
		var chosen: Array = grouped[key]
		var group: FormationGroup = _simulation.groups[group_id]
		if _formation_moves_as_body(group, chosen):
			if _simulation.set_formation_order(group_id, BattleOrder.Kind.DEFEND, logical):
				wrote = true
			continue
		for member_id in chosen:
			if _simulation.set_unit_order(int(member_id), BattleOrder.Kind.DEFEND, logical):
				wrote = true
	for unit_id in loose:
		if _simulation.set_unit_order(unit_id, BattleOrder.Kind.DEFEND, logical):
			wrote = true
	if not wrote:
		return false
	_move_mark_on = false
	_move_watch = []
	_sync_attack_marks()
	_sync_defend_markers()
	queue_redraw()
	return true


func defend_marker_positions() -> Array[Vector2]:
	var posts: Array[Vector2] = []
	for marker in _defend_markers:
		if is_instance_valid(marker):
			posts.append(marker.get_meta("post"))
	return posts


func defend_highlight_on(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= _views.size():
		return false
	var view := _views[unit_id]
	return view != null and is_instance_valid(view) and view.defend_highlight()


## Presentation hover. Does not change the selection or any order.
func hover_defend_marker(logical: Vector2) -> void:
	_defend_hover_on = true
	_defend_hover_at = logical
	_apply_defend_hover()


func _note_defend_hover(screen: Vector2) -> void:
	if _pointer_over_ui() or _simulation == null:
		_defend_hover_on = false
	else:
		_defend_hover_on = true
		_defend_hover_at = logical_from_screen(screen, get_viewport_rect().size)
	_apply_defend_hover()


func _sync_defend_markers() -> void:
	var posts := _defend_posts()
	var kept: Array[Node2D] = []
	for marker in _defend_markers:
		if not is_instance_valid(marker):
			continue
		var post: Vector2 = marker.get_meta("post")
		var found := -1
		for index in posts.size():
			if posts[index].distance_to(post) <= 0.5:
				found = index
				break
		if found < 0:
			marker.queue_free()
			continue
		posts.remove_at(found)
		kept.append(marker)
	for post in posts:
		var planted := _plant_defend_marker(post)
		if planted != null:
			kept.append(planted)
	_defend_markers = kept
	_apply_defend_hover()


func _defend_posts() -> Array[Vector2]:
	var posts: Array[Vector2] = []
	if _simulation == null or not battle_is_ongoing():
		return posts
	for group in _simulation.groups:
		if group.order.kind == BattleOrder.Kind.DEFEND:
			_remember_post(posts, group.order.destination)
		for member_id in group.member_ids:
			var member := _simulation.get_unit(int(member_id))
			if member == null or not member.alive:
				continue
			if member.order_override != null and member.order_override.kind == BattleOrder.Kind.DEFEND:
				_remember_post(posts, member.order_override.destination)
	for unit in _simulation.units:
		if unit == null or not unit.alive or unit.team != BattleUnit.Team.FRIENDLY or unit.group_id >= 0:
			continue
		if unit.order_override != null and unit.order_override.kind == BattleOrder.Kind.DEFEND:
			_remember_post(posts, unit.order_override.destination)
	return posts


func _remember_post(posts: Array[Vector2], point: Vector2) -> void:
	for existing in posts:
		if existing.distance_to(point) <= 0.5:
			return
	posts.append(point)


func _plant_defend_marker(logical: Vector2) -> Node2D:
	if _units_root == null:
		return null
	_measure_defend_marker()
	var holder := Node2D.new()
	holder.z_index = 0
	holder.z_as_relative = false
	holder.position = projection.project(logical)
	holder.set_meta("post", logical)
	var scale := DEFEND_MARKER_HEIGHT / _defend_marker_used.size.y
	var sprite := Sprite2D.new()
	sprite.texture = DEFEND_MARKER_TEXTURE
	sprite.centered = false
	sprite.scale = Vector2(scale, scale)
	var foot := Vector2(
		_defend_marker_used.position.x + _defend_marker_used.size.x * 0.5,
		_defend_marker_used.position.y + _defend_marker_used.size.y
	)
	sprite.position = -foot * scale
	holder.add_child(sprite)
	var width := _defend_marker_used.size.x * scale
	var height := _defend_marker_used.size.y * scale
	holder.set_meta("pick", Rect2(-width * 0.5 - 2.0, -height - 2.0, width + 4.0, height + 4.0))
	_units_root.add_child(holder)
	return holder


func _measure_defend_marker() -> void:
	if _defend_marker_measured:
		return
	_defend_marker_measured = true
	var image := DEFEND_MARKER_TEXTURE.get_image()
	if image == null:
		_defend_marker_used = Rect2(Vector2.ZERO, DEFEND_MARKER_TEXTURE.get_size())
		return
	var used := image.get_used_rect()
	if used.size.x < 1.0 or used.size.y < 1.0:
		used = Rect2(Vector2.ZERO, image.get_size())
	_defend_marker_used = used


func _clear_defend_markers() -> void:
	for marker in _defend_markers:
		if is_instance_valid(marker):
			marker.queue_free()
	_defend_markers.clear()
	_defend_hover_on = false
	_apply_defend_hover()


func _apply_defend_hover() -> void:
	var ids := {}
	if _defend_hover_on:
		var visual := projection.project(_defend_hover_at)
		var post := _defend_post_under(visual)
		if post.x < 100000.0:
			for unit_id in _defenders_at(post):
				ids[unit_id] = true
	for view in _views:
		if view == null or not is_instance_valid(view):
			continue
		view.set_defend_highlight(ids.has(view.battle_unit_id()))


## Sentinel x means the pointer missed every banner.
func _defend_post_under(visual: Vector2) -> Vector2:
	var best := Vector2(1000000.0, 0.0)
	var best_y := -1000000.0
	var found := false
	for marker in _defend_markers:
		if not is_instance_valid(marker):
			continue
		var pick: Rect2 = marker.get_meta("pick")
		if not pick.has_point(visual - marker.position):
			continue
		if marker.position.y < best_y:
			continue
		best_y = marker.position.y
		best = marker.get_meta("post")
		found = true
	if not found:
		return Vector2(1000000.0, 0.0)
	return best


func _defenders_at(post: Vector2) -> Array[int]:
	var ids: Array[int] = []
	if _simulation == null:
		return ids
	for unit in _simulation.units:
		if unit == null or not unit.alive or unit.team != BattleUnit.Team.FRIENDLY:
			continue
		var order := _simulation.effective_order(unit.id)
		if order.kind != BattleOrder.Kind.DEFEND:
			continue
		if order.destination.distance_to(post) > 0.5:
			continue
		ids.append(unit.id)
	return ids


func attack_mark_on(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= _views.size():
		return false
	var view := _views[unit_id]
	return view != null and view.command_target()


## Marks each living hostile the current selection is ordered to Attack.
func _sync_attack_marks() -> void:
	var marked := {}
	if _simulation != null and battle_is_ongoing():
		for unit_id in _selection.ids():
			var soldier := _simulation.get_unit(unit_id)
			if soldier == null or not soldier.alive:
				continue
			var order := _simulation.effective_order(unit_id)
			if order.kind != BattleOrder.Kind.ATTACK:
				continue
			var target := _simulation.get_unit(order.target_id)
			if target == null or not target.alive or target.team == soldier.team:
				continue
			marked[target.id] = true
	for view in _views:
		if view == null:
			continue
		view.set_command_target(marked.has(view.battle_unit_id()))


## Every living friendly member is in this selection, and the group is Disciplined.
func _formation_moves_as_body(group: FormationGroup, chosen: Array) -> bool:
	if group == null or group.doctrine != EngagementDoctrine.Kind.DISCIPLINED:
		return false
	var living := 0
	for member_id in group.member_ids:
		var member := _simulation.get_unit(int(member_id))
		if member == null or not member.alive or member.team != BattleUnit.Team.FRIENDLY:
			continue
		living += 1
		if not chosen.has(member.id):
			return false
	return living > 0


## Slot offsets around the click, so a Flexible selection keeps its arrangement.
func _spread_move_points(group: FormationGroup, chosen: Array, click: Vector2) -> Dictionary:
	var offsets := {}
	var sum := Vector2.ZERO
	var count := 0
	for member_id in chosen:
		var member := _simulation.get_unit(int(member_id))
		if member == null:
			continue
		var offset := _home_offset_world(group, member.home_offset)
		offsets[member.id] = offset
		sum += offset
		count += 1
	var centroid := sum / float(count) if count > 0 else Vector2.ZERO
	var points := {}
	for member_id in offsets.keys():
		points[member_id] = click + (offsets[member_id] as Vector2) - centroid
	return points


func _home_offset_world(group: FormationGroup, home_offset: Vector2) -> Vector2:
	var forward := group.facing
	if forward.length_squared() < 0.0001:
		forward = Vector2.RIGHT
	else:
		forward = forward.normalized()
	var across := -forward.orthogonal()
	return forward * home_offset.x + across * home_offset.y


func _present_move_marker(delta: float) -> void:
	if not _move_mark_on:
		return
	if not battle_is_ongoing():
		_move_mark_on = false
		queue_redraw()
		return
	_move_mark_age += delta
	if not _move_mark_leaving and _move_watch_settled() and _move_mark_age >= MOVE_MARK_ACK:
		_move_mark_leaving = true
		_move_mark_fade = 0.0
	if _move_mark_leaving:
		_move_mark_fade += delta
		if _move_mark_fade >= MOVE_MARK_FADE:
			_move_mark_on = false
	queue_redraw()


func _move_watch_settled() -> bool:
	for entry in _move_watch:
		if not _move_watch_done(entry):
			return false
	return true


func _move_watch_done(entry: Dictionary) -> bool:
	if _simulation == null:
		return true
	var at: Vector2 = entry["at"]
	if bool(entry["formation"]):
		var group_id := int(entry["group_id"])
		if group_id < 0 or group_id >= _simulation.groups.size():
			return true
		var group := _simulation.groups[group_id]
		if group.order.kind != BattleOrder.Kind.MOVE or group.order.destination.distance_to(at) > 0.5:
			return true
		return group.anchor.distance_to(at) <= BattleSimulation.ORDER_ARRIVE
	var unit := _simulation.get_unit(int(entry["unit_id"]))
	if unit == null or not unit.alive:
		return true
	var order := unit.order_override
	if order == null or order.kind != BattleOrder.Kind.MOVE or order.destination.distance_to(at) > 0.5:
		return true
	return unit.position.distance_to(at) <= BattleSimulation.ORDER_ARRIVE


func _draw_move_marker() -> void:
	if not _move_mark_on:
		return
	var alpha := 1.0
	if _move_mark_leaving:
		alpha = 1.0 - clampf(_move_mark_fade / MOVE_MARK_FADE, 0.0, 1.0)
	var color := MOVE_MARK_COLOR
	color.a *= alpha
	var arm := 14.0
	projection.draw_line(self, _move_mark + Vector2(-arm, -arm), _move_mark + Vector2(arm, arm), color, 2.0)
	projection.draw_line(self, _move_mark + Vector2(-arm, arm), _move_mark + Vector2(arm, -arm), color, 2.0)
	if _move_mark_leaving or _move_mark_age >= MOVE_MARK_ACK:
		return
	var shown := clampf(_move_mark_age / MOVE_MARK_ACK, 0.0, 1.0)
	var ring := Color(color.r, color.g, color.b, (1.0 - shown) * 0.85)
	projection.draw_arc(self, _move_mark, lerpf(8.0, 28.0, shown), 0.0, TAU, 24, ring, 2.0)


## Living soldier whose visible picture is under this ground point.
## The front-most opaque picture wins. Dead soldiers are not targets.
func _soldier_at(logical: Vector2) -> int:
	if _simulation == null or _units_root == null:
		return -1
	var visual := projection.project(logical)
	var best_id := -1
	var best_y := -INF
	for unit in _simulation.units:
		if unit == null or not unit.alive:
			continue
		if unit.id < 0 or unit.id >= _views.size():
			continue
		var view := _views[unit.id]
		if view == null or not _pointer_hits_view(view, unit, visual):
			continue
		if best_id < 0 or BattleSelection.beats(view.position.y, unit.id, best_y, best_id):
			best_id = unit.id
			best_y = view.position.y
	return best_id


func _pointer_hits_view(view: UnitView, unit: BattleUnit, visual: Vector2) -> bool:
	var sprite := view.get_node_or_null("UnitSprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return unit.position.distance_to(projection.unproject(visual)) <= unit.radius
	var reach := 280.0
	if visual.distance_squared_to(view.position) > reach * reach:
		return false
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var image := _image_for(texture)
	if image == null:
		return _body_capsule(view, unit, visual)
	var local := sprite.to_local(_units_root.to_global(visual))
	if sprite.flip_h:
		local.x = -local.x
	var px := int(floor(local.x + float(image.get_width()) * 0.5))
	var py := int(floor(local.y + float(image.get_height()) * 0.5))
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var sx := px + ox
			var sy := py + oy
			if sx < 0 or sy < 0 or sx >= image.get_width() or sy >= image.get_height():
				continue
			if image.get_pixel(sx, sy).a > 0.18:
				return true
	return false


## Feet-to-head fallback when the frame picture cannot be sampled.
func _body_capsule(view: UnitView, unit: BattleUnit, visual: Vector2) -> bool:
	var head := unit.radius * 2.0
	if unit.data != null:
		head = UnitBattleSprite.silhouette_for(unit.data.id, unit.radius).y
	var delta := visual - view.position
	var along := clampf(-delta.y, 0.0, head)
	var closest := view.position + Vector2(0.0, -along)
	return visual.distance_to(closest) <= maxf(unit.radius, 8.0)


func _image_for(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if _frame_images.has(texture):
		return _frame_images[texture]
	var image := texture.get_image()
	if image == null and texture is AtlasTexture:
		var atlas := (texture as AtlasTexture).atlas
		if atlas != null:
			var full := atlas.get_image()
			if full != null:
				image = full.get_region((texture as AtlasTexture).region)
	_frame_images[texture] = image
	return image


func _sync_selection_visuals() -> void:
	if _simulation != null:
		_selection.retain_valid(_simulation.units)
	for view in _views:
		if view == null:
			continue
		view.set_soldier_selected(_selection.has_id(view.battle_unit_id()))
	_sync_attack_marks()


func _finish_soldier_click(click: InputEventMouseButton) -> void:
	var armed := _selection_armed
	_selection_armed = false
	if not armed or _panning or _pointer_over_ui():
		return
	if click.position.distance_to(_selection_press) > CLICK_SLOP:
		return
	apply_soldier_click(logical_from_screen(click.position, get_viewport_rect().size), click.shift_pressed, click.ctrl_pressed)


## This field only. The catalog Charm chance stays 0.3. The armed chance
## lasts for one successful Charm, then the fight uses the catalog roll again.
func _toggle_field_charm() -> void:
	if _simulation == null:
		return
	for unit in _simulation.units:
		if unit.data == null or unit.data.id != &"business_gobber":
			continue
		unit.charm_chance = 1.0
		_field_charm_armed = true


func _release_field_charm_if_spent() -> void:
	if not _field_charm_armed or _simulation == null:
		return
	var charmed := false
	for unit in _simulation.units:
		if unit.charm_remaining > 0.0:
			charmed = true
			break
	if not charmed:
		return
	_field_charm_armed = false
	for unit in _simulation.units:
		if unit.data != null and unit.data.id == &"business_gobber":
			unit.charm_chance = unit.data.charm_chance


func _unhandled_input(event: InputEvent) -> void:
	if _started and _trial_id == &"business_gobber_field" and event is InputEventKey:
		var charm_key := event as InputEventKey
		if charm_key.pressed and not charm_key.echo and charm_key.keycode == KEY_C:
			_toggle_field_charm()
			get_viewport().set_input_as_handled()
			return
	if _development_grid and event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_G:
			set_grid_visible(not grid_visible())
			get_viewport().set_input_as_handled()
			return
		if key.pressed and not key.echo and key.keycode == KEY_R:
			set_range_indicator_enabled(not _range_enabled)
			get_viewport().set_input_as_handled()
			return
	if _handle_camera_input(event):
		get_viewport().set_input_as_handled()
		return
	if _started and event is InputEventMouseMotion:
		_note_defend_hover((event as InputEventMouseMotion).position)
	if _started and event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				if not _pointer_over_ui():
					_selection_armed = true
					_selection_press = click.position
					if _development_grid:
						_select_development_unit(logical_from_screen(click.position, get_viewport_rect().size))
					get_viewport().set_input_as_handled()
				return
			_finish_soldier_click(click)
			get_viewport().set_input_as_handled()
			return
	if _started or _roster_drag != &"" or not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	pointer_down(_visual_from_screen(mouse.position))
	if _formation_drag != &"":
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _started and _roster_drag == &"" and _formation_drag == &"" and event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var hovered := _type_at(projection.unproject(_visual_from_screen(motion.position)))
		if hovered != _hovered_type:
			_hovered_type = hovered
			formation_hovered.emit(hovered)
	if _started or (_roster_drag == &"" and _formation_drag == &""):
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	if event is InputEventMouseMotion:
		pointer_move(_visual_from_screen(mouse.position))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_up(_visual_from_screen(mouse.position), _over_return_zone())
		get_viewport().set_input_as_handled()


func _over_return_zone() -> bool:
	if _return_zone == null:
		return false
	return _return_zone.get_global_rect().has_point(get_global_mouse_position())


func _drag_unit_id() -> StringName:
	if _roster_drag != &"":
		return _roster_drag
	return _formation_drag


func _preview_center() -> Vector2:
	if _formation_drag != &"":
		return _center_origin + (_drag_cursor - _drag_origin)
	return _drag_cursor


## A drop is valid when the cursor is in the friendly half and BattleSetup would
## keep this centre. The check only reads the committed layout.
func _preview_is_valid(unit_id: StringName, center: Vector2, cursor: Vector2) -> bool:
	if GameManager.session == null or not BattleSetup.in_friendly_half(cursor, battle_arena()):
		return false
	var updated: Dictionary = BattleSetup.try_place_center(GameManager.session.army, _centers, unit_id, center, _formation_resources(), battle_arena())
	return updated.has(unit_id) and updated[unit_id] == center


func _clear_drag() -> void:
	_roster_drag = &""
	_formation_drag = &""
	_drag_has_cursor = false
	queue_redraw()


func _move_formation(unit_id: StringName, center: Vector2) -> bool:
	if _started or not _centers.has(unit_id) or GameManager.session == null:
		return false
	var updated: Dictionary = BattleSetup.try_place_center(GameManager.session.army, _centers, unit_id, center, _formation_resources(), battle_arena())
	if not updated.has(unit_id) or updated[unit_id] != center:
		return false
	_centers = updated
	_commit_preparation()
	queue_redraw()
	return true


func _type_at(local_position: Vector2) -> StringName:
	var radius_sq := BattleUnit.DEFAULT_RADIUS * BattleUnit.DEFAULT_RADIUS
	var ids: Array = _centers.keys()
	for index in range(ids.size() - 1, -1, -1):
		var unit_id: StringName = ids[index]
		for point in preview_positions(unit_id):
			if point.distance_squared_to(local_position) <= radius_sq:
				return unit_id
	return &""


func _clear_views() -> void:
	if _victim_indicators != null:
		_victim_indicators.clear()
	# Root sprites are children of the unit views. Release them first, while the
	# views are still alive, so the next battle does not cast the freed nodes.
	# Pools and orbs live on the stage and would otherwise stay up through restart.
	if _blood_roots != null:
		_blood_roots.clear()
	if _blood_pools != null:
		_blood_pools.clear()
	if _golden_orbs != null:
		_golden_orbs.clear()
	for view in _views:
		view.queue_free()
	_views.clear()
	_selection.clear()
	_selection_armed = false
	_right_down = false
	_right_dragged = false
	_right_alt = false
	_panning = false
	_clear_defend_markers()
	_move_mark_on = false
	_move_watch.clear()
	_frame_images.clear()
	if _ballista_shots != null:
		_ballista_shots.clear()
	if _flight_shots != null:
		_flight_shots.clear()
	if _slime_trails != null:
		for child in _slime_trails.get_children():
			_slime_trails.remove_child(child)


func _clear_scenery() -> void:
	for node in _scenery:
		if is_instance_valid(node):
			node.free()
	_scenery.clear()


func _rebuild_scenery() -> void:
	_clear_scenery()
	if _presentation == null:
		return
	for piece in _presentation.scenery:
		if piece == null:
			continue
		var view := SceneryView.new()
		_units_root.add_child(view)
		view.setup(piece, projection)
		_scenery.append(view)


func _rebuild_atmosphere() -> void:
	if _atmosphere != null and is_instance_valid(_atmosphere):
		_atmosphere.free()
	_atmosphere = null
	if _presentation == null or not _presentation.has_atmosphere() or _stage == null:
		return
	_atmosphere = AtmosphereCanvas.new()
	_atmosphere.name = "Atmosphere"
	_atmosphere.view = self
	_atmosphere.z_index = 2
	_stage.add_child(_atmosphere)


## Creates a view for every simulation unit from start_index on, in id order,
## and connects it before the caller returns. The next tick can then address
## _views[id] for the newcomers as well as the soldiers already fighting.
func _attach_views_from(start_index: int) -> void:
	for index in range(start_index, _simulation.units.size()):
		var view: UnitView = UNIT_VIEW_SCENE.instantiate()
		_units_root.add_child(view)
		view.setup(_simulation.units[index], projection)
		var unit_id := _simulation.units[index].id
		view.attack_released.connect(_on_attack_released.bind(unit_id))
		_views.append(view)


func _draw() -> void:
	projected_preview_points = PackedVector2Array()
	objective_has_visual = false
	var arena := battle_arena()
	if _environment != null:
		_draw_surface_conditions()
		var roads: Array[Rect2] = _environment.resolved_roads()
		var road_textures: Array[Texture2D] = []
		if _presentation != null:
			roads = _presentation.road_rects
			road_textures = _presentation.road_textures
		for index in roads.size():
			if _environment.ground_cell_textures.is_empty():
				projection.draw_rect(self, roads[index], _environment.road_color)
			if index < road_textures.size() and road_textures[index] != null:
				EnvironmentPresentation.draw_projected_texture(self, projection, roads[index], road_textures[index])
		projection.draw_rect(self, arena, BORDER_COLOR, false, 2.0)
		if _atmosphere != null:
			_atmosphere.queue_redraw()
	else:
		projection.draw_rect(self, arena, _ground_color())
		projection.draw_rect(self, arena, BORDER_COLOR, false, 2.0)
	var center_x := arena.get_center().x
	projection.draw_line(self, Vector2(center_x, arena.position.y), Vector2(center_x, arena.end.y), CENTER_LINE_COLOR, 2.0)
	_draw_objective()
	_draw_move_marker()
	if _started:
		return
	var session := GameManager.session
	var dragging := _drag_unit_id()
	if session != null:
		for unit_id in _centers:
			var color := _unit_color(unit_id)
			if unit_id == dragging:
				color.a = PREVIEW_GHOST_ALPHA
			_draw_points(preview_positions(unit_id), color)
			_draw_type_name(unit_id, _centers[unit_id])
	_draw_points(BattleSetup.enemy_formation_positions(_enemy_formation(), _enemy_count(), battle_arena()), _enemy_color())
	if dragging != &"" and _drag_has_cursor and session != null:
		_draw_drag_preview(dragging)


func _draw_surface_conditions() -> void:
	if _presentation == null:
		return
	for condition in _presentation.surface_conditions:
		if condition == null or condition.area.size == Vector2.ZERO:
			continue
		var tint := _surface_color(condition.kind)
		tint.a *= clampf(condition.intensity, 0.0, 1.0)
		projection.draw_rect(self, condition.area, tint)


func _surface_color(kind: SurfaceCondition.Kind) -> Color:
	match kind:
		SurfaceCondition.Kind.WET:
			return Color(0.22, 0.32, 0.38, 0.4)
		SurfaceCondition.Kind.PUDDLE:
			return Color(0.28, 0.4, 0.48, 0.55)
		SurfaceCondition.Kind.MUD:
			return Color(0.32, 0.24, 0.16, 0.6)
		SurfaceCondition.Kind.SNOW:
			return Color(0.82, 0.86, 0.9, 0.7)
		SurfaceCondition.Kind.SCORCHED:
			return Color(0.18, 0.14, 0.12, 0.65)
		_:
			return Color(0.0, 0.0, 0.0, 0.0)


func _points_for(unit_id: StringName, center: Vector2) -> PackedVector2Array:
	var session := GameManager.session
	if session == null:
		return PackedVector2Array()
	var formation := _formation_data(unit_id)
	if formation == null:
		return BattleSetup.positions_around(session.army.get_owned(unit_id), center, battle_arena())
	return FormationLayout.positions(formation, session.army.get_owned(unit_id), Vector2.RIGHT, center)


func _formation_data(unit_id: StringName) -> FormationData:
	var formation_id: StringName = _formation_ids.get(unit_id, &"")
	if formation_id == &"":
		return null
	return GameData.get_formation(formation_id)


func _commit_preparation() -> void:
	if _preparation_bound:
		_store_session_preparation()


func _load_session_preparation() -> void:
	_centers.clear()
	_formation_ids.clear()
	_roster.reset()
	var session := GameManager.session
	if session == null or session.preparation == null:
		_bound_encounter = &""
		_bound_generation = 0
		return
	session.preparation.reconcile(session.army)
	_bound_encounter = session.preparation.encounter_id
	_bound_generation = session.preparation_generation
	for entry in session.preparation.entries():
		if session.army.get_owned(entry.unit_id) <= 0:
			continue
		_roster.select(entry.unit_id)
		_centers[entry.unit_id] = entry.center
		var formation_id := entry.formation_id
		if formation_id == &"":
			formation_id = DEFAULT_FORMATION
		_formation_ids[entry.unit_id] = formation_id


func _store_session_preparation() -> void:
	var session := GameManager.session
	if session == null or session.preparation == null:
		return
	if session.preparation_generation != _bound_generation:
		return
	if session.preparation.encounter_id != _bound_encounter:
		return
	var stored := BattlePreparation.new(_bound_encounter)
	for unit_id in _centers.keys():
		var formation_id: StringName = _formation_ids.get(unit_id, DEFAULT_FORMATION)
		stored.place(unit_id, _centers[unit_id], formation_id)
	session.preparation = stored


func _field_from_preparation(prepared: BattlePreparation) -> Dictionary:
	var centres := {}
	var formations := {}
	var entering: Array[StringName] = []
	for entry in prepared.entries():
		entering.append(entry.unit_id)
		centres[entry.unit_id] = entry.center
		var formation_id := entry.formation_id
		if formation_id == &"":
			formation_id = DEFAULT_FORMATION
		var formation := GameData.get_formation(formation_id)
		if formation != null:
			formations[entry.unit_id] = formation
	return {"centers": centres, "formations": formations, "entering": entering}


func _formation_resources() -> Dictionary:
	var resources := {}
	for unit_id in _formation_ids:
		var data := _formation_data(unit_id)
		if data != null:
			resources[unit_id] = data
	return resources


func _draw_drag_preview(unit_id: StringName) -> void:
	var points := _points_for(unit_id, _preview_center())
	var color := _unit_color(unit_id)
	if _preview_is_valid(unit_id, _preview_center(), _drag_cursor):
		_draw_points(points, color)
		_draw_type_name(unit_id, _preview_center())
		var ring := BattleUnit.DEFAULT_RADIUS + 4.0
		for point in points:
			projection.draw_arc(self, point, ring, 0.0, TAU, 12, PREVIEW_VALID_RING, 2.0)
	else:
		color.a = PREVIEW_INVALID_ALPHA
		_draw_points(points, color)
		_draw_type_name(unit_id, _preview_center())


func _draw_type_name(unit_id: StringName, center: Vector2) -> void:
	var visual := projection.project(center)
	var font := ThemeDB.fallback_font
	draw_string(font, visual + Vector2(-72.0, -BattleUnit.DEFAULT_RADIUS - 20.0), type_label(unit_id), HORIZONTAL_ALIGNMENT_CENTER, 144.0, 14, Color(0.96, 0.94, 0.86))


func _draw_points(points: PackedVector2Array, color: Color) -> void:
	for point in points:
		projected_preview_points.append(projection.project(point))
		projection.draw_circle(self, point, BattleUnit.DEFAULT_RADIUS, color)


func _enemy_count() -> int:
	if _encounter != null:
		return _encounter.enemy_count
	return BattleSetup.FIRST_BATTLE_GOBLINS


func _enemy_formation() -> FormationData:
	var formation_id := &"" if _encounter == null else _encounter.enemy_formation_id
	return BattleSetup.resolve_enemy_formation(GameData, formation_id)


func _enemy_color() -> Color:
	var enemy_id := &"goblin" if _encounter == null else _encounter.enemy_id
	var enemy := GameData.get_enemy(enemy_id)
	if enemy == null:
		return PREVIEW_ENEMY
	return _unit_color(enemy.unit_id)


func _unit_color(unit_id: StringName) -> Color:
	var unit_data := GameData.get_unit(unit_id)
	return unit_data.placeholder_color if unit_data != null else PREVIEW_ENEMY


func _on_attack_released(unit_id: int) -> void:
	if _simulation != null and not _simulation.paused:
		_simulation.release_armed_throw(unit_id)


func _on_unit_invoked(unit_id: int) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	_views[unit_id].play_invocation()


func _on_unit_attacked(attacker_id: int, target_id: int) -> void:
	_views[attacker_id].play_attack()
	if target_id < 0:
		return
	var target := _simulation.units[target_id]
	var attacker := _simulation.units[attacker_id]
	_views[attacker_id].begin_melee_lunge(target.position, target.radius)
	var away := target.position - attacker.position
	_views[target_id].set_recoil_direction(away.normalized())


func _on_unit_shoved(unit_id: int, direction: Vector2) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	_views[unit_id].play_shove_reaction(direction)


func _on_ritual_damaged(unit_id: int) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if view == null or not is_instance_valid(view):
		return
	view.flash_ritual_damage()


func _on_attack_missed(unit_id: int) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if view == null or not is_instance_valid(view):
		return
	view.show_miss()


func _on_heal_flashed(unit_id: int) -> void:
	_show_gentle_heal(unit_id)


func _on_heal_numbered(unit_id: int, amount: int) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if view == null or not is_instance_valid(view):
		return
	view.show_heal(amount)


func _on_unit_healed(unit_id: int, _amount: int) -> void:
	_show_gentle_heal(unit_id)


func _show_gentle_heal(unit_id: int) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if view == null or not is_instance_valid(view):
		return
	view.play_gentle_heal()


func _on_charm_traced(line: String) -> void:
	if _trial_id != &"business_gobber_field":
		return
	_charm_lines.append(line)
	while _charm_lines.size() > 8:
		_charm_lines.remove_at(0)
	_refresh_charm_log()


func _refresh_charm_log() -> void:
	if _trial_id != &"business_gobber_field":
		if _charm_log != null:
			_charm_log.visible = false
		return
	if _charm_log == null:
		var layer := CanvasLayer.new()
		layer.name = "CharmLogLayer"
		layer.layer = 30
		_charm_log = Label.new()
		_charm_log.name = "CharmLog"
		_charm_log.position = Vector2(16.0, 88.0)
		_charm_log.add_theme_font_size_override("font_size", 20)
		_charm_log.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72))
		_charm_log.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		_charm_log.add_theme_constant_override("shadow_offset_x", 1)
		_charm_log.add_theme_constant_override("shadow_offset_y", 1)
		layer.add_child(_charm_log)
		add_child(layer)
	_charm_log.visible = true
	_charm_log.text = "\n".join(_charm_lines)


func _on_unit_dodged(unit_id: int, away: Vector2) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if view == null or not is_instance_valid(view):
		return
	view.play_dodge(away)


func _on_unit_damaged(unit_id: int, amount: int, attacker_id: int = BattleUnit.NO_TARGET, impact: int = BattleSimulation.Impact.ORDINARY) -> void:
	if unit_id < 0 or unit_id >= _views.size():
		return
	var view := _views[unit_id]
	if attacker_id >= 0 and _simulation != null and attacker_id < _simulation.units.size() and unit_id < _simulation.units.size():
		var away := _simulation.units[unit_id].position - _simulation.units[attacker_id].position
		if away.length_squared() > 0.0001:
			view.set_recoil_direction(away.normalized())
	var soldier: BattleUnit = null
	if _simulation != null and unit_id >= 0 and unit_id < _simulation.units.size():
		soldier = _simulation.units[unit_id]
	if soldier != null and soldier.testament_warded():
		view.play_hit(amount, false, impact, true)
	elif soldier != null and soldier.testament_break_hit:
		view.play_hit(0, false, impact)
	else:
		view.play_hit(amount, false, impact)
	if attacker_id < 0 or _simulation == null or attacker_id >= _simulation.units.size():
		return
	if BriberyEffect.plays_for(_simulation.units[attacker_id], amount):
		view.play_bribery()


func _on_unit_died(unit_id: int) -> void:
	_views[unit_id].play_death()


func _on_enemy_wave_arrived(start_index: int) -> void:
	_attach_views_from(start_index)


func _present_ground() -> void:
	if _ground == null:
		return
	var texture: Texture2D = null
	var cell_size := 64.0
	var cell_textures: Array[Texture2D] = []
	var cell_regions: Array[Rect2] = []
	var background := Color(0.0, 0.0, 0.0, 0.0)
	var background_texture: Texture2D = null
	var visible := Rect2()
	var ground := Rect2()
	if _environment != null:
		visible = _visible_ground_rect()
		ground = _environment.resolved_ground()
		if _presentation != null:
			if _presentation.has_background():
				background = _presentation.background_color
				background_texture = _presentation.background_texture
			if _ground_color() != SNOW_GROUND:
				texture = _presentation.ground_texture
				cell_size = _presentation.ground_cell_size
				cell_textures = _presentation.ground_cell_textures
				cell_regions = _presentation.ground_cell_regions
				_ground.set_surface(_environment.surface_grass, _environment.surface_dirt, _environment.surface_mud, _environment.surface_cobble, _environment.surface_roads, _environment.surface_mud_rects, _environment.surface_cobble_rects)
			else:
				var no_textures: Array[Texture2D] = []
				var no_rects: Array[Rect2] = []
				_ground.set_surface(no_textures, no_textures, no_textures, no_textures, no_rects, no_rects, no_rects)
	_ground.present(projection, visible, ground, ground_fill_color(), background, background_texture, texture, cell_size, cell_textures, cell_regions)


func ground_fill_color() -> Color:
	if _environment != null and _ground_color() != SNOW_GROUND:
		return _environment.ground_color
	return _ground_color()


## Logical ground under the whole window, including the area behind the HUD.
func _visible_ground_rect() -> Rect2:
	if _camera == null:
		return battle_arena().grow(400.0)
	var size := _screen_size()
	var corners: Array[Vector2] = [
		logical_from_screen(Vector2.ZERO, size),
		logical_from_screen(Vector2(size.x, 0.0), size),
		logical_from_screen(size, size),
		logical_from_screen(Vector2(0.0, size.y), size),
	]
	var min_point := corners[0]
	var max_point := corners[0]
	for corner in corners:
		min_point = min_point.min(corner)
		max_point = max_point.max(corner)
	return Rect2(min_point, max_point - min_point).grow(24.0)


func _ground_color() -> Color:
	if _simulation != null and _simulation.terrain.data != null and _simulation.terrain.data.kind == TerrainData.Kind.SNOW:
		return SNOW_GROUND
	if _encounter != null and _encounter.terrain_id == &"snow":
		return SNOW_GROUND
	return GROUND_COLOR


func _refresh_hazards() -> void:
	if _hazards != null:
		_hazards.queue_redraw()


## Markers last painted for the live bombs. Empty until the hazard layer draws.
func hazard_markers() -> Array[Dictionary]:
	if _hazards == null:
		return []
	return _hazards.markers.duplicate(true)


## Projected centres of the environmental effects painted on the last hazard draw.
func hazard_effect_positions() -> Array[Vector2]:
	if _hazards == null:
		return []
	return _hazards.effect_points.duplicate()


## Projected centres of the active shots painted on the last hazard draw.
func projectile_positions() -> Array[Vector2]:
	if _hazards == null:
		return []
	return _hazards.projectile_points.duplicate()


func _on_projectile_changed(_projectile_id: int, _first: int, _second = null) -> void:
	queue_redraw()
	_refresh_hazards()


func tracks_ballista_projectile(projectile_id: int) -> bool:
	return _ballista_shots != null and _ballista_shots.tracks(projectile_id)


func tracks_flight_projectile(projectile_id: int) -> bool:
	return _flight_shots != null and _flight_shots.tracks(projectile_id)


func flight_shot_count() -> int:
	if _flight_shots == null:
		return 0
	return _flight_shots.flight_count()


func flight_shot_rotation(index: int) -> float:
	return _flight_shots.flight_rotation(index)


func flight_shot_texture(index: int) -> String:
	if _flight_shots == null:
		return ""
	return _flight_shots.flight_texture(index)


func lodged_shot_count() -> int:
	if _flight_shots == null:
		return 0
	return _flight_shots.lodged_count()


func lodged_shot_rotation(index: int) -> float:
	return _flight_shots.lodged_rotation(index)


func lodged_shot_ground_y(index: int) -> float:
	return _flight_shots.lodged_ground_y(index)


func ballista_flight_count() -> int:
	if _ballista_shots == null:
		return 0
	return _ballista_shots.flight_count()


func ballista_flight_centre(index: int) -> Vector2:
	return _ballista_shots.flight_centre(index)


func ballista_flight_rotation(index: int) -> float:
	return _ballista_shots.flight_rotation(index)


func ballista_flight_scale(index: int) -> float:
	return _ballista_shots.flight_scale(index)


func ballista_flight_anchor(index: int) -> Vector2:
	return _ballista_shots.flight_anchor(index)


func ballista_lodged_count() -> int:
	if _ballista_shots == null:
		return 0
	return _ballista_shots.lodged_count()


func ballista_lodged_position(index: int) -> Vector2:
	return _ballista_shots.lodged_position(index)


func ballista_lodged_rotation(index: int) -> float:
	return _ballista_shots.lodged_rotation(index)


func ballista_lodged_scale(index: int) -> float:
	return _ballista_shots.lodged_scale(index)


func ballista_lodged_ground_y(index: int) -> float:
	return _ballista_shots.lodged_ground_y(index)


func ballista_dust_count() -> int:
	if _ballista_shots == null:
		return 0
	return _ballista_shots.dust_count()


func ballista_dust_scale(index: int) -> float:
	return _ballista_shots.dust_scale(index)


func ballista_dust_anchor(index: int) -> Vector2:
	return _ballista_shots.dust_anchor(index)


func ballista_dust_playing(index: int) -> bool:
	return _ballista_shots.dust_playing(index)


func present_ballista_shots(delta: float) -> void:
	_present_ballista_shots(delta)


func _present_ballista_shots(delta: float) -> void:
	if _ballista_shots == null or _simulation == null:
		return
	_ballista_shots.projection = projection
	_ballista_shots.present(_simulation.projectiles, delta)


func _on_ballista_launched(projectile_id: int, source_id: int, _target_id: int) -> void:
	if _ballista_shots == null or _simulation == null:
		return
	var source := _simulation.get_unit(source_id)
	if source == null or source.data == null or source.data.id != &"ballista":
		return
	var shot := _projectile_by_id(projectile_id)
	if shot == null:
		return
	_ballista_shots.projection = projection
	var muzzle := Vector2.INF
	if source_id >= 0 and source_id < _views.size() and is_instance_valid(_views[source_id]):
		muzzle = _BallistaShots.muzzle_on(_views[source_id])
	_ballista_shots.launch(shot, muzzle)


func _present_flight_shots(delta: float) -> void:
	if _flight_shots == null or _simulation == null:
		return
	_flight_shots.projection = projection
	_flight_shots.present(_simulation.projectiles, delta)


func _on_flight_launched(projectile_id: int, source_id: int, _target_id: int) -> void:
	if _flight_shots == null or _simulation == null:
		return
	var shot := _projectile_by_id(projectile_id)
	if shot == null or shot.sprite_path.is_empty():
		return
	_flight_shots.projection = projection
	_flight_shots.launch(shot, _flight_muzzle(source_id, shot))


## The nock on the shooter's release frame, in stage pixels.
## Zero on the profile, or a missing sprite, leaves the shot on its own track.
func _flight_muzzle(source_id: int, shot: Projectile) -> Vector2:
	if shot.sprite_muzzle == Vector2.ZERO:
		return Vector2.INF
	if source_id < 0 or source_id >= _views.size() or not is_instance_valid(_views[source_id]):
		return Vector2.INF
	var body := _views[source_id].get_node_or_null("UnitSprite") as UnitBattleSprite
	if body == null:
		return Vector2.INF
	var pixel := shot.sprite_muzzle
	if body.flip_h:
		pixel.x = -pixel.x
	return _views[source_id].position + body.position + pixel * body.scale


func _on_flight_resolved(projectile_id: int, _target_id: int, _hit = null) -> void:
	if _flight_shots == null or _simulation == null:
		return
	if not _flight_shots.tracks(projectile_id):
		return
	var shot := _projectile_by_id(projectile_id)
	if shot == null:
		return
	_flight_shots.projection = projection
	_flight_shots.complete(shot)


func _on_ballista_resolved(projectile_id: int, _target_id: int, _hit = null) -> void:
	if _ballista_shots == null or _simulation == null:
		return
	if not _ballista_shots.tracks(projectile_id):
		return
	var shot := _projectile_by_id(projectile_id)
	if shot == null:
		return
	_ballista_shots.projection = projection
	_ballista_shots.resolve(shot)


func _projectile_by_id(projectile_id: int) -> Projectile:
	for shot in _simulation.projectiles:
		if shot.id == projectile_id:
			return shot
	return null


func _on_objective_changed(_objective_id: StringName, _amount: int, _health: int) -> void:
	queue_redraw()


func _on_objective_destroyed(_objective_id: StringName) -> void:
	queue_redraw()


func _draw_objective() -> void:
	var shown := _objective_presentation()
	if shown.is_empty():
		return
	var pos: Vector2 = shown["position"]
	var visual := projection.project(pos)
	objective_visual_position = visual
	objective_has_visual = true
	var radius: float = shown["radius"]
	var alive: bool = shown["alive"]
	var protecting: bool = shown["protect"]
	if protecting:
		projection.draw_rect(self, Rect2(pos.x - radius, pos.y - radius * 0.45, radius * 2.0, radius * 0.9), PROTECT_BODY if alive else OBJECTIVE_BROKEN_COLOR)
		projection.draw_circle(self, pos + Vector2(-radius * 0.55, radius * 0.55), radius * 0.28, PROTECT_WHEEL)
		projection.draw_circle(self, pos + Vector2(radius * 0.55, radius * 0.55), radius * 0.28, PROTECT_WHEEL)
	else:
		projection.draw_circle(self, pos, radius, OBJECTIVE_COLOR if alive else OBJECTIVE_BROKEN_COLOR)
	projection.draw_arc(self, pos, radius + 4.0, 0.0, TAU, 24, OBJECTIVE_RING_COLOR, 2.0)
	var font := ThemeDB.fallback_font
	var label: String = shown["name"]
	if not alive:
		label += " destroyed"
	draw_string(font, visual + Vector2(-64.0, -radius - 16.0), label, HORIZONTAL_ALIGNMENT_CENTER, 128.0, 14, Color(0.95, 0.93, 0.88))
	if not alive:
		return
	var health: int = shown["health"]
	var max_health: int = shown["max"]
	var bar := Rect2(visual.x - 28.0, visual.y + radius + 6.0, 56.0, 6.0)
	draw_rect(bar, Color(0.12, 0.1, 0.1))
	var fill := bar
	fill.size.x = 56.0 * float(health) / float(maxi(1, max_health))
	draw_rect(fill, Color(0.45, 0.82, 0.42))
	draw_string(font, visual + Vector2(-28.0, radius + 26.0), "%d/%d" % [health, max_health], HORIZONTAL_ALIGNMENT_CENTER, 56.0, 12, Color(0.92, 0.92, 0.86))
	if protecting:
		var remaining: float = shown["remaining"]
		draw_string(font, visual + Vector2(-40.0, radius + 42.0), "%.0fs" % ceilf(remaining), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 12, Color(0.95, 0.9, 0.7))


func _objective_presentation() -> Dictionary:
	if _simulation != null and _simulation.objective != null:
		var objective := _simulation.objective
		var protecting := objective.kind == BattleObjectiveData.Kind.PROTECT
		var remaining := 0.0
		if protecting:
			remaining = maxf(0.0, objective.survival_duration - _simulation.elapsed)
		return {
			"position": objective.position,
			"radius": objective.radius,
			"alive": not objective.destroyed,
			"name": objective.display_name,
			"health": objective.health,
			"max": objective.max_health,
			"protect": protecting,
			"remaining": remaining,
		}
	var data: BattleObjectiveData = null if _encounter == null else _encounter.objective
	if data == null or (data.kind != BattleObjectiveData.Kind.DESTROY and data.kind != BattleObjectiveData.Kind.PROTECT):
		return {}
	var protects := data.kind == BattleObjectiveData.Kind.PROTECT
	return {
		"position": data.position,
		"radius": data.radius,
		"alive": true,
		"name": data.display_name,
		"health": data.max_health,
		"max": data.max_health,
		"protect": protects,
		"remaining": data.survival_duration if protects else 0.0,
	}


func _on_battle_ended(result: BattleSimulation.Result) -> void:
	battle_ended.emit(result)


## Optional weather above the field and under the HUD. Omitted when the
## environment has none. It only draws, so it does not take clicks.
class AtmosphereCanvas extends Node2D:
	var view: BattleView

	func _draw() -> void:
		var battle := view
		if battle == null or battle._presentation == null or not battle._presentation.has_atmosphere():
			return
		var presentation := battle._presentation
		var rect: Rect2 = battle._visible_ground_rect()
		if presentation.atmosphere_color.a > 0.0:
			battle.projection.draw_rect(self, rect, presentation.atmosphere_color)
		if presentation.atmosphere_texture != null:
			EnvironmentPresentation.draw_projected_texture(self, battle.projection, rect, presentation.atmosphere_texture)


## Drawn after the soldiers and before the game UI, so a bomb can be followed
## across the field without covering the menus.
class HazardCanvas extends Node2D:
	var markers: Array[Dictionary] = []
	var effect_points: Array[Vector2] = []
	var projectile_points: Array[Vector2] = []
	var view: BattleView

	func _draw() -> void:
		markers.clear()
		effect_points.clear()
		projectile_points.clear()
		var battle := view
		if battle == null or battle._simulation == null:
			return
		var simulation := battle._simulation
		var ground: BattlefieldProjection = battle.projection
		for effect in simulation.effects:
			if not effect.active:
				continue
			effect_points.append(ground.project(effect.position))
			if effect.type == EnvironmentalEffect.Type.BURNING_GROUND:
				ground.draw_circle(self, effect.position, effect.radius, BattleView.BURN_COLOR)
				ground.draw_arc(self, effect.position, effect.radius, 0.0, TAU, 32, Color(0.85, 0.28, 0.08), 2.0)
			elif effect.type == EnvironmentalEffect.Type.POISON_CLOUD:
				if not effect.show_visual:
					continue
				var life := 1.0 if effect.duration <= 0.0 else clampf(effect.remaining / effect.duration, 0.0, 1.0)
				var tint := BattleView.POISON_COLOR
				tint.a = 0.18 + 0.28 * life
				ground.draw_circle(self, effect.position, effect.radius, tint)
				ground.draw_arc(self, effect.position, effect.radius, 0.0, TAU * life, 32, Color(0.55, 0.9, 0.4), 2.0)
			elif effect.type == EnvironmentalEffect.Type.TOXIC_POOL:
				pass
			elif effect.type == EnvironmentalEffect.Type.SLIME:
				if not effect.show_visual:
					continue
				var life := 1.0 if effect.duration <= 0.0 else clampf(effect.remaining / effect.duration, 0.0, 1.0)
				var blob := BattleView.SLIME_COLOR
				blob.a = 0.35 + 0.4 * life
				var dark := BattleView.SLIME_DARK
				dark.a = 0.25 + 0.35 * life
				var spin := float(effect.id % 5) * 0.9
				ground.draw_circle(self, effect.position, effect.radius * 0.72, blob)
				ground.draw_circle(self, effect.position + Vector2(cos(spin), sin(spin)) * effect.radius * 0.38, effect.radius * 0.46, dark)
				ground.draw_circle(self, effect.position + Vector2(cos(spin + 2.2), sin(spin + 1.4)) * effect.radius * 0.42, effect.radius * 0.34, blob)
		for bomb in simulation.bombs:
			if bomb.telegraphed():
				ground.draw_arc(self, bomb.impact, bomb.profile.explosion_radius, 0.0, TAU, 36, BattleView.WARNING_COLOR, 2.5)
				ground.draw_circle(self, bomb.position, BattleView.BOMB_RADIUS, BattleView.BOMB_COLOR)
				ground.draw_arc(self, bomb.position, BattleView.BOMB_RADIUS, 0.0, TAU, 20, BattleView.BOMB_OUTLINE_COLOR, 2.0)
				ground.draw_circle(self, bomb.position, 5.0, BattleView.BOMB_CORE_COLOR)
				if bomb.phase == FireBomb.Phase.FUSE:
					ground.draw_arc(self, bomb.position, BattleView.BOMB_RADIUS + 4.0, 0.0, TAU, 16, BattleView.WARNING_COLOR, 2.0)
				markers.append({
					"position": ground.project(bomb.position),
					"radius": BattleView.BOMB_RADIUS,
					"impact": ground.project(bomb.impact),
				})
			elif bomb.exploded_at >= 0.0 and simulation.elapsed - bomb.exploded_at < 0.25:
				ground.draw_circle(self, bomb.impact, bomb.profile.explosion_radius, BattleView.BLAST_COLOR)
		for shot in simulation.projectiles:
			if battle.tracks_ballista_projectile(shot.id) or battle.tracks_flight_projectile(shot.id) or not shot.sprite_path.is_empty():
				continue
			if shot.impact == Projectile.Impact.GROUND and shot.arrived and shot.impact_elapsed >= 0.0 and simulation.elapsed - shot.impact_elapsed < 0.4:
				var splatter := Color(0.45, 0.62, 0.16, 0.55)
				ground.draw_circle(self, shot.position, 14.0, splatter)
				ground.draw_circle(self, shot.position + shot.direction * 8.0, 7.0, Color(0.32, 0.28, 0.1, 0.45))
			if not shot.active:
				continue
			projectile_points.append(ground.project(shot.position))
			if shot.trajectory == Projectile.Trajectory.ARC:
				ground.draw_circle(self, shot.position, 4.0, Color(0.0, 0.0, 0.0, 0.28))
				var lift := shot.visual_elevation()
				var blob := Color(0.42, 0.55, 0.14, 0.9)
				var wobble := shot.direction.orthogonal() * sin(shot.visual_rotation()) * 4.0 * shot.visual_scale
				ground.draw_circle(self, shot.position + wobble, 6.5 * shot.visual_scale, blob, lift)
				ground.draw_circle(self, shot.position - wobble * 0.4, 3.5 * shot.visual_scale, Color(0.28, 0.22, 0.08, 0.8), lift)
			else:
				var tail := shot.position - shot.direction * 10.0
				ground.draw_line(self, tail, shot.position, BattleView.PROJECTILE_COLOR, 2.0)
				ground.draw_circle(self, shot.position, 3.5, BattleView.PROJECTILE_COLOR)
