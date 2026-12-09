extends RefCounted

const ITEMS := {
 "recorder":{"en":"Reel Recorder","th":"เครื่องอัดเทป","en_desc":"Balanced directional pulse","th_desc":"คลื่นทิศทางตรง ระยะปานกลาง","cost":18.0,"range":36.0,"aim":0.92,"power":1.0,"factor":1.0,"limit":1,"tint":Color("#91f0d1")},
 "bell":{"en":"Storm Bell","th":"ระฆังมรสุม","en_desc":"Broad arc; can disperse several echoes","th_desc":"กวาดคลื่นกว้าง สลายเงาได้หลายตัว","cost":31.0,"range":15.0,"aim":0.65,"power":0.76,"factor":1.25,"limit":4,"tint":Color("#ffce7d")},
 "lantern":{"en":"Mirror Lantern","th":"ตะเกียงกระจก","en_desc":"Long narrow beam with high burst damage","th_desc":"ลำแสงแคบ ระยะไกล แรงปะทะสูง","cost":32.0,"range":57.0,"aim":0.972,"power":1.86,"factor":1.60,"limit":1,"tint":Color("#eaa8df")},
 "thread":{"en":"Jade Spool","th":"กระสวยหยก","en_desc":"Fast and light, strongest at short range","th_desc":"ปล่อยได้ถี่ เหมาะกับการรับมือระยะใกล้","cost":11.0,"range":20.0,"aim":0.87,"power":0.62,"factor":0.64,"limit":1,"tint":Color("#8ee8a0")}
}
const ORDER := ["recorder","bell","lantern","thread"]

static func starter_kit(primary:String) -> Array:
	# The engineer also carries a short-range spool; the other three roles get
	# their specialist instrument and a spare recorder.
	return ["recorder","thread"] if primary=="recorder" else ["recorder",primary]

const FALLBACK_RANGE := 9.0
const FALLBACK_AIM := 0.72
const FALLBACK_POWER_MULT := 0.32

## A hand-cranked static discharge. It never consumes a dry cell, but it is a
## close-range single-target scratch rather than a replacement for ammunition.
static func fallback_spec(base:Dictionary) -> Dictionary:
	var spec:=base.duplicate(true)
	spec["cost"]=0.
	spec["range"]=minf(float(spec.get("range",FALLBACK_RANGE)),FALLBACK_RANGE)
	spec["aim"]=minf(float(spec.get("aim",FALLBACK_AIM)),FALLBACK_AIM)
	spec["power"]=float(spec.get("power",1.))*FALLBACK_POWER_MULT
	spec["limit"]=1
	spec["fallback"]=true
	var tint:Color=spec.get("tint",Color.WHITE)
	spec["tint"]=tint.lerp(Color("#96aaa1"),.62)
	return spec

static func title(id: String, lang: String) -> String:
	return str(ITEMS.get(id,ITEMS.recorder).get(lang,""))
