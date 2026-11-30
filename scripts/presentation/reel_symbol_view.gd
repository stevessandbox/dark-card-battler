class_name ReelSymbolView
extends PanelContainer
## Shows one reel symbol. Display only.
##
## It never decides a reward. Call show_symbol with the ReelSymbolData the
## logic already chose (or null for an empty reel). When that definition has
## an icon, the icon replaces the colored stand-in. No animation lives here:
## a later spin animation can play inside this scene and then call show_symbol
## with the same id.

const EMPTY_COLOR := Color(0.16, 0.17, 0.22, 1)

@onready var _swatch: ColorRect = %Swatch
@onready var _icon: TextureRect = %Icon
@onready var _name_label: Label = %SymbolName


func show_symbol(symbol: ReelSymbolData) -> void:
	if symbol == null:
		_swatch.color = EMPTY_COLOR
		_swatch.show()
		_icon.texture = null
		_icon.hide()
		_name_label.text = "—"
		return
	_name_label.text = symbol.display_name
	if symbol.icon != null:
		_icon.texture = symbol.icon
		_icon.show()
		_swatch.hide()
	else:
		_icon.texture = null
		_icon.hide()
		_swatch.color = symbol.placeholder_color
		_swatch.show()
