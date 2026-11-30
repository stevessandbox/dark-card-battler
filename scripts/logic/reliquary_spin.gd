class_name ReliquarySpin
extends RefCounted
## The outcome of one Reliquary spin. Pure data: no nodes, no scenes.
##
## `symbol_ids` are ReelSymbolData ids, one per reel, in reel order.
## `outcome_id` is a stable label for the match (`three_of_a_kind`, `pair` or
## `mixed`). Rewards are the grants below. Presentation must display these
## fields, not derive them again.

enum Result { OK, NOT_ENOUGH_PROVISIONS, WOULD_EXCEED_CAP, INVALID }

var result: Result = Result.INVALID
## Empty when the reels were not spun (not enough Provisions, or the machine is invalid).
var symbol_ids: Array[StringName] = []
var outcome_id: StringName = &""
## unit id -> soldiers granted. Empty when nothing was recruited.
var unit_grants: Dictionary = {}
## Provisions this result would add, before the spin cost. Still set when the
## result was not applied; `result` says whether the session actually changed.
var provisions_gained: int = 0
