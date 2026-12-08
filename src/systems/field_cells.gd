extends RefCounted
## Replaceable induction cells. Charge is never transferred between tools.
const IDS := ["recorder","bell","lantern","thread"]
const REFIT_SECONDS := 1.45
var charge:Dictionary={}
var refit_id:=""
var time_left:=0.0

func reset(saved:Variant={}) -> void:
	charge.clear()
	cancel()
	if saved is Dictionary:
		for id in IDS:
			var v:Variant=saved.get(id)
			if (v is float or v is int) and is_finite(float(v)): charge[id]=clampf(float(v),0.,100.)

func cancel() -> void:
	refit_id=""
	time_left=0.

func read(id:String) -> float:
	return float(charge.get(id,100.))

func select(old_id:String,new_id:String,current:float) -> float:
	if old_id==new_id:return current
	charge[old_id]=clampf(current,0.,100.)
	cancel()
	return read(new_id)

func begin(id:String,current:float) -> bool:
	if not refit_id.is_empty() or current>=99.99 or id not in IDS:return false
	refit_id=id
	time_left=REFIT_SECONDS
	return true

func motion() -> float:
	return 1.-time_left/REFIT_SECONDS if not refit_id.is_empty() else -1.

func advance(dt:float,id:String,current:float,rate:float) -> float:
	var delta:=maxf(0.,dt)
	# Other cells slowly trickle-charge in the bag; drawing one isn't a free refill.
	for tool in charge:
		if tool!=id:charge[tool]=minf(100.,read(tool)+rate*.12*delta)
	if refit_id==id:
		time_left=maxf(0.,time_left-delta)
		if time_left>0.:return current
		cancel()
		return 100.
	# Slower passive supply preserves recovery while making an intentional refit useful.
	return minf(100.,current+delta*rate*.40)

func snapshot(id:String,current:float) -> Dictionary:
	var out:=charge.duplicate()
	if id in IDS:out[id]=clampf(current,0.,100.)
	return out
