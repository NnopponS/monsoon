extends RefCounted
## Pure, deterministic document-evidence workspace reducer.
## Rendering code may adapt mouse, touch, keyboard or controller input to these
## commands, but the workspace itself stays JSON-safe and headlessly testable.
const VERSION:=1
const PHASE_DESK:="desk"
const PHASE_INSPECT:="inspect"
const PHASE_COMPARE:="compare"
const MIN_ZOOM:=.83
const MAX_ZOOM:=2.05
const READ_ZOOM:=1.15
const PIN_LIMIT:=24
const PIN_MERGE:=.045
const PIN_REMOVE_RADIUS:=.16
const DEFAULT_DOCUMENTS:Array[String]=["bus_strip","ferry_notice","ice_receipt"]

static func fresh()->Dictionary:
	return {
		"version":VERSION,"phase":PHASE_DESK,"active_document":"","lens":{},
		"selected_pins":[],"comparisons":[],"revision":0,"next_pin":1
	}

static func fresh_state()->Dictionary:
	return {"pins":[],"workspace":fresh()}

static func _documents(documents:Array)->Array[String]:
	var out:Array[String]=[]
	var source:Array=documents if not documents.is_empty() else DEFAULT_DOCUMENTS
	for id:Variant in source:
		var text:=str(id)
		if not text.is_empty() and not out.has(text):out.append(text)
	return out

static func default_lens()->Dictionary:
	return {"zoom":1.0,"center":[.5,.5]}

static func _numeric(value:Variant)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT]

static func _pin_point(row:Dictionary)->Vector2:
	var at:Variant=row.get("at",[])
	return Vector2(float(at[0]),float(at[1])) if at is Array and at.size()>=2 else Vector2.ZERO

static func _same_pin(a:Dictionary,doc:String,at:Vector2)->bool:
	return str(a.get("document",""))==doc and _pin_point(a).distance_to(at)<PIN_MERGE

static func _valid_pin_id(id:String)->bool:
	return not id.is_empty() and id.length()<=64 and not id.contains("|")

static func _format_pin_id(serial:int)->String:
	return "pin-%06d"%clampi(serial,1,999999)

static func _pin_serial(id:String)->int:
	if not id.begins_with("pin-"):return 0
	var digits:=id.trim_prefix("pin-")
	for i in digits.length():
		if digits.unicode_at(i)<48 or digits.unicode_at(i)>57:return 0
	return digits.to_int()

static func _allocate_serial(used:Dictionary,start:int)->int:
	var serial:=clampi(start,1,999999)
	for _attempt in 999999:
		var id:=_format_pin_id(serial)
		if not used.has(id):return serial
		serial=serial%999999+1
	return 1

static func _row_factless_copy(row:Dictionary)->Dictionary:
	var at:Array=row.get("at",[0.,0.])
	return {"id":str(row.get("id","")),"document":str(row.get("document","")),"at":[float(at[0]),float(at[1])],"zoom":float(row.get("zoom",1.0))}

static func _sanitize_pins(raw_pins:Variant,documents:Array[String],start_next:int)->Dictionary:
	var rows:Array=[]
	if raw_pins is Array:
		for raw_row:Variant in raw_pins:
			if rows.size()>=PIN_LIMIT:break
			if not raw_row is Dictionary:continue
			var doc:=str(raw_row.get("document",""))
			var at:Variant=raw_row.get("at",[])
			if not documents.has(doc) or not at is Array or at.size()<2 or not _numeric(at[0]) or not _numeric(at[1]):continue
			var point:=Vector2(clampf(float(at[0]),0.,1.),clampf(float(at[1]),0.,1.))
			var duplicate:=false
			for old:Dictionary in rows:
				if _same_pin(old,doc,point):duplicate=true;break
			if duplicate:continue
			var zoom:=1.0
			if _numeric(raw_row.get("zoom",1.0)):zoom=clampf(float(raw_row.get("zoom",1.0)),MIN_ZOOM,MAX_ZOOM)
			rows.append({"id":str(raw_row.get("id","")),"document":doc,"at":[point.x,point.y],"zoom":zoom})
	var used:={}
	var highest:=0
	for row:Dictionary in rows:
		var id:=str(row.get("id",""))
		if _valid_pin_id(id) and not used.has(id):
			used[id]=true
			row["keep_id"]=true
			highest=maxi(highest,_pin_serial(id))
		else:row["keep_id"]=false
	var serial:=maxi(clampi(start_next,1,999999),highest+1)
	for row:Dictionary in rows:
		if bool(row.get("keep_id",false)):continue
		serial=_allocate_serial(used,serial)
		row["id"]=_format_pin_id(serial)
		used[row["id"]]=true
		serial+=1
	var pins:Array=[]
	for row:Dictionary in rows:
		row.erase("keep_id")
		pins.append(_row_factless_copy(row))
	return {"pins":pins,"next_pin":clampi(serial,1,999999),"used":used}

