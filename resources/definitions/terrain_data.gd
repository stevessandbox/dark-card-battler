class_name TerrainData
extends GameDefinition
## What the ground is. Effects ask this; the battle simulation does not
## special-case a terrain by name.

enum Kind { DRY, SNOW }

@export var kind: Kind = Kind.DRY
## Multiplies how long a Poison Cloud lasts. Snow is shorter. Other effects ignore this.
@export var poison_duration_scale: float = 1.0
