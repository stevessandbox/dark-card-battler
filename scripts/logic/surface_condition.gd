class_name SurfaceCondition
extends RefCounted
## A local patch of ground. Not terrain, not weather, and not a combat effect.
##
## Gameplay can ask `covers` later. This milestone only resolves the patches.
## Presentation may draw `area`. It does not change movement or combat.

enum Kind { DRY, WET, PUDDLE, MUD, SNOW, SCORCHED }

var kind: Kind = Kind.DRY
var area: Rect2 = Rect2()
var intensity: float = 1.0


func covers(point: Vector2) -> bool:
	return area.has_point(point)


## Places each spec on the arena. A zero position variation keeps the authored
## centre. The same seed and encounter always place the same patches.
static func resolve(arena: Rect2, specs: Array[SurfaceConditionSpec], run_seed: int, encounter_id: StringName) -> Array[SurfaceCondition]:
	var resolved: Array[SurfaceCondition] = []
	for index in specs.size():
		var spec := specs[index]
		if spec == null:
			continue
		var centre := BattlefieldLayout.resolve_point(arena, spec.anchor)
		if spec.position_variation != Vector2.ZERO:
			var piece_id := StringName("surface_%s_%d" % [spec.kind, index])
			centre += Vector2(
				EnvironmentPresentation.unit_signed(run_seed, encounter_id, piece_id, &"position_x") * spec.position_variation.x,
				EnvironmentPresentation.unit_signed(run_seed, encounter_id, piece_id, &"position_y") * spec.position_variation.y
			)
		var condition := SurfaceCondition.new()
		condition.kind = spec.kind
		condition.intensity = spec.intensity
		condition.area = Rect2(centre - spec.area_size * 0.5, spec.area_size)
		resolved.append(condition)
	return resolved
