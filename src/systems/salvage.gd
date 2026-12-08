extends RefCounted
## Optional cache mechanisms: three different documented solutions. Mistakes
## never spend an item; rewinding/cancelling never pays a partial reward.
const NAMES := ["tuner","jumper","latch"]
const ICONS := ["≈","◇","⊕","Ⅲ"]
static func sealed(id:String)->bool:
	return id.begins_with("stash-") and id.trim_prefix("stash-").is_valid_int() and posmod(int(id.trim_prefix("stash-")),2)==0

static func make(id:String,seed:int)->Dictionary:
	var index:=int(id.trim_prefix("stash-"))
	var kind:String=NAMES[posmod(floori(index/2.),NAMES.size())]
	var target:=posmod(seed+index*7,4)
	return {"kind":kind,"target":target,"needle":posmod(target+2,4),"stage":0,"done":false,"feedback":""}

static func step(original:Dictionary,key:String)->Dictionary:
	var s:=original.duplicate()
	if s.get("done",false):return s
	s.feedback=""
	var stage:=int(s.stage)
	match String(s.kind):
		"tuner":
			if stage==0:
				if key=="left":s.needle=posmod(int(s.needle)-1,4)
				elif key=="right":s.needle=posmod(int(s.needle)+1,4)
				elif key in ["dial-0","dial-1","dial-2","dial-3"]:s.needle=int(key.right(1))
				elif key=="check":
					if s.needle==s.target:s.stage=1
					else:s.feedback="mismatch"
			elif key=="open":s.done=true
		"jumper":
			var expected: String=["cut","return","send"][mini(stage,2)]
			if key in ["cut","return","send"]:
				if key!=expected:s.feedback="unsafe"
				elif stage==2:s.done=true
				else:s.stage=stage+1
		"latch":
			var expected: String=["lift","slide","pull"][mini(stage,2)]
			if key in ["lift","slide","pull"]:
				if key!=expected:s.feedback="caught"
				elif stage==2:s.done=true
				else:s.stage=stage+1
	return s
