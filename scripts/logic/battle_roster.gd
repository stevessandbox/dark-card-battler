class_name BattleRoster
extends RefCounted
## The types chosen for one encounter. Pure logic: no nodes, no army mutation.
##
## Selection is not deployment. A selected type may stay in reserve and take no
## battlefield space. At most MAX_TYPES types can be selected, including those
## still in reserve. Once the encounter is locked, the selection cannot change.
## A type may enter the fight only once: lock_in() records types already placed,
## and commit_entry() records a later reinforcement.

const MAX_TYPES := 8

var _selected: Array[StringName] = []
var _entered: Array[StringName] = []
var _locked := false


func is_locked() -> bool:
	return _locked


func is_selected(unit_id: StringName) -> bool:
	return _selected.has(unit_id)


func has_entered(unit_id: StringName) -> bool:
	return _entered.has(unit_id)


func count() -> int:
	return _selected.size()


func selected_ids() -> Array[StringName]:
	return _selected.duplicate()


func can_select(unit_id: StringName) -> bool:
	return not _locked and unit_id != &"" and not is_selected(unit_id) and count() < MAX_TYPES


## Adds a type to the encounter roster. Does not deploy it.
func select(unit_id: StringName) -> bool:
	if not can_select(unit_id):
		return false
	_selected.append(unit_id)
	return true


## Drops a type from the roster. Refuses once the encounter is locked. Does not
## know about formations; the caller removes a placed formation first if needed.
func deselect(unit_id: StringName) -> bool:
	if _locked or not is_selected(unit_id):
		return false
	_selected.erase(unit_id)
	return true


## Freezes the roster and records types that already entered from preparation.
## Ids that are not selected are ignored.
func lock_in(entering: Array[StringName]) -> void:
	_locked = true
	for unit_id in entering:
		if is_selected(unit_id) and not has_entered(unit_id):
			_entered.append(unit_id)


## Adds a type that was not reserved before the fight, so the existing
## call-in path can bring it in. Refuses a type that already entered.
func include_for_reinforcement(unit_id: StringName) -> bool:
	if not _locked or unit_id == &"" or has_entered(unit_id):
		return false
	if not is_selected(unit_id):
		if count() >= MAX_TYPES:
			return false
		_selected.append(unit_id)
	return can_enter(unit_id)


## True when a locked, selected type has not entered yet.
func can_enter(unit_id: StringName) -> bool:
	return _locked and is_selected(unit_id) and not has_entered(unit_id)


func commit_entry(unit_id: StringName) -> bool:
	if not can_enter(unit_id):
		return false
	_entered.append(unit_id)
	return true


func reset() -> void:
	_selected.clear()
	_entered.clear()
	_locked = false
