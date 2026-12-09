extends RefCounted
## Canonical four-person expedition party and deterministic bot filler model.
## Pure helpers never mutate their inputs. The runtime is rendering-free: callers
## feed fixed time steps plus plain positions/vitals and consume serializable events.
const GE:=preload("res://src/systems/gear.gd")

const CHARACTER_TON := "ton"
const CHARACTER_KHIM := "khim"
const CHARACTER_AOM := "aom"
const CHARACTER_EK := "ek"
const CHARACTER_IDS := [CHARACTER_TON,CHARACTER_KHIM,CHARACTER_AOM,CHARACTER_EK]
const PARTY_SIZE := 4
const SEAT_HOST := "host"
const SEAT_ORDER := [SEAT_HOST,"p1","p2","p3"]
const PREFERRED_TOOLS := {
	CHARACTER_TON:"recorder",
	CHARACTER_KHIM:"lantern",
	CHARACTER_AOM:"thread",
	CHARACTER_EK:"bell"
}
const CHARACTER_PROFILES := {
	CHARACTER_TON:{"name":"Ton","preferred_tool":"recorder","color":"#92e0cd"},
	CHARACTER_KHIM:{"name":"Khim","preferred_tool":"lantern","color":"#e6aaca"},
	CHARACTER_AOM:{"name":"Aom","preferred_tool":"thread","color":"#c9dda4"},
	CHARACTER_EK:{"name":"Ek","preferred_tool":"bell","color":"#f2bd7c"}
}
# Personality is data, not a branch table. `formation` is local to the leader:
# X is the leader's right and positive Z trails behind the leader. Bias values
# weight selection and focus; they never make bots count as players.
const CHARACTER_TENDENCIES := {
	CHARACTER_TON:{
		"formation":[-1.30,1.35],"scan_arc":0.78,"scan_rate":0.82,
		"aid_bias":0.95,"defend_bias":0.92,"investigate_bias":1.05,
		"detail":"recorder_watch"
	},
	CHARACTER_KHIM:{
		"formation":[-0.95,0.95],"scan_arc":0.55,"scan_rate":0.68,
		"aid_bias":1.30,"defend_bias":0.82,"investigate_bias":0.92,
		"detail":"medic_close"
	},
	CHARACTER_AOM:{
		"formation":[1.25,1.75],"scan_arc":0.64,"scan_rate":0.74,
		"aid_bias":0.90,"defend_bias":0.86,"investigate_bias":1.25,
		"detail":"thread_scout"
	},
	CHARACTER_EK:{
		"formation":[0.20,-1.15],"scan_arc":0.86,"scan_rate":0.58,
		"aid_bias":0.85,"defend_bias":1.20,"investigate_bias":0.80,
		"detail":"bell_point"
	}
}

const STATE_FOLLOW := "FOLLOW"
const STATE_HOLD := "HOLD"
const STATE_AID := "AID"
const STATE_INVESTIGATE := "INVESTIGATE"
const STATE_DEFEND := "DEFEND"
const STATE_DOWNED := "DOWNED"
const STATE_RECOVERED := "RECOVERED"
const BOT_STATES := [STATE_FOLLOW,STATE_HOLD,STATE_AID,STATE_INVESTIGATE,STATE_DEFEND,STATE_DOWNED,STATE_RECOVERED]

const COMMAND_FOLLOW := STATE_FOLLOW
const COMMAND_HOLD := STATE_HOLD
const COMMAND_AID := STATE_AID
const COMMAND_INVESTIGATE := STATE_INVESTIGATE
# Short aliases mirror the command-wheel labels requested by the UX.
const FOLLOW := COMMAND_FOLLOW
const HOLD := COMMAND_HOLD
const AID := COMMAND_AID
const INVESTIGATE := COMMAND_INVESTIGATE
const COMMAND_WHEEL_ORDER := [COMMAND_FOLLOW,COMMAND_HOLD,COMMAND_AID,COMMAND_INVESTIGATE]
const WHEEL_INDEX_FOLLOW := 0
const WHEEL_INDEX_HOLD := 1
const WHEEL_INDEX_AID := 2
const WHEEL_INDEX_INVESTIGATE := 3

const SNAPSHOT_KIND := "monsoon_party_bots"
const SNAPSHOT_VERSION := 1
const BOT_MAX_HP := 100.0
const BOT_SPEED := 5.2
const BOT_DAMAGE := 3.0
const BOT_ATTACK_INTERVAL := 2.4
const BOT_DISTRACT_INTERVAL := 2.0
const BOT_DISTRACT_SECONDS := 1.25
const BOT_SUPPORT_INTERVAL := 1.6
const BOT_SUPPORT_AMOUNT := 2.0
const BOT_REVIVE_AMOUNT := 6.0
const HUMAN_REVIVE_HP := 20.0
const BOT_RECOVERY_SECONDS := 6.0
const BOT_RECOVER_HP := 35.0
const RECOVERED_SECONDS := 0.8
const AID_RANGE := 2.4
const AID_HP_FRACTION := 0.78
const DEFEND_RADIUS := 12.0
const INVESTIGATE_RANGE := 2.2
const INVESTIGATE_INTERVAL := 1.2
# Bots can leave evidence hints, but this cap prevents them from finishing a
# site for the player. Integration must keep completion authority with humans.
const BOT_INVESTIGATION_CAP := 3.0
const BOT_PERSONAL_SPACE := 0.82
const BOT_TURN_RATE := 8.0
const FOLLOW_ARRIVE_RADIUS := 0.34
const NONPREFERRED_TOOL_AFFINITY := 0.88

const POSTURE_SCAN := "scan"
const POSTURE_MOVE := "move"
const POSTURE_DEFEND := "defend"
const POSTURE_INVESTIGATE := "investigate"
const POSTURE_AID := "aid"
const POSTURE_DOWNED := "downed"
const POSTURE_RECOVERED := "recovered"
const ACTION_POSTURES := [POSTURE_SCAN,POSTURE_MOVE,POSTURE_DEFEND,POSTURE_INVESTIGATE,POSTURE_AID,POSTURE_DOWNED,POSTURE_RECOVERED]

# ---------- Immutable-ish canonical data and roster helpers ----------
static func canonical_characters() -> Array[String]:
	var out:Array[String]=[]
	for id in CHARACTER_IDS: out.append(String(id))
	return out

static func preferred_tools() -> Dictionary:
	return PREFERRED_TOOLS.duplicate(true)

static func canonical_character(raw:Variant) -> bool:
	return raw is String and CHARACTER_IDS.has(String(raw).strip_edges().to_lower())

static func normalize_character(raw:Variant) -> String:
	if not raw is String: return ""
	var id:=String(raw).strip_edges().to_lower()
	return id if CHARACTER_IDS.has(id) else ""

static func normalize_seat(raw:Variant) -> String:
	if not raw is String: return ""
	var seat:=String(raw).strip_edges().to_lower()
	return seat if SEAT_ORDER.has(seat) else ""

static func character_profile(raw:Variant) -> Dictionary:
	var id:=normalize_character(raw)
	if id.is_empty(): id=CHARACTER_TON
	return Dictionary(CHARACTER_PROFILES[id]).duplicate(true)

static func character_tendencies(raw:Variant) -> Dictionary:
	var id:=normalize_character(raw)
	if id.is_empty(): id=CHARACTER_TON
	return Dictionary(CHARACTER_TENDENCIES[id]).duplicate(true)

static func default_action_state(character:Variant,state:Variant=STATE_FOLLOW,tool:Variant="") -> Dictionary:
	var id:=normalize_character(character)
	if id.is_empty(): id=CHARACTER_TON
	var clean_state:=normalize_state(state)
	if clean_state.is_empty(): clean_state=STATE_FOLLOW
	var tendencies:=character_tendencies(id)
	var seed:=wrapf(0.47+float(CHARACTER_IDS.find(id))*1.618,0.0,TAU)
	return {
		"kind":clean_state.to_lower(),
		"posture":POSTURE_SCAN if clean_state==STATE_FOLLOW or clean_state==STATE_HOLD else clean_state.to_lower(),
		"target":"",
		"tool":normalize_tool(tool,preferred_tool(id)),
		"heading":0.0,
		"facing":0.0,
		"scan":0.0,
		"scan_phase":seed,
		"moving":false,
		"speed":0.0,
		"detail":str(tendencies.get("detail","companion"))
	}

