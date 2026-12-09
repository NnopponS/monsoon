extends RefCounted
## Deterministic tactical combat resolver. The state is plain serializable
## data and resolve_hit returns the next state instead of mutating its input.

const VERSION := 1
const BIND_HITS := 2
const FAMILIES := ["recorder","bell","lantern","thread"]
const OUTCOMES := ["resist","stagger","expose","interrupt","damage"]

# Kind 3 is the authored finale boss. Its phase script stays in echo.gd and
# deliberately bypasses this ordinary-echo defense model.
const ARCHETYPES := {
	0:{"id":"splice_moth","sheath":0.80,"rhythm_guard":false,"weak_point":true},
	1:{"id":"reel_skater","sheath":0.85,"rhythm_guard":true,"weak_point":false},
	2:{"id":"carrier_shell","sheath":1.20,"rhythm_guard":false,"weak_point":true},
	3:{"id":"dead_channel","sheath":0.0,"rhythm_guard":false,"weak_point":false},
	4:{"id":"dial_sentinel","sheath":0.75,"rhythm_guard":false,"weak_point":true},
	5:{"id":"flood_ribbon","sheath":0.90,"rhythm_guard":true,"weak_point":false}
}

# cut removes sheath integrity. leak is damage while the sheath holds, capped
# as a fraction of max health. break_damage is the force that carries through
# on the hit which finally tears the sheath; break_cap bounds first contact.
const SHEATH_RULES := {
	"generic":{"cut":0.55,"leak":0.24,"leak_cap":0.16,"break_damage":0.42,"break_cap":0.24},
	"recorder":{"cut":0.68,"leak":0.32,"leak_cap":0.20,"break_damage":0.52,"break_cap":0.28},
	"bell":{"cut":1.20,"leak":0.20,"leak_cap":0.13,"break_damage":0.24,"break_cap":0.20},
	"lantern":{"cut":0.36,"leak":0.20,"leak_cap":0.14,"break_damage":0.34,"break_cap":0.24},
	"thread":{"cut":0.30,"leak":0.16,"leak_cap":0.10,"break_damage":0.28,"break_cap":0.18}
}

# Open-body multipliers after the sheath interaction. Bell owns cue
# interruption, lantern owns weak-point exposure, thread owns binding, and the
# recorder is the reliable rhythm/damage baseline.
const OPEN_RULES := {
	"generic":{"base":0.90,"guard_cue":0.42,"guard_idle":0.72,"hidden":0.58,"exposed":1.00,"bind":1.12},
	"recorder":{"base":1.00,"guard_cue":0.95,"guard_idle":0.92,"hidden":0.72,"exposed":1.12,"bind":1.24},
	"bell":{"base":0.86,"guard_cue":0.90,"guard_idle":0.88,"hidden":0.64,"exposed":0.95,"bind":1.18},
	"lantern":{"base":1.06,"guard_cue":0.46,"guard_idle":0.70,"hidden":0.52,"exposed":1.50,"bind":1.40},
	"thread":{"base":0.72,"guard_cue":0.82,"guard_idle":0.86,"hidden":0.70,"exposed":1.00,"bind":1.12}
}

static func family_id(raw:Variant) -> String:
	var id := str(raw)
	return id if SHEATH_RULES.has(id) else "generic"

static func state_for_kind(kind:int) -> Dictionary:
	var key := clampi(kind,0,5)
	var archetype:Dictionary = ARCHETYPES.get(key,ARCHETYPES[0])
	var sheath := float(archetype.get("sheath",0.0))
	return {
		"v":VERSION,
		"kind":key,
		"archetype":str(archetype.get("id","splice_moth")),
		"sheath":sheath,
		"max_sheath":sheath,
		"rhythm_guard":bool(archetype.get("rhythm_guard",false)),
		"weak_point":bool(archetype.get("weak_point",false)),
		"exposed":false,
		"bind":0
	}

static func sanitize_state(raw:Variant, fallback_kind:int=0) -> Dictionary:
	var kind := clampi(fallback_kind,0,5)
	if raw is Dictionary and raw.has("kind"):
		kind = clampi(int(raw.get("kind",kind)),0,5)
	var state := state_for_kind(kind)
	if not raw is Dictionary:
		return state
	state["sheath"] = clampf(float(raw.get("sheath",state["sheath"])),0.0,float(state["max_sheath"]))
	state["rhythm_guard"] = bool(raw.get("rhythm_guard",state["rhythm_guard"]))
	state["weak_point"] = bool(raw.get("weak_point",state["weak_point"]))
	state["exposed"] = bool(raw.get("exposed",false)) and bool(state["weak_point"])
	state["bind"] = clampi(int(raw.get("bind",0)),0,BIND_HITS)
	return state

