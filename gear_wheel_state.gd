extends RefCounted
## Input-neutral wheel state. Selection proposes a carried key; equipping
## still goes through the game's inventory and host room rules.
const IDS:=["recorder","bell","lantern","thread"]
const HOLD_SECONDS:=.28
const DEAD_ZONE:=24.
var elapsed:=0.
var source:=""
var owner:=-1
var opened:=false
var latched:=false
var keep_id:="recorder"
var owned:Array=[]
var hovered:=0
var motion:=Vector2.ZERO

func begin(trigger:String,device:int,equipped:String,kit:Array)->bool:
	if opened or not source.is_empty():return false
	source=trigger
	owner=device
	elapsed=0.
	keep_id=equipped
	owned=kit.duplicate()
	hovered=maxi(0,IDS.find(equipped))
	motion=Vector2.ZERO
	return true

func open_accessible(equipped:String,kit:Array)->void:
	reset()
	begin("access", -1,equipped,kit)
	latched=true
	opened=true

func advance(dt:float)->bool:
	if opened or source.is_empty():return false
	elapsed+=maxf(0.,dt)
	if elapsed<HOLD_SECONDS:return false
	opened=true
	return true

func reset()->void:
	elapsed=0.
	opened=false
	latched=false
	source=""
	owner=-1
	motion=Vector2.ZERO

func release(trigger:String,device:int)->Dictionary:
	if source!=trigger or (owner>=0 and device>=0 and owner!=device):return {}
	var result:Dictionary={"event":"select" if opened else "tap","id":selection()}
	reset()
	return result

func selection()->String:
	var id:String=IDS[hovered]
	return id if id in owned else ""

func nudge(offset:Vector2)->void:
	motion=(motion+offset).limit_length(170.)
	aim(motion,DEAD_ZONE)

func aim(offset:Vector2,dead:float)->void:
	if offset.length_squared()<dead*dead:return
	hovered=posmod(roundi(atan2(offset.x,-offset.y)/(PI*.5)),4)

func hop(offset:int)->void:
	for i in range(1,5):
		var idx:=posmod(hovered+offset*i,4)
		if IDS[idx] in owned:
			hovered=idx
			return