static func _pair_ids(key:String)->Array[String]:
	var parts:=key.split("|",false)
	if parts.size()!=2:return []
	return [parts[0],parts[1]]

static func pair_key(a:String,b:String)->String:
	if a.is_empty() or b.is_empty() or a==b:return ""
	var ids:Array[String]=[a,b]
	ids.sort()
	return ids[0]+"|"+ids[1]

static func _sanitize_workspace(raw_workspace:Variant,pins:Array,documents:Array[String],next_pin:int)->Dictionary:
	var workspace:=fresh()
	workspace.next_pin=next_pin
	if not raw_workspace is Dictionary:return workspace
	if not _numeric(raw_workspace.get("version",0)) or int(raw_workspace.get("version",0))!=VERSION:return workspace
	var pin_ids:Array[String]=[]
	for row:Dictionary in pins:pin_ids.append(str(row.get("id","")))
	var phase:=str(raw_workspace.get("phase",PHASE_DESK))
	if phase in [PHASE_DESK,PHASE_INSPECT,PHASE_COMPARE]:workspace.phase=phase
	var active:=str(raw_workspace.get("active_document",""))
	if documents.has(active):workspace.active_document=active
	var raw_lens:Variant=raw_workspace.get("lens",{})
	if raw_lens is Dictionary:
		for key:Variant in raw_lens.keys():
			var doc:=str(key)
			if not documents.has(doc) or not raw_lens[key] is Dictionary:continue
			var row:Dictionary=raw_lens[key]
			var zoom:=1.0
			if _numeric(row.get("zoom",1.0)):zoom=clampf(float(row.get("zoom",1.0)),MIN_ZOOM,MAX_ZOOM)
			var center:=Vector2(.5,.5)
			var raw_center:Variant=row.get("center",[])
			if raw_center is Array and raw_center.size()>=2 and _numeric(raw_center[0]) and _numeric(raw_center[1]):
				center=Vector2(clampf(float(raw_center[0]),0.,1.),clampf(float(raw_center[1]),0.,1.))
			workspace.lens[doc]={"zoom":zoom,"center":[center.x,center.y]}
	var selected:Variant=raw_workspace.get("selected_pins",[])
	if selected is Array:
		for id:Variant in selected:
			var pin_id:=str(id)
			if workspace.selected_pins.size()>=2:break
			if pin_ids.has(pin_id) and not workspace.selected_pins.has(pin_id):workspace.selected_pins.append(pin_id)
	var comparisons:Variant=raw_workspace.get("comparisons",[])
	if comparisons is Array:
		for value:Variant in comparisons:
			var ids:=_pair_ids(str(value))
			if ids.size()!=2 or not pin_ids.has(ids[0]) or not pin_ids.has(ids[1]):continue
			var canonical:=pair_key(ids[0],ids[1])
			if not canonical.is_empty() and not workspace.comparisons.has(canonical):workspace.comparisons.append(canonical)
	if _numeric(raw_workspace.get("revision",0)):workspace.revision=clampi(int(raw_workspace.get("revision",0)),0,999)
	if workspace.phase==PHASE_INSPECT and workspace.active_document.is_empty():workspace.phase=PHASE_DESK
	if workspace.phase==PHASE_COMPARE and pins.is_empty():workspace.phase=PHASE_DESK
	if workspace.phase==PHASE_DESK:workspace.active_document=""
	return workspace

