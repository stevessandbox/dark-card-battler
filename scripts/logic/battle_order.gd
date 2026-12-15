class_name BattleOrder
extends RefCounted
## One explicit player instruction. Combat does not read this.
##
## None means the player has not ordered anything. Move and Defend keep a
## battlefield point. Attack keeps an enemy id. The id is the instruction,
## so it stays after that enemy dies. A later order replaces the whole record.


enum Kind { NONE, MOVE, ATTACK, DEFEND }

var kind: int = Kind.NONE
## Move and Defend. Zero for None and Attack.
var destination := Vector2.ZERO
## Attack. NO_TARGET for every other kind. Not a combat target_id.
var target_id := -1


func copy() -> BattleOrder:
	var order := BattleOrder.new()
	order.kind = kind
	order.destination = destination
	order.target_id = target_id
	return order


static func known(kind: int) -> bool:
	return kind == Kind.NONE or kind == Kind.MOVE or kind == Kind.ATTACK or kind == Kind.DEFEND