# `action_state` is the serializable presentation contract consumed by avatars,
# HUDs, and network replication. `facing` is the body yaw. `heading` is the
# final attention yaw after the deterministic scan offset.
static func normalize_action_state(raw:Variant,character:Variant,state:Variant=STATE_FOLLOW,tool:Variant="") -> Dictionary:
	var out:=default_action_state(character,state,tool)
	if not raw is Dictionary: return out
	var source:Dictionary=raw
	var posture:=str(source.get("posture",out.posture)).strip_edges().to_lower()
	var posture_allowed:=false
	match String(out.kind):
		"follow","hold":
			posture_allowed=posture==POSTURE_SCAN or posture==POSTURE_MOVE
		"defend":
			posture_allowed=posture==POSTURE_DEFEND
		"investigate":
			posture_allowed=posture==POSTURE_INVESTIGATE
		"aid":
			posture_allowed=posture==POSTURE_AID
		"downed":
			posture_allowed=posture==POSTURE_DOWNED
		"recovered":
			posture_allowed=posture==POSTURE_RECOVERED
	if posture_allowed: out.posture=posture
	out.target=str(source.get("target","")).left(64)
	out.tool=normalize_tool(source.get("tool",out.tool),String(out.tool))
	out.facing=wrapf(_finite_number(source.get("facing",source.get("heading",out.facing)),float(out.facing)),-PI,PI)
	out.scan=clampf(_finite_number(source.get("scan"),0.0),-1.4,1.4)
	out.heading=wrapf(float(out.facing)+float(out.scan),-PI,PI)
	out.scan_phase=wrapf(_finite_number(source.get("scan_phase"),float(out.scan_phase)),0.0,TAU)
	out.moving=_bool_value(source.get("moving"),false)
	out.speed=clampf(_finite_number(source.get("speed"),0.0),0.0,20.0)
	out.detail=str(source.get("detail",out.detail)).left(32)
	return out

static func pack_action_state(raw:Variant,character:Variant,state:Variant=STATE_FOLLOW,tool:Variant="") -> Dictionary:
	var out:=normalize_action_state(raw,character,state,tool)
	out.facing=qfloat(float(out.facing))
	out.scan=qfloat(float(out.scan))
	out.heading=qfloat(wrapf(float(out.facing)+float(out.scan),-PI,PI))
	for key in ["scan_phase","speed"]:
		out[key]=qfloat(float(out[key]))
	return out

static func preferred_tool(raw:Variant) -> String:
	var id:=normalize_character(raw)
	if id.is_empty(): id=CHARACTER_TON
	return String(PREFERRED_TOOLS[id])

# Useful when adapting the older tool/role picker to canonical party ownership.
static func character_for_preferred_tool(raw:Variant) -> String:
	var tool:=normalize_tool(raw)
	if tool.is_empty(): return ""
	for character in CHARACTER_IDS:
		if preferred_tool(character)==tool: return String(character)
	return ""

static func valid_tool(raw:Variant) -> bool:
	return raw is String and GE.ITEMS.has(String(raw).strip_edges().to_lower())

static func normalize_tool(raw:Variant, fallback:String="") -> String:
	if raw is String:
		var id:=String(raw).strip_edges().to_lower()
		if GE.ITEMS.has(id): return id
	return fallback

static func tool_for(character:Variant, requested_tool:Variant="") -> String:
	var preferred:=preferred_tool(character)
	return normalize_tool(requested_tool,preferred)

# Preferred instruments are most effective, but every canonical character can
# carry every existing tool. The runtime uses this factor only for its small
# autonomous assistance pulse; integration combat may still use gear.gd specs.
static func tool_affinity(character:Variant, tool:Variant) -> float:
	return 1.0 if normalize_tool(tool)==preferred_tool(character) else NONPREFERRED_TOOL_AFFINITY

static func bot_damage(character:Variant, tool:Variant) -> float:
	return snappedf(BOT_DAMAGE*tool_affinity(character,tool),0.001)

static func copy_roster(roster:Variant) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for row in _roster_rows(roster):
		if row is Dictionary: out.append(Dictionary(row).duplicate(true))
	return out

static func _bool_value(value:Variant,fallback:bool=false) -> bool:
	if value is bool: return value
	if value is int or value is float: return value!=0
	return fallback

static func _finite_number(value:Variant,fallback:float=0.0) -> float:
	if not (value is int or value is float): return fallback
	if not is_finite(float(value)): return fallback
	return float(value)

static func _claim_parts(value:Variant) -> Dictionary:
	var out:={"character":"","tool":""}
	if value is String:
		out.character=value
	elif value is Dictionary:
		var row:Dictionary=value
		out.character=row.get("character",row.get("character_id",row.get("id","")))
		out.tool=row.get("tool",row.get("tool_id",row.get("gear","")))
	return out

static func _normalize_claims(raw:Variant) -> Dictionary:
	var claims:Dictionary={}
	if raw is Dictionary:
		var source:Dictionary=raw
		for key in source.keys():
			var seat:=normalize_seat(key)
			if not seat.is_empty(): claims[seat]=source[key]
	elif raw is Array:
		var next_index:=0
		for item in raw:
			var direct_seat:=normalize_seat(item)
			if not direct_seat.is_empty():
				claims[direct_seat]={}
				continue
			var seat:=""
			if item is Dictionary:
				seat=normalize_seat(Dictionary(item).get("seat",Dictionary(item).get("pid","")))
			if seat.is_empty():
				while next_index<SEAT_ORDER.size() and claims.has(SEAT_ORDER[next_index]): next_index+=1
				if next_index>=SEAT_ORDER.size(): continue
				seat=String(SEAT_ORDER[next_index])
			claims[seat]=item
			var at:=SEAT_ORDER.find(seat)
			if at>=0: next_index=maxi(next_index,at+1)
	elif raw is int or raw is float:
		var count:=clampi(int(raw),0,PARTY_SIZE)
		for i in count: claims[SEAT_ORDER[i]]={}
	# Solo and hosted expeditions always have one authoritative human host seat.
	if not claims.has(SEAT_HOST): claims[SEAT_HOST]={}
	return claims

static func _first_unused_character(used:Dictionary) -> String:
	for id in CHARACTER_IDS:
		if not used.has(id): return String(id)
	return CHARACTER_TON

static func _make_roster_row(character:String,seat:String,human:bool,tool:String="") -> Dictionary:
	var profile:=character_profile(character)
	var selected_tool:=normalize_tool(tool,String(profile.preferred_tool))
	var bot:=not human
	return {
		"character":character,
		"seat":seat,
		"owner":"human" if human else "bot",
		"human":human,
		"bot":bot,
		"preferred_tool":String(profile.preferred_tool),
		"tool":selected_tool,
		"hp":BOT_MAX_HP,
		"max_hp":BOT_MAX_HP,
		"alive":true,
		"downed":false,
		"state":"" if human else STATE_FOLLOW,
		"command":"" if human else STATE_FOLLOW,
		"formation_index":CHARACTER_IDS.find(character),
		"heading":0.0,
		"action_state":{} if human else default_action_state(character,STATE_FOLLOW,selected_tool)
	}

# Derivation is deterministic and total: host is always a human, valid explicit
# claims win in seat order, duplicate/unknown claims fall back to the first free
# canonical character, and every empty network seat becomes exactly one bot.
# Accepted input shapes include {"host":"ton","p1":{"character":"khim"}},
# [{"seat":"p1","character":"khim"}], ["host","p1"], character arrays, or a count.
static func derive_roster(human_claims:Variant={},host_character:String=CHARACTER_TON) -> Array[Dictionary]:
	var claims:=_normalize_claims(human_claims)
	var character_by_seat:Dictionary={}
	var tool_by_seat:Dictionary={}
	var used:Dictionary={}
	for seat in SEAT_ORDER:
		if not claims.has(seat): continue
		var parts:=_claim_parts(claims[seat])
		var wanted:=normalize_character(parts.character)
		if not wanted.is_empty() and not used.has(wanted):
			character_by_seat[seat]=wanted
			used[wanted]=true
		var claimed_tool:=normalize_tool(parts.tool)
		if not claimed_tool.is_empty(): tool_by_seat[seat]=claimed_tool
	for seat in SEAT_ORDER:
		if not claims.has(seat) or character_by_seat.has(seat): continue
		var fallback:=normalize_character(host_character) if seat==SEAT_HOST else ""
		if fallback.is_empty() or used.has(fallback): fallback=_first_unused_character(used)
		character_by_seat[seat]=fallback
		used[fallback]=true
	var rows_by_character:Dictionary={}
	for seat in SEAT_ORDER:
		if not character_by_seat.has(seat): continue
		var human_character:=String(character_by_seat[seat])
		var human_tool:=String(tool_by_seat.get(seat,preferred_tool(human_character)))
		rows_by_character[human_character]=_make_roster_row(human_character,seat,true,human_tool)
	var vacant:Array[String]=[]
	for seat in SEAT_ORDER:
		if not character_by_seat.has(seat): vacant.append(String(seat))
	var vacancy_index:=0
	for character in CHARACTER_IDS:
		if used.has(character): continue
		if vacancy_index>=vacant.size(): break
		var bot_character:=String(character)
		rows_by_character[bot_character]=_make_roster_row(bot_character,vacant[vacancy_index],false,preferred_tool(bot_character))
		vacancy_index+=1
	var out:Array[Dictionary]=[]
	for character in CHARACTER_IDS:
		if rows_by_character.has(character): out.append(Dictionary(rows_by_character[character]).duplicate(true))
	return out