static func restore(raw:Variant,documents:Array=[])->Dictionary:
	var docs:=_documents(documents)
	var out:Dictionary={}
	if raw is Dictionary:out=raw.duplicate(true)
	var requested_next:=1
	var raw_workspace:Variant={}
	if raw is Dictionary and raw.get("workspace") is Dictionary:
		raw_workspace=raw.get("workspace",{})
		if _numeric(raw_workspace.get("next_pin",1)):requested_next=clampi(int(raw_workspace.get("next_pin",1)),1,999999)
	var fragment:=_sanitize_pins(raw.get("pins",[]) if raw is Dictionary else [],docs,requested_next)
	out["pins"]=fragment.pins
	out["workspace"]=_sanitize_workspace(raw_workspace,fragment.pins,docs,int(fragment.next_pin))
	return out

static func _ensure_lens(workspace:Dictionary,id:String)->void:
	if not workspace.get("lens",{}).has(id):workspace.lens[id]=default_lens()

static func inspect(raw:Variant,id:String,documents:Array=[])->Dictionary:
	var docs:=_documents(documents)
	var state:=restore(raw,docs)
	if not docs.has(id):return state
	var workspace:Dictionary=state.workspace
	workspace.phase=PHASE_INSPECT
	workspace.active_document=id
	_ensure_lens(workspace,id)
	return state

