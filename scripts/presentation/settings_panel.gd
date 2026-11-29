extends Control
## Placeholder settings overlay. Real options (audio, video, controls) come later.

@onready var _back_button: Button = %BackButton


func _ready() -> void:
	hide()
	_back_button.pressed.connect(hide)
