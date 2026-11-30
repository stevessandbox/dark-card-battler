class_name FormationData
extends GameDefinition
## How a group of soldiers arranges itself.
##
## Geometry is used by FormationLayout. The combat fields steer FormationGroup
## movement. A Phalanx also reduces incoming damage; no other formation changes
## damage or defense. No art or unit affinity lives here.

enum Shape { LINE, PHALANX, WEDGE, COLUMN, LOOSE }
## How soldiers who are allowed to leave their slots pick enemies.
## FRONT: nearest enemy ahead of the soldier.
## LANE: nearest enemy ahead inside this soldier's lateral band.
## LOCAL: no forward chase; a nearby enemy pulls that soldier off their slot.
## FLEXIBLE: any enemy near the home slot. Prefer the one with fewer
## friendly attackers. The soldier keeps that target, then walks back.
enum EngageMode { FRONT, LANE, LOCAL, FLEXIBLE }

@export_group("Geometry")
@export var shape: Shape = Shape.LINE
## Soldiers across one rank before the next rank starts behind them.
## Ignored by the wedge, which grows a rank of 1, then 2, then 3, and so on.
@export var rank_width: int = 12
## Gap between neighbours in the same rank, in pixels.
@export var front_spacing: float = 48.0
## Gap between a rank and the rank behind it, in pixels.
@export var depth_spacing: float = 48.0

@export_group("Combat")
## Multiplier on the group's walking speed. 1 leaves speed alone.
@export var move_speed_scale: float = 1.0
## Fraction of walking speed used to return to a slot. 1 keeps up with the anchor.
@export var cohesion: float = 1.0
## How many ranks, from the front, may step out to fight.
@export var engage_ranks: int = 1
@export var engage: EngageMode = EngageMode.FRONT
## Half-width of the band a lane soldier searches for a target.
@export var lane_width: float = 0.0
## Distance at which a soldier who is holding still will turn and fight.
@export var threat_radius: float = 0.0
## How far from the home slot a FLEXIBLE soldier will step to reach a fight.
## 0 on every other engagement mode.
@export var engage_radius: float = 0.0
