class_name ReinforcementWaveData
extends Resource
## One enemy reinforcement wave. Arrival uses battle simulation time, in seconds,
## not wall-clock time. An empty formation id means the Line.

enum EntrySide { ENEMY_EDGE }

## Seconds of elapsed simulation time after which this wave enters, once.
@export var arrival_time: float = 1.0
@export var formation_id: StringName = &""
## "flexible" or "disciplined". Empty uses the encounter's doctrine.
@export var doctrine: String = ""
## Where the wave steps onto the field. ENEMY_EDGE is the right-hand edge.
@export var entry_side: EntrySide = EntrySide.ENEMY_EDGE
## Extra shift from that edge, in pixels. X pulls the block left or right.
## Y moves it up or down from the arena's vertical centre.
@export var entry_offset: Vector2 = Vector2.ZERO
@export var stacks: Array[ReinforcementStack] = []
