class_name EnvironmentalEffect
extends RefCounted
## A temporary patch of battlefield. Not a formation and not a soldier.

enum Type { BURNING_GROUND }

var id := 0
var type: Type = Type.BURNING_GROUND
var position := Vector2.ZERO
var radius := 0.0
var remaining := 0.0
var damage_per_tick := 0
## Reserved for effects that slow or hasten. Burning ground leaves this at 1.
var move_scale := 1.0
var active := false
## Tick the effect was created. It does not damage on that tick.
var born_tick := -1
var _damaged_on: Dictionary = {}


func covers(point: Vector2) -> bool:
	return active and point.distance_to(position) <= radius


## Damages each living soldier in the radius at most once. Expired effects deal nothing.
func apply(simulation: BattleSimulation) -> void:
	if not active or simulation.tick_count == born_tick:
		return
	if remaining <= 0.0:
		active = false
		return
	for unit in simulation.units:
		if not unit.alive:
			continue
		if unit.position.distance_to(position) > radius:
			continue
		if _damaged_on.get(unit.id, -1) == simulation.tick_count:
			continue
		_damaged_on[unit.id] = simulation.tick_count
		simulation.inflict_damage(unit, damage_per_tick)
	remaining -= BattleSimulation.TICK_SECONDS
	if remaining <= 0.0:
		active = false
		remaining = 0.0
