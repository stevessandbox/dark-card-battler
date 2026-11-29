extends Node
## Display configuration (autoload: DisplaySettings).
##
## Owns everything about the game window: its default and minimum size, the window
## mode (Windowed / Borderless Fullscreen / Fullscreen) and how the fixed design
## area sits inside windows of other shapes. Gameplay and campaign code never
## touch the window; presentation scripts only ask this class for the layout
## offset.
##
## Scaling itself is done by Godot from project.godot: the design resolution is
## 1280x720, stretch mode "canvas_items" scales everything up crisply to fill the
## window, and stretch aspect "expand" keeps the design area's proportions while
## giving wider or taller windows extra room instead of black bars. The design
## area is anchored top-left by default, so screens with absolutely positioned
## content (the battle arena, the campaign map) use design_offset() to centre it.
##
## Window calls are skipped under the headless display server (the tests) and when
## the game is embedded in the editor's Game tab, where the editor owns the window.
## Nothing here is saved to disk yet: every run starts Windowed.

signal mode_changed(mode: Mode)

enum Mode { WINDOWED, BORDERLESS_FULLSCREEN, FULLSCREEN }

## Must match display/window/size/viewport_width and viewport_height in project.godot
## (a test checks this).
const DESIGN_SIZE := Vector2i(1280, 720)
## Matches display/window/size/window_width_override and window_height_override.
const DEFAULT_WINDOW_SIZE := Vector2i(1920, 1080)
const MIN_WINDOW_SIZE := Vector2i(1280, 720)
## A windowed game never starts larger than this share of the usable screen, so
## the title bar and borders still fit on small monitors.
const SCREEN_FILL_LIMIT := 0.9

## Display order and names for the Settings panel.
const MODE_ORDER: Array[Mode] = [Mode.WINDOWED, Mode.BORDERLESS_FULLSCREEN, Mode.FULLSCREEN]
const MODE_NAMES := {
	Mode.WINDOWED: "Windowed",
	Mode.BORDERLESS_FULLSCREEN: "Borderless Fullscreen",
	Mode.FULLSCREEN: "Fullscreen",
}

var _mode: Mode = Mode.WINDOWED


func _ready() -> void:
	if can_configure_window():
		_apply_window_limits()


## False under the headless display server and while embedded in the editor.
func can_configure_window() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func get_mode() -> Mode:
	return _mode


func mode_name(mode: Mode) -> String:
	return MODE_NAMES.get(mode, "Unknown")


## The engine window mode that implements a display mode. Borderless Fullscreen is
## a borderless window covering the screen (the video mode is not changed);
## Fullscreen is exclusive fullscreen.
func window_mode_for(mode: Mode) -> DisplayServer.WindowMode:
	match mode:
		Mode.BORDERLESS_FULLSCREEN:
			return DisplayServer.WINDOW_MODE_FULLSCREEN
		Mode.FULLSCREEN:
			return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		_:
			return DisplayServer.WINDOW_MODE_WINDOWED


## Switches display mode. Unknown values are ignored. When the window cannot be
## configured (headless, embedded) only the chosen mode is recorded.
func set_mode(new_mode: Mode) -> void:
	if not MODE_ORDER.has(new_mode):
		return
	_mode = new_mode
	if can_configure_window():
		DisplayServer.window_set_mode(window_mode_for(new_mode))
	mode_changed.emit(_mode)


## How far to shift fixed-position design content so the 1280x720 design area is
## centred in the visible area. `visible_size` is the viewport's visible rect size
## in design units (it grows past 1280x720 on wider or taller windows because the
## stretch aspect is "expand"). Zero at 16:9; never negative.
func design_offset(visible_size: Vector2) -> Vector2:
	return ((visible_size - Vector2(DESIGN_SIZE)) * 0.5).max(Vector2.ZERO)


## The window size to use at startup: `desired`, scaled down (keeping its shape) so
## it fits within SCREEN_FILL_LIMIT of the available screen, but never below the
## minimum window size.
func fit_window_size(desired: Vector2i, available: Vector2i) -> Vector2i:
	var wanted := Vector2(maxi(desired.x, 1), maxi(desired.y, 1))
	var limit := Vector2(available) * SCREEN_FILL_LIMIT
	var factor := minf(1.0, minf(limit.x / wanted.x, limit.y / wanted.y))
	var fitted := Vector2i((wanted * factor).round())
	return Vector2i(maxi(fitted.x, MIN_WINDOW_SIZE.x), maxi(fitted.y, MIN_WINDOW_SIZE.y))


func _apply_window_limits() -> void:
	var window := get_window()
	window.min_size = MIN_WINDOW_SIZE
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	# The 1920x1080 default would not fit on a small monitor: shrink it and centre.
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var wanted := fit_window_size(window.size, usable.size)
	if wanted != window.size:
		window.size = wanted
		window.position = usable.position + (usable.size - wanted) / 2
