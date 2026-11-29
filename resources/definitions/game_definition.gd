class_name GameDefinition
extends Resource
## Base class for every data-driven definition (units, abilities, items, enemies).
##
## Definitions are immutable content. Runtime state (current health, cooldowns,
## ...) must live in logic classes, never on these resources.

## Unique id within its category. Used for lookups and cross-references.
@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## Optional; leave empty to use placeholder visuals.
@export var icon: Texture2D
