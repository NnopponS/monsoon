extends RefCounted
## SCN-M05. Distances are in metres relative to the hauling man's feet (+Z = pull).
## Fixed simulation takes the actual walker's position, not the camera ray or a timer-only QTE.
const FRONT_NEAR := .28
const FRONT_FAR := 4.20
const HALF_WIDTH := .82
const POST := Vector3(1.26,0,2.90)
const BELL_REACH := 3.05 # Khim can strike when Ton calls from beside her post.
const REQUIRED := 2
const DURATIONS := {"approach":2.35,"warning":1.65,"sweep":1.14,"recovery":1.40,"stagger":1.00}
var recovery_bonus:float=0.0
const GUARD_WINDOW := .57
const GUARD_REARM := 1.05
var phase:="idle"
var clock:=0.0
var interrupts:=0
var braced:=false
var guard_time:=0.0
var guard_cooldown:=0.0
var bell_cooldown:=0.0
var outcome:=""

func begin():
	interrupts=0;guard_time=0.0;guard_cooldown=0.0;bell_cooldown=0.0;braced=false;outcome=""
	_change("approach")

func _change(next:String):
	phase=next;clock=0.0

func progress()->float:
	return clampf(clock/float(DURATIONS.get(phase,1.0)),0,1)

func front_z()->float:
	return lerpf(FRONT_NEAR,FRONT_FAR,progress())

func in_lane(pos:Vector3)->bool:
	return absf(pos.y)<.85 and absf(pos.x)<=HALF_WIDTH and pos.z>=FRONT_NEAR-.18 and pos.z<=FRONT_FAR+.18

func near_bell(pos:Vector3)->bool:
	return absf(pos.y)<1.0 and Vector2(pos.x-POST.x,pos.z-POST.z).length()<=BELL_REACH

func guard()->bool:
	if phase not in ["warning","sweep"] or guard_cooldown>0.0 or braced:return false
	guard_time=GUARD_WINDOW;guard_cooldown=GUARD_REARM
	return true

func ring(pos:Vector3)->bool:
	outcome=""
	if phase not in ["approach","warning","sweep","recovery"] or bell_cooldown>0.0:return false
	if not near_bell(pos):
		outcome="far";return false
	bell_cooldown=.43
	if phase!="recovery":
		outcome="early";return false
	interrupts+=1;outcome="ring";guard_time=0.0
	_change("stagger");return true

func tick(dt:float,pos:Vector3):
	# Subdivide a slow frame so that it cannot tunnel past a sweep contact.
	while dt>.000001 and DURATIONS.has(phase):
		var step:=minf(dt,1.0/60.0);dt-=step
		var before:=front_z()
		clock+=step
		if phase=="sweep" and not braced and in_lane(pos) and pos.z>=before-.18 and pos.z<=front_z()+.18:
			if guard_time<=0.0:
				outcome="hit";_change("failed");return
			braced=true;outcome="guarded"
		guard_time=maxf(0,guard_time-step)
		guard_cooldown=maxf(0,guard_cooldown-step)
		bell_cooldown=maxf(0,bell_cooldown-step)
		var dur:float=float(DURATIONS[phase])+(recovery_bonus if phase=="recovery" else 0.0)
		if clock+.000001<dur:continue
		match phase:
			"approach","recovery":braced=false;outcome="";_change("warning")
			"warning":_change("sweep")
			"sweep":_change("recovery")
			"stagger":
				braced=false;outcome=""
				_change("cleared" if interrupts>=REQUIRED else "warning")