static func overview(raw:Variant,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	workspace.phase=PHASE_DESK
	workspace.active_document=""
	return state

static func open_compare(raw:Variant,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	if state.pins.is_empty():return state
	var workspace:Dictionary=state.workspace
	workspace.phase=PHASE_COMPARE
	workspace.active_document=""
	return state

static func lens_zoom(raw:Variant,id:String,documents:Array=[])->float:
	var state:=restore(raw,documents)
	var row:Dictionary=state.workspace.get("lens",{}).get(id,{})
	return float(row.get("zoom",1.0)) if _numeric(row.get("zoom",1.0)) else 1.0

static func lens_center(raw:Variant,id:String,documents:Array=[])->Vector2:
	var state:=restore(raw,documents)
	var row:Dictionary=state.workspace.get("lens",{}).get(id,{})
	var center:Variant=row.get("center",[])
	if center is Array and center.size()>=2 and _numeric(center[0]) and _numeric(center[1]):
		return Vector2(float(center[0]),float(center[1]))
	return Vector2(.5,.5)

static func pan_reach(zoom:float)->float:
	return minf(.45,.025+.31*maxf(0.,zoom-1.)/1.05)

static func set_zoom(raw:Variant,value:float,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	var id:=str(workspace.get("active_document",""))
	if workspace.get("phase","")!=PHASE_INSPECT or id.is_empty():return state
	_ensure_lens(workspace,id)
	workspace.lens[id].zoom=clampf(value,MIN_ZOOM,MAX_ZOOM)
	return state

static func adjust_zoom(raw:Variant,multiplier:float,documents:Array=[])->Dictionary:
	var workspace:Dictionary=restore(raw,documents).get("workspace",{})
	var id:=str(workspace.get("active_document",""))
	return set_zoom(raw,lens_zoom(raw,id,documents)*multiplier,documents)

static func pan(raw:Variant,delta:Vector2,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	var id:=str(workspace.get("active_document",""))
	if workspace.get("phase","")!=PHASE_INSPECT or id.is_empty():return state
	_ensure_lens(workspace,id)
	var zoom:=float(workspace.lens[id].get("zoom",1.0))
	var reach:=pan_reach(zoom)
	var center:=lens_center(state,id,documents)+delta
	workspace.lens[id].center=[clampf(center.x,.5-reach,.5+reach),clampf(center.y,.5-reach,.5+reach)]
	return state

static func _pin_ids(state:Dictionary)->Array[String]:
	var ids:Array[String]=[]
	for row:Dictionary in state.get("pins",[]):ids.append(str(row.get("id","")))
	return ids

static func place_pin(raw:Variant,id:String,at:Vector2,documents:Array=[])->Dictionary:
	var docs:=_documents(documents)
	var state:=restore(raw,docs)
	if not docs.has(id) or at.x<0. or at.x>1. or at.y<0. or at.y>1. or state.pins.size()>=PIN_LIMIT:return state
	for old:Dictionary in state.pins:
		if _same_pin(old,id,at):return state
	var workspace:Dictionary=state.workspace
	_ensure_lens(workspace,id)
	var used:={}
	for pin_id:String in _pin_ids(state):used[pin_id]=true
	var serial:=_allocate_serial(used,int(workspace.get("next_pin",1)))
	var pin_id:=_format_pin_id(serial)
	var zoom:=float(workspace.lens[id].get("zoom",1.0))
	state.pins.append({"id":pin_id,"document":id,"at":[at.x,at.y],"zoom":zoom})
	workspace.next_pin=clampi(serial+1,1,999999)
	return state

static func pin_active(raw:Variant,at:Vector2,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	var id:=str(workspace.get("active_document",""))
	if workspace.get("phase","")!=PHASE_INSPECT or id.is_empty():return state
	return place_pin(state,id,at,documents)

static func remove_pin(raw:Variant,pin_id:String,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var index:=-1
	for i in state.pins.size():
		if str(state.pins[i].get("id",""))==pin_id:index=i;break
	if index<0:return state
	state.pins.remove_at(index)
	var workspace:Dictionary=state.workspace
	workspace.selected_pins.erase(pin_id)
	var kept:Array=[]
	for key:Variant in workspace.comparisons:
		if not _pair_ids(str(key)).has(pin_id):kept.append(key)
	workspace.comparisons=kept
	workspace.revision=mini(int(workspace.get("revision",0))+1,999)
	if workspace.phase==PHASE_COMPARE and state.pins.is_empty():workspace.phase=PHASE_DESK
	return state

static func remove_nearest(raw:Variant,at:Vector2,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	var id:=str(workspace.get("active_document",""))
	if workspace.get("phase","")!=PHASE_INSPECT or id.is_empty():return state
	var best:=""
	var distance:=PIN_REMOVE_RADIUS
	for row:Dictionary in state.pins:
		if str(row.get("document",""))!=id:continue
		var gap:=_pin_point(row).distance_to(at)
		if gap<distance:
			distance=gap
			best=str(row.get("id",""))
	return remove_pin(state,best,documents) if not best.is_empty() else state

static func toggle_compare_pin(raw:Variant,pin_id:String,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	if workspace.get("phase","")!=PHASE_COMPARE or not _pin_ids(state).has(pin_id):return state
	if workspace.selected_pins.has(pin_id):workspace.selected_pins.erase(pin_id)
	else:
		workspace.selected_pins.append(pin_id)
		while workspace.selected_pins.size()>2:workspace.selected_pins.pop_front()
	return state

static func compare_selected(raw:Variant,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	if workspace.get("phase","")!=PHASE_COMPARE or workspace.selected_pins.size()!=2:return state
	var key:=pair_key(str(workspace.selected_pins[0]),str(workspace.selected_pins[1]))
	if key.is_empty():return state
	if not workspace.comparisons.has(key):workspace.comparisons.append(key)
	workspace.selected_pins.clear()
	return state

static func revise(raw:Variant,documents:Array=[])->Dictionary:
	var state:=restore(raw,documents)
	var workspace:Dictionary=state.workspace
	workspace.phase=PHASE_DESK
	workspace.active_document=""
	workspace.selected_pins.clear()
	workspace.revision=mini(int(workspace.get("revision",0))+1,999)
	return state

static func pin_by_id(raw:Variant,pin_id:String)->Dictionary:
	if not raw is Dictionary:return {}
	for row:Dictionary in raw.get("pins",[]):
		if str(row.get("id",""))==pin_id:return row
	return {}

static func compared_pin_ids(raw:Variant)->Array[String]:
	var out:Array[String]=[]
	if not raw is Dictionary:return out
	var workspace:Dictionary=raw.get("workspace",{})
	for key:Variant in workspace.get("comparisons",[]):
		for id:String in _pair_ids(str(key)):
			if not out.has(id):out.append(id)
	return out

static func is_cross_document_pair(raw:Variant,key:String)->bool:
	var ids:=_pair_ids(key)
	if ids.size()!=2:return false
	var a:=pin_by_id(raw,ids[0])
	var b:=pin_by_id(raw,ids[1])
	return not a.is_empty() and not b.is_empty() and str(a.get("document",""))!=str(b.get("document",""))
