class_name TerrainData
extends GameDefinition
## What the ground is. Effects ask this; the battle simulation does not
## special-case a terrain by name.

enum Kind { DRY, SNOW }

@export var kind: Kind = Kind.DRY
