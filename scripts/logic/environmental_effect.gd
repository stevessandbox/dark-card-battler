class_name EnvironmentalEffect
extends RefCounted
## A temporary patch of battlefield. Not a formation and not a soldier.

enum Type { BURNING_GROUND, POISON_CLOUD, SLIME, TOXIC_POOL }

var id := 0
var type: Type = Type.BURNING_GROUND
var position := Vector2.ZERO
var radius := 0.0
## Full toxic-pool radius. `radius` is the current size while it is still growing.
var full_radius := 0.0
## Seconds the toxic pool has been aging, in simulation time.
var age := 0.0
var remaining := 0.0
## Full lifetime after terrain scaling, so the view can show how much is left.
var duration := 0.0
var damage_per_tick := 0
## Seconds between damage pulses. Burning ground leaves this at one tick.
var damage_interval := 0.0
## Reserved for effects that slow or hasten. Burning ground leaves this at 1.
var move_scale := 1.0
## Team that dropped this patch. That team is not slowed, and is not hurt by its poison.
## -1 means the effect has no owner and still touches every team.
var owner_team := -1
## A poison cloud with this set leaves poison-immune soldiers unhurt.
var skips_poison_immune := false
var active := false
## False when another presentation draws this patch. The slow still applies.
var show_visual := true
## Tick the effect was created. It does not damage on that tick.
var born_tick := -1
var _damaged_on: Dictionary = {}
var _since_damage := 0.0


func covers(point: Vector2) -> bool:
	return active and point.distance_to(position) <= radius


## Damages each living soldier in the radius at most once. Expired effects deal nothing.
func apply(simulation: BattleSimulation) -> void:
	if not active or simulation.tick_count == born_tick:
		return
	if remaining <= 0.0:
		active = false
		return
	if type == Type.TOXIC_POOL:
		_advance_toxic_pool(simulation)
	elif type != Type.SLIME and _pulse_ready():
		_damage_inside(simulation)
	remaining -= BattleSimulation.TICK_SECONDS
	if type == Type.TOXIC_POOL and remaining <= 0.0000001:
		remaining = 0.0
	if remaining <= 0.0:
		active = false
		remaining = 0.0


func _pulse_ready() -> bool:
	if type != Type.POISON_CLOUD:
		return true
	_since_damage += BattleSimulation.TICK_SECONDS
	if _since_damage + 0.000001 < damage_interval:
		return false
	_since_damage = 0.0
	return true


func _advance_toxic_pool(simulation: BattleSimulation) -> void:
	age += BattleSimulation.TICK_SECONDS
	if full_radius > 0.0:
		radius = full_radius * ToxicPool.expansion_ratio(age)
	_since_damage += BattleSimulation.TICK_SECONDS
	if _since_damage + 0.000001 < damage_interval:
		return
	_since_damage = 0.0
	for unit in simulation.units:
		if not unit.alive or unit.poison_immune:
			continue
		if unit.position.distance_to(position) > radius:
			continue
		if _damaged_on.get(unit.id, -1) == simulation.tick_count:
			continue
		_damaged_on[unit.id] = simulation.tick_count
		simulation.inflict_damage(unit, damage_per_tick)


func _damage_inside(simulation: BattleSimulation) -> void:
	for unit in simulation.units:
		if not unit.alive:
			continue
		if owner_team >= 0 and unit.team == owner_team:
			continue
		if skips_poison_immune and unit.poison_immune:
			continue
		if unit.position.distance_to(position) > radius:
			continue
		if _damaged_on.get(unit.id, -1) == simulation.tick_count:
			continue
		_damaged_on[unit.id] = simulation.tick_count
		simulation.inflict_damage(unit, damage_per_tick)
