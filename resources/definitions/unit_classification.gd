class_name UnitClassification
extends GameDefinition
## A descriptive label for what kind of thing a unit is.
##
## A unit may carry several of these. The label is not a family and not an evolution
## step. Battle simulation reads Colossal when it classifies a hit. Targeting,
## preparation, and army management do not read it.

@export var sort_order: int = 0