static func solo_roster(host_character:String=CHARACTER_TON) -> Array[Dictionary]:
	return derive_roster({SEAT_HOST:host_character},host_character)

static func host_roster(human_claims:Variant={},host_character:String=CHARACTER_TON) -> Array[Dictionary]:
	return derive_roster(human_claims,host_character)

static func make_runtime(human_claims:Variant={},origin:Vector3=Vector3.ZERO) -> RefCounted:
	var runtime:=new()
	runtime.configure(derive_roster(human_claims),origin)
	return runtime

static func _roster_rows(roster:Variant) -> Array:
	if roster is Array: return roster
	if roster is Dictionary and Dictionary(roster).get("members") is Array: return Dictionary(roster).members
	return []

static func validate_roster(roster:Variant) -> Array[String]:
	var errors:Array[String]=[]
	var rows:=_roster_rows(roster)
	if rows.size()!=PARTY_SIZE: errors.append("party-size")
	var seen_characters:Dictionary={}
	var seen_seats:Dictionary={}
	var humans:=0
	var host_human:=false
	for index in rows.size():
		var row:Variant=rows[index]
		if not row is Dictionary:
			errors.append("row-not-dictionary:"+str(index))
			continue
		var character:=normalize_character(Dictionary(row).get("character",Dictionary(row).get("id","")))
		if character.is_empty():
			errors.append("bad-character:"+str(index))
		elif seen_characters.has(character):
			errors.append("duplicate-character:"+character)
		else:
			seen_characters[character]=true
		var seat:=normalize_seat(Dictionary(row).get("seat",""))
		if seat.is_empty():
			errors.append("bad-seat:"+str(index))
		elif seen_seats.has(seat):
			errors.append("duplicate-seat:"+seat)
		else:
			seen_seats[seat]=true
		var owner:=str(Dictionary(row).get("owner","")).strip_edges().to_lower()
		var bot_flag:=_bool_value(Dictionary(row).get("bot"),owner=="bot")
		var human_flag:=_bool_value(Dictionary(row).get("human"),owner=="human")
		if owner.is_empty(): owner="bot" if bot_flag and not human_flag else "human"
		if owner not in ["human","bot"]: errors.append("bad-owner:"+str(index))
		if bot_flag==human_flag: errors.append("owner-flags:"+str(index))
		if owner=="bot" and not bot_flag: errors.append("owner-not-bot:"+str(index))
		if owner=="human" and not human_flag: errors.append("owner-not-human:"+str(index))
		if owner=="human" and human_flag:
			humans+=1
			if seat==SEAT_HOST: host_human=true
	for character in CHARACTER_IDS:
		if not seen_characters.has(character): errors.append("missing-character:"+String(character))
	if humans<1: errors.append("no-human")
	if not host_human: errors.append("host-not-human")
	return errors

# ---------- Human-only failure, vote, and gate accounting ----------
# Bot identity deliberately wins contradictory rows: a malformed `bot:true` row
# must never become a human life, vote, or gate participant.
static func row_is_bot(row:Variant) -> bool:
	if not row is Dictionary: return false
	var data:Dictionary=row
	var owner:=str(data.get("owner","")).strip_edges().to_lower()
	return owner=="bot" or _bool_value(data.get("bot"),false)

static func row_is_human(row:Variant) -> bool:
	if not row is Dictionary or row_is_bot(row): return false
	var data:Dictionary=row
	var owner:=str(data.get("owner","")).strip_edges().to_lower()
	return owner=="human" or _bool_value(data.get("human"),false)

static func human_rows(roster:Variant) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for row in _roster_rows(roster):
		if row is Dictionary and row_is_human(row):
			out.append(Dictionary(row).duplicate(true))
	return out

static func bot_rows(roster:Variant) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for row in _roster_rows(roster):
		if row is Dictionary and row_is_bot(row):
			out.append(Dictionary(row).duplicate(true))
	return out

static func human_count(roster:Variant) -> int:
	return human_rows(roster).size()

static func bot_count(roster:Variant) -> int:
	return bot_rows(roster).size()

static func row_incapacitated(row:Variant) -> bool:
	if not row is Dictionary: return true
	var data:Dictionary=row
	var hp:=_finite_number(data.get("hp"),1.0)
	var alive:=_bool_value(data.get("alive"),hp>0.0)
	var downed:=_bool_value(data.get("downed"),hp<=0.0)
	return downed or not alive or hp<=0.0

# A wipe is a human-only fact. Bots can be downed or recovering indefinitely;
# they neither keep the expedition alive nor make it fail.
static func team_failed(roster:Variant) -> bool:
	var humans:=0
	var standing:=0
	for row in _roster_rows(roster):
		if not row is Dictionary: continue
		var data:Dictionary=row
		if not row_is_human(data): continue
		humans+=1
		if not row_incapacitated(data): standing+=1
	return humans>0 and standing==0

static func _participant_tokens(participants:Variant) -> Dictionary:
	var tokens:Dictionary={}
	if participants is String:
		tokens[String(participants).strip_edges().to_lower()]=true
	elif participants is Array:
		for item in participants: tokens[str(item).strip_edges().to_lower()]=true
	elif participants is Dictionary:
		for key in Dictionary(participants).keys():
			if _bool_value(Dictionary(participants)[key],true): tokens[str(key).strip_edges().to_lower()]=true
	return tokens

static func _human_participants(roster:Variant,participants:Variant) -> Array[String]:
	var tokens:=_participant_tokens(participants)
	var counted:Dictionary={}
	var out:Array[String]=[]
	for row in _roster_rows(roster):
		if not row is Dictionary: continue
		var data:Dictionary=row
		if not row_is_human(data): continue
		var character:=normalize_character(data.get("character",""))
		var seat:=normalize_seat(data.get("seat",""))
		if character.is_empty() or counted.has(character): continue
		if tokens.has(character) or tokens.has(seat):
			counted[character]=true
			out.append(character)
	return out

static func count_human_votes(roster:Variant,votes:Variant) -> int:
	return _human_participants(roster,votes).size()

static func votes_required(roster:Variant) -> int:
	var count:=human_count(roster)
	return 0 if count<=0 else floori(float(count)/2.0)+1

static func vote_passes(roster:Variant,votes:Variant) -> bool:
	var needed:=votes_required(roster)
	return needed>0 and count_human_votes(roster,votes)>=needed

static func count_gate_presence(roster:Variant,present:Variant) -> int:
	return _human_participants(roster,present).size()

static func gate_count(roster:Variant,present:Variant) -> int:
	return count_gate_presence(roster,present)

static func gate_open(roster:Variant,present:Variant,needed:int=1) -> bool:
	return needed>0 and count_gate_presence(roster,present)>=mini(needed,PARTY_SIZE)

# ---------- Serializable primitive helpers ----------
static func vec3(value:Variant,fallback:Vector3=Vector3.ZERO) -> Vector3:
	if value is Vector3 and Vector3(value).is_finite(): return Vector3(value)
	if value is Array and Array(value).size()>=3:
		var row:Array=value
		if (row[0] is int or row[0] is float) and (row[1] is int or row[1] is float) and (row[2] is int or row[2] is float):
			var v:=Vector3(float(row[0]),float(row[1]),float(row[2]))
			if v.is_finite(): return v
	if value is Dictionary:
		var row:Dictionary=value
		if (row.get("x") is int or row.get("x") is float) and (row.get("y") is int or row.get("y") is float) and (row.get("z") is int or row.get("z") is float):
			var d:=Vector3(float(row.x),float(row.y),float(row.z))
			if d.is_finite(): return d
	return fallback

static func qfloat(value:float) -> float:
	var out:=snappedf(value,0.001)
	return 0.0 if absf(out)<0.0005 else out

static func pack_vec3(v:Vector3) -> Array:
	return [qfloat(v.x),qfloat(v.y),qfloat(v.z)]

