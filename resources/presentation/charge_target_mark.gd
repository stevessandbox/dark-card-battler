class_name ChargeTargetMark
extends Resource
## The symbol drawn over a unit a Warden has committed to charge.
##
## Swap the texture to change the symbol. The battle simulation does not read this.

@export var texture: Texture2D
## Drawn size, in pixels, centered above the target's health bar.
@export var size := Vector2(18.0, 18.0)
