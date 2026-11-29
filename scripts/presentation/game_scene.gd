extends Control
## Gameplay scene presentation (placeholder). Future systems (board, shop, combat
## view) attach as child scenes and read state from GameManager.session.

@onready var _back_button: Button = %BackButton
@onready var _info_label: Label = %InfoLabel


func _ready() -> void:
	_back_button.pressed.connect(GameManager.return_to_main_menu)
	_info_label.text = "Content loaded: %d units, %d abilities, %d items, %d enemies" % [
		GameData.get_all(GameData.CATEGORY_UNITS).size(),
		GameData.get_all(GameData.CATEGORY_ABILITIES).size(),
		GameData.get_all(GameData.CATEGORY_ITEMS).size(),
		GameData.get_all(GameData.CATEGORY_ENEMIES).size(),
	]
