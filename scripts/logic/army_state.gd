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
## Unit types the player can own. Placeholder for the two initial types; later
## this will come from unlocked unit families.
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


func _init(slots: int = DEFAULT_SLOT_COUNT) -> void:
	slot_count = maxi(1, slots)
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		_owned[unit_id] = 0


func is_available(unit_id: StringName) -> bool:
	return AVAILABLE_UNIT_IDS.has(unit_id)


## Total soldiers owned of this type (deployed or not).
func get_owned(unit_id: StringName) -> int:
	return int(_owned.get(unit_id, 0))


## Sets the owned population, clamped to 0..MAX_POPULATION, and returns the value
## actually stored. Unknown unit types are ignored (returns 0). Owning 0 of a
## deployed type removes it from its slot, since it would deploy nobody.
func set_owned(unit_id: StringName, count: int) -> int:
	if not is_available(unit_id):
		return 0
	var clamped := clampi(count, 0, MAX_POPULATION)
	_owned[unit_id] = clamped
	if clamped == 0:
		_deployed.erase(unit_id)
	return clamped


## How many more soldiers of this type can be owned before hitting the cap.
func room_for(unit_id: StringName) -> int:
	if not is_available(unit_id):
		return 0
	return MAX_POPULATION - get_owned(unit_id)


func change_owned(unit_id: StringName, delta: int) -> int:
	return set_owned(unit_id, get_owned(unit_id) + delta)


func is_deployed(unit_id: StringName) -> bool:
	return _deployed.has(unit_id)


func free_slots() -> int:
	return slot_count - _deployed.size()


func can_deploy(unit_id: StringName) -> bool:
	return is_available(unit_id) and get_owned(unit_id) > 0 and not is_deployed(unit_id) and free_slots() > 0


## Puts a type into a slot. Its whole owned population deploys with it.
func deploy(unit_id: StringName) -> bool:
	if not can_deploy(unit_id):
		return false
	_deployed.append(unit_id)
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


## Remembers the doctrine for this type, deployed or in reserve.
## Does not change ownership, quantities, or which slots are filled.
func set_doctrine(unit_id: StringName, doctrine: int) -> bool:
	if not is_available(unit_id):
		return false
	_doctrines[unit_id] = EngagementDoctrine.Kind.DISCIPLINED if doctrine == EngagementDoctrine.Kind.DISCIPLINED else EngagementDoctrine.Kind.FLEXIBLE
	return true


## Owned types that are not deployed.
func get_reserve_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		if get_owned(unit_id) > 0 and not is_deployed(unit_id):
			result.append(unit_id)
	return result


## Plain data (strings, ints, arrays, dictionaries) that survives JSON.
func to_dict() -> Dictionary:
	var owned := {}
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		owned[String(unit_id)] = get_owned(unit_id)
	var deployed: Array = []
	for unit_id in _deployed:
		deployed.append(String(unit_id))
	var doctrines := {}
	for unit_id: StringName in AVAILABLE_UNIT_IDS:
		doctrines[String(unit_id)] = EngagementDoctrine.label(get_doctrine(unit_id))
	return {"slot_count": slot_count, "owned": owned, "deployed": deployed, "doctrines": doctrines}


## Rebuilds an army from to_dict() output. Anything invalid (unknown types,
## populations outside the cap, deployments that are impossible) is ignored or
## clamped, so loading can never produce an illegal army.
static func from_dict(data: Dictionary) -> ArmyState:
	var slots_value: Variant = data.get("slot_count", DEFAULT_SLOT_COUNT)
	var army := ArmyState.new(int(slots_value) if _is_number(slots_value) else DEFAULT_SLOT_COUNT)
	var owned_value: Variant = data.get("owned", {})
	if owned_value is Dictionary:
		for key in owned_value:
			var count: Variant = owned_value[key]
			if _is_number(count):
				army.set_owned(StringName(str(key)), int(count))
	var deployed_value: Variant = data.get("deployed", [])
	if deployed_value is Array:
		for entry in deployed_value:
			army.deploy(StringName(str(entry)))
	var doctrine_value: Variant = data.get("doctrines", {})
	if doctrine_value is Dictionary:
		for key in doctrine_value:
			army.set_doctrine(StringName(str(key)), EngagementDoctrine.parse(doctrine_value[key], EngagementDoctrine.Kind.FLEXIBLE))
	return army


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
