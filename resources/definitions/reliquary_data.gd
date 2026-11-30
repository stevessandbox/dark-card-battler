class_name ReliquaryData
extends GameDefinition
## Static definition of a Reliquary: what a spin costs, which symbols the reels
## draw from, and how many recruits a match pays.
##
## Every reel draws from the same `symbol_ids` strip. Repeating an id on the
## strip makes that symbol more likely. Payouts are per matching group, not per
## reel: three of a kind pays `three_quantity` once.

@export var spin_cost: int = 10
@export var reel_count: int = 3
## ReelSymbolData ids. Each reel picks one entry, independently.
@export var symbol_ids: Array[StringName] = []

@export_group("Recruit payouts")
## Soldiers granted for a group of three identical symbols.
@export var three_quantity: int = 6
## Soldiers granted for a group of two identical symbols.
@export var pair_quantity: int = 3
## Soldiers granted for a symbol that appears once.
@export var single_quantity: int = 1