static func json_safe(value:Variant) -> bool:
	match typeof(value):
		TYPE_NIL,TYPE_BOOL,TYPE_STRING,TYPE_STRING_NAME:
			return true
		TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			for item in Array(value):
				if not json_safe(item): return false
			return true
		TYPE_DICTIONARY:
			for key in Dictionary(value).keys():
				if not key is String: return false
				if not json_safe(Dictionary(value)[key]): return false
			return true
		_:
			return false

# ---------- Deterministic runtime state ----------
var members:Dictionary={}
var tick_count:=0
var clock:=0.0
var event_serial:=0

func configure(roster_rows:Variant=null,origin:Vector3=Vector3.ZERO) -> void:
	var rows:Variant=roster_rows
	if rows==null or (rows is Array and Array(rows).is_empty()): rows=derive_roster()
	if validate_roster(rows).size()>0: rows=derive_roster()
	members.clear()
	for character in CHARACTER_IDS:
		var source:Dictionary={}
		for row in _roster_rows(rows):
			if row is Dictionary and normalize_character(Dictionary(row).get("character",""))==character:
				source=Dictionary(row).duplicate(true)
				break
		var human:=_bool_value(source.get("human"),str(source.get("owner",""))=="human")
		var bot:=not human
		var profile:=character_profile(character)
		var clean:=source
		clean["character"]=character
		clean["seat"]=normalize_seat(source.get("seat",SEAT_HOST if human else "p1"))
		clean["owner"]="human" if human else "bot"
		clean["human"]=human
		clean["bot"]=bot
		clean["preferred_tool"]=String(profile.preferred_tool)
		clean["tool"]=normalize_tool(source.get("tool"),String(profile.preferred_tool))
		clean["formation_index"]=CHARACTER_IDS.find(character)
		var max_hp:=maxf(1.0,_finite_number(source.get("max_hp"),BOT_MAX_HP))
		clean["max_hp"]=max_hp
		clean["hp"]=clampf(_finite_number(source.get("hp"),max_hp),0.0,max_hp)
		clean["downed"]=_bool_value(source.get("downed"),float(clean.hp)<=0.0)
		clean["alive"]=_bool_value(source.get("alive"),float(clean.hp)>0.0) and not bool(clean.downed)
		if float(clean.hp)<=0.0:
			clean.downed=true
			clean.alive=false
		var fallback_position:=origin if human else origin+_formation_offset(int(clean.formation_index))
		clean["position"]=vec3(source.get("position"),fallback_position)
		clean["hold_position"]=vec3(source.get("hold_position"),Vector3(clean.position))
		clean["investigation_position"]=vec3(source.get("investigation_position"),Vector3(clean.position))
		clean["follow_target"]=normalize_character(source.get("follow_target",""))
		clean["command_target"]=str(source.get("command_target","")).left(64)
		clean["state"]=str(source.get("state",""))
		clean["command"]=str(source.get("command",""))
		if bot:
			clean.state=normalize_state(clean.state)
			if clean.state.is_empty(): clean.state=STATE_FOLLOW
			clean.command=normalize_command(clean.command)
			if clean.command.is_empty(): clean.command=STATE_FOLLOW
			var raw_action:Dictionary={}
			if source.get("action_state") is Dictionary: raw_action=Dictionary(source.action_state).duplicate(true)
			if source.has("heading") and not raw_action.has("heading"):
				raw_action["heading"]=source.heading
				raw_action["facing"]=source.heading
			clean["action_state"]=normalize_action_state(raw_action,character,clean.state,clean.tool)
			clean["heading"]=wrapf(_finite_number(Dictionary(clean.action_state).get("heading"),0.0),-PI,PI)
		else:
			clean.state=""
			clean.command=""
			clean["heading"]=wrapf(_finite_number(source.get("heading",source.get("yaw",0.0)),0.0),-PI,PI)
			clean["action_state"]={}
		for key in ["attack_clock","distract_clock","support_clock","investigate_clock","recovery_clock","recovered_clock","revive_progress"]:
			clean[key]=maxf(0.0,_finite_number(source.get(key),0.0))
		var progress:={}
		var source_progress:Variant=source.get("investigation_progress",{})
		if source_progress is Dictionary:
			for key in Dictionary(source_progress).keys():
				var label:=str(key).left(64)
				progress[label]=maxf(0.0,_finite_number(Dictionary(source_progress)[key],0.0))
		clean["investigation_progress"]=progress
		members[character]=clean
	tick_count=0
	clock=0.0
	event_serial=0

static func normalize_state(raw:Variant) -> String:
	if not raw is String: return ""
	var state:=String(raw).strip_edges().to_upper()
	return state if BOT_STATES.has(state) else ""

static func normalize_command(raw:Variant) -> String:
	if not raw is String: return ""
	var command:=String(raw).strip_edges().to_upper()
	return command if COMMAND_WHEEL_ORDER.has(command) else ""

static func _formation_offset(index:int) -> Vector3:
	var character:=String(CHARACTER_IDS[clampi(index,0,CHARACTER_IDS.size()-1)])
	var formation:Array=character_tendencies(character).get("formation",[0.0,0.0])
	return Vector3(float(formation[0]),0.0,float(formation[1]))

func roster() -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for character in CHARACTER_IDS:
		if members.has(character): out.append(Dictionary(members[character]).duplicate(true))
	return out

func member(character:Variant) -> Dictionary:
	var id:=normalize_character(character)
	if id.is_empty() or not members.has(id): return {}
	return Dictionary(members[id]).duplicate(true)

func bot_ids() -> Array[String]:
	var out:Array[String]=[]
	for character in CHARACTER_IDS:
		if members.has(character) and bool(Dictionary(members[character]).bot): out.append(String(character))
	return out

# Enemy target selection can use these as distraction candidates. Downed bots
# are omitted until their deterministic recovery completes.
func active_bot_ids() -> Array[String]:
	var out:Array[String]=[]
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		if bool(row.bot) and not row_incapacitated(row): out.append(String(character))
	return out

func human_ids() -> Array[String]:
	var out:Array[String]=[]
	for character in CHARACTER_IDS:
		if members.has(character) and bool(Dictionary(members[character]).human): out.append(String(character))
	return out

func position_of(character:Variant) -> Vector3:
	var id:=normalize_character(character)
	if id.is_empty() or not members.has(id): return Vector3.ZERO
	return Vector3(Dictionary(members[id]).position)

func is_team_failed() -> bool:
	return team_failed(roster())

func _character_for_seat_or_character(raw:Variant,human_only:bool=false) -> String:
	var direct:=normalize_character(raw)
	if not direct.is_empty() and members.has(direct):
		if human_only and not bool(Dictionary(members[direct]).human): return ""
		return direct
	var seat:=normalize_seat(raw)
	if seat.is_empty(): return ""
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		if row.seat==seat and (not human_only or bool(row.human)): return String(character)
	return ""

func update_human(character_or_seat:Variant,data:Dictionary) -> bool:
	var character:=_character_for_seat_or_character(character_or_seat,true)
	if character.is_empty() or not members.has(character): return false
	var row:Dictionary=members[character]
	_apply_human_update(row,data)
	return true

func set_member_tool(character:Variant,tool:Variant) -> bool:
	var id:=normalize_character(character)
	var selected:=normalize_tool(tool)
	if id.is_empty() or selected.is_empty() or not members.has(id): return false
	var row:Dictionary=members[id]
	row["tool"]=selected
	if bool(row.get("bot",false)) and row.get("action_state") is Dictionary:
		Dictionary(row.action_state)["tool"]=selected
	return true

func set_bot_tool(character:Variant,tool:Variant) -> bool:
	var id:=normalize_character(character)
	if id.is_empty() or not members.has(id) or not bool(Dictionary(members[id]).bot): return false
	return set_member_tool(id,tool)

func apply_damage(character:Variant,amount:Variant) -> bool:
	var id:=normalize_character(character)
	if id.is_empty() or not members.has(id): return false
	var row:Dictionary=members[id]
	if bool(row.bot) and bool(row.downed): return true
	var cut:=clampf(_finite_number(amount,0.0),0.0,500.0)
	row.hp=maxf(0.0,float(row.hp)-cut)
	if float(row.hp)<=0.0:
		row.alive=false
		row.downed=true
		row.revive_progress=0.0
		if bool(row.bot):
			row.state=STATE_DOWNED
			row.recovery_clock=0.0
			row.attack_clock=0.0
			row.distract_clock=0.0
			row.support_clock=0.0
			row.investigate_clock=0.0
			_write_action_state(row,STATE_DOWNED,"",0.0,0.0)
	return true

