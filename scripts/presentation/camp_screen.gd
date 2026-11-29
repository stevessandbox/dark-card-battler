extends Control
## Camp encounter screen: a vendor selling fixed bundles of soldiers, and a
## Leave Camp button that resolves the encounter and returns to the campaign map.
## (Healing and story events are not implemented yet.)
##
## Display and input forwarding only: whether a purchase is allowed, and what it
## does to gold and the army, is decided by GameSession.buy().

const DEFAULT_VENDOR_ID := &"camp_basic"

@onready var _title_label: Label = %VendorTitle
@onready var _gold_label: Label = %GoldLabel
@onready var _offer_rows: VBoxContainer = %OfferRows
@onready var _message_label: Label = %MessageLabel
@onready var _leave_button: Button = %LeaveCampButton

var _session: GameSession
var _vendor: VendorData
## One entry per offer, in order: { "offer", "owned_label", "button" }.
var _rows: Array[Dictionary] = []


func _ready() -> void:
	_session = GameManager.ensure_session()
	_vendor = GameData.get_vendor(_vendor_id())
	_leave_button.pressed.connect(_on_leave_pressed)
	if _vendor == null:
		_title_label.text = "No vendor here"
	else:
		_title_label.text = _vendor.display_name
		for i in _vendor.offers.size():
			_build_offer_row(i, _vendor.offers[i])
	_refresh()
	_leave_button.grab_focus()


## The camp node's vendor, or the default one if this scene was opened on its own.
func _vendor_id() -> StringName:
	var current := _session.campaign.get_current_node()
	if current != null and current.type == MapNodeData.Type.CAMP:
		return current.vendor_id
	return DEFAULT_VENDOR_ID


func _build_offer_row(index: int, offer: VendorOffer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_offer_rows.add_child(row)

	var unit_data := GameData.get_unit(offer.unit_id)
	var unit_name := unit_data.display_name if unit_data != null else String(offer.unit_id)
	row.add_child(_make_label("%d %s" % [offer.quantity, unit_name], 170))
	row.add_child(_make_label("%d Gold" % offer.price, 90))
	var owned_label := _make_label("", 150)
	row.add_child(owned_label)

	var button := Button.new()
	button.name = "BuyButton_%d" % index
	button.text = "Buy"
	button.custom_minimum_size = Vector2(110, 0)
	button.pressed.connect(_on_buy_pressed.bind(index))
	row.add_child(button)
	_rows.append({"offer": offer, "owned_label": owned_label, "button": button})


func _make_label(text: String, min_width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(min_width, 0)
	return label


func _on_buy_pressed(index: int) -> void:
	var offer: VendorOffer = _rows[index]["offer"]
	var result := _session.buy(offer)
	if result == GameSession.PurchaseResult.OK:
		_message_label.text = "Recruited %d soldiers." % offer.quantity
	else:
		_message_label.text = _describe_failure(result)
	_refresh()


func _refresh() -> void:
	_gold_label.text = "Gold: %d" % _session.gold
	for row in _rows:
		var offer: VendorOffer = row["offer"]
		var owned := _session.army.get_owned(offer.unit_id)
		row["owned_label"].text = "Owned: %d / %d" % [owned, ArmyState.MAX_POPULATION]
		var button: Button = row["button"]
		var result := _session.check_purchase(offer)
		button.disabled = result != GameSession.PurchaseResult.OK
		button.tooltip_text = "" if not button.disabled else _describe_failure(result)


func _describe_failure(result: GameSession.PurchaseResult) -> String:
	match result:
		GameSession.PurchaseResult.NOT_ENOUGH_GOLD:
			return "Not enough gold."
		GameSession.PurchaseResult.WOULD_EXCEED_CAP:
			return "That would pass the population cap of %d." % ArmyState.MAX_POPULATION
		_:
			return "That bundle cannot be bought."


func _on_leave_pressed() -> void:
	GameManager.resolve_current_node()
	GameManager.open_map()
