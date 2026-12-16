extends Control
## Main menu presentation. Forwards user intent to GameManager; holds no game logic.

@onready var _card_battle_button: Button = %CardBattleButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _hazard_trial_button: Button = %HazardTrialButton
@onready var _environment_trial_button: Button = %EnvironmentTrialButton
@onready var _snow_trial_button: Button = %SnowTrialButton
@onready var _formation_hazard_button: Button = %FormationHazardTrialButton
@onready var _village_outskirts_button: Button = %VillageOutskirtsButton
@onready var _archer_support_button: Button = %ArcherSupportButton
@onready var _ranged_formation_button: Button = %RangedFormationButton
@onready var _enemy_wedge_button: Button = %EnemyWedgeButton
@onready var _settings_panel: Control = %SettingsPanel


func _ready() -> void:
	_card_battle_button.pressed.connect(GameManager.open_card_battle)
	_new_game_button.pressed.connect(GameManager.start_new_game)
	_settings_button.pressed.connect(_settings_panel.show)
	_quit_button.pressed.connect(GameManager.quit_game)
	_hazard_trial_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"hazard"))
	_environment_trial_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"environment"))
	_snow_trial_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"snow"))
	_formation_hazard_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"formation_hazard"))
	_village_outskirts_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"village_outskirts"))
	_archer_support_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"archer_support"))
	_ranged_formation_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"ranged_formation"))
	_enemy_wedge_button.pressed.connect(func() -> void: GameManager.start_development_trial(&"enemy_wedge"))
	_card_battle_button.grab_focus()
