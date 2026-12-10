class_name Knockback
## How far a knockback actually travels, before the battlefield stops it.
##
## The ability supplies the base distance. Size and armour scale it. Medium and
## unarmoured leave the base unchanged, which is the response every current
## unit already has. The slide that honours other soldiers and the field edge
## is separate and does not know these classes.


## Share of the base distance each size keeps. Medium is the historical body.
const SIZE_SCALE: Array[float] = [1.25, 1.0, 0.75, 0.5, 0.25]
## Armour keeps more ground than an unarmoured body of the same size.
const ARMOUR_SCALE: Array[float] = [1.0, 0.75]


static func distance(base: float, unit: BattleUnit) -> float:
	if base <= 0.0 or unit == null:
		return 0.0
	return base * SIZE_SCALE[unit.size_class] * ARMOUR_SCALE[unit.armour_class]