func set_command(character:Variant,order:Variant,data:Variant={}) -> bool:
	var id:=normalize_character(character)
	var command:=normalize_command(order)
	if id.is_empty() or command.is_empty() or not members.has(id): return false
	var row:Dictionary=members[id]
	if not bool(row.bot): return false
	row.command=command
	if command==COMMAND_FOLLOW:
		var target:=""
		if data is Dictionary: target=_character_for_seat_or_character(Dictionary(data).get("target",""),true)
		row.follow_target=target
	elif command==COMMAND_HOLD:
		if data is Dictionary and Dictionary(data).has("position"):
			row.hold_position=vec3(Dictionary(data).position,Vector3(row.position))
		else:
			row.hold_position=Vector3(row.position)
	elif command==COMMAND_AID:
		var aid_target:=""
		if data is Dictionary: aid_target=_character_for_seat_or_character(Dictionary(data).get("target",""),true)
		row.command_target=aid_target
	elif command==COMMAND_INVESTIGATE:
		if data is Dictionary:
			row.command_target=str(Dictionary(data).get("target",Dictionary(data).get("id",""))).left(64)
			if Dictionary(data).has("position"): row.investigation_position=vec3(Dictionary(data).position,Vector3(row.position))
	return true

func command_all(order:Variant,data:Variant={}) -> int:
	var changed:=0
	for character in bot_ids():
		if set_command(character,order,data): changed+=1
	return changed

func _apply_human_update(row:Dictionary,data:Dictionary) -> void:
	var old_position:=Vector3(row.position)
	var explicit_heading:=data.has("heading") or data.has("yaw") or data.has("facing")
	if explicit_heading:
		row.heading=wrapf(_finite_number(data.get("heading",data.get("yaw",data.get("facing",row.heading))),float(row.heading)),-PI,PI)
	if data.has("position") or data.has("pos"):
		row.position=vec3(data.get("position",data.get("pos")),Vector3(row.position))
		if not explicit_heading:
			var travel:=Vector3(row.position)-old_position
			travel.y=0.0
			if travel.length_squared()>0.0004:
				# Network poses often omit yaw. Infer the least surprising heading
				# from motion, then hold it while the human stands still.
				row.heading=atan2(-travel.x,-travel.z)
	var explicit_downed:=data.has("downed")
	var explicit_alive:=data.has("alive")
	if data.has("hp"):
		row.hp=clampf(_finite_number(data.hp,float(row.hp)),0.0,float(row.max_hp))
	var next_downed:=bool(row.downed)
	var next_alive:=bool(row.alive)
	if explicit_downed: next_downed=bool(data.downed)
	if explicit_alive: next_alive=bool(data.alive)
	if float(row.hp)<=0.0:
		# `hp:0` is the authoritative downed form even when the sender omits flags.
		row.hp=0.0
		next_alive=false
		next_downed=true
	else:
		if explicit_downed:
			if next_downed:
				next_alive=false
			elif not explicit_alive:
				next_alive=true
		elif not explicit_alive:
			# Existing co-op rows often carry hp without explicit flags. Positive hp
			# therefore means standing unless the sender explicitly says otherwise.
			next_downed=false
			next_alive=true
		if explicit_alive:
			if not next_alive:
				next_downed=true
			elif not explicit_downed:
				next_downed=false
	# A contradictory downed+alive packet resolves in favor of downed; host code
	# can clear the state explicitly with downed=false and positive hp.
	if next_downed: next_alive=false
	if not next_downed and next_alive: row.revive_progress=0.0
	row.downed=next_downed
	row.alive=next_alive

func _ingest_humans(raw:Variant) -> void:
	var rows:Array=[]
	if raw is Array:
		rows=raw
	elif raw is Dictionary:
		for key in Dictionary(raw).keys():
			var value:Variant=Dictionary(raw)[key]
			var item:Dictionary=value.duplicate(true) if value is Dictionary else {"position":value}
			if not item.has("character") and not item.has("seat"):
				if canonical_character(key): item.character=String(key)
				elif normalize_seat(key)!="": item.seat=String(key)
			rows.append(item)
	for item in rows:
		if not item is Dictionary: continue
		var data:Dictionary=item
		var character:=_character_for_seat_or_character(data.get("character",""),true)
		if character.is_empty() and data.has("seat"): character=_character_for_seat_or_character(data.seat,true)
		if character.is_empty() or not members.has(character): continue
		_apply_human_update(Dictionary(members[character]),data)

func _enemy_rows(raw:Variant) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	var rows:Array=[]
	if raw is Array:
		rows=raw
	elif raw is Dictionary:
		var keys:=Dictionary(raw).keys()
		keys.sort()
		for key in keys:
			var value:Variant=Dictionary(raw)[key]
			var item:Dictionary=value.duplicate(true) if value is Dictionary else {"position":value}
			if not item.has("id"): item.id=str(key)
			rows.append(item)
	var index:=0
	for item in rows:
		index+=1
		if not item is Dictionary: continue
		var source:Dictionary=item
		var position:=vec3(source.get("position",source.get("pos")),Vector3.INF)
		if not position.is_finite(): continue
		var hp:=_finite_number(source.get("hp"),1.0)
		if hp<=0.0 or not _bool_value(source.get("active"),true): continue
		var id:=str(source.get("id","enemy-"+str(index))).left(64)
		out.append({"id":id,"position":position,"hp":hp,"threat":maxf(0.0,_finite_number(source.get("threat"),1.0))})
	out.sort_custom(func(a,b): return str(a.id)<str(b.id))
	return out

func _investigation_rows(raw:Variant) -> Array[Dictionary]:
	var rows:Array=[]
	if raw is Array:
		rows=raw
	elif raw is Dictionary:
		var source:Dictionary=raw
		if source.has("position") or source.has("pos") or source.has("id"):
			rows=[source]
		else:
			var keys:=source.keys()
			keys.sort()
			for key in keys:
				var value:Variant=source[key]
				var item:Dictionary=value.duplicate(true) if value is Dictionary else {"position":value}
				if not item.has("id"): item.id=str(key)
				rows.append(item)
	var out:Array[Dictionary]=[]
	var index:=0
	for item in rows:
		index+=1
		if not item is Dictionary: continue
		var source:Dictionary=item
		var position:=vec3(source.get("position",source.get("pos")),Vector3.INF)
		if not position.is_finite(): continue
		var id:=str(source.get("id","site-"+str(index))).left(64)
		out.append({"id":id,"position":position,"radius":maxf(0.5,_finite_number(source.get("radius"),INVESTIGATE_RANGE))})
	out.sort_custom(func(a,b): return str(a.id)<str(b.id))
	return out

func tick(dt:float,context:Variant={}) -> Array[Dictionary]:
	var events:Array[Dictionary]=[]
	if not is_finite(dt) or dt<=0.0: return events
	var step:=dt
	tick_count+=1
	clock+=step
	var input:Dictionary=context if context is Dictionary else {}
	_ingest_humans(input.get("humans",input.get("players",[])))
	var enemies:=_enemy_rows(input.get("enemies",[]))
	var investigations:=_investigation_rows(input.get("investigations",input.get("investigation",[])))
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		if bool(row.bot): _tick_bot(row,step,enemies,investigations,events)
	return events

func _push_event(events:Array[Dictionary],type:String,character:String,extra:Dictionary={}) -> void:
	event_serial+=1
	var event:Dictionary={"type":type,"character":character,"seq":event_serial,"tick":tick_count}
	for key in extra.keys(): event[key]=extra[key]
	events.append(event)

func _transition(row:Dictionary,next_state:String,events:Array[Dictionary]) -> void:
	if str(row.state)==next_state: return
	row.state=next_state
	_push_event(events,"state",String(row.character),{"state":next_state,"position":pack_vec3(Vector3(row.position))})

func _human_row_for_seat(seat:String) -> Dictionary:
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		if bool(row.human) and row.seat==seat: return row
	return {}

func _leader_character() -> String:
	for seat in SEAT_ORDER:
		var row:=_human_row_for_seat(seat)
		if not row.is_empty() and not row_incapacitated(row): return String(row.character)
	for character in CHARACTER_IDS:
		if members.has(character) and bool(Dictionary(members[character]).human): return String(character)
	return ""

func _aid_target_character() -> String:
	for seat in SEAT_ORDER:
		var row:=_human_row_for_seat(seat)
		if not row.is_empty() and row_incapacitated(row): return String(row.character)
	for seat in SEAT_ORDER:
		var row:=_human_row_for_seat(seat)
		if not row.is_empty() and float(row.hp)<float(row.max_hp)*AID_HP_FRACTION: return String(row.character)
	return ""

