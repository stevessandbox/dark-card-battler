extends Control
## Main menu presentation. Forwards user intent to GameManager; holds no game logic.

@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings_panel: Control = %SettingsPanel


func _ready() -> void:
	_new_game_button.pressed.connect(GameManager.start_new_game)
	_settings_button.pressed.connect(_settings_panel.show)
	_quit_button.pressed.connect(GameManager.quit_game)
	_new_game_button.grab_focus()
