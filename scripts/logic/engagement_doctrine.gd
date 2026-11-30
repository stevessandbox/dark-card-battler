class_name EngagementDoctrine
extends RefCounted
## How independently a unit type may leave its formation slots.
## This is a choice on an army or an encounter, never a stat on a shared formation.

enum Kind { FLEXIBLE, DISCIPLINED }

## A fight inside this distance of a Flexible group's anchor is that whole group's fight.
const ENGAGE_RADIUS := 180.0


static func parse(value: Variant, fallback: int) -> int:
	if value is int or value is float:
		var number := int(value)
		if number == Kind.FLEXIBLE or number == Kind.DISCIPLINED:
			return number
	var text := str(value).strip_edges().to_lower()
	if text == "flexible":
		return Kind.FLEXIBLE
	if text == "disciplined":
		return Kind.DISCIPLINED
	return fallback


static func label(kind: int) -> String:
	return "disciplined" if kind == Kind.DISCIPLINED else "flexible"