# Autonomous aid is deliberately small: one active bot helps while the rest
# keep following, investigating, or distracting enemies. Khim's medic tendency
# weights the choice without giving bots extra player authority.
func _primary_aid_bot(target_character:String) -> String:
	if target_character.is_empty() or not members.has(target_character): return ""
	var target:Dictionary=members[target_character]
	var target_position:=Vector3(target.position)
	var best:=""
	var best_score:=INF
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		if not bool(row.bot) or row_incapacitated(row) or float(row.recovered_clock)>0.0: continue
		var bias:=float(character_tendencies(character).get("aid_bias",1.0))
		var score:=Vector3(row.position).distance_to(target_position)/maxf(0.1,bias)
		if score<best_score:
			best_score=score
			best=String(character)
	return best

func _nearest_enemy(position:Vector3,enemies:Array[Dictionary],anchor:Vector3) -> Dictionary:
	var best:Dictionary={}
	var best_distance:=INF
	for enemy in enemies:
		var enemy_pos:=Vector3(enemy.position)
		var bot_distance:=position.distance_to(enemy_pos)
		var anchor_distance:=anchor.distance_to(enemy_pos) if anchor.is_finite() else INF
		if bot_distance>DEFEND_RADIUS and anchor_distance>DEFEND_RADIUS: continue
		var score:=minf(bot_distance,anchor_distance)/maxf(0.01,float(enemy.get("threat",1.0)))
		if score<best_distance:
			best_distance=score
			best=enemy
	return best

func _action_state(row:Dictionary) -> Dictionary:
	if not row.get("action_state") is Dictionary:
		row["action_state"]=default_action_state(row.get("character",""),row.get("state",STATE_FOLLOW),row.get("tool",""))
	return Dictionary(row.action_state)

func _face_angle(row:Dictionary,angle:float,dt:float,rate:float=BOT_TURN_RATE) -> void:
	var action:=_action_state(row)
	var weight:=1.0-exp(-maxf(dt,0.0)*rate) if dt>0.0 else 1.0
	action.facing=wrapf(lerp_angle(float(action.facing),angle,clampf(weight,0.0,1.0)),-PI,PI)

func _face_position(row:Dictionary,target:Vector3,dt:float,rate:float=BOT_TURN_RATE) -> void:
	var delta:=target-Vector3(row.position)
	delta.y=0.0
	if delta.length_squared()<=0.0004: return
	_face_angle(row,atan2(-delta.x,-delta.z),dt,rate)

# Movement deliberately arrives beside a mark rather than snapping onto it. The
# return value is measured ground speed for animation metadata, not a gameplay
# reward or physics impulse.
func _move_toward(row:Dictionary,target:Vector3,dt:float,speed:float=BOT_SPEED,arrive_radius:float=0.055) -> float:
	var position:=Vector3(row.position)
	var delta:=target-position
	var distance:=delta.length()
	if distance<=arrive_radius or dt<=0.0: return 0.0
	var remaining:=distance-arrive_radius
	var approach_scale:=clampf(remaining/1.35,0.28,1.0)
	var travel:=minf(remaining,speed*approach_scale*dt)
	if travel<=0.0001: return 0.0
	row.position=position+delta.normalized()*travel
	var flat:=delta
	flat.y=0.0
	if flat.length_squared()>0.0004:
		_face_angle(row,atan2(-flat.x,-flat.z),dt,BOT_TURN_RATE)
	return travel/dt

func _follow_character(row:Dictionary) -> String:
	var target_character:=normalize_character(row.get("follow_target",""))
	if target_character.is_empty() or not members.has(target_character) or not bool(Dictionary(members[target_character]).human) or row_incapacitated(members[target_character]):
		target_character=_leader_character()
	return target_character

func _formation_world_offset(row:Dictionary,heading:float) -> Vector3:
	return _formation_offset(int(row.formation_index)).rotated(Vector3.UP,heading)

func _follow_anchor(row:Dictionary) -> Vector3:
	var target_character:=_follow_character(row)
	if target_character.is_empty() or not members.has(target_character): return Vector3(row.position)
	var human:Dictionary=members[target_character]
	return Vector3(human.position)+_formation_world_offset(row,float(human.get("heading",0.0)))

# Deterministic separation is target-space only. It keeps companions apart
# without physics, randomness, or network divergence.
func _spaced_target(row:Dictionary,target:Vector3) -> Vector3:
	var adjusted:=target
	for character in CHARACTER_IDS:
		if String(character)==String(row.character) or not members.has(character): continue
		var other:Dictionary=members[character]
		if bool(other.bot) and row_incapacitated(other): continue
		var delta:=adjusted-Vector3(other.position)
		delta.y=0.0
		var distance:=delta.length()
		if distance>=BOT_PERSONAL_SPACE: continue
		var direction:=delta.normalized() if distance>0.001 else Vector3(1.0 if int(row.formation_index)%2==0 else -1.0,0.0,0.0)
		adjusted+=direction*(BOT_PERSONAL_SPACE-distance)*0.65
	return adjusted

func _write_action_state(row:Dictionary,state:String,target:String,speed:float,dt:float) -> void:
	var action:=_action_state(row)
	var tendencies:=character_tendencies(row.get("character",""))
	var moving:=speed>0.03
	var scan_weight:=0.0
	var scan_rate_mult:=1.0
	match state:
		STATE_FOLLOW:
			scan_weight=0.34 if moving else 0.82
			scan_rate_mult=1.0
		STATE_HOLD:
			scan_weight=0.48 if moving else 1.0
			scan_rate_mult=0.78
		STATE_DEFEND:
			scan_weight=0.16
			scan_rate_mult=1.35
		STATE_INVESTIGATE:
			scan_weight=0.22
			scan_rate_mult=0.82
		STATE_AID:
			scan_weight=0.10
			scan_rate_mult=0.66
		STATE_RECOVERED:
			scan_weight=0.92
			scan_rate_mult=1.18
		STATE_DOWNED:
			scan_weight=0.0
			scan_rate_mult=0.0
	if scan_weight>0.0 and dt>0.0:
		action.scan_phase=wrapf(float(action.scan_phase)+dt*float(tendencies.get("scan_rate",0.7))*scan_rate_mult,0.0,TAU)
	action.scan=sin(float(action.scan_phase))*float(tendencies.get("scan_arc",0.6))*scan_weight
	action.kind=state.to_lower()
	match state:
		STATE_FOLLOW,STATE_HOLD:
			action.posture=POSTURE_MOVE if moving else POSTURE_SCAN
		STATE_DEFEND:
			action.posture=POSTURE_DEFEND
		STATE_INVESTIGATE:
			action.posture=POSTURE_INVESTIGATE
		STATE_AID:
			action.posture=POSTURE_AID
		STATE_DOWNED:
			action.posture=POSTURE_DOWNED
		STATE_RECOVERED:
			action.posture=POSTURE_RECOVERED
	action.target=target.left(64)
	action.tool=String(row.tool)
	action.moving=moving
	action.speed=maxf(0.0,speed)
	action.detail=str(tendencies.get("detail","companion"))
	action.heading=wrapf(float(action.facing)+float(action.scan),-PI,PI)
	row.heading=float(action.heading)
	row.action_state=action

func _should_defend(row:Dictionary,enemy:Dictionary,desired:String,anchor:Vector3) -> bool:
	if enemy.is_empty() or desired==STATE_AID: return false
	if desired==STATE_FOLLOW or desired==STATE_HOLD: return true
	var enemy_pos:=Vector3(enemy.position)
	var bias:=float(character_tendencies(row.get("character","")).get("defend_bias",1.0))
	var bot_close:=Vector3(row.position).distance_to(enemy_pos)<3.2+2.0*bias
	var leader_close:=anchor.is_finite() and anchor.distance_to(enemy_pos)<2.8+1.2*bias
	return bot_close or leader_close

func _resolve_aid_target(row:Dictionary,urgent_target:String) -> String:
	var target_character:=_character_for_seat_or_character(row.get("command_target",""),true)
	if target_character.is_empty(): target_character=urgent_target
	if target_character.is_empty(): target_character=_leader_character()
	return target_character

