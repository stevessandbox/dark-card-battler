class_name UnitCatalog
extends RefCounted
## Read-only view of which unit types the army screen may show.
##
## It does not store ownership, doctrine, or evolution. Those stay on ArmyState
## and UnitEvolution. A type is visible when it is recruitable or the army has
## already tracked it. A family with no visible members stays hidden.


static func sorted_families(content: Object) -> Array[UnitFamily]:
	var families: Array[UnitFamily] = []
	if content == null:
		return families
	for definition in content.get_all(&"families"):
		var family := definition as UnitFamily
		if family != null:
			families.append(family)
	families.sort_custom(func(a: UnitFamily, b: UnitFamily) -> bool:
		if a.sort_order == b.sort_order:
			return String(a.id) < String(b.id)
		return a.sort_order < b.sort_order
	)
	return families


static func is_visible(army: ArmyState, unit: UnitData) -> bool:
	if army == null or unit == null or unit.id == &"" or unit.family_id == &"":
		return false
	return army.is_available(unit.id) or army.is_tracked(unit.id)


static func visible_units(content: Object, army: ArmyState) -> Array[UnitData]:
	var units: Array[UnitData] = []
	if content == null or army == null:
		return units
	for definition in content.get_all(&"units"):
		var unit := definition as UnitData
		if is_visible(army, unit):
			units.append(unit)
	var family_order := {}
	for family in sorted_families(content):
		family_order[family.id] = family.sort_order
	units.sort_custom(func(a: UnitData, b: UnitData) -> bool:
		var family_a: int = int(family_order.get(a.family_id, 100000))
		var family_b: int = int(family_order.get(b.family_id, 100000))
		if family_a != family_b:
			return family_a < family_b
		if a.roster_order != b.roster_order:
			return a.roster_order < b.roster_order
		return String(a.id) < String(b.id)
	)
	return units


static func units_in(content: Object, army: ArmyState, family_id: StringName) -> Array[UnitData]:
	var units: Array[UnitData] = []
	for unit in visible_units(content, army):
		if unit.family_id == family_id:
			units.append(unit)
	return units


static func visible_families(content: Object, army: ArmyState) -> Array[UnitFamily]:
	var shown: Array[UnitFamily] = []
	for family in sorted_families(content):
		if not units_in(content, army, family.id).is_empty():
			shown.append(family)
	return shown


static func population(content: Object, army: ArmyState, family_id: StringName) -> int:
	var total := 0
	for unit in units_in(content, army, family_id):
		total += army.get_owned(unit.id)
	return total
