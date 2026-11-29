class_name VendorOffer
extends Resource
## One fixed bundle a vendor sells: `quantity` soldiers of one unit type for
## `cost` Provisions. Plain data; GameSession decides whether a trade is allowed.

## A UnitData id.
@export var unit_id: StringName = &""
@export var quantity: int = 5
@export var cost: int = 20
