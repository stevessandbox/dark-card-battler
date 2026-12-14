class_name StatusApplication
extends RefCounted
## One status as it was applied, including the numbers and the source.
##
## The tooltip reads this record. Combat reads the same numbers. A later
## application of Blind replaces the record. Burning and Poisoning each keep
## their own, because those stacks do not replace each other.


enum Kind { NONE, BLIND, BURNING, POISONING, FRENZY, BRIBED, TESTAMENT, FRENZY_AURA }

var kind: int = Kind.NONE
## Blind only. Fraction of the usual direct hit chance that remains.
var hit_factor := 1.0
var damage := 0
## Blind: the duration that was applied. A tick effect: the time still left.
var duration := 0.0
var interval := 1.0
var slow := 0.0
var stacks := 1
var ability_id: StringName = &""
var ability_name := ""
var caster_id := -1
var caster_name := ""


static func make_blind(hit_factor: float, duration: float, ability_id: StringName, ability_name: String, caster_id: int, caster_name: String) -> StatusApplication:
	var application := StatusApplication.new()
	application.kind = Kind.BLIND
	application.hit_factor = clampf(hit_factor, 0.0, 1.0)
	application.duration = maxf(duration, 0.0)
	application.ability_id = ability_id
	application.ability_name = ability_name
	application.caster_id = caster_id
	application.caster_name = caster_name
	application.stacks = 1
	return application


## The Shaman's own mark. He does not receive the ally buff. slow is the fraction he emits.
static func make_frenzy_aura(bonus: float) -> StatusApplication:
	var application := StatusApplication.new()
	application.kind = Kind.FRENZY_AURA
	application.slow = maxf(bonus, 0.0)
	application.ability_id = &"blood_frenzy"
	application.ability_name = "Blood Frenzy Aura"
	application.stacks = 1
	return application


## Blood Frenzy. slow holds the attack-speed fraction, so 0.05 is 5 percent.
static func make_frenzy(bonus: float, ability_id: StringName, ability_name: String, caster_id: int, caster_name: String) -> StatusApplication:
	var application := StatusApplication.new()
	application.kind = Kind.FRENZY
	application.slow = maxf(bonus, 0.0)
	application.ability_id = ability_id
	application.ability_name = ability_name
	application.caster_id = caster_id
	application.caster_name = caster_name
	application.stacks = 1
	return application


## Last Testament. damage is the barrier HP still up. stacks is its full size.
## duration is the seconds still left.
static func make_testament(barrier: int, barrier_max: int, remaining: float, caster_name: String) -> StatusApplication:
	var application := StatusApplication.new()
	application.kind = Kind.TESTAMENT
	application.damage = maxi(barrier, 0)
	application.stacks = maxi(barrier_max, 0)
	application.duration = maxf(remaining, 0.0)
	application.ability_id = &"last_testament"
	application.ability_name = "Last Testament"
	application.caster_name = caster_name
	return application


## Charm from a Bribe. The names are the ability and the soldier who landed it.
static func make_bribe(ability_id: StringName, ability_name: String, caster_id: int, caster_name: String) -> StatusApplication:
	var application := StatusApplication.new()
	application.kind = Kind.BRIBED
	application.ability_id = ability_id
	application.ability_name = ability_name
	application.caster_id = caster_id
	application.caster_name = caster_name
	application.stacks = 1
	return application


## Whole percent of direct hit chance this Blind removes. 0.3 remaining is 70.
func reduction_percent() -> int:
	var removed := (1.0 - clampf(hit_factor, 0.0, 1.0)) * 100.0
	return clampi(int(round(removed)), 0, 100)


func status_name() -> String:
	match kind:
		Kind.BLIND:
			return "Blinded"
		Kind.BURNING:
			return "Burning"
		Kind.POISONING:
			return "Poisoning"
		Kind.FRENZY:
			return "Blood Frenzy"
		Kind.FRENZY_AURA:
			return "Blood Frenzy Aura"
		Kind.BRIBED:
			return "Bribed"
		Kind.TESTAMENT:
			return "Last Testament"
		_:
			return ""


## Compact description. The numbers come from this application.
func effect_line() -> String:
	match kind:
		Kind.BLIND:
			return "Chance to hit reduced by %d%%." % reduction_percent()
		Kind.BURNING, Kind.POISONING:
			return _tick_line()
		Kind.FRENZY:
			return "Attack speed increased by %d%%." % clampi(int(round(slow * 100.0)), 0, 100)
		Kind.FRENZY_AURA:
			return "Emitting an aura that increases the attack speed of nearby allies by %d%%." % clampi(int(round(slow * 100.0)), 0, 100)
		Kind.BRIBED:
			return "Temporarily fighting for the opposing side."
		Kind.TESTAMENT:
			return "A protective barrier that absorbs incoming damage. Surviving the duration restores him to full health.\nBarrier: %d/%d\nRemaining: %s" % [damage, maxi(stacks, damage), _seconds(duration)]
		_:
			return ""


## Alt adds the ability and the caster. The Shaman's own aura mark stays compact.
func shows_alt() -> bool:
	return kind != Kind.FRENZY_AURA


func copy() -> StatusApplication:
	var next := StatusApplication.new()
	next.kind = kind
	next.hit_factor = hit_factor
	next.damage = damage
	next.duration = duration
	next.interval = interval
	next.slow = slow
	next.stacks = stacks
	next.ability_id = ability_id
	next.ability_name = ability_name
	next.caster_id = caster_id
	next.caster_name = caster_name
	return next


func _tick_line() -> String:
	return "Stacks: %d\nDamage per tick: %d\nTick interval: %s\nRemaining: %s" % [
		maxi(stacks, 1),
		damage,
		_seconds(interval),
		_seconds(duration),
	]


func _seconds(value: float) -> String:
	var tenths := snappedf(value, 0.1)
	if is_equal_approx(tenths, roundf(tenths)):
		return "%ds" % int(round(tenths))
	return "%.1fs" % tenths
