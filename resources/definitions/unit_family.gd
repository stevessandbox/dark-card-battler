class_name UnitFamily
extends GameDefinition
## A navigation group for the army screen. Membership is not an evolution chain:
## a family can hold several stages and branches. Each unit points at a family
## by id. This resource only names the group and its order.

@export var sort_order: int = 0
