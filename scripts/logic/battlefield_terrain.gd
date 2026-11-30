class_name BattlefieldTerrain
extends RefCounted
## Battlefield-wide terrain for this prototype. terrain_at() is the query
## effects use, so a later region map can replace the body without new callers.

var data: TerrainData


func terrain_at(_position: Vector2) -> TerrainData.Kind:
	if data == null:
		return TerrainData.Kind.DRY
	return data.kind
