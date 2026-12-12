class_name ProjectileProfile
extends Resource
## How one kind of shot flies and what it does on arrival.
##
## Combat reads this. Drawing reads the same numbers and does not decide
## whether the shot hit. Direct shots are the archer's straight flight.
## Arcing shots are thrown sludge, rocks and siege shots. Only sludge is
## configured today.

enum Trajectory { DIRECT, ARC }
enum Impact { UNIT, GROUND }

@export var trajectory: Trajectory = Trajectory.DIRECT
## Logical pixels per second. Used when travel_duration is 0.
@export var speed: float = 420.0
## Seconds from launch to the destination. Zero means speed decides.
@export var travel_duration: float = 0.0
## Extra height, in logical pixels, above the line from the hand to the ground.
## The peak is this value plus half the launch height. It never moves the ground point.
@export var arc_height: float = 0.0
## Visual height at the moment of release. The ground point stays under it.
@export var launch_height: float = 0.0
## Logical pixels in front of the soldier where the ground track starts.
@export var launch_forward: float = 0.0
## Radians per second added to the flight angle. Presentation only.
@export var spin_speed: float = 0.0
## Drawn size relative to the placeholder blob. The collision head also uses this.
@export var visual_scale: float = 1.0
## Sprite size when the art should be larger than visual_scale. Zero draws at
## visual_scale. A larger value grows the sprite around the tip and does not
## move the collision head.
@export var drawn_scale: float = 0.0
@export var impact: Impact = Impact.UNIT
## Provisional direct damage applied once, to enemies standing in the impact.
## Zero leaves the arrival as a ground effect with no hit points.
@export var impact_damage: int = 0
@export var impact_radius: float = 0.0
@export var impact_lifetime: float = 0.0
## Other enemies this close to a unit impact, in logical pixels, also take a hit.
## Measured centre to centre from the landed point. Zero means no splash.
@export var splash_radius: float = 0.0
## Share of that enemy's own hit. Defence and Phalanx are included, then this
## scale. Zero means no splash.
@export var splash_scale: float = 0.0
## Base slide for the aimed soldier, before size and armour. Zero does not shove.
## Medium and unarmoured travel this far. The aimed soldier is not shoved again
## by the splash distance.
@export var knockback: float = 0.0
## Largest body this knockback still moves. Larger sizes stay put.
## Colossal keeps the shared scale, which already moves every size.
@export var knockback_limit: UnitData.SizeClass = UnitData.SizeClass.COLOSSAL
## Base slide for every other enemy in the splash. Zero does not shove them.
@export var splash_knockback: float = 0.0
## Fixed backward slide of the firer at release. Not scaled by size or armour.
## Zero leaves the firer planted.
@export var recoil: float = 0.0
## How long that slide takes. Knockback keeps the shared shove duration.
## Zero uses that shared duration. The opening is quick, then the body settles.
@export var recoil_seconds: float = 0.5
## 1-based attack frame that releases the shot. Zero releases immediately.
@export var release_frame: int = 0
@export var release_fps: float = 11.0
## Optional flying sprite. Empty keeps the placeholder mark. The angle is the
## painted shaft, measured from the texture's right. Tail and entry are pixels
## from the sprite centre. Another weapon can point these at its own art.
@export_file("*.png") var sprite_path: String = ""
@export var sprite_art_angle: float = 0.0
@export var sprite_tail: Vector2 = Vector2.ZERO
@export var sprite_entry: Vector2 = Vector2.ZERO
## Nock on the release frame, in pixels from the cell centre. Zero uses the body point.
@export var sprite_muzzle: Vector2 = Vector2.ZERO
## The tip stops on the first enemy body it meets. Friends are left alone.
## A shot that meets nobody keeps its aim-point impact.
@export var body_collision: bool = false
## A lodged arrow keeps the side of the ground line its shaft arrives on.
## Off keeps the upper side, which is the Ballista bolt.
@export var directional_clip: bool = false
## Fractions of the target's body, from the feet toward the top of the frame.
## Both 0 aims at the ground. A band aims each launch once, between those heights.
@export var impact_band_low: float = 0.0
@export var impact_band_high: float = 0.0
## Empty for an ordinary shot. A special bolt names itself, such as "fire".
@export var ammo_id: StringName = &""
## None, Burning, or Poisoning. A hit rolls status_chance and, on a success, adds one stack.
## 0 is none. Direct damage does not wait on this roll.
@export_enum("None", "Burning", "Poisoning") var status_kind: int = 0
@export_range(0.0, 1.0, 0.01) var status_chance: float = 0.0
@export var status_damage: int = 0
@export var status_duration: float = 0.0
@export var status_interval: float = 1.0
## Fraction of movement removed while this Poisoning stack lasts. Burning leaves this at 0.
@export var status_slow: float = 0.0
## Sheet for a later animated bolt. The flight view still draws sprite_path.
## Columns and rows are the grid of that sheet. Zero means there is no sheet.
@export_file("*.png") var sprite_sheet: String = ""
@export var sprite_sheet_columns: int = 0
@export var sprite_sheet_rows: int = 0
## Airborne loop, inclusive of the first cell. A count of 0 plays the whole sheet.
@export var sheet_loop_start: int = 0
@export var sheet_loop_count: int = 0
## Played once when a ground shot misses, then the last cell is held.
## A negative start keeps the old behaviour: freeze whatever frame was in the air.
@export var sheet_settle_start: int = -1
@export var sheet_settle_count: int = 0
## Looped after the settle, still pinned to the impact. Zero holds the last settle cell.
@export var sheet_rest_start: int = -1
@export var sheet_rest_count: int = 0
## Radius of a poison pool left at the landing point. Zero leaves no pool.
@export var poison_radius: float = 0.0
