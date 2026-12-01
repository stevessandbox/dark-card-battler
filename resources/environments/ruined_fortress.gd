extends RefCounted
## A tighter, taller courtyard. Towers sit just outside the corners and the
## walls leave a gate in the north side. The courtyard itself is the arena.


static func build() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"ruined_fortress"
	environment.display_name = "Ruined Fortress"
	environment.description = "A walled courtyard with a northern gate. Placeholder geometry."
	environment.terrain_id = &"dry"
	environment.arena_scale = Vector2(0.9, 1.1)
	environment.ground_padding = Vector2(0.12, 0.08)
	environment.composition_margin = Vector2(0.025, 0.025)
	environment.ground_color = Color(0.28, 0.27, 0.24, 1.0)
	environment.road_span = Vector2.ZERO
	environment.scenery = _scenery()
	return environment


static func _scenery() -> Array[SceneryPiece]:
	var pieces: Array[SceneryPiece] = [
		_tower(&"tower_north_west", Vector2(0.02, 0.02)),
		_tower(&"tower_north_east", Vector2(0.98, 0.02)),
		_tower(&"tower_south_west", Vector2(0.02, 0.98)),
		_tower(&"tower_south_east", Vector2(0.98, 0.98)),
		_wall(&"wall_north_left", Vector2(0.22, 0.02), Vector2(280.0, 18.0), &"north_gate"),
		_wall(&"wall_north_right", Vector2(0.78, 0.02), Vector2(280.0, 18.0), &"north_gate"),
		_wall(&"wall_south", Vector2(0.5, 0.98), Vector2(720.0, 18.0), &"south_wall"),
		_wall(&"wall_west", Vector2(0.02, 0.5), Vector2(18.0, 520.0), &"side_walls"),
		_wall(&"wall_east", Vector2(0.98, 0.5), Vector2(18.0, 520.0), &"side_walls"),
	]
	return pieces


static func _tower(piece_id: StringName, anchor: Vector2) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = SceneryPiece.Kind.RUIN
	piece.anchor = anchor
	piece.zone = &"towers"
	piece.footprint = Vector2(48.0, 48.0)
	piece.body_height = 110.0
	piece.tint = Color(0.45, 0.43, 0.38, 1.0)
	return piece


static func _wall(piece_id: StringName, anchor: Vector2, footprint: Vector2, zone: StringName) -> SceneryPiece:
	var piece := SceneryPiece.new()
	piece.piece_id = piece_id
	piece.kind = SceneryPiece.Kind.FENCE
	piece.anchor = anchor
	piece.zone = zone
	piece.footprint = footprint
	piece.body_height = 36.0
	piece.tint = Color(0.4, 0.38, 0.34, 1.0)
	return piece