func _tick_bot(row:Dictionary,dt:float,enemies:Array[Dictionary],investigations:Array[Dictionary],events:Array[Dictionary]) -> void:
	var character:=String(row.character)
	if bool(row.downed) or float(row.hp)<=0.0:
		row.downed=true
		row.alive=false
		_transition(row,STATE_DOWNED,events)
		row.recovery_clock=float(row.recovery_clock)+dt
		if float(row.recovery_clock)>=BOT_RECOVERY_SECONDS:
			row.hp=minf(BOT_RECOVER_HP,float(row.max_hp))
			row.alive=true
			row.downed=false
			row.recovery_clock=0.0
			row.recovered_clock=RECOVERED_SECONDS
			_transition(row,STATE_RECOVERED,events)
			_push_event(events,"recovered",character,{"hp":qfloat(float(row.hp)),"position":pack_vec3(Vector3(row.position))})
			_write_action_state(row,STATE_RECOVERED,"",0.0,dt)
		else:
			_write_action_state(row,STATE_DOWNED,"",0.0,dt)
		return
	if float(row.recovered_clock)>0.0:
		_transition(row,STATE_RECOVERED,events)
		row.recovered_clock=maxf(0.0,float(row.recovered_clock)-dt)
		if float(row.recovered_clock)<=0.0: _transition(row,String(row.command),events)
		_write_action_state(row,normalize_state(row.state),"",0.0,dt)
		return
	var leader:=_leader_character()
	var anchor:=Vector3(row.position)
	if not leader.is_empty() and members.has(leader): anchor=Vector3(Dictionary(members[leader]).position)
	var urgent_aid:=_aid_target_character()
	var enemy:=_nearest_enemy(Vector3(row.position),enemies,anchor)
	var desired:=normalize_command(row.command)
	if desired.is_empty(): desired=STATE_FOLLOW
	if not urgent_aid.is_empty() and (desired==STATE_AID or character==_primary_aid_bot(urgent_aid)): desired=STATE_AID
	elif _should_defend(row,enemy,desired,anchor): desired=STATE_DEFEND
	_transition(row,desired,events)
	var speed:=0.0
	var action_target:=""
	match desired:
		STATE_FOLLOW:
			action_target=_follow_character(row)
			speed=_move_toward(row,_spaced_target(row,_follow_anchor(row)),dt,BOT_SPEED,FOLLOW_ARRIVE_RADIUS)
			if speed<=0.03 and not action_target.is_empty() and members.has(action_target):
				_face_angle(row,float(Dictionary(members[action_target]).get("heading",0.0)),dt,2.4)
		STATE_HOLD:
			speed=_move_toward(row,Vector3(row.hold_position),dt,BOT_SPEED,0.12)
		STATE_AID:
			action_target=_resolve_aid_target(row,urgent_aid)
			if not action_target.is_empty(): speed=_tick_aid(row,dt,action_target,events)
		STATE_INVESTIGATE:
			var site:=_nearest_investigation(row,investigations)
			if not site.is_empty():
				action_target=str(site.id)
				speed=_tick_investigate(row,dt,site,events)
		STATE_DEFEND:
			if not enemy.is_empty():
				action_target=str(enemy.id)
				speed=_tick_defend(row,dt,enemy,events)
	_write_action_state(row,desired,action_target,speed,dt)

func _tick_aid(row:Dictionary,dt:float,target_character:String,events:Array[Dictionary]) -> float:
	if target_character.is_empty() or not members.has(target_character): return 0.0
	var target:Dictionary=members[target_character]
	var target_position:=Vector3(target.position)
	var downed_now:=row_incapacitated(target)
	var focus:=target_position
	if not downed_now:
		var side:=1.0 if _formation_offset(int(row.formation_index)).x>=0.0 else -1.0
		focus+=Vector3(side*0.62,0.0,0.48).rotated(Vector3.UP,float(target.get("heading",0.0)))
	var speed:=_move_toward(row,focus,dt,BOT_SPEED,0.16)
	_face_position(row,target_position,dt,7.0)
	if Vector3(row.position).distance_to(target_position)>AID_RANGE:
		row.support_clock=0.0
		return speed
	if not downed_now and float(target.hp)>=float(target.max_hp)-0.001:
		row.support_clock=0.0
		return speed
	row.support_clock=float(row.support_clock)+dt
	while float(row.support_clock)+0.000001>=BOT_SUPPORT_INTERVAL:
		row.support_clock=float(row.support_clock)-BOT_SUPPORT_INTERVAL
		var downed:=row_incapacitated(target)
		var amount:=BOT_REVIVE_AMOUNT if downed else BOT_SUPPORT_AMOUNT
		var type:="revive" if downed else "support"
		var completed:=false
		if downed:
			target.revive_progress=float(target.get("revive_progress",0.0))+amount
			if float(target.revive_progress)>=HUMAN_REVIVE_HP:
				target.hp=minf(float(target.max_hp),HUMAN_REVIVE_HP)
				target.alive=true
				target.downed=false
				target.revive_progress=0.0
				completed=true
		else:
			target.hp=minf(float(target.max_hp),float(target.hp)+amount)
		_push_event(events,type,String(row.character),{
			"target":target_character,
			"amount":qfloat(amount),
			"tool":String(row.tool),
			"posture":POSTURE_AID,
			"completed":completed,
			"target_hp":qfloat(float(target.hp))
		})
	return speed

func _nearest_investigation(row:Dictionary,investigations:Array[Dictionary]) -> Dictionary:
	var wanted:=str(row.get("command_target",""))
	if not wanted.is_empty():
		for site in investigations:
			if str(site.id)==wanted: return site
		return {"id":wanted,"position":Vector3(row.investigation_position),"radius":INVESTIGATE_RANGE}
	var best:Dictionary={}
	var best_distance:=INF
	for site in investigations:
		var distance:=Vector3(row.position).distance_to(Vector3(site.position))
		if distance<best_distance:
			best_distance=distance
			best=site
	return best

func _tick_investigate(row:Dictionary,dt:float,site:Dictionary,events:Array[Dictionary]) -> float:
	if site.is_empty():
		row.investigate_clock=0.0
		return 0.0
	var speed:=_move_toward(row,Vector3(site.position),dt,BOT_SPEED,0.22)
	_face_position(row,Vector3(site.position),dt,6.0)
	if Vector3(row.position).distance_to(Vector3(site.position))>float(site.radius):
		row.investigate_clock=0.0
		return speed
	var progress:Dictionary=row.investigation_progress
	var id:=str(site.id)
	var before:=float(progress.get(id,0.0))
	if before>=BOT_INVESTIGATION_CAP-0.001:
		row.investigate_clock=0.0
		return speed
	row.investigate_clock=float(row.investigate_clock)+dt
	while float(row.investigate_clock)+0.000001>=INVESTIGATE_INTERVAL:
		row.investigate_clock=float(row.investigate_clock)-INVESTIGATE_INTERVAL
		before=float(progress.get(id,0.0))
		if before>=BOT_INVESTIGATION_CAP-0.001: break
		var bias:=float(character_tendencies(row.get("character","")).get("investigate_bias",1.0))
		var amount:=0.72*bias
		if String(row.preferred_tool)=="thread" and String(row.tool)=="thread": amount*=1.18
		amount=minf(amount,BOT_INVESTIGATION_CAP-before)
		progress[id]=before+amount
		row.investigation_progress=progress
		_push_event(events,"investigate",String(row.character),{
			"target":id,
			"amount":qfloat(amount),
			"progress":qfloat(float(progress[id])),
			"cap":qfloat(BOT_INVESTIGATION_CAP),
			"tool":String(row.tool),
			"posture":POSTURE_INVESTIGATE,
			"assistance_only":true,
			"player_progress":false,
			"completed":false
		})
	return speed

func _tick_defend(row:Dictionary,dt:float,enemy:Dictionary,events:Array[Dictionary]) -> float:
	if enemy.is_empty(): return 0.0
	var enemy_pos:=Vector3(enemy.position)
	var speed:=0.0
	if Vector3(row.position).distance_to(enemy_pos)>5.0:
		speed=_move_toward(row,enemy_pos,dt,BOT_SPEED,0.28)
	_face_position(row,enemy_pos,dt,9.0)
	row.attack_clock=float(row.attack_clock)+dt
	row.distract_clock=float(row.distract_clock)+dt
	while float(row.distract_clock)+0.000001>=BOT_DISTRACT_INTERVAL:
		row.distract_clock=float(row.distract_clock)-BOT_DISTRACT_INTERVAL
		_push_event(events,"distract",String(row.character),{
			"target":str(enemy.id),
			"seconds":qfloat(BOT_DISTRACT_SECONDS),
			"position":pack_vec3(Vector3(row.position)),
			"tool":String(row.tool),
			"posture":POSTURE_DEFEND
		})
	while float(row.attack_clock)+0.000001>=BOT_ATTACK_INTERVAL:
		row.attack_clock=float(row.attack_clock)-BOT_ATTACK_INTERVAL
		_push_event(events,"damage",String(row.character),{
			"target":str(enemy.id),
			"amount":bot_damage(String(row.character),String(row.tool)),
			"tool":String(row.tool),
			"posture":POSTURE_DEFEND
		})
	return speed

