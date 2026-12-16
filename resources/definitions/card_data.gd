class_name CardData
extends GameDefinition
## One card both sides can store. The side decides which deck may contain it.
## Damage is the number this card deals. Combat does not add attack or defense.


## Which deck this card belongs to. A player card never enters the enemy deck.
@export var side: BattleUnit.Team = BattleUnit.Team.FRIENDLY
@export var cost: int = 1
## Hit points removed from each chosen enemy. Zero is not a damage card.
@export var damage: int = 0
## One enemy, every living enemy, the actor, or up to two enemies. The rules apply the damage. A projectile is a picture of that result.
enum Pattern { SINGLE, ALL_ENEMIES, SELF, ALL_ALLIES, ALLY, PAIR }
@export var pattern: Pattern = Pattern.SINGLE
## Chance, from 0 to 1, that each damaged enemy is marked Poisoned. 0 never rolls.
@export_range(0.0, 1.0, 0.01) var poison_chance: float = 0.0
## Chance, from 0 to 1, that each damaged enemy gains one Bleeding stack. 0 never rolls.
## No printed card sets this. The extra hit of Flames of Solace uses the same roll as Poison.
@export_range(0.0, 1.0, 0.01) var bleed_chance: float = 0.0
## Chance, from 0 to 1, that the damaged enemy misses its next side turn. 0 never rolls.
@export_range(0.0, 1.0, 0.01) var hamstring_chance: float = 0.0
## A single-target card with this set can only hit a unit whose role is not ranged.
@export var melee_only: bool = false
## Unit definition ids allowed to play this card. Empty means any living unit on that side.
@export var eligible_unit_ids: Array[StringName] = []
## On a successful play, the actor gains one Bleeding stack. It does not tick during this play.
@export var bleed_self: bool = false
## On a successful play, the actor's next damaging card deals 50% more. A card with no damage does not spend it.
@export var next_damage_boost: bool = false
## On a successful hit, each living target's next damaging card has a 50% chance to miss.
@export var applies_daze: bool = false
## On a successful play, every living unit on this side takes 10% less damage from enemy attack cards for five of this side's turns.
@export var grants_defensive_posture: bool = false
## On a successful play, each living target is blinded for their next side turn. Damaging cards miss automatically that turn.
@export var applies_blind: bool = false
## On a successful play, the actor has a 50% chance to evade each incoming damaging card during the next player turn.
@export var grants_stir: bool = false
## On a successful play, every living Goblin deals 20% more card damage for two enemy turns. Playable only while every living Goblin is wounded.
@export var grants_bloody_hands: bool = false
## On a successful play, the chosen Goblin flees the first damaging card that targets him. The attacker may later turn on the Goblin who played this.
@export var grants_wicked_thoughts: bool = false
## On a successful play, the chosen living Solace unit may strike twice on each of its next two damaging attacks.
@export var grants_flames: bool = false
## A connecting hit deals 50% more than the printed damage. The bonus is not rolled.
@export var guaranteed_critical: bool = false
