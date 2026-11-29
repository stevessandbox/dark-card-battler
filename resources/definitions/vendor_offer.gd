class_name VendorOffer
extends Resource
## One fixed bundle a vendor sells: `quantity` soldiers of one unit type for
## `price` gold. Plain data; GameSession decides whether a purchase is allowed.

## A UnitData id.
@export var unit_id: StringName = &""
@export var quantity: int = 5
@export var price: int = 20
