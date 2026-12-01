class_name ArmyState
extends RefCounted
## The player's army: how many soldiers of each unit type they own, and which
## unit types are deployed into the battle slots. Pure logic: no nodes, no UI.
##
## There is exactly ONE population number per unit type: its total, including any
## soldiers that are deployed. "Deployed" and "reserve" are not separate
## stockpiles, just whether a type currently occupies a slot:
##   - a deployed type sends its ENTIRE owned population into battle
##   - an owned type that is not deployed waits in reserve
## The population cap limits how many a player can own, not how many deploy.
##
## Nothing here touches disk. to_dict() / from_dict() give a plain, JSON-friendly
## form so a later save system can store it.

const MAX_POPULATION := 40
const DEFAULT_SLOT_COUNT := 3
## Unit types the player can recruit. Evolved types are not added here: vendors
## and the reliquary keep offering only this list. An evolved type is tracked
## once evolution adopts it.
const AVAILABLE_UNIT_IDS := [&"footman", &"goblin_grunt"]

var slot_count: int
## unit id -> total owned (includes deployed soldiers).
var _owned: Dictionary = {}
## Unit ids occupying deployment slots. Index 0 is the front of the formation
## (closest to the enemy); later indexes stand further back. deploy() appends,
## so a newly deployed type starts at the rear. move_deployed() reorders this.
var _deployed: Array[StringName] = []
## unit id -> EngagementDoctrine.Kind. Absent means Flexible.
var _doctrines: Dictionary = {}
## unit id -> plain dictionary for a future progression system (equipment,
## experience). Evolution copies it and does not interpret it. Empty today.
var _progression: Dictionary = {}


func _init(slots: int = DEFAULT_SLOT_COUNT) -> void:
	slot_count = maxi(1, slots)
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
## actually stored. Unknown unit types are ignored (returns 0). Owning 0 of a
## deployed type removes it from its slot, since it would deploy nobody.
func set_owned(unit_id: StringName, count: int) -> int:
	if not _can_store(unit_id):
		return 0
	var clamped := clampi(count, 0, MAX_POPULATION)
	_owned[unit_id] = clamped
	if clamped == 0:
		_deployed.erase(unit_id)
	return clamped


## How many more soldiers of this type can be owned before hitting the cap.
func room_for(unit_id: StringName) -> int:
	if not _can_store(unit_id):
		return 0
	return MAX_POPULATION - get_owned(unit_id)


func change_owned(unit_id: StringName, delta: int) -> int:
	return set_owned(unit_id, get_owned(unit_id) + delta)


func is_deployed(unit_id: StringName) -> bool:
	return _deployed.has(unit_id)


func free_slots() -> int:
	return slot_count - _deployed.size()


func can_deploy(unit_id: StringName) -> bool:
	return _can_store(unit_id) and get_owned(unit_id) > 0 and not is_deployed(unit_id) and free_slots() > 0


## Puts a type into a slot. Its whole owned population deploys with it.
func deploy(unit_id: StringName) -> bool:
	if not can_deploy(unit_id):
		return false
	_deployed.append(unit_id)
	return true


## Puts a type into a slot at an existing index. Used when evolution replaces a
## type that already occupied that slot. Does not create a second entry.
func insert_deployed(unit_id: StringName, index: int) -> bool:
	if not can_deploy(unit_id):
		return false
	var at := clampi(index, 0, _deployed.size())
	_deployed.insert(at, unit_id)
	return true


## Frees the type's slot. The owned population is untouched (it is now in reserve).
func undeploy(unit_id: StringName) -> bool:
	if not is_deployed(unit_id):
		return false
	_deployed.erase(unit_id)
	return true


## Moves a deployed type one slot forward (delta -1, closer to the enemy) or
## back (delta +1). Unknown ids, types that are not deployed, a delta other than
## -1 or +1, and a move past either end do nothing and return false.
func move_deployed(unit_id: StringName, delta: int) -> bool:
	if delta != -1 and delta != 1:
		return false
	if not is_deployed(unit_id):
		return false
	var index := _deployed.find(unit_id)
	var target := index + delta
	if target < 0 or target >= _deployed.size():
		return false
	var swapped: StringName = _deployed[target]
	_deployed[index] = swapped
	_deployed[target] = unit_id
	return true


func get_deployed_ids() -> Array[StringName]:
	return _deployed.duplicate()


## Soldiers of this type that will fight: everything owned if deployed, else 0.
func get_deployed_count(unit_id: StringName) -> int:
	return get_owned(unit_id) if is_deployed(unit_id) else 0


func get_total_deployed() -> int:
	var total := 0
	for unit_id in _deployed:
		total += get_owned(unit_id)
	return total


## Flexible unless this type was explicitly set to Disciplined.
## Unknown types report Flexible and are not stored.
func get_doctrine(unit_id: StringName) -> int:
	return int(_doctrines.get(unit_id, EngagementDoctrine.Kind.FLEXIBLE))


func has_doctrine(unit_id: StringName) -> bool:
	return _doctrines.has(unit_id)


## Remembers the doctrine for this type, deployed or in reserve.
## Does not change ownership, quantities, or which slots are filled.
func set_doctrine(unit_id: StringName, doctrine: int) -> bool:
	if not _can_store(unit_id):
		return false
	_doctrines[unit_id] = EngagementDoctrine.Kind.DISCIPLINED if doctrine == EngagementDoctrine.Kind.DISCIPLINED else EngagementDoctrine.Kind.FLEXIBLE
	return true


## Owned types that are not deployed.
func get_reserve_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for unit_id: StringName in known_ids():
		if get_owned(unit_id) > 0 and not is_deployed(unit_id):
			result.append(unit_id)
	return result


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
	var deployed: Array = []
	for unit_id in _deployed:
		deployed.append(String(unit_id))
	var data := {"slot_count": slot_count, "owned": owned, "deployed": deployed, "doctrines": doctrines}
	if not _progression.is_empty():
		var progression := {}
		for key in _progression.keys():
			var payload: Variant = _progression[key]
			if payload is Dictionary and not (payload as Dictionary).is_empty():
				progression[String(key)] = (payload as Dictionary).duplicate(true)
		if not progression.is_empty():
			data["progression"] = progression
	return data


## Rebuilds an army from to_dict() output. Populations are clamped. Deployments
## that do not fit are ignored. A saved evolved type is tracked again; it does
## not become recruitable.
static func from_dict(data: Dictionary) -> ArmyState:
	var slots_value: Variant = data.get("slot_count", DEFAULT_SLOT_COUNT)
	var army := ArmyState.new(int(slots_value) if _is_number(slots_value) else DEFAULT_SLOT_COUNT)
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
	var deployed_value: Variant = data.get("deployed", [])
	if deployed_value is Array:
		for entry in deployed_value:
			army.deploy(StringName(str(entry)))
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
