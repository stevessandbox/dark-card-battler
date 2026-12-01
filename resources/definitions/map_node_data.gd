class_name MapNodeData
extends Resource
## One encounter on a region map: a Battle, a Camp or the region's Boss.
##
## Plain data. Which nodes the player may enter is decided by CampaignState, and
## what happens when one is entered is decided by GameManager.

enum Type { BATTLE, CAMP, BOSS }

@export var id: StringName = &""
@export var display_name: String = ""
@export var type: Type = Type.BATTLE
## Nodes the player may travel to once this one is finished.
@export var next_ids: Array[StringName] = []
## Legacy screen point kept on the encounter resource. The campaign map does not
## read it, and CampaignState never uses it. Geography lives in RegionGeography.
@export var map_position: Vector2 = Vector2.ZERO

@export_group("Vendor (Camp only)")
## A VendorData id from data/vendors/ sold at this camp.
@export var vendor_id: StringName = &"camp_basic"

@export_group("Enemies (Battle and Boss only)")
## An EnemyData id from data/enemies/.
@export var enemy_id: StringName = &"goblin"
@export var enemy_count: int = 3
## Multiplies the enemy definition's own stat_multiplier. Used to make a boss
## tougher without needing a new enemy definition.
@export var enemy_stat_multiplier: float = 1.0
## A FormationData id. Empty means the enemy army uses the Line.
@export var enemy_formation_id: StringName = &""
## "flexible" or "disciplined". Empty means Disciplined, so existing encounters
## keep each formation's own engagement rules.
@export var enemy_doctrine: String = ""
## Later enemy groups. Empty means this encounter has no reinforcement waves.
@export var reinforcement_waves: Array[ReinforcementWaveData] = []
## Finite counter-reinforcement pool. Empty means the enemy never counters.
## Separate from the opening army and from timed waves. Each stack is spent once.
@export var reserve_stacks: Array[ReinforcementStack] = []
## Simulation seconds between counter-reinforcements, and before the first one.
@export var counter_response_delay: float = 8.0
## Null means Elimination. Destroy is won by breaking the entity.
## Protect is won by keeping it alive for its survival duration.
@export var objective: BattleObjectiveData
## A TerrainData id. Empty keeps the battlefield unspecified.
## This is the simulation terrain. It does not choose the visible environment.
@export var terrain_id: StringName = &""
## A BattlefieldEnvironment id. Empty uses the plain-ground fallback.
## Presentation only: it does not change terrain, movement, or combat.
@export var environment_id: StringName = &""
## Weather this encounter may resolve. Empty stays Clear.
## Presentation data. It does not change combat or the battle RNG.
@export var weather_options: Array[WeatherOption] = []
