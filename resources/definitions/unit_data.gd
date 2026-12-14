class_name UnitData
extends GameDefinition
## Static definition of a player-side unit.
##
## Stats are plain numbers. How they combine in combat is decided by the logic
## layer (see BattleSimulation.calculate_damage).

@export_group("Base Stats")
@export var max_health: int = 100
@export var attack: int = 10
@export var defense: int = 0

@export_group("Movement and Attack Timing")
## How fast the unit walks, in pixels per second. Walking only; it never
## affects how often the unit attacks.
@export var move_speed: float = 60.0
## How close the unit must get before it can attack, measured in pixels between
## body edges. 0 means it must be touching its target.
@export var attack_range: float = 8.0
## How often the unit attacks, as a multiplier on its ability's cooldown:
## effective cooldown = ability cooldown / attack_speed. 2.0 attacks twice as
## often as 1.0. Attack frequency only; it never affects walking.
@export var attack_speed: float = 1.0
## Edge distance a unit tries to keep from a hostile. 0 means it closes to
## attack range. A positive value is never used past the distance it can attack.
@export var preferred_distance: float = 0.0
## Logical body radius in pixels. Spacing, reach and battlefield edges use it.
## It is not a sprite size. 14 is the size every current unit already fights at.
@export var body_radius: float = 14.0
## How much plate this body wears. Armoured soldiers give up less ground.
## Unarmoured is the default, so a unit that has not been classified still
## takes a knockback at full strength.
enum ArmourClass { UNARMOURED, ARMOURED }
@export var armour_class: ArmourClass = ArmourClass.UNARMOURED
## How large a body is for displacement. Medium is the default, and it takes
## a knockback at full strength. This is not body_radius and not a classification tag.
enum SizeClass { SMALL, MEDIUM, LARGE, HUGE, COLOSSAL }
@export var size_class: SizeClass = SizeClass.MEDIUM
## Chance, from 0 to 1, that this soldier avoids a direct hit. Area effects
## ignore it. 0 never rolls, so a unit without evasion fights as before.
@export_range(0.0, 1.0, 0.01) var evasion: float = 0.0
## Chance, from 0 to 1, that this soldier dodges a direct hit that would
## otherwise land. 0 never dodges. Area damage does not roll it. A dodge is
## not a miss: the attack passed its hit check, and this soldier avoided it.
@export_range(0.0, 1.0, 0.01) var dodge_chance: float = 0.0
## Share of actual damage dealt that becomes healing for nearby wounded allies.
## 0.2 is 20 percent. 0 does not heal. The Justiciar himself is not a recipient.
@export_range(0.0, 1.0, 0.01) var heal_share: float = 0.0
## Centre-to-centre distance, in logical pixels, for that shared healing.
@export var heal_radius: float = 0.0
## How many wounded allies can receive one attack's healing. 0 does not heal.
@export var heal_targets: int = 0
## Health fraction that starts Last Testament. 0.3 is below 30 percent. 0 never starts it.
@export_range(0.0, 1.0, 0.01) var testament_ratio: float = 0.0
## Seconds the barrier lasts. When it expires with hit points left, he is fully healed.
@export var testament_seconds: float = 0.0
## Hit points of that barrier. Incoming damage spends these and does not reach his health.
## Breaking the barrier kills him. 0 means Last Testament does not raise a barrier.
@export var testament_barrier: int = 0
## Seconds before Last Testament can begin again. The count starts when the barrier appears.
@export var testament_cooldown: float = 0.0
## Attack-speed fraction granted to nearby allies. 0.05 is 5 percent. 0 is no aura.
## Several auras keep the highest fraction. They do not add.
@export var frenzy_bonus: float = 0.0
## Centre-to-centre reach of that aura. The caster is not a recipient.
@export var frenzy_radius: float = 0.0
## This soldier cannot be poisoned. It is not inherited by the family.
@export var poison_immune: bool = false
## This soldier cannot be charmed. It is not inherited by the family.
## A boss encounter can also set the runtime flag without changing this definition.
@export var charm_immune: bool = false
## Chance, from 0 to 1, that a successful melee hit Charms the target.
## 0 never rolls. This is not part of the shared Strike ability.
@export_range(0.0, 1.0, 0.01) var charm_chance: float = 0.0
## How long that Charm lasts, in seconds. Unused when the chance is 0.
@export var charm_duration: float = 10.0

@export_group("References")
## Ids of AbilityData entries this unit starts with. The first is the basic attack.
@export var ability_ids: Array[StringName] = []
## Signature ability, such as Blood Rain. Empty for a soldier whose only action is the basic attack.
@export var signature_ability: AbilityData
## Blood Ritual, when this soldier has one. Kept beside the signature so the
## runtime can read it without the GameData autoload. Empty for every other unit.
@export var ritual_ability: AbilityData
## Sand Throw, when this soldier has one. Empty for every other unit.
## Combat still decides when the swing happens. Blind's strength and the name
## shown on the status are read from this ability, so another soldier can blind
## with a different ability and a different strength.
@export var sand_throw: AbilityData
## UnitFamily id. Empty hides the type from the army screen. A family is a
## navigation group, not an evolution chain and not a combat role.
@export var family_id: StringName = &""
## What the unit does in battle, such as "infantry" or "ranged". Descriptive
## only. UnitCatalog, evolution, and deployment do not read it.
@export var combat_role: StringName = &""
## UnitClassification ids. Empty means unclassified. Several are allowed.
## Descriptive, except that a Colossal attacker makes its damage a significant hit.
## Evolution, preparation, and the army catalog do not read them.
@export var classification_ids: Array[StringName] = []
## Order inside the family browser. Lower comes first.
@export var roster_order: int = 0
## Placeholder tint used until real art exists.
@export var placeholder_color: Color = Color.WHITE


## Problems with classification_ids. An empty list is valid. `content` is anything
## with get_classification(id), normally the GameData autoload.
func classification_errors(content: Object) -> Array[String]:
	var errors: Array[String] = []
	var seen := {}
	for classification_id in classification_ids:
		if classification_id == &"":
			errors.append("a classification id is empty")
			continue
		if seen.has(classification_id):
			errors.append("duplicate classification '%s'" % classification_id)
			continue
		seen[classification_id] = true
		if content == null or content.get_classification(classification_id) == null:
			errors.append("unknown classification '%s'" % classification_id)
	return errors


## Problems with body_radius. A missing value stays at the historical 14.
func body_errors() -> Array[String]:
	var errors: Array[String] = []
	if not is_finite(body_radius) or body_radius <= 0.0:
		errors.append("body radius must be greater than 0")
	return errors
