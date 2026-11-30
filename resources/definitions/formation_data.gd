class_name FormationData
extends GameDefinition
## How a group of soldiers arranges itself.
##
## Geometry is used by FormationLayout. The movement fields are stored for later
## combat milestones and are not read yet. No stats, art, or unit affinity live here.

enum Shape { LINE, PHALANX, WEDGE, COLUMN, LOOSE }

@export_group("Geometry")
@export var shape: Shape = Shape.LINE
## Soldiers across one rank before the next rank starts behind them.
## Ignored by the wedge, which grows a rank of 1, then 2, then 3, and so on.
@export var rank_width: int = 12
## Gap between neighbours in the same rank, in pixels.
@export var front_spacing: float = 48.0
## Gap between a rank and the rank behind it, in pixels.
@export var depth_spacing: float = 48.0

@export_group("Combat (unused)")
## Multiplier on walking speed once formations start moving. 1 leaves speed alone.
@export var move_speed_scale: float = 1.0
## How strongly a soldier is drawn back toward his slot. Unused until combat.
@export var cohesion: float = 1.0
## How many ranks, from the front, may step out to fight. Unused until combat.
@export var engage_ranks: int = 1
## Half-width of the band a front soldier searches for a target. Unused until combat.
@export var lane_width: float = 0.0
## Distance at which a soldier who is holding still will turn to fight. Unused until combat.
@export var threat_radius: float = 0.0