# ---------- Snapshot / save / network restoration ----------
func snapshot() -> Dictionary:
	var rows:Array=[]
	for character in CHARACTER_IDS:
		if not members.has(character): continue
		var row:Dictionary=members[character]
		var progress:={}
		for key in Dictionary(row.investigation_progress).keys():
			progress[str(key)]=qfloat(_finite_number(Dictionary(row.investigation_progress)[key],0.0))
		rows.append({
			"character":String(row.character),
			"seat":String(row.seat),
			"owner":String(row.owner),
			"human":bool(row.human),
			"bot":bool(row.bot),
			"preferred_tool":String(row.preferred_tool),
			"tool":String(row.tool),
			"hp":qfloat(float(row.hp)),
			"max_hp":qfloat(float(row.max_hp)),
			"alive":bool(row.alive),
			"downed":bool(row.downed),
			"state":String(row.state),
			"command":String(row.command),
			"formation_index":int(row.formation_index),
			"heading":qfloat(float(row.get("heading",0.0))),
			"action_state":{} if bool(row.human) else pack_action_state(row.get("action_state",{}),row.get("character",""),row.get("state",STATE_FOLLOW),row.get("tool","")),
			"position":pack_vec3(Vector3(row.position)),
			"hold_position":pack_vec3(Vector3(row.hold_position)),
			"investigation_position":pack_vec3(Vector3(row.investigation_position)),
			"follow_target":String(row.follow_target),
			"command_target":String(row.command_target),
			"attack_clock":qfloat(float(row.attack_clock)),
			"distract_clock":qfloat(float(row.distract_clock)),
			"support_clock":qfloat(float(row.support_clock)),
			"investigate_clock":qfloat(float(row.investigate_clock)),
			"recovery_clock":qfloat(float(row.recovery_clock)),
			"recovered_clock":qfloat(float(row.recovered_clock)),
			"revive_progress":qfloat(float(row.revive_progress)),
			"investigation_progress":progress
		})
	return {"kind":SNAPSHOT_KIND,"version":SNAPSHOT_VERSION,"tick":tick_count,"clock":qfloat(clock),"event_serial":event_serial,"members":rows}

func save_snapshot() -> Dictionary:
	return snapshot()

func network_snapshot() -> Dictionary:
	return snapshot()

static func sanitize_snapshot(raw:Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var source:Dictionary=raw
	if str(source.get("kind",""))!=SNAPSHOT_KIND or int(_finite_number(source.get("version"),0.0))!=SNAPSHOT_VERSION: return {}
	var rows:Variant=source.get("members",[])
	if validate_roster(rows).size()>0: return {}
	var by_character:Dictionary={}
	for item in Array(rows):
		var row:Dictionary=item
		by_character[normalize_character(row.character)]=row
	var clean_rows:Array=[]
	for character in CHARACTER_IDS:
		var row:Dictionary=by_character[character]
		var human:=_bool_value(row.get("human"),str(row.get("owner",""))=="human")
		var bot:=not human
		var profile:=character_profile(character)
		var max_hp:=clampf(_finite_number(row.get("max_hp"),BOT_MAX_HP),1.0,1000.0)
		var hp:=clampf(_finite_number(row.get("hp"),max_hp),0.0,max_hp)
		var position:=vec3(row.get("position"),Vector3.ZERO)
		position.x=clampf(position.x,-10000.0,10000.0)
		position.y=clampf(position.y,-1000.0,1000.0)
		position.z=clampf(position.z,-10000.0,10000.0)
		var hold:=vec3(row.get("hold_position"),position)
		hold.x=clampf(hold.x,-10000.0,10000.0)
		hold.y=clampf(hold.y,-1000.0,1000.0)
		hold.z=clampf(hold.z,-10000.0,10000.0)
		var investigation:=vec3(row.get("investigation_position"),position)
		investigation.x=clampf(investigation.x,-10000.0,10000.0)
		investigation.y=clampf(investigation.y,-1000.0,1000.0)
		investigation.z=clampf(investigation.z,-10000.0,10000.0)
		var state:=normalize_state(row.get("state",""))
		var command:=normalize_command(row.get("command",""))
		if human:
			state=""
			command=""
		else:
			if state.is_empty(): state=STATE_FOLLOW
			if command.is_empty(): command=STATE_FOLLOW
		var progress:={}
		var old_progress:Variant=row.get("investigation_progress",{})
		if old_progress is Dictionary:
			for key in Dictionary(old_progress).keys():
				var label:=str(key).left(64)
				progress[label]=clampf(_finite_number(Dictionary(old_progress)[key],0.0),0.0,1000000.0)
		var downed:=_bool_value(row.get("downed"),hp<=0.0)
		var alive:=_bool_value(row.get("alive"),hp>0.0) and not downed
		if hp<=0.0:
			downed=true
			alive=false
		var action:Dictionary={}
		var heading:=wrapf(_finite_number(row.get("heading",row.get("yaw",0.0)),0.0),-PI,PI)
		if bot:
			var raw_action:Dictionary={}
			if row.get("action_state") is Dictionary: raw_action=Dictionary(row.action_state).duplicate(true)
			if row.has("heading") and not raw_action.has("heading"):
				raw_action["heading"]=row.heading
				raw_action["facing"]=row.heading
			action=normalize_action_state(raw_action,character,state,row.get("tool",profile.preferred_tool))
			heading=float(action.heading)
		clean_rows.append({
			"character":character,
			"seat":normalize_seat(row.get("seat","")),
			"owner":"human" if human else "bot",
			"human":human,
			"bot":bot,
			"preferred_tool":String(profile.preferred_tool),
			"tool":normalize_tool(row.get("tool"),String(profile.preferred_tool)),
			"hp":qfloat(hp),
			"max_hp":qfloat(max_hp),
			"alive":alive,
			"downed":downed,
			"state":state,
			"command":command,
			"formation_index":CHARACTER_IDS.find(character),
			"heading":qfloat(heading),
			"action_state":pack_action_state(action,character,state,row.get("tool",profile.preferred_tool)) if bot else {},
			"position":pack_vec3(position),
			"hold_position":pack_vec3(hold),
			"investigation_position":pack_vec3(investigation),
			"follow_target":normalize_character(row.get("follow_target","")),
			"command_target":str(row.get("command_target","")).left(64),
			"attack_clock":clampf(_finite_number(row.get("attack_clock"),0.0),0.0,60.0),
			"distract_clock":clampf(_finite_number(row.get("distract_clock"),0.0),0.0,60.0),
			"support_clock":clampf(_finite_number(row.get("support_clock"),0.0),0.0,60.0),
			"investigate_clock":clampf(_finite_number(row.get("investigate_clock"),0.0),0.0,60.0),
			"recovery_clock":clampf(_finite_number(row.get("recovery_clock"),0.0),0.0,60.0),
			"recovered_clock":clampf(_finite_number(row.get("recovered_clock"),0.0),0.0,60.0),
			"revive_progress":clampf(_finite_number(row.get("revive_progress"),0.0),0.0,1000.0),
			"investigation_progress":progress
		})
	return {
		"kind":SNAPSHOT_KIND,
		"version":SNAPSHOT_VERSION,
		"tick":clampi(int(_finite_number(source.get("tick"),0.0)),0,2000000000),
		"clock":clampf(_finite_number(source.get("clock"),0.0),0.0,1000000.0),
		"event_serial":clampi(int(_finite_number(source.get("event_serial"),0.0)),0,2000000000),
		"members":clean_rows
	}

func restore_snapshot(raw:Variant) -> bool:
	var clean:=sanitize_snapshot(raw)
	if clean.is_empty(): return false
	var next_members:Dictionary={}
	for item in Array(clean.members):
		var row:Dictionary=Dictionary(item).duplicate(true)
		row.position=vec3(row.get("position"),Vector3.ZERO)
		row.hold_position=vec3(row.get("hold_position"),Vector3(row.position))
		row.investigation_position=vec3(row.get("investigation_position"),Vector3(row.position))
		next_members[String(row.character)]=row
	members=next_members
	tick_count=int(clean.tick)
	clock=float(clean.clock)
	event_serial=int(clean.event_serial)
	return true

static func make_from_snapshot(raw:Variant) -> RefCounted:
	var runtime:=new()
	if not runtime.restore_snapshot(raw): return null
	return runtime
