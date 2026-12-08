class_name BattlefieldTerrain
extends RefCounted
## Battlefield-wide terrain for this prototype. terrain_at() is the query
## effects use, so a later region map can replace the body without new callers.

var data: TerrainData


func terrain_at(_position: Vector2) -> TerrainData.Kind:
	if data == null:
		return TerrainData.Kind.DRY
	return data.kind


## How long an effect should last on this ground, relative to its base duration.
## Only Poison Cloud reads the terrain. Burning ground and the toxic pool are unchanged.
func duration_scale(effect_type: EnvironmentalEffect.Type) -> float:
	if data == null or effect_type != EnvironmentalEffect.Type.POISON_CLOUD:
		return 1.0
	return maxf(0.0, data.poison_duration_scale)
