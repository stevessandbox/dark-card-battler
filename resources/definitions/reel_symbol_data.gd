class_name ReelSymbolData
extends GameDefinition
## One symbol that can land on a Reliquary reel.
##
## Logic identifies a symbol only by `id` and reads `unit_id` / `provisions` to
## build a reward. `icon` (inherited) and `placeholder_color` are for presentation.
## Leave `icon` empty until real art exists; the symbol view uses the color until then.

@export_group("Reward")
## Unit type granted when this symbol pays out. Empty when the symbol is not a recruit.
@export var unit_id: StringName = &""
## Provisions granted once for each reel showing this symbol. Not scaled by match size.
@export var provisions: int = 0

@export_group("Placeholder")
## Stand-in tint used while `icon` is empty. Ignored by gameplay logic.
@export var placeholder_color: Color = Color.WHITE
