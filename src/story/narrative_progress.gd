extends RefCounted
## Host-owned story facts. Transitions are pure data; no UI, timers, world state,
## rewards, or numeric trust are stored or exposed. Optional clues never gate
## the regular finale. Every fresh run starts with an empty ledger.

const IDS := ["ack", "far_shore", "childhood", "kla", "father", "fon", "recordings"]
const _VERSION := 1
const _REVEAL_MIN := 4
const _PATTERN := ["tap", "tap", "wait", "tap"]
const _SIGNAL_CLUES := ["far_shore", "childhood", "recordings"]
const _NORMALIZED := {"listen":"care", "care":"care", "mark":"neutral", "neutral":"neutral"}

static func fresh() -> Dictionary:
	return {"version":_VERSION, "seen":[], "decisions":{}, "reveal":false, "signal":[]}

static func _known_seen(raw:Variant) -> Array[String]:
	var result:Array[String]=[]
	if raw is Array:
		# Canonical order is stable even if the evidence was discovered in
		# reverse order, or a save contains a duplicate or unknown token.
		for clue:String in IDS:
			if raw.has(clue): result.append(clue)
	return result

static func _matches(input:Variant) -> bool:
	if not (input is Array) or input.size()!=_PATTERN.size(): return false
	for i in _PATTERN.size():
		if typeof(input[i])!=TYPE_STRING or input[i]!=_PATTERN[i]: return false
	return true

static func _has_signal_clues(clues:Array) -> bool:
	for clue:String in _SIGNAL_CLUES:
		if not clues.has(clue): return false
	return true

static func _accepted_choice(id:String, action:Variant) -> String:
	if typeof(action)!=TYPE_STRING: return ""
	if action=="seal": return "care" if id=="recordings" else ""
	# Rush is a refusal to investigate, not an irreversible consent choice.
	# It earns nothing and can safely be revisited later.
	return _NORMALIZED.get(action,"")

static func _finished_reconstruction(old:Dictionary, district:String) -> bool:
	var entry:Variant=old.get("recon_"+district,{})
	if not (entry is Dictionary) or entry.get("district",district)!=district: return false
	if entry.get("seen",0)!=3: return false
	return entry.get("ending","") in ["signal","seal"]

static func _migrate(legacy:Variant) -> Dictionary:
	var state:=fresh()
	if not (legacy is Dictionary): return state
	var clues:=_known_seen(legacy.get("discoveries",[]))
	# Only equivalent on-screen evidence migrates. A former route choice,
	# restored relay, or finished game can never imply somebody's consent,
	# an unseen conversation, or knowledge of and matching the new signal.
	if _finished_reconstruction(legacy,"pump"):
		if not clues.has("ack"): clues.append("ack")
		if not clues.has("far_shore"): clues.append("far_shore")
	if _finished_reconstruction(legacy,"school") and not clues.has("childhood"):
		clues.append("childhood")
	if _finished_reconstruction(legacy,"tower") and not clues.has("recordings"):
		clues.append("recordings")
	state.seen=_known_seen(clues)
	return state

static func restore(raw:Variant, legacy:Variant={}) -> Dictionary:
	if not (raw is Dictionary) or raw.is_empty(): return _migrate(legacy)
	var state:=fresh()
	var version:Variant=raw.get("version",_VERSION)
	# Godot JSON may deserialize some versions as real-valued numbers.
	if typeof(version) not in [TYPE_INT,TYPE_FLOAT] or version!=_VERSION: return state
	var clues:=_known_seen(raw.get("seen",[]))
	state.seen=clues
	var votes:Variant=raw.get("decisions",{})
	if votes is Dictionary:
		for clue:String in clues:
			var resolved:=_accepted_choice(clue,votes.get(clue,""))
			if not resolved.is_empty(): state.decisions[clue]=resolved
	var reveal:Variant=raw.get("reveal",false)
	state.reveal=typeof(reveal)==TYPE_BOOL and reveal and clues.size()>=_REVEAL_MIN
	if _has_signal_clues(clues) and _matches(raw.get("signal",[])):
		state.signal=_PATTERN.duplicate()
	return state

static func discover(state:Variant, id:String) -> Dictionary:
	var result:=restore(state)
	if IDS.has(id) and not result.seen.has(id):
		result.seen.append(id)
		result.seen=_known_seen(result.seen)
	return result

static func choose(state:Variant, id:String, action:String) -> Dictionary:
	var result:=restore(state)
	if not result.seen.has(id) or result.decisions.has(id): return result
	var resolved:=_accepted_choice(id,action)
	if not resolved.is_empty(): result.decisions[id]=resolved
	return result

static func seen(state:Variant, id:String) -> bool:
	return restore(state).seen.has(id)

static func decision(state:Variant, id:String) -> String:
	var clean:=restore(state)
	return clean.decisions.get(id,"")

static func can_reveal(state:Variant) -> bool:
	return restore(state).seen.size()>=_REVEAL_MIN

static func is_revealed(state:Variant) -> bool:
	return restore(state).reveal

static func open_reveal(state:Variant) -> Dictionary:
	var result:=restore(state)
	if result.seen.size()>=_REVEAL_MIN: result.reveal=true
	return result

static func can_listen_signal(state:Variant) -> bool:
	return _has_signal_clues(restore(state).seen)

static func match_signal(state:Variant,response:Variant) -> Dictionary:
	var result:=restore(state)
	if _has_signal_clues(result.seen) and _matches(response):
		result.signal=_PATTERN.duplicate()
	return result

static func signal_matched(state:Variant) -> bool:
	return not restore(state).signal.is_empty()

# Optional input helper: the caller owns the temporary taps and is free to
# cancel the console without a write. A wrong or stale response cannot verify.
static func signal_step(state:Variant, pending:Variant, symbol:String) -> Dictionary:
	var result:=restore(state)
	var event:Dictionary={"state":result,"pending":[],"status":"locked"}
	if not _has_signal_clues(result.seen): return event
	event.status="retry"
	if not (pending is Array) or pending.size()>=_PATTERN.size(): return event
	for i in pending.size():
		if typeof(pending[i])!=TYPE_STRING or pending[i]!=_PATTERN[i]: return event
	if symbol!=_PATTERN[pending.size()]: return event
	event.pending=pending.duplicate()
	event.pending.append(symbol)
	event.status="continue"
	if event.pending.size()==_PATTERN.size():
		event.state=match_signal(result,event.pending)
		event.pending=[]
		event.status="matched"
	return event

static func can_last_reply(state:Variant) -> bool:
	var clean:=restore(state)
	if clean.seen.size()!=IDS.size() or clean.signal.is_empty(): return false
	var choices:Dictionary=clean.decisions
	if choices.get("fon","")!="care" or choices.get("recordings","")!="care": return false
	# A distinct pair elsewhere, not repeated interaction or farming an NPC.
	var cared_elsewhere:=0
	for clue:String in IDS:
		if clue not in ["fon","recordings"] and choices.get(clue,"")=="care":
			cared_elsewhere+=1
	return cared_elsewhere>=2
