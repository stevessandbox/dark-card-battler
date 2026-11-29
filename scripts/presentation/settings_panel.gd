extends Control
## Settings overlay. For now it only offers the display mode; audio and controls
## come later. Display and input forwarding only: the window itself is handled by
## the DisplaySettings autoload, and nothing is saved yet.

@onready var _back_button: Button = %BackButton
@onready var _display_option: OptionButton = %DisplayModeOption
@onready var _display_description: Label = %DisplayDescription


func _ready() -> void:
	hide()
	_back_button.pressed.connect(hide)
	for mode in DisplaySettings.MODE_ORDER:
		_display_option.add_item(DisplaySettings.mode_name(mode), mode)
	_display_option.item_selected.connect(_on_display_mode_selected)
	DisplaySettings.mode_changed.connect(_sync_display_option)
	_sync_display_option()


func _on_display_mode_selected(index: int) -> void:
	DisplaySettings.set_mode(_display_option.get_item_id(index))


## Shows the mode the game is actually in, including changes made elsewhere.
func _sync_display_option(_mode: int = 0) -> void:
	_display_option.select(_display_option.get_item_index(DisplaySettings.get_mode()))
	_display_description.text = DisplaySettings.mode_description(DisplaySettings.get_mode())
