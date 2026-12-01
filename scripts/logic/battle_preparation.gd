class_name BattlePreparation
extends RefCounted
## Which owned types will enter the next fight, and where.
##
## One entry per unit type: its formation and the centre of that formation.
## An empty formation id means the default block. This is not part of ArmyState.
## Adding a type here is always explicit. reconcile() only removes types that
## no longer have any soldiers.

var encounter_id: StringName = &""
var _entries: Array[Entry] = []


class Entry:
	extends RefCounted
	var unit_id: StringName = &""
	var formation_id: StringName = &""
	var center: Vector2 = Vector2.ZERO


func _init(node_id: StringName = &"") -> void:
	encounter_id = node_id


func entries() -> Array[Entry]:
	var copy: Array[Entry] = []
	for entry in _entries:
		copy.append(entry)
	return copy


func unit_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry in _entries:
		ids.append(entry.unit_id)
	return ids


func has(unit_id: StringName) -> bool:
	return _find(unit_id) != null


func get_entry(unit_id: StringName) -> Entry:
	return _find(unit_id)


## Adds the type, or replaces its centre and formation when it is already listed.
func place(unit_id: StringName, center: Vector2, formation_id: StringName = &"") -> void:
	if unit_id == &"":
		return
	var existing := _find(unit_id)
	if existing == null:
		var entry := Entry.new()
		entry.unit_id = unit_id
		entry.center = center
		entry.formation_id = formation_id
		_entries.append(entry)
		return
	existing.center = center
	existing.formation_id = formation_id


func set_center(unit_id: StringName, center: Vector2) -> bool:
	var entry := _find(unit_id)
	if entry == null:
		return false
	entry.center = center
	return true


func set_formation(unit_id: StringName, formation_id: StringName) -> bool:
	var entry := _find(unit_id)
	if entry == null:
		return false
	entry.formation_id = formation_id
	return true


func remove(unit_id: StringName) -> bool:
	for index in _entries.size():
		if _entries[index].unit_id == unit_id:
			_entries.remove_at(index)
			return true
	return false


func clear_entries() -> void:
	_entries.clear()


## Drops types the army no longer owns. Every remaining centre and formation stays.
func reconcile(army: ArmyState) -> void:
	if army == null:
		_entries.clear()
		return
	var kept: Array[Entry] = []
	for entry in _entries:
		if army.get_owned(entry.unit_id) > 0:
			kept.append(entry)
	_entries = kept


func duplicate_plan() -> BattlePreparation:
	var copy := BattlePreparation.new(encounter_id)
	for entry in _entries:
		copy.place(entry.unit_id, entry.center, entry.formation_id)
	return copy


func _find(unit_id: StringName) -> Entry:
	for entry in _entries:
		if entry.unit_id == unit_id:
			return entry
	return null
