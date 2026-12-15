class_name BattleSelection
extends RefCounted
## Which friendly soldiers the player has clicked.
##
## Ids only. A formation click copies the members that are living at that
## moment, so a later recruit is not pulled in and a soldier who leaves the
## formation stays selected until he himself is dropped.
## Nothing here writes orders, doctrine, or combat state.


var _ids: Array[int] = []


func ids() -> Array[int]:
	return _ids.duplicate()


func has_id(unit_id: int) -> bool:
	return _ids.has(unit_id)


func is_empty() -> bool:
	return _ids.is_empty()


func clear() -> void:
	_ids.clear()


## Replaces the selection with these ids. Duplicates and negative ids are dropped.
func replace_with(unit_ids: Array) -> void:
	var next: Array[int] = []
	var seen := {}
	for entry in unit_ids:
		var unit_id := int(entry)
		if unit_id < 0 or seen.has(unit_id):
			continue
		seen[unit_id] = true
		next.append(unit_id)
	_ids = next


## Shift-click. Adds the soldier, or removes him when he is already selected.
func toggle_one(unit_id: int) -> void:
	if unit_id < 0:
		return
	var index := _ids.find(unit_id)
	if index >= 0:
		_ids.remove_at(index)
	else:
		_ids.append(unit_id)


## Ctrl+Shift-click. Removes every listed soldier when they are all selected.
## Otherwise adds the ones that are missing. Soldiers outside the list stay.
func toggle_many(unit_ids: Array) -> void:
	var unique: Array[int] = []
	var seen := {}
	for entry in unit_ids:
		var unit_id := int(entry)
		if unit_id < 0 or seen.has(unit_id):
			continue
		seen[unit_id] = true
		unique.append(unit_id)
	if unique.is_empty():
		return
	var covering := true
	for unit_id in unique:
		if not _ids.has(unit_id):
			covering = false
			break
	if covering:
		for unit_id in unique:
			var index := _ids.find(unit_id)
			if index >= 0:
				_ids.remove_at(index)
		return
	for unit_id in unique:
		if not _ids.has(unit_id):
			_ids.append(unit_id)


## Drops ids that are missing, dead, or no longer friendly.
func retain_valid(units: Array) -> void:
	var alive := {}
	for entry in units:
		var unit := entry as BattleUnit
		if unit != null and unit.alive and unit.team == BattleUnit.Team.FRIENDLY:
			alive[unit.id] = true
	var next: Array[int] = []
	for unit_id in _ids:
		if alive.has(unit_id):
			next.append(unit_id)
	_ids = next


## The soldier drawn in front wins. Y-sort paints the larger ground Y on top.
## An equal Y keeps the later id, which was added later in the unit list.
static func beats(ground_y: float, unit_id: int, other_y: float, other_id: int) -> bool:
	if ground_y > other_y + 0.001:
		return true
	if other_y > ground_y + 0.001:
		return false
	return unit_id > other_id
