class_name UnitClassification
extends GameDefinition
## A descriptive label for what kind of thing a unit is.
##
## A unit may carry several of these. The label is not a family, not an evolution
## step, and not a combat rule. Battle simulation, targeting, preparation, and
## army management do not read it.

@export var sort_order: int = 0
