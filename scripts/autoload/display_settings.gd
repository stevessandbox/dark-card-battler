extends Node
## Display configuration (autoload: DisplaySettings).
##
## Owns everything about the game window: its default and minimum size, the
## display mode (Windowed / Borderless Windowed / Exclusive Fullscreen) and how the
## fixed design area sits inside windows of other shapes. Gameplay and campaign
## code never touch the window; presentation scripts only ask this class for the
## layout offset.
##
## The three modes are deliberately different window configurations:
##   Windowed            decorated, resizable window (title bar, minimise,
##                       maximise, close). Its size and position are remembered
##                       when leaving it and restored when coming back.
##   Borderless Windowed an ordinary window with the borderless flag, sized and
##                       placed to cover the usable desktop area (the screen minus
##                       the taskbar). No fullscreen mode is used.
##   Exclusive Fullscreen Godot's exclusive fullscreen window mode: covers the
##                       whole monitor at the monitor's own resolution.
## Godot's other fullscreen mode (WINDOW_MODE_FULLSCREEN) is NOT used: the earlier
## version used it for the borderless option and, in an exported Windows build, it
## looked almost identical to the exclusive mode. A borderless window with the
## borderless flag set is a different thing and is what the middle option uses.
## Switching always passes through a plain windowed state first (see
## _enter_fullscreen), and leaving fullscreen sets the window mode before the
## borderless flag is cleared.
##
## Scaling itself is done by Godot from project.godot: the design resolution is
## 1280x720, stretch mode "canvas_items" scales everything up crisply to fill the
## window, and stretch aspect "expand" keeps the design area's proportions while
## giving wider or taller windows extra room instead of black bars. The design
## area is anchored top-left by default, so screens with absolutely positioned
## content (the battle arena) uses design_offset() to centre it. The campaign map
## spreads its design coordinates across the viewport width instead.
##
## Window calls are skipped under the headless display server (the tests) and when
## the game is embedded in the editor's Game tab, where the editor owns the window.
## Nothing here is saved to disk yet: every run starts Windowed.
##
## A debug build may override that start with a user argument after `--`:
## `--fullscreen` uses Exclusive Fullscreen at the monitor's own resolution, and
## `--windowed` keeps the normal window. Release exports ignore both. The Settings
## panel can still change the mode afterwards. Neither flag changes the logical
## world size.

signal mode_changed(mode: Mode)

enum Mode { WINDOWED, BORDERLESS_WINDOWED, FULLSCREEN }

## Must match display/window/size/viewport_width and viewport_height in project.godot
## (a test checks this).
const DESIGN_SIZE := Vector2i(1280, 720)
## Matches display/window/size/window_width_override and window_height_override.
const DEFAULT_WINDOW_SIZE := Vector2i(1920, 1080)
const MIN_WINDOW_SIZE := Vector2i(1280, 720)
## A windowed game never starts larger than this share of the usable screen, so
## the title bar and borders still fit on small monitors.
const SCREEN_FILL_LIMIT := 0.9
## Debug-only launch flags. They are read from the user arguments (after `--`).
const FULLSCREEN_LAUNCH_ARG := "--fullscreen"
const WINDOWED_LAUNCH_ARG := "--windowed"

## Display order and names for the Settings panel.
const MODE_ORDER: Array[Mode] = [Mode.WINDOWED, Mode.BORDERLESS_WINDOWED, Mode.FULLSCREEN]
const MODE_NAMES := {
	Mode.WINDOWED: "Windowed",
	Mode.BORDERLESS_WINDOWED: "Borderless Windowed",
	Mode.FULLSCREEN: "Exclusive Fullscreen",
}
## One-line explanations shown under the Settings dropdown.
const MODE_DESCRIPTIONS := {
	Mode.WINDOWED: "A normal resizable window with a title bar and minimise, maximise and close buttons.",
	Mode.BORDERLESS_WINDOWED: "A window without borders that covers the desktop above the taskbar. No display mode switch.",
	Mode.FULLSCREEN: "Covers the whole monitor at its resolution. The screen can go black for a moment when switching.",
}

var _mode: Mode = Mode.WINDOWED
## Where the decorated window was when it last left Windowed mode, so Windowed can
## put it back exactly. Only recorded when leaving Windowed, so hopping between
## the two fullscreen-like modes never overwrites it.
var _restore_rect := Rect2i()
var _restore_maximized := false
var _has_restore_rect := false