static func serialize_state(raw:Variant, fallback_kind:int=0) -> Dictionary:
	return sanitize_state(raw,fallback_kind)

static func _result(state:Dictionary, damage:float, outcome:String, tags:Array, family:String) -> Dictionary:
	return {
		"state":state,
		"damage":maxf(0.0,damage),
		"outcome":outcome if outcome in OUTCOMES else "damage",
		"tags":tags.duplicate(),
		"family":family
	}

static func _finish_outcome(tags:Array, factor:float) -> String:
	if tags.has("interrupted"): return "interrupt"
	if tags.has("exposed"): return "expose"
	if tags.has("sheath_broken") or tags.has("bound"): return "stagger"
	if tags.has("resisted") or factor < 0.65: return "resist"
	return "damage"

static func resolve_hit(raw_state:Variant, raw_family:Variant, amount:float, context:Dictionary={}) -> Dictionary:
	var state := sanitize_state(raw_state)
	var family := family_id(raw_family)
	var tags:Array = []
	if amount <= 0.0 or not is_finite(amount):
		return _result(state,0.0,"resist",tags,family)
	if int(state.get("kind",0)) == 3:
		return _result(state,amount,"damage",tags,family)

	var next := state.duplicate(true)
	var sheath_rule:Dictionary = SHEATH_RULES[family]
	var open_rule:Dictionary = OPEN_RULES[family]
	var max_health := maxf(1.0,float(context.get("max_health",38.0)))
	var attack := amount
	var factor := 1.0
	var had_bind := int(next.get("bind",0)) > 0

	# Thread and lantern perform their tactical work even while the sheath is
	# still shedding most of the hit. This gives every family a useful opener.
	if family == "thread" and int(next.get("bind",0)) == 0:
		next["bind"] = BIND_HITS
		tags.append("bound")
	var exposed_before := bool(next.get("exposed",false))
	if bool(next.get("weak_point",false)) and not exposed_before and family == "lantern":
		next["exposed"] = true
		tags.append("exposed")

	var sheath_before := float(next.get("sheath",0.0))
	var fresh_sheath := sheath_before >= float(next.get("max_sheath",0.0))-0.0001
	var first_contact_break := false
	var sheath_absorbed := false
	if sheath_before > 0.0:
		next["sheath"] = maxf(0.0,sheath_before-float(sheath_rule["cut"]))
		if float(next["sheath"]) <= 0.0:
			attack *= float(sheath_rule["break_damage"])
			first_contact_break = fresh_sheath
			tags.append("sheath_broken")
		else:
			attack = minf(attack*float(sheath_rule["leak"]),max_health*float(sheath_rule["leak_cap"]))
			sheath_absorbed = true
			tags.append("resisted")

	if not sheath_absorbed:
		var anchored := int(next.get("bind",0)) > 0
		var attack_state := str(context.get("attack_state","seek"))
		var cue := attack_state in ["warn","dive"] or bool(context.get("counter_window",false))
		if bool(next.get("rhythm_guard",false)):
			if cue:
				if family == "bell" or (family == "recorder" and bool(context.get("counter_window",false))):
					tags.append("interrupted")
				elif not anchored:
					factor *= float(open_rule["guard_cue"])
					tags.append("resisted")
			elif not anchored:
				factor *= float(open_rule["guard_idle"])
		if bool(next.get("weak_point",false)):
			if exposed_before:
				factor *= float(open_rule["exposed"])
			elif family == "lantern" and bool(next.get("exposed",false)):
				# The revealing flash is mostly diagnostic. The next hit is the payoff.
				factor *= float(open_rule["hidden"])
			elif not anchored:
				factor *= float(open_rule["hidden"])
				if float(open_rule["hidden"]) < 0.65: tags.append("resisted")
		if had_bind:
			factor *= float(open_rule["bind"])
			next["bind"] = maxi(0,int(next.get("bind",0))-1)
		factor *= float(open_rule["base"])
	else:
		# Tactical setup still lands through the sheath, but health damage stays
		# bounded so a huge unkeyed pulse cannot delete an ordinary echo.
		factor = 1.0

	var dealt := attack*factor
	if first_contact_break:
		dealt = minf(dealt,max_health*float(sheath_rule["break_cap"]))
	return _result(next,dealt,_finish_outcome(tags,factor),tags,family)
