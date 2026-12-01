class_name ArmyState
extends RefCounted
## The player's army: how many soldiers of each unit type they own, and the
## doctrine chosen for each type. Pure logic: no nodes, no UI.
##
## There is exactly ONE population number per unit type. Who enters a fight,
## and where they stand, lives on BattlePreparation, not here.
## The population cap limits how many a player can own.
##
## Nothing here touches disk. to_dict() / from_dict() give a plain, JSON-friendly
## form so a later save system can store it.

const MAX_POPULATION := 40
## Unit types the player can recruit. Evolved types are not added here: vendors
## and the reliquary keep offering only this list. An evolved type is tracked
## once evolution adopts it.
const AVAILABLE_UNIT_IDS := [&"footman", &"goblin_grunt"]

## unit id -> total owned.
var _owned: Dictionary = {}
## unit id -> EngagementDoctrine.Kind. Absent means Flexible.
var _doctrines: Dictionary = {}
## unit id -> plain dictionary for a future progression system (equipment,
## experience). Evolution copies it and does not interpret it. Empty today.
var _progression: Dictionary = {}


func _init() -> void:
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		_owned[unit_id] = 0


func is_available(unit_id: StringName) -> bool:
	return AVAILABLE_UNIT_IDS.has(unit_id)


## True once this army has a population entry for the type, including evolved types.
func is_tracked(unit_id: StringName) -> bool:
	return _owned.has(unit_id)


func _can_store(unit_id: StringName) -> bool:
	return is_available(unit_id) or is_tracked(unit_id)


## Starts a population at zero. Recruitable types are already tracked.
## Unknown ids are allowed so an evolution destination can be owned before it
## is recruitable. Owning none does not deploy it.
func adopt(unit_id: StringName) -> void:
	if unit_id == &"" or _owned.has(unit_id):
		return
	_owned[unit_id] = 0


## Recruitable types first, then any evolved type, in a stable order.
func known_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		ids.append(unit_id)
	var extra: Array[String] = []
	for key in _owned.keys():
		if not AVAILABLE_UNIT_IDS.has(key):
			extra.append(String(key))
	extra.sort()
	for text in extra:
		ids.append(StringName(text))
	return ids


## Total soldiers owned of this type (deployed or not).
func get_owned(unit_id: StringName) -> int:
	return int(_owned.get(unit_id, 0))


## Sets the owned population, clamped to 0..MAX_POPULATION, and returns the value
## actually stored. Unknown unit types are ignored (returns 0).
func set_owned(unit_id: StringName, count: int) -> int:
	if not _can_store(unit_id):
		return 0
	var clamped := clampi(count, 0, MAX_POPULATION)
	_owned[unit_id] = clamped
	return clamped


## How many more soldiers of this type can be owned before hitting the cap.
func room_for(unit_id: StringName) -> int:
	if not _can_store(unit_id):
		return 0
	return MAX_POPULATION - get_owned(unit_id)


func change_owned(unit_id: StringName, delta: int) -> int:
	return set_owned(unit_id, get_owned(unit_id) + delta)


## Flexible unless this type was explicitly set to Disciplined.
## Unknown types report Flexible and are not stored.
func get_doctrine(unit_id: StringName) -> int:
	return int(_doctrines.get(unit_id, EngagementDoctrine.Kind.FLEXIBLE))


func has_doctrine(unit_id: StringName) -> bool:
	return _doctrines.has(unit_id)


## Remembers the doctrine for this type.
## Does not change ownership or quantities.
func set_doctrine(unit_id: StringName, doctrine: int) -> bool:
	if not _can_store(unit_id):
		return false
	_doctrines[unit_id] = EngagementDoctrine.Kind.DISCIPLINED if doctrine == EngagementDoctrine.Kind.DISCIPLINED else EngagementDoctrine.Kind.FLEXIBLE
	return true


## A copy of whatever a future system stored for this type. Empty when nothing has.
func get_progression(unit_id: StringName) -> Dictionary:
	var stored: Variant = _progression.get(unit_id, {})
	if stored is Dictionary:
		return (stored as Dictionary).duplicate(true)
	return {}


## Stores progression for a tracked type. Does not change populations or slots.
func set_progression(unit_id: StringName, payload: Dictionary) -> bool:
	if not _can_store(unit_id):
		return false
	_progression[unit_id] = payload.duplicate(true)
	return true


## Plain data (strings, ints, arrays, dictionaries) that survives JSON.
func to_dict() -> Dictionary:
	var owned := {}
	var doctrines := {}
	for unit_id: StringName in known_ids():
		owned[String(unit_id)] = get_owned(unit_id)
		doctrines[String(unit_id)] = EngagementDoctrine.label(get_doctrine(unit_id))
	var data := {"owned": owned, "doctrines": doctrines}
	if not _progression.is_empty():
		var progression := {}
		for key in _progression.keys():
			var payload: Variant = _progression[key]
			if payload is Dictionary and not (payload as Dictionary).is_empty():
				progression[String(key)] = (payload as Dictionary).duplicate(true)
		if not progression.is_empty():
			data["progression"] = progression
	return data


## Rebuilds an army from to_dict() output. Populations are clamped. A saved
## evolved type is tracked again; it does not become recruitable. Legacy
## `deployed` and `slot_count` keys are ignored.
static func from_dict(data: Dictionary) -> ArmyState:
	var army := ArmyState.new()
	var owned_value: Variant = data.get("owned", {})
	if owned_value is Dictionary:
		for key in owned_value:
			var count: Variant = owned_value[key]
			if not _is_number(count):
				continue
			var unit_id := StringName(str(key))
			if not army.is_available(unit_id):
				army.adopt(unit_id)
			army.set_owned(unit_id, int(count))
	var doctrine_value: Variant = data.get("doctrines", {})
	if doctrine_value is Dictionary:
		for key in doctrine_value:
			var unit_id := StringName(str(key))
			if not army.is_available(unit_id):
				army.adopt(unit_id)
			army.set_doctrine(unit_id, EngagementDoctrine.parse(doctrine_value[key], EngagementDoctrine.Kind.FLEXIBLE))
	var progression_value: Variant = data.get("progression", {})
	if progression_value is Dictionary:
		for key in progression_value:
			var payload: Variant = progression_value[key]
			if payload is Dictionary:
				var unit_id := StringName(str(key))
				if not army.is_available(unit_id):
					army.adopt(unit_id)
				army.set_progression(unit_id, payload)
	return army


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