func _ready() -> void:
	if can_configure_window():
		_apply_window_limits()
	var launch := launch_mode_from_args(OS.get_cmdline_user_args(), OS.is_debug_build())
	if launch >= 0:
		set_mode(launch as Mode)


## The mode a debug build should start in, or -1 to keep the production default.
## Release builds always return -1. The last recognised flag wins.
static func launch_mode_from_args(args: PackedStringArray, debug_build: bool) -> int:
	if not debug_build:
		return -1
	var chosen := -1
	for arg in args:
		if arg == FULLSCREEN_LAUNCH_ARG:
			chosen = Mode.FULLSCREEN
		elif arg == WINDOWED_LAUNCH_ARG:
			chosen = Mode.WINDOWED
	return chosen


## False under the headless display server and while embedded in the editor.
func can_configure_window() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func get_mode() -> Mode:
	return _mode


func mode_name(mode: Mode) -> String:
	return MODE_NAMES.get(mode, "Unknown")


func mode_description(mode: Mode) -> String:
	return MODE_DESCRIPTIONS.get(mode, "")


## The engine window mode behind a display mode. Windowed and Borderless Windowed
## both use the plain windowed mode (borderless is a window flag, see
## is_borderless_for); only Exclusive Fullscreen uses a fullscreen window mode.
func window_mode_for(mode: Mode) -> DisplayServer.WindowMode:
	if mode == Mode.FULLSCREEN:
		return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	return DisplayServer.WINDOW_MODE_WINDOWED


## The rectangle a Borderless Windowed window covers: the usable desktop area (the
## monitor minus the taskbar). If that is the whole monitor (taskbar set to
## auto-hide), keep one pixel off the height as a precaution so a window exactly
## the size of the screen is never mistaken for a fullscreen one. (Not verified on
## a machine with an auto-hiding taskbar.)
func borderless_rect(usable: Rect2i, screen: Rect2i) -> Rect2i:
	var rect := usable
	if rect.size.x >= screen.size.x and rect.size.y >= screen.size.y:
		rect.size.y -= 1
	return rect


## Whether the display mode needs the window's borderless flag.
func is_borderless_for(mode: Mode) -> bool:
	return mode == Mode.BORDERLESS_WINDOWED


## Switches display mode. Unknown values are ignored. When the window cannot be
## configured (headless, embedded) only the chosen mode is recorded.
func set_mode(new_mode: Mode) -> void:
	if not MODE_ORDER.has(new_mode):
		return
	var old_mode := _mode
	_mode = new_mode
	if can_configure_window():
		_apply_mode(old_mode, new_mode)
	mode_changed.emit(_mode)


func _apply_mode(old_mode: Mode, new_mode: Mode) -> void:
	if old_mode == Mode.WINDOWED:
		if new_mode == Mode.WINDOWED:
			return
		_remember_windowed_state()
	match new_mode:
		Mode.WINDOWED:
			_enter_windowed()
		Mode.BORDERLESS_WINDOWED:
			_enter_borderless_windowed()
		Mode.FULLSCREEN:
			_enter_fullscreen()


## Notes the decorated window's size, position and maximised state before it is
## replaced by a borderless or fullscreen window.
func _remember_windowed_state() -> void:
	_restore_maximized = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED
	if _restore_maximized:
		# A maximised window reports the maximised size; un-maximise to read the
		# size and position it will return to.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_restore_rect = Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	_has_restore_rect = true


func _enter_windowed() -> void:
	# Order matters: leave any fullscreen mode first, then clear the borderless flag,
	# then restore size and position (they have no effect while a fullscreen mode is
	# active).
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
	if not _has_restore_rect:
		return
	DisplayServer.window_set_size(_restore_rect.size)
	DisplayServer.window_set_position(_restore_rect.position)
	if _restore_maximized:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


func _enter_fullscreen() -> void:
	# Go through a plain decorated window first. Testing on Windows showed that
	# asking for exclusive fullscreen straight from the borderless (reported as
	# maximised) window left it in windowed mode, still borderless and 2 px taller
	# than the monitor, instead of fullscreen.
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(window_mode_for(Mode.FULLSCREEN))


func _enter_borderless_windowed() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	var screen := DisplayServer.window_get_current_screen()
	var rect := borderless_rect(DisplayServer.screen_get_usable_rect(screen), Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen)))
	DisplayServer.window_set_size(rect.size)
	DisplayServer.window_set_position(rect.position)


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
