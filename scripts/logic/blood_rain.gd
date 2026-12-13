class_name BloodRain
extends RefCounted
## One Blood Rain. The area follows its caster and buffs a unit family.
##
## Presentation draws the rain separately. This object only decides who is inside.


var id := 0
var caster_id := -1
var position := Vector2.ZERO
var radius := 0.0
var remaining := 0.0
var duration := 0.0
var family_id: StringName = &""
var attack_speed_bonus := 0.0
var active := false
## Tick the rain was created. That tick applies the bonus and does not consume duration.
var born_tick := -1
## Presentation only. A finished ritual hides the pool without ending the bonus.
var pool_hidden := false


func covers(unit: BattleUnit) -> bool:
	if not active or unit == null or not unit.alive or unit.data == null:
		return false
	if family_id == &"" or unit.data.family_id != family_id:
		return false
	return unit.position.distance_to(position) <= radius
