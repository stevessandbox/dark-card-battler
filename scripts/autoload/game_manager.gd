extends Node
## Top-level game flow (autoload: GameManager).
##
## Owns the high-level state and is the only place that switches between the
## main menu and gameplay. UI calls these methods; it never changes scenes itself.

enum State { MAIN_MENU, IN_GAME }

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"

var state: State = State.MAIN_MENU
## Active playthrough; null while in the main menu.
var session: GameSession = null


func start_new_game() -> void:
	if _change_scene(GAME_SCENE):
		session = GameSession.new()
		state = State.IN_GAME
		EventBus.new_game_started.emit()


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
