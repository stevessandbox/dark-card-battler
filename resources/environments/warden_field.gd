extends RefCounted
## Development ground for the Warden field.
##
## A muted plane, a narrow track, and trees kept off the fighting ground so the
## sprite stays easy to read. Nothing here changes combat.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"warden_field"
	environment.display_name = "Warden Field"
	environment.description = "Open ground for inspecting the Warden. A track marks the ground, and the trees stay off the fight."
	environment.terrain_id = &"dry"
	environment.arena_scale = Vector2.ONE
	environment.ground_padding = Vector2(0.18, 0.16)
	environment.composition_margin = Vector2(0.02, 0.03)
	environment.ground_color = Color(0.24, 0.32, 0.22, 1.0)
	environment.background_color = Color(0.1, 0.12, 0.1, 1.0)
	environment.road_anchor = Vector2(0.5, 0.5)
	environment.road_span = Vector2(1.0, 0.03)
	environment.road_color = Color(0.34, 0.3, 0.2, 1.0)
	environment.scenery = _scenery()
	environment.surface_specs = _patches()
	return environment


static func _scenery() -> Array[SceneryPiece]:
	var pieces: Array[SceneryPiece] = [
		_tree(&"tree_north", Vector2(0.18, -0.06), Vector2(0.32, 0.0), 3),
		_tree(&"tree_south", Vector2(0.22, 1.06), Vector2(0.28, 0.0), 3),
	]
	return pieces


static func _tree(piece_id: StringName, anchor: Vector2, spacing: Vector2, repeat_count: int) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = SceneryPiece.Kind.TREE
	piece.anchor = anchor
	piece.zone = &"fringe"
	piece.spacing = spacing
	piece.repeat_count = repeat_count
	piece.footprint = Vector2(34.0, 22.0)
	piece.body_height = 78.0
	piece.tint = Color(0.2, 0.34, 0.18, 1.0)
	return piece


static func _patches() -> Array[SurfaceConditionSpec]:
	var patches: Array[SurfaceConditionSpec] = [
		_patch(Vector2(0.22, 0.18), Vector2(90.0, 36.0)),
		_patch(Vector2(0.78, 0.84), Vector2(110.0, 40.0)),
	]
	return patches


static func _patch(anchor: Vector2, area_size: Vector2) -> SurfaceConditionSpec:
	var patch := SurfaceConditionSpec.new()
	patch.kind = SurfaceCondition.Kind.MUD
	patch.anchor = anchor
	patch.area_size = area_size
	patch.intensity = 0.35
	return patch
