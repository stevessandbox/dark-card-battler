extends Node
## Top-level game flow (autoload: GameManager).
##
## Owns the high-level state and is the only place that switches between the
## main menu and gameplay. UI calls these methods; it never changes scenes itself.

enum State { MAIN_MENU, ARMY_MANAGEMENT, IN_GAME }

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const ARMY_SCENE := "res://scenes/army/army_screen.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"

var state: State = State.MAIN_MENU
## Active playthrough; null while in the main menu.
var session: GameSession = null


## Starts a fresh run (and therefore a fresh starting army) and opens the army screen.
func start_new_game() -> void:
	if _change_scene(ARMY_SCENE):
		session = GameSession.new()
		state = State.ARMY_MANAGEMENT
		EventBus.new_game_started.emit()


## Opens the army screen for the current session; the army is not changed.
func open_army_screen() -> void:
	ensure_session()
	if _change_scene(ARMY_SCENE):
		state = State.ARMY_MANAGEMENT


## Opens the battle for the current session's army. The army is not changed.
func start_battle() -> void:
	ensure_session()
	if _change_scene(GAME_SCENE):
		state = State.IN_GAME


## Returns the active session, creating one if a scene was opened on its own
## (for example by pressing F6 in the editor) so it never runs without state.
func ensure_session() -> GameSession:
	if session == null:
		session = GameSession.new()
	return session


func return_to_main_menu() -> void:
	if _change_scene(MAIN_MENU_SCENE):
		session = null
		state = State.MAIN_MENU
		EventBus.returned_to_main_menu.emit()


func quit_game() -> void:
	get_tree().quit()


func _change_scene(path: String) -> bool:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("GameManager: failed to change scene to '%s' (error %d)." % [path, error])
		return false
	return true
