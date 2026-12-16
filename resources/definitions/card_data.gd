class_name CardData
extends GameDefinition
## One card both sides can store. The side decides which deck may contain it.
## Damage is the number this card deals. Combat does not add attack or defense.


## Which deck this card belongs to. A player card never enters the enemy deck.
@export var side: BattleUnit.Team = BattleUnit.Team.FRIENDLY
@export var cost: int = 1
## Hit points removed from each chosen enemy. Zero is not a damage card.
@export var damage: int = 0
## One enemy, or every living enemy. The rules apply the damage. A projectile is a picture of that result.
enum Pattern { SINGLE, ALL_ENEMIES }
@export var pattern: Pattern = Pattern.SINGLE
## Chance, from 0 to 1, that each damaged enemy is marked Poisoned. 0 never rolls.
@export_range(0.0, 1.0, 0.01) var poison_chance: float = 0.0
## Chance, from 0 to 1, that the damaged enemy misses its next side turn. 0 never rolls.
@export_range(0.0, 1.0, 0.01) var hamstring_chance: float = 0.0
## A single-target card with this set can only hit a unit whose role is not ranged.
@export var melee_only: bool = false
## Unit definition ids allowed to play this card. Empty means any living unit on that side.
@export var eligible_unit_ids: Array[StringName] = []
