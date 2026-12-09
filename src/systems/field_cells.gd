extends RefCounted
## Replaceable induction cells. Charge is never transferred between tools and
## never regenerates passively; installing a fresh dry cell consumes one finite
## reserve when the refit starts.
const ECONOMY := preload("res://src/systems/cell_economy.gd")
const IDS := ["recorder","bell","lantern","thread"]
const REFIT_SECONDS := 1.45
var charge:Dictionary={}
var refit_id:=""
var time_left:=0.0
var reserve:=ECONOMY.START_RESERVE
var merchant_stock:=ECONOMY.MERCHANT_STOCK
var scavenged:Array[String]=[]

func reset(saved:Variant={}) -> void:
	charge.clear()
	cancel()
	reserve=ECONOMY.START_RESERVE
	merchant_stock=ECONOMY.MERCHANT_STOCK
	scavenged.clear()
	if not saved is Dictionary:return
	var data:Dictionary=saved
	for id in IDS:
		var v:Variant=data.get(id)
		if (v is float or v is int) and is_finite(float(v)): charge[id]=clampf(float(v),0.,100.)
	if data.has("economy_version"):
		# Once the additive economy schema exists, missing/corrupt stock data is
		# conservatively treated as absent rather than as another migration grant.
		reserve=ECONOMY.bounded_int(data.get("reserve"),0,ECONOMY.MAX_RESERVE)
		merchant_stock=ECONOMY.bounded_int(data.get("merchant_stock"),0,ECONOMY.MERCHANT_STOCK)
		var taken:Variant=data.get("scavenged",[])
		if taken is Array:
			for raw in taken.slice(0,24):
				if raw is String and ECONOMY.valid_cache_id(raw) and not scavenged.has(raw):scavenged.append(raw)
		var rid:=str(data.get("refit_id",""))
		var left:Variant=data.get("refit_left")
		if rid in IDS and (left is float or left is int) and is_finite(float(left)) and float(left)>0.:
			refit_id=rid
			time_left=clampf(float(left),0.01,REFIT_SECONDS)
	# A tool-only pre-economy save has no reserve key. It receives the same small
	# starting reserve once; the next save writes economy_version and makes the
	# migration durable instead of repeatable.

func cancel() -> void:
	# A partially inserted dry cell is not reusable. This is deliberate scarcity,
	# not a punishment for merely inspecting another tool.
	refit_id=""
	time_left=0.

func read(id:String) -> float:
	return float(charge.get(id,100.))

func select(old_id:String,new_id:String,current:float) -> float:
	if old_id==new_id:return current
	charge[old_id]=clampf(current,0.,100.)
	cancel()
	return read(new_id)

func can_begin(id:String,current:float) -> bool:
	return refit_id.is_empty() and current<99.99 and id in IDS and reserve>0

func begin(id:String,current:float) -> bool:
	if not can_begin(id,current):return false
	reserve-=1
	refit_id=id
	time_left=REFIT_SECONDS
	return true

func motion() -> float:
	return 1.-time_left/REFIT_SECONDS if not refit_id.is_empty() else -1.

func advance(dt:float,id:String,current:float,_rate:float) -> float:
	var delta:=maxf(0.,dt)
	if refit_id==id:
		time_left=maxf(0.,time_left-delta)
		if time_left>0.:return clampf(current,0.,100.)
		cancel()
		return 100.
	# Finite ammunition: neither the active cell nor stowed cells trickle-charge.
	return clampf(current,0.,100.)

func can_add_reserve(amount:int=1) -> bool:
	return amount>0 and reserve<ECONOMY.MAX_RESERVE

func add_reserve(amount:int) -> int:
	if amount<=0:return 0
	var before:=reserve
	reserve=mini(ECONOMY.MAX_RESERVE,reserve+mini(amount,ECONOMY.MAX_RESERVE))
	return reserve-before

func buy_merchant_cell() -> bool:
	if merchant_stock<=0:return false
	merchant_stock-=1
	return true

func note_scavenged(id:String) -> bool:
	if not ECONOMY.valid_cache_id(id) or scavenged.has(id):return false
	scavenged.append(id)
	return true

func grant_cache(id:String) -> int:
	# Returns the number actually carried. Cache IDs are one-shot; marking happens
	# even at carry capacity so a corrupt overfull state cannot farm the same box.
	var amount:=ECONOMY.cache_cells(id)
	if amount<=0 or scavenged.has(id):return 0
	note_scavenged(id)
	return add_reserve(amount)

func snapshot(id:String,current:float) -> Dictionary:
	var out:=charge.duplicate()
	if id in IDS:out[id]=clampf(current,0.,100.)
	out["economy_version"]=ECONOMY.ECONOMY_VERSION
	out["reserve"]=reserve
	out["merchant_stock"]=merchant_stock
	out["scavenged"]=scavenged.duplicate()
	if not refit_id.is_empty():
		out["refit_id"]=refit_id
		out["refit_left"]=time_left
	return out
