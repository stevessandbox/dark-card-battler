extends Control
## Camp encounter screen. For now a camp does nothing except count as visited:
## Leave Camp resolves the encounter and returns to the campaign map.
## (Healing, vendors and story events are not implemented yet.)

@onready var _leave_button: Button = %LeaveCampButton


func _ready() -> void:
	_leave_button.pressed.connect(_on_leave_pressed)
	_leave_button.grab_focus()


func _on_leave_pressed() -> void:
	GameManager.resolve_current_node()
	GameManager.open_map()
