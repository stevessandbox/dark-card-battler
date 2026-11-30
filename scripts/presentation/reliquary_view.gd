class_name ReliquaryView
extends PanelContainer
## The Black Reliquary on screen. Display and input forwarding only.
##
## Reliquary.spin decides the symbols, the outcome id and the grants. This view
## shows the symbol ids it was given and reads unit names from GameData for the
## sentence under the reels. It does not roll, price, or change the army itself.
##
## There is no spin animation. The reels jump to the result. A later animation
## must use the symbol ids already on the ReliquarySpin, and must not touch the
## session RNG, or a cosmetic replay would change the next spin.

const SYMBOL_SCENE: PackedScene = preload("res://scenes/reliquary/reel_symbol_view.tscn")
const MACHINE_ID := &"black_reliquary"

const OUTCOME_TEXT := {
	Reliquary.OUTCOME_THREE: "Three of a kind.",
	Reliquary.OUTCOME_PAIR: "A pair.",
	Reliquary.OUTCOME_MIXED: "No match.",
}

## Emitted after a spin has been shown, so the surrounding screen can refresh
## Provisions and anything else that shares the session. The signal carries no
## reward; the session is already updated.
signal spin_presented

@onready var _title_label: Label = %Title
@onready var _description_label: Label = %Description
@onready var _cost_label: Label = %CostLabel
@onready var _reels: HBoxContainer = %Reels
@onready var _spin_button: Button = %SpinButton
@onready var _outcome_label: Label = %OutcomeLabel

var _session: GameSession
var _machine: ReliquaryData
var _views: Array[ReelSymbolView] = []


func _ready() -> void:
	_session = GameManager.ensure_session()
	_machine = GameData.get_reliquary(MACHINE_ID)
	_spin_button.pressed.connect(_on_spin_pressed)
	_build_reels()
	if _machine != null:
		_title_label.text = _machine.display_name
		_description_label.text = _machine.description
	refresh()


func refresh() -> void:
	if _machine == null:
		_cost_label.text = "Spin cost: —"
		_spin_button.disabled = true
		return
	_cost_label.text = "Spin cost: %d Provisions" % _machine.spin_cost
	_spin_button.disabled = Reliquary.check(_session, _machine, GameData) != ReliquarySpin.Result.OK


func _build_reels() -> void:
	for child in _reels.get_children():
		child.free()
	_views.clear()
	var count := _machine.reel_count if _machine != null else 3
	for _i in count:
		var view: ReelSymbolView = SYMBOL_SCENE.instantiate()
		_reels.add_child(view)
		view.show_symbol(null)
		_views.append(view)


func _on_spin_pressed() -> void:
	var spin := Reliquary.spin(_session, _machine, GameData)
	if not spin.symbol_ids.is_empty():
		_show_symbols(spin.symbol_ids)
	_outcome_label.text = _describe(spin)
	refresh()
	spin_presented.emit()


func _show_symbols(symbol_ids: Array[StringName]) -> void:
	for i in _views.size():
		var symbol: ReelSymbolData = null
		if i < symbol_ids.size():
			symbol = GameData.get_reel_symbol(symbol_ids[i])
		_views[i].show_symbol(symbol)


func _describe(spin: ReliquarySpin) -> String:
	match spin.result:
		ReliquarySpin.Result.NOT_ENOUGH_PROVISIONS:
			return "Not enough Provisions."
		ReliquarySpin.Result.INVALID:
			return "The Reliquary cannot spin."
		ReliquarySpin.Result.WOULD_EXCEED_CAP:
			return "The army cannot hold that result (%s)." % _breakdown(spin)
		_:
			return "%s %s" % [OUTCOME_TEXT.get(spin.outcome_id, "The reels stop."), _breakdown(spin)]


func _breakdown(spin: ReliquarySpin) -> String:
	var parts: Array[String] = []
	for unit_id in spin.unit_grants:
		var unit := GameData.get_unit(unit_id)
		var unit_name := unit.display_name if unit != null else String(unit_id)
		parts.append("%d %s" % [int(spin.unit_grants[unit_id]), unit_name])
	if spin.provisions_gained > 0:
		parts.append("%d Provisions" % spin.provisions_gained)
	if parts.is_empty():
		return "nothing"
	return ", ".join(PackedStringArray(parts))
