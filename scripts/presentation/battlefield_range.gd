class_name BattlefieldRange
extends Node2D
## Strike boundary for one selected soldier. Development scenes only.
##
## The ring radius is the body plus BattleSimulation.attack_reach. A point on
## the ring is where a target with no body of its own would be touched.
## Preferred distance is not read. The arc is projected with the ground.


const LINE_COLOR := Color(0.95, 0.84, 0.45, 0.7)
const LINE_WIDTH := 1.5
const SEGMENTS := 48

## The battle view. Untyped so this node does not depend on the battle scene type.
var view


func _init() -> void:
	visible = false


func _draw() -> void:
	if view == null:
		return
	var unit: BattleUnit = view.development_selected_unit()
	var simulation: BattleSimulation = view.get_simulation()
	if unit == null or simulation == null:
		return
	var radius := ring_radius(unit, simulation.attack_reach(unit))
	var ground: BattlefieldProjection = view.projection
	ground.draw_arc(self, unit.position, radius, 0.0, TAU, SEGMENTS, LINE_COLOR, LINE_WIDTH)


## Body plus the reach passed in. The caller supplies attack_reach, not preferred distance.
static func ring_radius(unit: BattleUnit, reach: float) -> float:
	if unit == null:
		return 0.0
	return unit.radius + reach


## Outline of that circle after the ground projection.
static func ring_points(center: Vector2, radius: float, ground: BattlefieldProjection, segments: int = SEGMENTS) -> PackedVector2Array:
	if ground == null or radius <= 0.0:
		return PackedVector2Array()
	return ground.project_circle(center, radius, 0.0, segments)


## Id of the living body under a logical point, or -1. The nearest centre wins a tie.
static func pick(units: Array, point: Vector2) -> int:
	var chosen := -1
	var closest := INF
	for entry in units:
		var body := entry as BattleUnit
		if body == null or not body.alive:
			continue
		var distance := body.position.distance_to(point)
		if distance <= body.radius and distance < closest:
			closest = distance
			chosen = body.id
	return chosen
