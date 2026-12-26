extends Node3D
const ROOM_CLIENT_PATH := "res://src/ch1_room_client.gd"
const ONLINE_LOBBY_PATH := "res://src/ch1_online_lobby.gd"
const COOP_PLAY_PATH := "res://src/ch1_coop_play.gd"
const Opening = preload("res://src/ch1_opening.gd")
var opening
var canon=null
var canon_queue:Array=[]
var canon_after:=""
var room_client
var room_lobby
var coop_play
var room_exit:ConfirmationDialog
var room_exit_page:=""
var room_exit_lock:=false
var room_exit_mouse:=Input.MOUSE_MODE_VISIBLE
const CanonPlayer = preload("res://src/canon_player.gd")
const DBScript = preload("res://src/dialogue_db.gd")
const MarketVerdict = preload("res://src/ch1_market_verdict.gd")
const BoatmanVisual = preload("res://src/ch1_boatman_visual.gd")
const BOATMAN_ORIGIN := Vector3(0,-.02,-13.35)
const Case = preload("res://src/investigation.gd")
const Horror = preload("res://src/horror.gd")
const Player = preload("res://src/player.gd")
const Display = preload("res://src/ui.gd")
const RPGStateScript = preload("res://src/rpg_state.gd")
const OpenWorldScript = preload("res://src/open_world.gd")
const RPGUIScript = preload("res://src/rpg_ui.gd")
const PartyAIScript = preload("res://src/party_ai.gd")
const HauntDirectorScript = preload("res://src/haunt_director.gd")
var rpg = RPGStateScript.new()
var open_world = null
var haunt_director = null
var rpg_ui = null
var party_ai = null
var knife_combo_hits := 0
var _trauma_t := 0.0
var _sub_size_large := false
var _brightness_step := 1
var _fov_step := 0
var _vol_steps := {"master": 0, "vo": 0, "bgm": 0, "sfx": 0}
var _exp_nodes: Array = []
const ACTORS = {"mali":"characters/mali","party_khim":"characters/party_khim","party_aom":"characters/party_aom","party_ek":"characters/party_ek","ghost":"enemies/ghosts/g01_phrai_nam"}
var inv=Case.new()
var boatman=inv.boatman
var boatman_view:Node3D
var horror=null
var ghost_extras:Dictionary={}
var zone_active:=false
var hands_clock:=0.0
const QUEST_SCENES:={"q_icehouse":"SQ-icehouse","q_looms":"SQ-looms","q_kiln":"SQ-kiln","q_shadow":"SQ-shadow","q_rainlab":"SQ-rainlab","q_observatory":"SQ-observatory","q_botany":"SQ-botany","q_typeset":"SQ-typeset","q_masks":"SQ-masks","q_paddy":"SQ-paddy","q_mill":"SQ-mill","q_boatyard":"SQ-boatyard","q_gong":"SQ-gong","q_relay":"SQ-relay"}
var swing_cd:=0.0
var swing_anim:=0.0
var swing_hit_pending:=false
var boat_riding:=false
var moto_riding:=false
var moto_t:=0.0
var moto_dur:=1.0
var moto_path:=PackedVector3Array()
var moto_arrive:=Vector3.ZERO
var moto_exit_lock:=false
var moto_node:Node3D=null
var ride_boat:Node3D=null
var ride_path:PackedVector3Array=[]
var ride_t:=0.0
var ride_dur:=1.0
var ride_arrive:=Vector3.ZERO
var ride_exit_lock:=false
var melee_player:AudioStreamPlayer=null
# canon combat system: HP/stamina + ghost damage + heal + party orders (SYS-* barks)
var hp:=100.0
var hp_max:=100.0
var stamina:=100.0
var stamina_max:=100.0
var downed:=false
var revive_progress:=0.0
var hp_low_barked:=false
var order_mode:="follow"
var ward_positions:Array=[]
var combat_pad:=false
var p=Player.new()
var ui=Display.new()
var world:Node3D
var marks:Dictionary={}
var actors:Dictionary={}
# Keep approach/camera anchors separate from the ten story & cast targets.
var shop_marks:Dictionary={}
var allowed_choices:Dictionary={}
var recorder_view
var mali_gesture
var latch_view_marker:Node3D
var latch_return:Tween
var latch_feet:=Vector3.ZERO
const MALI_GESTURE_PATH := "res://src/ch1_mali_gesture.gd"
const RECORDER_PATH := "res://src/ch1_recorder_view.gd"
const SHOP_REACH := 1.65
const FLOOR_TOLERANCE := 0.58
var nearest:=""
var page:="cover"
var evidence_page:=""
var elapsed:=0.0
var wave_clock:=0.0
var last_bell:=-1
var last_group:=-1
var cast_rallied:=false
var view_cam:Camera3D
var last_card_rect:=Rect2()
var last_film_rect:=Rect2()
const STORY_FOV := 57.0
var web_probe:=false
var next_probe:=0.0
const KNOCK_TIMES := [0.35, 0.67, 1.70, 2.75, 3.06, 3.39]
const OPTIONS_FILE := "user://khlong_tan_options.cfg"
const LOOK_STEPS := [0.65, 1.0, 1.4]
const VOL_STEPS := [1.0, 0.75, 0.5, 0.25, 0.0]
const BRIGHT_STEPS := [0.82, 1.0, 1.18, 1.35]
const FOV_STEPS := [68.0, 76.0, 84.0]
var knock_audio:=true
var reduced_motion:=false
var look_step:=1
var quality_step:=1  # 0 low, 1 standard, 2 high
var menu_parent:="cover"
var controls_parent:="pause"
const InputConfigScript = preload("res://src/input_config.gd")
const ControlsUIScript = preload("res://src/controls_ui.gd")
const TouchControlsScript = preload("res://src/touch_controls.gd")
var input_cfg:InputConfig=null
var controls_ui=null
var touch_controls=null
var _controls_return_page:=""
var _touch_return_page:=""
var synth:AudioStreamPlayer
var field_effect:OmniLight3D
var busy:=false
var ambience=null
var audio_mix:AudioMix=null
var guide=null
var banter_clock:=40.0
var cinematics=null

func _ready():
	input_cfg=InputConfigScript.new()
	combat_pad=not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	get_window().size_changed.connect(sync_scale)
	sync_scale()
	world=load("res://src/khlong_tan.gd").new()
	add_child(world)
	apply_quality()
	if world.has_method("setup"): world.setup()
	apply_quality()
	ambience=load("res://src/ambience.gd").new()
	ambience.name="Ambience"
	add_child(ambience)
	ambience.setup()
	guide=load("res://src/guide.gd").new()
	guide.name="GuideBeacon"
	add_child(guide)
	guide.setup(ui.root)
	cinematics=load("res://src/cinematic.gd").new()
	cinematics.name="Cinematics"
	add_child(cinematics)
	cinematics.setup(ui.root,ui.frame)
	var rain=load("res://src/rain_fall.gd").new()
	rain.name="RainFall"
	rain.host=p
	add_child(rain)
	var splash=load("res://src/rain_splash.gd").new()
	splash.name="RainSplash"
	splash.host=p
	add_child(splash)
	set_meta("rain_fall",rain)
	set_meta("rain_splash",splash)
	p.host_game=self
	var shrine_mark:=Node3D.new();shrine_mark.name="shrine";shrine_mark.position=Vector3(0,0.45,36.95)
	add_child(shrine_mark);marks["shrine"]=shrine_mark
	setup_examine()
	if world:
		for v in world.find_children("npc_*","Node3D",true,false):
			marks[v.name]=v
	if ambience:
		ambience.add_positional("res://assets/audio/canal_water.ogg",Vector3(-2.0,0.2,-14.6),-13.0,self)
		ambience.add_positional("res://assets/audio/market_ambience.ogg",Vector3(0,1.5,0),-16.0,self)
		ambience.add_positional("res://assets/audio/night_insects.ogg",Vector3(0,0.6,26.0),-11.5,self)
		# the outskirts were dead-quiet: insect beds carry the empty fields at night
		ambience.add_positional("res://assets/audio/night_insects.ogg",Vector3(10.0,0.4,48.0),-10.5,self)
		ambience.add_positional("res://assets/audio/night_insects.ogg",Vector3(-14.0,0.4,-8.0),-11.0,self)
		ambience.add_positional("res://assets/audio/night_insects.ogg",Vector3(15.0,0.4,-20.0),-11.5,self)
	for k in ["ledger","notice","crate","mali","ghost","dock","barrier","party_khim","party_aom","party_ek"]:
		var marker=world.find_child(k,true,false)
		if marker is Node3D: marks[k]=marker
		else: push_error("World missing marker: "+k)
	# Side-quest hotspots: canon examine points placed in the market/pier world space.
	for sq in {"weighhouse":Vector3(-4.5,0.1,-11.2),"sluice":Vector3(-3.6,0.1,-14.8)}:
		var nd:=Node3D.new();nd.name=sq;world.add_child(nd)
		nd.global_position={"weighhouse":Vector3(-4.5,0.1,-11.2),"sluice":Vector3(-3.6,0.1,-14.8)}[sq]
		marks[sq]=nd
	# the shop radio: crackling receiver near Mali's counter plays ghost broadcasts
	var camp_mark:=Node3D.new();camp_mark.name="camp_spot";camp_mark.position=Vector3(0.4,0.15,4.6)
	world.add_child(camp_mark);marks["camp_spot"]=camp_mark
	setup_motorbike()
	var boat_mark:=Node3D.new();boat_mark.name="boat_hire";boat_mark.position=Vector3(2.6,0.1,-7.6)
	world.add_child(boat_mark);marks["boat_hire"]=boat_mark
	var radio_mark:=Node3D.new();radio_mark.name="radio";radio_mark.position=Vector3(1.35,0.95,3.4)
	world.add_child(radio_mark);marks["radio"]=radio_mark
	var radio_box:=MeshInstance3D.new()
	var rb:=BoxMesh.new();rb.size=Vector3(0.24,0.15,0.1)
	var rm:=StandardMaterial3D.new();rm.albedo_color=Color("#3a2e24");rm.roughness=.6
	rb.material=rm
	radio_box.mesh=rb
	world.add_child(radio_box)
	radio_box.position=Vector3(1.35,0.98,3.4)
	# acts 3-4: the service chamber beneath the pump house, plus its hatch up top
	var chamber_script=load("res://src/chamber.gd")
	if chamber_script:
		chamber_script.build(world)
		var chamber_root:=world.find_child("ServiceChamber",true,false)
		if chamber_root:
			for cn in chamber_root.get_children():
				if str(cn.name).begins_with("chamber_"):
					marks[cn.name]=cn
		var hatch:=Node3D.new();hatch.name="chamber_hatch";hatch.position=Vector3(-11.6,0.35,-5.2)
		# the hatch was an empty marker for months — invisible in the world, so players
		# stood on top of it seeing only floorboards. build the actual trapdoor:
		# a plank panel in a dark iron frame with a pull ring, flush with the shop floor
		var td_panel:=MeshInstance3D.new()
		var td_box:=BoxMesh.new(); td_box.size=Vector3(0.86,0.045,0.66)
		td_panel.mesh=td_box
		var td_wood:=StandardMaterial3D.new()
		td_wood.albedo_color=Color("#4d4237"); td_wood.roughness=0.9
		td_panel.material_override=td_wood
		td_panel.position=Vector3(0,0.02,0)
		hatch.add_child(td_panel)
		var td_frame:=MeshInstance3D.new()
		var td_fbox:=BoxMesh.new(); td_fbox.size=Vector3(0.98,0.03,0.78)
		td_frame.mesh=td_fbox
		var td_iron:=StandardMaterial3D.new()
		td_iron.albedo_color=Color("#2a2d30"); td_iron.roughness=0.45; td_iron.metallic=0.6
		td_frame.material_override=td_iron
		td_frame.position=Vector3(0,0.005,0)
		hatch.add_child(td_frame)
		var td_ring:=MeshInstance3D.new()
		var td_torus:=TorusMesh.new(); td_torus.inner_radius=0.045; td_torus.outer_radius=0.075
		td_ring.mesh=td_torus
		td_ring.material_override=td_iron
		td_ring.position=Vector3(0.22,0.05,0.0)
		td_ring.rotation.x=-PI/2+0.22
		hatch.add_child(td_ring)
		# a cool seam of light leaks upward through the gaps once act3 begins —
		# the chamber below is wet concrete, and its damp air reads as a faint
		# shimmer at the trapdoor edges. without it the door still hides in shadow.
		var td_light:=OmniLight3D.new()
		td_light.name="hatch_seam_light"
		td_light.light_color=Color("#7fa8b8")
		td_light.light_energy=0.0
		td_light.omni_range=2.2
		td_light.omni_attenuation=1.6
		td_light.position=Vector3(0,0.35,0)
		hatch.add_child(td_light)
		world.add_child(hatch);marks["chamber_hatch"]=hatch
	# the drowned stepfather waits in the chamber corner — first entry only, then gone
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g03_drowned_stepsire.glb"):
		var g03=load("res://assets/models/enemies/ghosts/g03_drowned_stepsire.glb").instantiate()
		g03.name="chamber_stepsire"
		var chamber_root2:=world.find_child("ServiceChamber",true,false)
		if chamber_root2:
			chamber_root2.add_child(g03)
			g03.position=Vector3(-2.6,0.0,-1.8)
			g03.rotation.y=0.9
			PbdStyle.apply_tree(g03,0.011,true)
			ghost_extras["stepsire"]=g03
	# the many-hands shadow: flattened against village walls during listen, in pulses
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g04_shadow_many_hands.glb"):
		var g04=load("res://assets/models/enemies/ghosts/g04_shadow_many_hands.glb").instantiate()
		g04.name="wall_shadow_hands"
		world.add_child(g04)
		g04.position=Vector3(-4.35,0.1,22.6)
		g04.rotation.y=PI/2
		g04.visible=false
		PbdStyle.apply_tree(g04,0.011,true)
		ghost_extras["hands"]=g04
	# the preta haunts the temple treeline once the player first enters the district
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g02_preta.glb"):
		var g02=load("res://assets/models/enemies/ghosts/g02_preta.glb").instantiate()
		g02.name="temple_preta"
		world.add_child(g02)
		g02.position=Vector3(11.8,-0.2,49.5)
		g02.rotation.y=-2.2
		g02.visible=false
		PbdStyle.apply_tree(g02,0.011,true)
		ghost_extras["preta"]=g02
	for item_id in ["item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","item_pipe","item_flaregun","item_flare_a","item_flare_b","item_heal","item_heal2","item_heal3","item_heal4","item_heal5","item_knife"]:
		var prop=load("res://src/props.gd").make_item(item_id)
		world.add_child(prop)
		prop.global_position={"item_gear":Vector3(-6.55,0.06,9.7),"item_oil":Vector3(-8.55,0.10,-11.9),"item_flowers":Vector3(-3.9,-0.32,16.0),"item_incense":Vector3(3.1,0.95,-4.1),"item_candle":Vector3(-1.4,0.15,-12.6),"item_kite":Vector3(3.2,0.12,27.0),"item_trap":Vector3(-7.05,0.04,-5.4),"item_tape_small":Vector3(6.9,0.32,-9.2),"item_battery":Vector3(6.4,0.05,3.6),"item_pipe":Vector3(0.45,0.15,2.4),"item_flaregun":Vector3(-11.9,0.42,-4.7),"item_flare_a":Vector3(-10.8,0.18,-6.3),"item_flare_b":Vector3(13.6,0.15,-21.2),"item_heal":Vector3(-6.9,0.12,30.6),"item_heal2":Vector3(9.4,0.1,44.2),"item_heal3":Vector3(-6.9,0.12,30.6),"item_heal4":Vector3(9.4,0.1,44.2),"item_heal5":Vector3(-6.9,0.12,30.6),"item_knife":Vector3(2.9,0.35,5.9)}[item_id]
		marks[item_id]=prop
	# redistribute loot into the enterable stilt houses: tables and drawer cabinets
	# are real furniture inside; reaching them means climbing the stairs and stepping in.
	var loot_anchors:Array=world.find_children("loot_*","Node3D",true,false)
	var tables:Array=[]; var cabinets:Array=[]
	for la in loot_anchors:
		if la.name.begins_with("loot_table"): tables.append(la)
		else: cabinets.append(la)
	var house_loot:={}
	if tables.size()>=3 and cabinets.size()>=2:
		# spread picks across distant houses so looting means exploring the rows
		house_loot={
			"item_heal":tables[0],
			"item_candle":tables[tables.size()/2],
			"item_knife":tables[tables.size()-1],
			"item_battery":cabinets[0],
			"item_tape_small":cabinets[cabinets.size()-1]}
		# farmhouse density: a looted house should usually pay the climb — herbs
		# scattered across the remaining tables and cabinets
		if tables.size()>=5:
			house_loot["item_heal3"]=tables[1]
			house_loot["item_heal4"]=tables[tables.size()/2+1]
		if cabinets.size()>=3:
			house_loot["item_heal5"]=cabinets[1]
		for lid in house_loot:
			if marks.has(lid):
				marks[lid].global_position=(house_loot[lid] as Node3D).global_position+Vector3(0,0.02,0)
	for target in ["mali","ledger","ledger_talk"]:
		for suffix in ["_approach","_sight","_camera","_camera_look"]:
			var key:String=target+suffix
			var anchor:=world.find_child(key,true,false) as Node3D
			if anchor:shop_marks[key]=anchor
	for k in ACTORS:
		if not marks.has(k): continue
		var asset_path="res://assets/models/"+ACTORS[k]+".glb"
		if not ResourceLoader.exists(asset_path):
			push_warning("No staged actor: "+asset_path)
			continue
		var actor=load(asset_path).instantiate()
		marks[k].add_child(actor)
		actors[k]=actor
		if k=="mali" and shop_marks.has("mali_approach"):
			var approach:Vector3=shop_marks.mali_approach.global_position
			actor.look_at(Vector3(approach.x,actor.global_position.y,approach.z),Vector3.UP)
		if k=="ghost":
			# the drowned girl must READ at night or the weeping-angel hunt has no
			# target: faint cold emission on her surfaces + a dim corpse-light that
			# travels with her — pale figure in the rain, not invisible ripples
			for gmi in actor.find_children("*","MeshInstance3D",true,false):
				var gm:=gmi as MeshInstance3D
				for gsi in gm.get_surface_override_material_count():
					var gmat:=gm.get_active_material(gsi)
					if gmat is StandardMaterial3D:
						var gd:StandardMaterial3D=gmat.duplicate()
						gd.emission_enabled=true
						gd.emission=Color("#476868")
						gd.emission_energy_multiplier=0.72
						gm.set_surface_override_material(gsi,gd)
			var glight:=OmniLight3D.new()
			glight.name="ghost_corpse_light"
			glight.light_color=Color("#78b8a9")
			glight.light_energy=1.35
			glight.omni_range=7.5
			glight.omni_attenuation=1.35
			glight.shadow_enabled=false
			glight.position=Vector3(0,1.4,0)
			actor.add_child(glight)
		PbdStyle.apply_tree(actor,0.011,true)
		if k=="party_aom":
			# Aom is the lantern carrier in canon — and the party NEEDS it: without a
			# motivated light source the whole cast reads as flat dark cutouts at night.
			# a warm pressure-lantern glow at her hand + the lamp itself.
			var lamp:=OmniLight3D.new()
			lamp.name="aom_lantern_light"
			lamp.light_color=Color("#e8a34c")
			lamp.light_energy=1.7
			lamp.omni_range=8.5
			lamp.omni_attenuation=1.25
			lamp.shadow_enabled=false
			lamp.position=Vector3(-0.28,1.05,0.18)
			actor.add_child(lamp)
			# the lamp body: small dark cage with a warm emissive core at her left hand
			var lampmesh:=MeshInstance3D.new()
			var lcyl:=CylinderMesh.new(); lcyl.top_radius=0.045; lcyl.bottom_radius=0.055; lcyl.height=0.15; lcyl.radial_segments=8
			lampmesh.mesh=lcyl
			var lmat:=StandardMaterial3D.new()
			lmat.albedo_color=Color("#3a3230")
			lmat.roughness=0.6
			lampmesh.set_surface_override_material(0,lmat)
			lampmesh.position=Vector3(-0.28,1.0,0.18)
			actor.add_child(lampmesh)
			var core:=MeshInstance3D.new()
			var ccyl:=CylinderMesh.new(); ccyl.top_radius=0.04; ccyl.bottom_radius=0.046; ccyl.height=0.11; ccyl.radial_segments=8
			core.mesh=ccyl
			var cmat:=StandardMaterial3D.new()
			cmat.albedo_color=Color("#f0b055")
			cmat.emission_enabled=true
			cmat.emission=Color("#f0a040")
			cmat.emission_energy_multiplier=2.6
			core.set_surface_override_material(0,cmat)
			core.position=Vector3(-0.28,1.0,0.18)
			actor.add_child(core)
		if k in ["party_khim","party_aom","party_ek"]:
			var canon_dye:Dictionary={"party_khim":"#c9b8a8","party_aom":"#8a4a52","party_ek":"#4a7a9c"}
			var tint:Color=Color(canon_dye[k])
			for mi2 in actor.find_children("*","MeshInstance3D",true,false):
				var pmi:=mi2 as MeshInstance3D
				for si2 in pmi.get_surface_override_material_count():
					var bm2:=pmi.get_surface_override_material(si2)
					if bm2==null:
						bm2=pmi.mesh.surface_get_material(si2) if pmi.mesh else null
					if bm2 is StandardMaterial3D:
						var dm2:StandardMaterial3D=(bm2 as StandardMaterial3D).duplicate()
						dm2.albedo_color=dm2.albedo_color.lerp(tint,0.5)
						pmi.set_surface_override_material(si2,dm2)
		if k=="ghost":
			actor.hide()
			# G01's asset faces -Z; the dock and the authored tune shot are on +Z.
			# Set facing while hidden, before the reveal; the marker and camera stay fixed.
			actor.rotate_y(PI)
			# scarier presence: slightly too tall, skin gone cold-pale, a light that should not be there
			actor.scale=Vector3.ONE*1.14
			for mi in actor.find_children("*","MeshInstance3D",true,false):
				var mesh_inst:=mi as MeshInstance3D
				for si in mesh_inst.get_surface_override_material_count():
					var base_mat:=mesh_inst.get_surface_override_material(si)
					if base_mat==null:
						base_mat=mesh_inst.mesh.surface_get_material(si) if mesh_inst.mesh else null
					if base_mat is StandardMaterial3D:
						var dm:StandardMaterial3D=(base_mat as StandardMaterial3D).duplicate()
						# she must READ at a glance in rain-dark: drowned-pale, faintly self-lit
						dm.albedo_color=dm.albedo_color.lerp(Color("#93a8ab"),0.62)
						dm.emission_enabled=true
						dm.emission=Color("#3d5c52")
						dm.emission_energy_multiplier=1.1
						mesh_inst.set_surface_override_material(si,dm)
			var aura:=OmniLight3D.new()
			aura.light_color=Color("#4a7a6e")
			aura.light_energy=1.5
			aura.omni_range=5.5
			aura.position=Vector3(0,1.3,0)
			actor.add_child(aura)
		var ap=actor.find_children("*","AnimationPlayer",true,false)
		if not ap.is_empty():
			var player_anim:AnimationPlayer=ap[0]
			var anims=player_anim.get_animation_list()
			if not anims.is_empty():
				var chosen=anims[0]
				for anim in anims:
					if "idle" in anim.to_lower(): chosen=anim;break
				player_anim.play(chosen)
	latch_view_marker=world.find_child("market_latch_view",true,false) as Node3D
	if world.has_signal("gate_unlatched"):world.connect("gate_unlatched",finish_latch_view)
	if actors.has("mali") and marks.has("ledger") and ResourceLoader.exists(MALI_GESTURE_PATH):
		mali_gesture=load(MALI_GESTURE_PATH).attach_to(actors.mali,marks.ledger)
	add_child(p)
	p.global_position=world.get_spawn()
	if marks.has("barrier"): p.face(marks.barrier.global_position)
	view_cam=Camera3D.new();view_cam.fov=STORY_FOV;add_child(view_cam)
	# The instrument is physical scene geometry; lowering it never consumes a puzzle input.
	if ResourceLoader.exists(RECORDER_PATH):
		recorder_view=load(RECORDER_PATH).new()
		view_cam.add_child(recorder_view)
		recorder_view.set_drawn(false)
	else:push_warning("Recorder view missing from this staging build.")
	add_child(ui)
	ui.selected.connect(act)
	ui.interact.connect(field_prompt)
	boatman_view=BoatmanVisual.new()
	boatman_view.name="BoatmanAtLowerPier"
	world.add_child(boatman_view)
	boatman_view.position=BOATMAN_ORIGIN
	boatman_view.rotation.y=-PI*.5
	boatman_view.present_fixture(true)
	PbdStyle.apply_tree(boatman_view,0.011,true)
	if ui.has_signal("pause_requested"):ui.connect("pause_requested",request_pause)
	field_effect=OmniLight3D.new()
	field_effect.light_color=Color("#92d1bd");field_effect.omni_range=4.0;field_effect.light_energy=0.0
	if marks.has("ghost"): marks.ghost.add_child(field_effect);field_effect.position.y=1.3
	horror=Horror.new()
	add_child(horror)
	horror.setup(self)
	open_world=OpenWorldScript.new()
	open_world.name="OpenWorldDirector"
	add_child(open_world)
	open_world.setup(self)
	haunt_director=HauntDirectorScript.new()
	haunt_director.name="HauntDirector"
	add_child(haunt_director)
	haunt_director.setup(self)
	if ambience!=null and ambience.has_signal("lightning_flashed") and not ambience.lightning_flashed.is_connected(haunt_director.on_lightning_flash):
		ambience.lightning_flashed.connect(haunt_director.on_lightning_flash)
	if ambience!=null and ambience.has_signal("thunder_cracked") and not ambience.thunder_cracked.is_connected(_on_thunder_cracked):
		ambience.thunder_cracked.connect(_on_thunder_cracked)
	rpg_ui=RPGUIScript.new()
	rpg_ui.name="RPGInterface"
	add_child(rpg_ui)
	rpg_ui.setup(self)
	party_ai=PartyAIScript.new()
	rpg.apply_stat_bonuses(self)
	audio_mix=AudioMix.new()
	audio_mix.name="AudioMix"
	add_child(audio_mix)
	melee_player=AudioStreamPlayer.new()
	melee_player.bus=AudioMix.bus_name("SFX")
	add_child(melee_player)
	ensure_viewmodel()
	setup_knock_sound()
	ui.input_cfg_ref=input_cfg
	controls_ui=ControlsUIScript.new()
	controls_ui.name="ControlsUI"
	add_child(controls_ui)
	controls_ui.setup(self)
	touch_controls=TouchControlsScript.new()
	touch_controls.name="TouchControls"
	add_child(touch_controls)
	touch_controls.setup(self)
	load_options()
	if ResourceLoader.exists(ROOM_CLIENT_PATH):
		room_client=load(ROOM_CLIENT_PATH).new()
		room_client.name="ChapterRoomClient"
		add_child(room_client)
		room_client.game_started.connect(start_online_session)
		room_client.disconnected.connect(online_connection_lost)
	if ResourceLoader.exists(COOP_PLAY_PATH):
		coop_play=load(COOP_PLAY_PATH).new()
		coop_play.name="ChapterCoopPlay"
		add_child(coop_play)
		coop_play.setup(self)
	if OS.has_feature("web"): web_probe=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('playtest')"))
	sheet("cover")
	if OS.has_feature("web") and room_client:
		var invite:=str(JavaScriptBridge.eval("new URL(location.href).searchParams.get('room') || ''",true))
		if not invite.is_empty():open_online_lobby.call_deferred(invite)

func open_online_lobby(invite:String=""):
	if page not in ["cover","online"] or (room_client and room_client.started):return
	dispose_online_lobby()
	sheet("online")
	if not room_client or not ResourceLoader.exists(ONLINE_LOBBY_PATH):return
	room_lobby=load(ONLINE_LOBBY_PATH).new()
	room_lobby.name="ChapterOnlineLobby"
	ui.root.add_child(room_lobby)
	room_lobby.back_requested.connect(back_to_title_from_online)
	room_lobby.setup(room_client,ui.th,invite,str(ProjectSettings.get_setting("monsoon/online/share_base_url","")))
	ui.frame.hide()

func dispose_online_lobby():
	if is_instance_valid(room_lobby):
		room_lobby.hide()
		room_lobby.queue_free()
		room_lobby=null

func back_to_title_from_online():
	dispose_online_lobby()
	if room_client and not room_client.started:room_client.leave_room()
	sheet("cover");ui.focus_choice("online")

func start_online_session():
	if page!="online" or not room_client or not coop_play:return
	dispose_online_lobby()
	coop_play.start_session(room_client.is_host(),room_client.self_id,room_client)

func in_online_game()->bool:
	return room_client!=null and room_client.started

func online_connection_lost(_why:String):
	if page=="online" or page=="cover":return
	end_online_session(true)

func end_online_session(lost:bool=false):
	if coop_play:coop_play.stop_session()
	if room_client:room_client.leave_room()
	dispose_online_lobby()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){const u=new URL(location.href); if(u.searchParams.has('room')){u.searchParams.delete('room');history.replaceState(null,'',u);}})()",true)
	if lost and is_instance_valid(get_tree().root):
		get_tree().root.set_meta("monsoon_online_lost",true)
	get_tree().reload_current_scene.call_deferred()

func ask_leave_online():
	if not in_online_game() or (is_instance_valid(room_exit) and room_exit.visible):return
	if not is_instance_valid(room_exit):
		room_exit=ConfirmationDialog.new()
		room_exit.name="LeaveCoopConfirmation"
		room_exit.confirmed.connect(func():end_online_session())
		room_exit.canceled.connect(func():
			if page==room_exit_page and in_online_game():
				p.locked=room_exit_lock
				Input.mouse_mode=room_exit_mouse)
		add_child(room_exit)
	room_exit_page=page
	room_exit_lock=p.locked
	room_exit_mouse=Input.mouse_mode
	p.locked=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	room_exit.title=t("ออกจากห้องออนไลน์","Leave online room")
	room_exit.dialog_text=t("กลับหน้าเริ่มเกม? ความคืบหน้ารอบนี้จะไม่ถูกบันทึก","Return to the title screen? Progress for this round will not be saved.")
	room_exit.ok_button_text=t("ออกจากห้อง","Leave room")
	room_exit.cancel_button_text=t("เล่นต่อ","Keep playing")
	room_exit.popup_centered()

func sync_scale():
	var win:=get_window()
	var sz:=win.size
	if sz.x<=0 or sz.y<=0:return
	var portrait:=float(sz.x)/float(sz.y)<0.83
	var mobile_landscape:bool=(sz.y<=575 and sz.x<1100) or (DisplayServer.is_touchscreen_available() and not portrait and float(sz.x)/float(sz.y)>1.6)
	var base:=Vector2i(390,700) if portrait else (Vector2i(844,390) if mobile_landscape else Vector2i(1280,720))
	if win.content_scale_size!=base:win.content_scale_size=base
	if is_instance_valid(ui) and ui.is_inside_tree():ui.call_deferred("layout_active")
	if page=="tune" and is_instance_valid(view_cam) and marks.has("ghost"):
		var target:Vector3=marks.ghost.global_position+Vector3.UP*1.30
		var aim:=Vector3(.14,0,-.16) if portrait else Vector3(.50,0,-.57)
		view_cam.look_at(target+aim)
func t(th:String,en:String)->String: return ui.pair(th,en)
func item_name(k:String)->String:
	var names={"barrier":["สลักประตูตลาด","Market gate bolt"],"mali":["ป้ามะลิ","Aunt Mali"],"ledger":["สมุดรับของ","Dispatch ledger"],"notice":["ประกาศท่าเรือ","Pier notice"],"crate":["ใบรับข้าว","Rice receipt"],"ghost":["เงาที่ท่าน้ำ","Figure by the pier"],"dock":["เรือที่นัดไว้","Rally boat"],"weighhouse":["ตาชั่งข้าว","Rice scale"],"sluice":["ทางระบายน้ำรอง","Backup sluice"],"item_gear":["เฟืองสนิม","Rusty gear"],"item_oil":["กระป๋องน้ำมัน","Oil can"],"item_flowers":["พวงดอกไม้","Flower garland"],"item_incense":["ธูปหอม","Incense sticks"],"item_candle":["เทียนเล่ม","Votive candle"],"item_kite":["ว่าวของโอ๊ต","the kite"],"item_trap":["ลอบผูกด้ายดำ","bound fish trap"],"item_tape_small":["ม้วนเทปเล็ก","small tape"],"item_battery":["แบตเตอรี่หอ","tower battery"],"item_pipe":["ท่อนข่อยสนาม","dockyard pipe"],"item_flaregun":["ปืนพลุสัญญาณเก่า","old flare pistol"],"item_flare_a":["ลูกพลุสีแดง","red flare shell"],"item_flare_b":["ลูกพลุสีแดง","red flare shell"],"item_heal":["สมุนไพรห้ามเลือด","staunching herbs"],"item_heal2":["สมุนไพรห้ามเลือด","staunching herbs"],"item_heal3":["สมุนไพรห้ามเลือด","staunching herbs"],"item_heal4":["สมุนไพรห้ามเลือด","staunching herbs"],"item_heal5":["สมุนไพรห้ามเลือด","staunching herbs"],"item_knife":["มีดหมอทำครัว","kitchen knife"],"shrine":["ศาลพระภูมิ","Spirit shrine"],"radio":["วิทยุในร้าน","Shop radio"],"hide_under1":["ใต้ถุนบ้าน (ที่ซ่อน)","under the stilt house (hiding)"],"hide_under2":["ใต้ถุนบ้าน (ที่ซ่อน)","under the stilt house (hiding)"],"hide_under3":["ใต้ถุนบ้าน (ที่ซ่อน)","under the stilt house (hiding)"],"hide_jars":["หลังแจกันน้ำ (ที่ซ่อน)","behind the water jars (hiding)"],"hide_school":["ใต้ถุนโรงเรียน (ที่ซ่อน)","under the schoolhouse (hiding)"],"q_icehouse":["ตู้แช่น้ำแข็ง","icehouse chest"],"q_looms":["เครื่องทอผ้า","hand loom"],"q_kiln":["เตาเผาดิน","clay kiln"],"q_shadow":["เงาบนผนังร้าน","shadow on the shop wall"],"q_rainlab":["แผงวัดฝน","rain gauge"],"q_observatory":["เสาวัดระดับน้ำ","water-level post"],"q_botany":["สวนสมุนไพร","herb garden"],"q_typeset":["ลูกพิมพ์","type blocks"],"q_masks":["หน้ากาก","hanging masks"],"q_paddy":["หุ่นไล่กา","scarecrow"],"q_mill":["โรงสีข้าว","rice mill"],"q_boatyard":["เรือรอซ่อม","boat in repair"],"q_gong":["ฆ้องวัด","temple gong"],"q_relay":["กล่องทวนสัญญาณ","relay box"],"chamber_hatch":["ฝาช่องบริการใต้โรงสูบ","service hatch under the pump house"],"chamber_valve":["วาล์วบานหลัก","main gate valve"],"chamber_bundles":["ของผูกที่เรียงอยู่","rows of bound belongings"],"chamber_tapes":["เทปเสียงคนตาย","the dead's tape recordings"],"chamber_exit":["ทางขึ้น","the way up"],"camp_spot":["มุมพักในร้าน","resting corner of the shop"],"boat_hire":["เรือรับจ้างนั่งทอดคลอง","canal hire boat"]}
	if names.has(k): return t(names[k][0],names[k][1])
	if k.begins_with("x_"): return t("ดูใกล้ๆ","Look closer")
	var npc_names:={"npc_fon":["ฝน","Fon"],"npc_kwan":["ขวัญ","Kwan"],"npc_chuen":["ชื่น","Chuen"],"npc_rit":["ลุงฤทธิ์","Uncle Rit"],"npc_yaem":["ครูแย้ม","Teacher Yaem"],"npc_oat":["โอ๊ต","Oat"],"npc_khwan":["ลุงขวัญ","Uncle Khwan"]}
	if k=="motorbike": return t("มอเตอร์ไซค์ประจำทีม","the party motorbike")
	var c2_names:={"c2_temple":["ศาลาวัดคลองตาล สมุดทำบุญ","the temple sala — the merit book"],"c2_shed1":["เรือนกระท่อมหลังแรก","the first boat-shed"],"c2_shed2":["เรือนกระท่อมหลังที่สอง","the second boat-shed"],"c2_sala":["ศาลาริมน้ำ ลังของที่ยังไม่มีเจ้าของ","the pier sala — the unclaimed crate"],"c2_teak":["ต้นตะเคียนและสะพานไม้","the old teak and the plank bridge"],"c2_graves":["หลุมศพไร้ชื่อ","the nameless graves"]}
	if c2_names.has(k): return t(c2_names[k][0],c2_names[k][1])
	if k=="c2_crate": return t("ลังของคนตายที่ท่าตาล่าง","the crate of the dead at Ta Lang pier")
	var bundle_names:={"bundle_fan":["มัดของมีพัดไม้ หูพัดเขียนชื่อจางๆ","the bundle with a wooden fan, faded name on its handle"],"bundle_clothes":["มัดเสื้อผ้าคนงาน ผูกด้ายคราม","a workman's clothes bundle, tied with indigo thread"],"bundle_blue":["ผ้าห่อสีฟ้า ไม่มีชื่อเขียนไว้","the blue wrap — no name written on it"]}
	if bundle_names.has(k): return t(bundle_names[k][0],bundle_names[k][1])
	if k.begins_with("coffin_"): return t("โลงไม้ไร้ชื่อ ห่อผ้าขาว","a nameless palm-wood coffin, white cloth strip")
	if k=="c2_mound_drop": return t("หลุมใหม่บนเนินดินแดง","the fresh plots up the red mound")
	if npc_names.has(k): return t(npc_names[k][0],npc_names[k][1])
	if k.begins_with("ch4_lantern_"): return t("จุดตะเกียงคืนเรียกชื่อ","Light ceremonial lantern bowl")
	if open_world!=null and (k.begins_with("lore_") or k.begins_with("supply_") or k.begins_with("stash_") or k.begins_with("lamp_gen_") or k.begins_with("totem_") or k=="watchtower_lamp"):
		return open_world.label_for_interact(k)
	return ""
func targets()->Array:
	var stage_targets:Array=[]
	match inv.stage:
		"ch2a1": stage_targets=["boat_hire","c2_crate","c2_shed1","c2_shed2","c2_sala","c2_teak","c2_graves","q_mill","camp_spot","radio","item_heal","item_heal2","shrine"]
		"ch2a2": stage_targets=["q_relay","chamber_hatch","c2_temple","boat_hire","c2_shed1","c2_teak","camp_spot","radio","item_heal","shrine"]
		"ch2a3": stage_targets=["c2_sala","sluice","c2_graves","c2_coffin_a","c2_coffin_b","c2_coffin_c","c2_mound_drop","q_relay","c2_temple","c2_teak","boat_hire","camp_spot","radio","item_heal","shrine"]
		"ch3": stage_targets=["c2_temple","c2_graves","c2_teak","boat_hire","camp_spot","radio","item_heal","shrine"]
		"ch4": stage_targets=["camp_spot","shrine","boat_hire","radio","item_heal"]
		"entry": stage_targets=["barrier"]
		"meet","compare","decide": stage_targets=["mali"]
		"investigate": stage_targets=["ledger","notice","crate","weighhouse","radio","camp_spot","sluice","boat_hire","item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","q_icehouse","q_looms","q_kiln","q_shadow","q_rainlab","q_observatory","q_botany","q_typeset","q_masks","q_paddy","q_mill","q_boatyard","q_gong","q_relay","item_flaregun","item_flare_a","item_flare_b","item_pipe","item_heal","item_heal2","item_heal3","item_heal4","item_heal5","item_knife","shrine"]
		"listen": stage_targets=["ghost","sluice","camp_spot","boat_hire","hide_under1","hide_under2","hide_under3","hide_jars","hide_school","radio","item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","q_icehouse","q_looms","q_kiln","q_shadow","q_rainlab","q_observatory","q_botany","q_typeset","q_masks","q_paddy","q_mill","q_boatyard","q_gong","q_relay","item_flaregun","item_flare_a","item_flare_b","item_pipe","item_heal","item_heal2","item_heal3","item_heal4","item_heal5","item_knife","shrine"]
		"act3": stage_targets=["chamber_hatch","chamber_valve","chamber_bundles","chamber_tapes","chamber_exit","item_flare_a","item_flare_b","item_pipe","shrine"]
		"rally": stage_targets=["dock","sluice","chamber_exit","chamber_valve","chamber_bundles","chamber_tapes","item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","item_flaregun","item_flare_a","item_flare_b","item_pipe","item_heal","item_heal2","item_heal3","item_heal4","item_heal5","item_knife","shrine"]
	for id in examine_defs:
		stage_targets.append(id)
	if inv.stage not in ["","entry","fight"]:
		for mk in marks:
			var mks:=str(mk)
			if mks.begins_with("lore_") or mks.begins_with("supply_") or mks.begins_with("lamp_gen_") or mks=="watchtower_lamp" or mks.begins_with("ch4_lantern_"):
				stage_targets.append(mk)
			elif mks.begins_with("stash_") and (rpg==null or not rpg.looted_stashes.has(mks)):
				stage_targets.append(mk)
			elif mks.begins_with("totem_") and (rpg==null or not rpg.purged_totems.has(mks)):
				stage_targets.append(mk)
	if inv.stage in ["investigate","listen","rally","compare","decide","meet"]:
		for k in marks:
			if k.begins_with("npc_"): stage_targets.append(k)
	return stage_targets

# Shop interactions require a reachable counter position, the correct floor, and an
# unobstructed sightline from the actual play camera. A ray from the actor origin
# (at the feet) can hit the counter, or incorrectly pass beneath a closed shutter.
func shop_visible(k:String)->bool:
	var approach:=shop_marks.get(k+"_approach") as Node3D
	var aim:=shop_marks.get(k+"_sight") as Node3D
	if not approach and not aim and not world.has_method("can_use_shop_counter"):
		# Legacy/debug worlds without the house still have their original stall flow.
		return true
	if not approach or not aim:return false
	var diff:Vector3=p.global_position-approach.global_position
	if absf(diff.y)>FLOOR_TOLERANCE or Vector2(diff.x,diff.z).length()>SHOP_REACH:return false
	if world.has_method("can_use_shop_counter") and not world.call("can_use_shop_counter",p.global_position):return false
	var eye:Vector3=p.cam.global_position
	var at:=aim.global_position
	if not p.cam.is_position_in_frustum(at):return false
	var query:=PhysicsRayQueryParameters3D.create(eye,at,1,[p.get_rid()])
	query.hit_from_inside=true
	# mali stands behind her own counter — a zero-tolerance ray makes her impossible
	# to talk to across it. a hit right at her is her own fixture; only earlier
	# blockage (a real wall) should hide the interaction.
	var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return true
	# leaning over a shop counter: furniture right at the player's own chest must not
	# hide the keeper behind it — real conversation happens across counters
	var hp:=hit["position"] as Vector3
	var eye_flat:=Vector2(eye.x,eye.z)
	# the lean exception is for customers inside the shop only — pressed against the
	# facade from OUTSIDE, the same tolerance would read mali through the wall
	var pp:Vector3=p.global_position
	var inside:bool=pp.x<-8.3 and pp.x>-16.5 and pp.z<-0.3 and pp.z>-5.3
	if inside and (hp-eye).length()<1.55 and Vector2(hp.x,hp.z).distance_to(eye_flat)<1.3:
		return true
	return hp.distance_to(at)<=1.2

func nearest_to_player()->String:
	var best:=""
	var score:=INF
	for k in targets():
		if not marks.has(k):continue
		if k in ["mali","ledger"] and not shop_visible(k):continue
		if k=="chamber_valve" and has_meta("canon_A4_done"):continue
		# once the exhumation is agreed the old graves stop being a target — the
		# coffins beside them are the interactable now, and proximity would steal it
		if k=="c2_graves" and inv.stage=="ch2a3" and has_meta("canon_C2A3_06"):continue
		var focus:=shop_marks.get(k+"_sight",marks[k]) as Node3D
		var diff:Vector3=focus.global_position-p.global_position
		var flat:=Vector2(diff.x,diff.z)
		var reach:float=3.65+(0.45 if has_skill(4) else 0.0)+(rpg.interact_reach_bonus() if rpg!=null else 0.0)
		if flat.length()>reach or absf(diff.y)>3.4:continue
		var ahead:Vector3=-p.global_transform.basis.z
		var facing:=Vector2(ahead.x,ahead.z).dot(flat.normalized())
		if flat.length()>1.65 and facing<0.05:continue
		if (k.begins_with("item_") or k.begins_with("q_")) and actors.has("ghost") and is_instance_valid(actors["ghost"]):
			# flavor loot locks out while the figure is on top of you — but weapons
			# never do: the exact moment you need the pipe is when it is close
			if k not in ["item_pipe","item_knife"]:
				var gg:Node3D=actors["ghost"]
				if gg.visible and gg.global_position.distance_to(p.global_position)<3.5:continue
		if is_instance_valid(p.cam) and k!="chamber_hatch" and (k.begins_with("item_") or k.begins_with("npc_") or k.begins_with("q_") or k.begins_with("hide_") or k.begins_with("chamber_") or k.begins_with("x_") or k.begins_with("stash_") or k.begins_with("lamp_gen_") or k.begins_with("totem_")):
			var q:=PhysicsRayQueryParameters3D.create(p.cam.global_position,focus.global_position,1,[p.get_rid()])
			q.hit_from_inside=true
			var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(q)
			var occ_tol:float=1.15 if k.begins_with("stash_") else 0.95
			if not hit.is_empty() and (hit["position"] as Vector3).distance_to(focus.global_position)>occ_tol:continue
		var value:=flat.length()-facing*0.65
		if k.begins_with("x_") or k.begins_with("npc_") or k=="radio": value+=1.4
		if k=="mali": value-=2.0
		elif k in ["ghost","ledger","notice","crate","weighhouse","dock","chamber_hatch","chamber_exit","barrier","sluice_gate"]: value-=1.1
		elif k=="chamber_valve": value-=1.1
		elif k.begins_with("item_") or k.begins_with("q_"): value+=0.5
		if k.begins_with("q_"): value+=1.0
		if k.begins_with("stash_"): value+=1.6
		elif k.begins_with("lamp_gen_") or k.begins_with("totem_"): value+=1.2
		if k.begins_with("lore_") or k.begins_with("supply_"): value+=2.4
		if value<score: best=k;score=value
	return best


var _follower_meshes: Dictionary = {}
var _follower_anims: Dictionary = {}
var _follower_y_clock: Dictionary = {}
var _follower_y_target: Dictionary = {}
var _ek_taunt_cd := 0.0
var _aom_lamp: OmniLight3D = null

func update_party_followers(dt:float):
	if party_ai==null: party_ai=PartyAIScript.new()
	party_ai.tick(self, dt)

func tick_surge(dt):
	# the second surge runs on a real clock: from the moment Ek opens the water
	# gate the canal starts climbing. pressure is escalation, never a fail state —
	# the dead cannot lose, but the living remember how close it was
	if inv==null or ui==null: return
	if inv.stage=="ch2a3" and has_meta("canon_C2A3_04") and not has_meta("canon_C2A3_07"):
		if surge_clock<0.0: surge_clock=0.0
		surge_clock+=dt
		var barks:={120:t("กล้า: น้ำขึ้นแล้วนะ เร็วกว่าที่นพคาดไว้ ขยับเข้า!","Kla: the water is up already — faster than Nop reckoned. Move!"),270:t("ขิม: ต้น น้ำเลียขอบคลองแล้วข้างล่าง ครึ่งทางของคืนนี้ผ่านไปแล้ว","Khim: Ton — the water is licking the canal lip down there. Half this night is spent."),360:t("เสียงน้ำเปลี่ยนไปทั้งคลอง — คลื่นถึงเขื่อนแล้ว ของที่ยังไม่ได้ขน จะไม่มีใครได้ขนอีก","The canal's voice changes end to end — the surge is at the dam. Whatever is not moved by now, no one will move again.")}
		for mark in barks:
			if surge_clock>=float(mark) and not surge_bark_marks.has(mark):
				surge_bark_marks.append(mark)
				ui.say(barks[mark])
		if ambience: ambience.set_rain_intensity(clampf(0.45+surge_clock/360.0*0.55,0.45,1.0))
		# the clock survives save+quit: facts persist with the save, so the water
		# does not forget how close it was
		inv.facts["surge_clock"]=snappedf(surge_clock,1.0)
	elif surge_clock>=0.0 and has_meta("canon_C2A3_07"):
		surge_clock=-1.0
		surge_bark_marks=[]
		if inv!=null and inv.facts.has("surge_clock"): inv.facts.erase("surge_clock")
	# coffin props follow story state — cheap enough to check per frame
	refresh_coffin_props()

func _process(dt):
	tick_boat_ride(dt)
	tick_moto_ride(dt)
	tick_naming_lanterns(dt)
	tick_surge(dt)
	if rpg!=null: rpg.tick(dt,self)
	if open_world!=null: open_world.tick(dt)
	if haunt_director!=null: haunt_director.tick(dt)
	if audio_mix!=null:
		var any_vo:bool=(vo_player!=null and vo_player.playing) or (opening!=null and opening.vo_pl!=null and opening.vo_pl.playing)
		audio_mix.set_vo_playing(any_vo)
		audio_mix.tick(dt)
	if input_cfg!=null:
		for trig_tok in input_cfg.poll_trigger_edges():
			combat_pad=true
			var taid:String=input_cfg.action_for_token(trig_tok)
			if taid!="": handle_pad_action(taid)
	_update_chamber_glows(dt)
	if p==null or not is_instance_valid(p) or not p.is_inside_tree():return
	elapsed+=dt
	# interact buffer: a press fired a hair too early still counts when the target
	# walks into reach within a few frames — unresponsive-use reads as broken game
	if has_meta("ibuf"):
		var ib:float=float(get_meta("ibuf"))-dt
		if ib<=0.0: remove_meta("ibuf")
		else:
			set_meta("ibuf",ib)
			if not ui.modal and nearest_to_player()!="":
				remove_meta("ibuf")
				interact()
	if _outskirts_node == null and world != null:
		_outskirts_node = world.find_child("Outskirts",true,false)
	if _outskirts_node and _outskirts_node.has_method("tick"):
		_outskirts_node.tick(dt, p.global_position)
		if _outskirts_node.has_method("tick_animals"): _outskirts_node.tick_animals(dt)
		if _outskirts_node.has_method("tick_atmosphere"): _outskirts_node.tick_atmosphere(dt)
	if _talang_node == null and world != null:
		_talang_node = world.find_child("TaLang",true,false)
	if _talang_node and _talang_node.has_method("tick"): _talang_node.tick(dt)
	if guide and ui:
		var pt:=pinned_target()
		guide.forced_target=pt if pt!="" else ch2plus_guide_target()
		guide.update_guide(p.global_position,p.yaw,inv.stage,inv,marks,ui.modal,dt,not ui.inv_items.has("item_pipe") and not ui.inv_items.has("item_knife"))
	if cinematics and cinematics.is_active() and view_cam: cinematics.tick(view_cam,dt)
	if ambience and ambience.has_method("tick"):
		ambience.tick(dt)
		if ambience.has_method("tick_events"): ambience.tick_events(dt, p.global_position)
	# struck-ghost flash decay (cached OmniLight3D refs, zero per-frame tree scan)
	var _flash_list:Array=[]
	if actors.has("ghost"): _flash_list.append(actors.ghost)
	for _fk in ghost_extras: _flash_list.append(ghost_extras[_fk])
	for fl in _flash_list:
		if fl==null or not is_instance_valid(fl): continue
		var ft:=float(fl.get_meta("flash_t",0.0))
		if ft>0.0:
			ft=maxf(0.0,ft-dt)
			fl.set_meta("flash_t",ft)
			var fid:int=fl.get_instance_id()
			if not _ghost_lights.has(fid):
				_ghost_lights[fid]=fl.find_children("*","OmniLight3D",true,false)
			for li in (_ghost_lights[fid] as Array):
				if is_instance_valid(li):
					(li as OmniLight3D).light_energy=1.35+ft*7.0
	tick_banter(dt)
	if canon!=null or ui.modal: banter_lines.clear()
	banter_clock-=dt
	if banter_clock<=0.0:
		banter_clock=randf_range(55.0,95.0)
		if canon==null and not ui.modal and inv.stage in ["investigate","listen","compare","decide"]:
			if not hunt_active():
				var idx:=int(get_meta("banter_idx",0))
				if idx<16: play_banter(idx)
	zone_active=false
	if ambience and ambience.has_method("set_mood") and inv.stage not in ["fight","entry"]:
		var zone_mood:=""
		var zp:Vector3=p.global_position
		if zp.y<-3.0: zone_mood="chamber"
		elif zp.z>63.5: zone_mood="talang"
		elif zp.z>38.0 and zp.x>4.0 and zp.x<14.0: zone_mood="temple"
		elif zp.z>44.0 and zp.x>11.0: zone_mood="school"
		elif zp.x<-7.5 and zp.z>-11.0 and zp.z<-1.0: zone_mood="pump"
		elif zp.z>-13.0 and zp.z<6.0 and absf(zp.x)<7.0: zone_mood="market"
		if zone_mood!="":
			if ambience._mood!=zone_mood: ambience.set_mood(zone_mood)
			zone_active=true
	if ambience and ambience.has_method("set_mood"):
		var mood_now:="calm"
		if has_meta("rain_fall") and ambience:
			var rf=get_meta("rain_fall")
			if rf: rf.intensity=ambience.rain_level
		if _khlong_water == null and world != null:
			_khlong_water = world.find_child("Khlong_current",true,false)
		var water = _khlong_water
		if water:
			var target_y:float={"entry":-0.36,"meet":-0.35,"investigate":-0.33,"compare":-0.29,"decide":-0.27,"listen":-0.22,"rally":-0.16,"fight":-0.12,"rope":-0.12}.get(inv.stage,-0.30)
			if inv.stage=="ch2a3" and has_meta("canon_C2A3_04"):
				if not has_meta("canon_C2A3_07"):
					target_y=lerpf(-0.30,-0.11,clampf(maxf(surge_clock,0.0)/360.0,0.0,1.0))
				else:
					target_y=-0.33
			var surge_f:=0.0
			if inv.stage=="ch2a3" and has_meta("canon_C2A3_04") and not has_meta("canon_C2A3_07"):
				surge_f=clampf(maxf(surge_clock,0.0)/360.0,0.0,1.0)
			var wmat:ShaderMaterial=water.material_override as ShaderMaterial
			if wmat and absf(get_meta("surge_applied",-1.0)-surge_f)>0.02:
				wmat.set_shader_parameter("surge",surge_f)
			if _talang_water == null and world != null:
				_talang_water = world.find_child("TaLang_current",true,false)
			var tl = _talang_water
			if tl:
				var tmat:ShaderMaterial=tl.material_override as ShaderMaterial
				if tmat and absf(get_meta("surge_applied",-1.0)-surge_f)>0.02:
					tmat.set_shader_parameter("surge",surge_f)
				var tl_target:float=-0.38
				if inv.stage=="ch2a3" and has_meta("canon_C2A3_04"):
					if not has_meta("canon_C2A3_07"):
						tl_target=lerpf(-0.38,-0.13,clampf(maxf(surge_clock,0.0)/360.0,0.0,1.0))
					else:
						tl_target=-0.34
				tl.position.y=lerpf(tl.position.y,tl_target,minf(1.0,dt*0.08))
			if wmat and absf(get_meta("surge_applied",-1.0)-surge_f)>0.02:
				set_meta("surge_applied",surge_f)
			water.position.y=lerpf(water.position.y,target_y,minf(1.0,dt*0.08))
		if inv.stage!=_last_saved_stage and inv.stage not in ["","entry"]:
			_last_saved_stage=inv.stage
			save_game()
			if horror:
				if inv.stage=="listen": horror.jumpscare(0.8,"sting")
				elif inv.stage=="fight": horror.jumpscare(0.9,"sting2")
				elif inv.stage=="rally": horror.shriek_far(-10.0)
		if inv.stage in ["rally","fight"]: spawn_dock_crowd()
		if inv.stage=="rally" and not has_meta("barked_party_rally"):
			set_meta("barked_party_rally",true)
			if canon_scene_exists("SYS-PARTY-RALLY"): play_scene_barks("SYS-PARTY-RALLY")
		if inv.stage in ["listen"]: mood_now="dread"
		elif inv.stage in ["fight","rally"]: mood_now="tense"
		if not zone_active and ambience._mood!=mood_now: ambience.set_mood(mood_now)
	update_party_followers(dt)
	if horror:
		var gd:float=99.0
		var gv:=false
		if actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.is_inside_tree():
			gv=actors.ghost.visible
			if gv: gd=actors.ghost.global_position.distance_to(p.global_position)
		horror.tick(dt,inv.stage,gv,gd)
	_tick_ghost_knockback(dt)
	_tick_active_flares(dt)
	if torch_dazzle_t > 0.0: torch_dazzle_t = maxf(0.0, torch_dazzle_t - dt)
	if torch_dazzle_cd > 0.0: torch_dazzle_cd = maxf(0.0, torch_dazzle_cd - dt)
	tick_melee(dt)
	ensure_viewmodel()
	pose_viewmodel()
	tick_combat(dt)
	tick_ghost_rush(dt)
	tick_swim()
	tick_ambient_sys()
	tick_ghost_safehouse()
	district_tick()
	mimic_tick(dt)
	ghost_extras_tick(dt)
	rally_tick()
	prologue_beats_tick()
	stage_canon_actors(dt)
	# A relocation/save restore must not leave the player watching a distant gate.
	if latch_return and p.global_position.distance_squared_to(latch_feet)>.36:
		cancel_latch_view()
		ui.dot.show()
	if ui.modal:compose_shop_shot()
	if web_probe and elapsed>=next_probe:
		next_probe=elapsed+0.18
		var probe={"stage":inv.stage,"page":page,"pos":[snappedf(p.position.x,0.01),snappedf(p.position.y,0.01),snappedf(p.position.z,0.01)],"yaw":p.yaw,"target":nearest_to_player(),"modal":ui.modal,"opts":[],"marks":{},"th":ui.th}
		for b in ui.buttons.get_children():
			var r:Rect2=b.get_global_rect()
			probe.opts.append([b.text,r.get_center().x,r.get_center().y])
		probe["size"]=[ui.root.size.x,ui.root.size.y]
		if room_client:
			var meta:Dictionary={
				"status":room_client.status,"count":room_client.players.size(),
				"host":room_client.is_host(),"room_code":room_client.room_code,
				"peers":coop_play.peers.size() if coop_play else 0,"controls":{}
			}
			if is_instance_valid(room_lobby):
				var controls:Dictionary={"nickname":room_lobby.nickname,"code":room_lobby.code,
					"create":room_lobby.create_btn,"join":room_lobby.join_btn,"share":room_lobby.share_btn,
					"start":room_lobby.start_btn}
				for key in controls:
					var c:Control=controls[key]
					if c.is_visible_in_tree():
						var center:=c.get_global_rect().get_center()
						meta.controls[key]=[center.x,center.y]
					else:meta.controls[key]=null
			probe["online"]=meta
		probe["knocks"]=knock_audio
		probe["look"]=p.look_scale
		probe["motion"]=reduced_motion
		var pause_rect:Rect2=ui.pause_button.get_global_rect()
		probe["pause_xy"]=[pause_rect.get_center().x,pause_rect.get_center().y]
		probe["pulse_index"]=inv.pulse_index
		probe["boatman"]={"phase":boatman.phase,"progress":boatman.progress(),"interrupts":boatman.interrupts,"rope":inv.rope_choice,"anchor_damage":inv.anchor_damage}
		probe["recorder_drawn"]=recorder_view!=null and recorder_view.drawn
		probe["shop_anchors"]={}
		for m in shop_marks:
			var sp:Vector3=shop_marks[m].global_position
			probe.shop_anchors[m]=[sp.x,sp.y,sp.z]
		for m in marks:
			var mp:Vector3=marks[m].global_position
			probe.marks[m]=[mp.x,mp.y,mp.z]
		JavaScriptBridge.eval("window.monsoonReadOnly="+JSON.stringify(probe),true)
	if title_backdrop(page) and view_cam and view_cam.current:
		view_cam.global_position=cover_position()
		view_cam.look_at(cover_look())
	if inv.stage in ["listen","rally"]:
		if actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.is_inside_tree():
			actors.ghost.visible=inv.stage=="listen"
			actors.ghost.position.y=0.035*sin(elapsed*1.8)
		if page=="tune": update_knocks(dt)
		field_effect.light_energy=0.64+0.36*sin(elapsed*5.0) if inv.stage=="listen" else 0.0
	if p.global_position.y < -8.5:
		p.global_position=world.get_spawn();p.velocity=Vector3.ZERO
	if inv.stage=="rally" and inv.rope_choice!="" and not cast_rallied and marks.has("dock"):
		cast_rallied=true
		var i:=0
		for member in ["party_khim","party_aom","party_ek"]:
			if actors.has(member):
				actors[member].global_position=marks.dock.global_position+Vector3([-1.25,0.35,1.68][i],0.02,0.9)
				actors[member].rotation.y=0.2*(1-i)
			i+=1
	if ui.modal or latch_return:return
	if inv.stage=="fight":
		combat_hud();return
	nearest=nearest_to_player()
	var cp=climb_near()
	var climb_wins:bool=should_climb_override(cp,nearest)
	if hidden_in!="":
		# hidden: the only affordance is slipping out — no interaction noise
		ui.prompt.visible=false
	elif climb_wins:
		ui.prompt.visible=true
		var c_cue:String=t("แตะ · ","Tap · ") if (DisplayServer.is_touchscreen_available() or (touch_controls!=null and touch_controls.is_play_hud_active())) else ((input_cfg.glyph_for("interact")+"   ") if (combat_pad and input_cfg!=null) else "[ E ]   ")
		ui.prompt.text=(c_cue+(t("ปีนลง","Climb down") if cp.get("down",false) else t("ปีนขึ้นบ้าน","Climb up")))
	elif nearest!="":
		ui.prompt.visible=true
		var cue:String=t("แตะสำรวจ · ","Tap · ") if (DisplayServer.is_touchscreen_available() or (touch_controls!=null and touch_controls.is_play_hud_active())) else ((input_cfg.glyph_for("interact")+"   ") if (combat_pad and input_cfg!=null) else "[ E ]   ")
		ui.prompt.text=cue+item_name(nearest)
	else:
		ui.prompt.visible=false
	update_objective()

func climb_near() -> Variant:
	if ui.modal: return null
	if not is_instance_valid(world): return null
	if not world.has_meta("climb_points"): return null
	for cp in world.get_meta("climb_points"):
		var foot:Vector3=cp["foot"]
		var lip:Vector3=cp["lip"]
		var d:Vector3=foot-p.global_position
		if Vector2(d.x,d.z).length()<2.0 and absf(d.y)<1.6 and p.global_position.y<lip.y-0.4:
			return cp
		# reverse: standing up top near the lip offers the way back down
		var d2:Vector3=lip-p.global_position
		if Vector2(d2.x,d2.z).length()<1.45 and p.global_position.y>lip.y-0.6:
			return {"foot":lip,"lip":foot,"down":true}
	return null

func should_climb_override(cpn: Variant, near_id: String) -> bool:
	if cpn == null:
		return false
	var cfoot: Vector3 = cpn["foot"]
	var fdist: float = Vector2(cfoot.x - p.global_position.x, cfoot.z - p.global_position.z).length()
	var soft: bool = near_id == "" or near_id.begins_with("x_") or near_id.begins_with("npc_")
	if not (fdist < 1.05 or soft):
		return false
	var ow_front := false
	if (near_id.begins_with("stash_") or near_id.begins_with("lore_") or near_id.begins_with("supply_")) and marks.has(near_id):
		var od: Vector3 = (marks[near_id] as Node3D).global_position - p.global_position
		var oflat := Vector2(od.x, od.z)
		var oa: Vector3 = -p.global_transform.basis.z
		ow_front = oflat.length() < 2.1 and (oflat.length() < 0.4 or Vector2(oa.x, oa.z).normalized().dot(oflat.normalized()) > 0.35)
	return near_id == "" or (not ow_front and not (near_id.begins_with("item_") or near_id.begins_with("hide_") or near_id.begins_with("c2_") or near_id.begins_with("q_") or near_id.begins_with("lamp_gen_") or near_id.begins_with("totem_") or near_id.begins_with("ch4_lantern_") or near_id in ["ghost","mali","ledger","barrier","dock","chamber_hatch","notice","crate","weighhouse","radio","camp_spot","sluice","boat_hire","shrine","watchtower_lamp"]))

func climb_house(cp:Dictionary):
	p.locked=true
	ui.prompt.visible=false
	var from:Vector3=p.global_position
	var lip:Vector3=cp["lip"]
	p.face(lip)
	var t0:=0.0
	var rung2:=false
	if ambience and ambience.has_method("play_sfx") and ResourceLoader.exists("res://assets/audio/step_wood.ogg"):
		ambience.play_sfx("res://assets/audio/step_wood.ogg", -8.0, 0.05, 0.05)
	while t0<0.48:
		await get_tree().physics_frame
		t0+=get_physics_process_delta_time()
		var k:float=clampf(t0/0.48,0,1)
		if not rung2 and k>=0.5:
			rung2=true
			if ambience and ambience.has_method("play_sfx") and ResourceLoader.exists("res://assets/audio/step_wood.ogg"):
				ambience.play_sfx("res://assets/audio/step_wood.ogg", -7.5, 0.05, 0.05)
		var pos:Vector3=from.lerp(lip,k)
		# two rung-steps: double frequency bob, plus a small lateral sway like
		# weight shifting foot to foot
		pos.y=lerpf(from.y,lip.y,k)+absf(sin(k*PI*2.0))*0.14
		pos+=p.global_transform.basis.x*sin(k*PI*4.0)*0.025
		p.global_position=pos
		p.velocity=Vector3.ZERO
	p.global_position=lip
	p.velocity=Vector3.ZERO
	if cp.has("in") and not cp.get("down",false):
		p.face(cp["in"])
	await get_tree().physics_frame
	p.locked=false

var _chamber_glows:Array=[]
var _item_glows:Array=[]
var _dist_lights:Array=[]
var _glow_scan_done:=false
var _surface_nodes:Array=[]
var _outskirts_node: Node = null
var _talang_node: Node3D = null
var _service_chamber: Node3D = null
var _khlong_water: Node3D = null
var _talang_water: Node3D = null
var _name_waiter: Node3D = null
var _hatch_seam_light: OmniLight3D = null
var _ghost_lights: Dictionary = {}
var _house_interiors: Array = []
var _school_interiors: Array = []
var _dist_light_base: Dictionary = {}
var _last_obj_sig := ""
var _canon_scene_cache: Dictionary = {}
var _canon_cache_loaded := false
var _surface_scan_done:=false
var _surface_hidden:=false
var _cull_clock:=0.0
var _shadow_clock:=0.0

func _is_hero_or_excluded_light(li: OmniLight3D) -> bool:
	var n_low := str(li.name).to_lower()
	if n_low in ["chamber_candle_glow", "item_pickup_glow", "hatch_seam_light", "ghost_corpse_light", "aom_lantern_light", "lantern_fill"]:
		return true
	var cur: Node = li.get_parent()
	while cur != null and cur != world:
		if cur.name in ["MaliGroceryHouse", "ServiceChamber"]:
			return true
		cur = cur.get_parent()
	return false

func _update_chamber_glows(dt:float=0.05):
	if not _glow_scan_done:
		_glow_scan_done=true
		_service_chamber = world.find_child("ServiceChamber",true,false) as Node3D if is_instance_valid(world) else null
		_outskirts_node = world.find_child("Outskirts",true,false) if is_instance_valid(world) else null
		_talang_node = world.find_child("TaLang",true,false) as Node3D if is_instance_valid(world) else null
		_khlong_water = world.find_child("Khlong_current",true,false) as Node3D if is_instance_valid(world) else null
		_talang_water = world.find_child("TaLang_current",true,false) as Node3D if is_instance_valid(world) else null
		_name_waiter = world.find_child("name_waiter",true,false) as Node3D if is_instance_valid(world) else null
		_hatch_seam_light = world.find_child("hatch_seam_light",true,false) as OmniLight3D if is_instance_valid(world) else null
		_exp_nodes.clear()
		if is_instance_valid(world):
			for e_def in [["ExpansionWest",Vector3(-32,1.5,14)],["ExpansionEast",Vector3(36,1.0,18)],["ExpansionNorth",Vector3(2,1.0,-32)],["ExpansionSouth",Vector3(10,1.5,52)]]:
				var en:=world.find_child(str(e_def[0]),true,false) as Node3D
				if en!=null: _exp_nodes.append([en,e_def[1]])
		for gl2 in find_children("chamber_candle_glow","OmniLight3D",true,false):
			_chamber_glows.append(gl2)
		for gi2 in find_children("item_pickup_glow","OmniLight3D",true,false):
			_item_glows.append(gi2)
		if is_instance_valid(world):
			for hi in world.find_children("HouseInterior","MeshInstance3D",true,false):
				_house_interiors.append(hi)
			for si in world.find_children("SchoolInterior","MeshInstance3D",true,false):
				_school_interiors.append(si)
			for dl in world.find_children("*","OmniLight3D",true,false):
				var ol := dl as OmniLight3D
				if ol != null and not _is_hero_or_excluded_light(ol) and ol not in _chamber_glows and ol not in _item_glows:
					_dist_lights.append(ol)
					_dist_light_base[ol.get_instance_id()] = ol.light_energy
	_cull_clock-=dt
	var underground:bool=p.global_position.y<-1.2
	if not _surface_scan_done and is_instance_valid(world):
		_surface_scan_done=true
		for c in world.get_children():
			if not (c is Node3D):continue
			if c.name=="ServiceChamber":continue
			if (c as Node3D).global_position.y<-1.0:continue
			_surface_nodes.append(c)
	if underground!=_surface_hidden:
		_surface_hidden=underground
		_cull_clock=0.0
		for sn in _surface_nodes:
			if not is_instance_valid(sn): continue
			if underground:
				sn.visible=false
			else:
				if sn==_talang_node or str(sn.name).begins_with("Expansion") or str(sn.name) in ["paddy_krahang","shrine_guardian","hill_preta"] or str(sn.name).begins_with("totem_"):
					continue
				sn.visible=true
	if is_instance_valid(_service_chamber) and _service_chamber.visible != underground:
		_service_chamber.visible = underground
	# Keep OmniLight3D shadows disabled in GL Compatibility (6 cubemap faces cost +600..890 draws/frame);
	# High preset retains directional sun shadow (24m), full 1.0 render scale, 100% rain/motes, and 52m light fade.
	_shadow_clock -= dt
	if _shadow_clock <= 0.0:
		_shadow_clock = 0.5
		for dl_s in _dist_lights:
			if is_instance_valid(dl_s) and (dl_s as OmniLight3D).shadow_enabled:
				(dl_s as OmniLight3D).shadow_enabled = false
	if _cull_clock>0.0:
		return
	_cull_clock=0.20
	var want_rain:bool=(not underground) and (page!="p00")
	for rk in ["rain_fall","rain_splash"]:
		if has_meta(rk):
			var rp=get_meta(rk)
			if is_instance_valid(rp) and rp is GPUParticles3D:
				if (rp as GPUParticles3D).emitting!=want_rain:
					(rp as GPUParticles3D).emitting=want_rain
	# True TaLang district culling (205 meshes + 4 lights hidden when north of z=34)
	if not underground and is_instance_valid(_talang_node):
		var show_tl:bool=(p.global_position.z>=34.0) or boat_riding
		if _talang_node.visible!=show_tl:
			_talang_node.visible=show_tl
	# Distance-cull expanded world wings scaled by quality_step
	var exp_r:float=[48.0,62.0,74.0][clampi(quality_step,0,2)]
	var exp_sq:float=exp_r*exp_r
	for ep in _exp_nodes:
		var enode:=ep[0] as Node3D
		if not is_instance_valid(enode): continue
		var e_show:bool=(not underground) and p.global_position.distance_squared_to(ep[1] as Vector3)<exp_sq
		if enode.visible!=e_show: enode.visible=e_show
	# Cull house & school interiors outside close viewing range scaled by quality_step
	var hi_r:float=[14.0,18.0,20.0][clampi(quality_step,0,2)]
	var hi_sq := hi_r * hi_r
	for hi_n in _house_interiors:
		if not is_instance_valid(hi_n): continue
		var h_show := (not underground) and (hi_n as Node3D).global_position.distance_squared_to(p.global_position) < hi_sq
		if (hi_n as Node3D).visible != h_show: (hi_n as Node3D).visible = h_show
	var si_r:float=[18.0,24.0,28.0][clampi(quality_step,0,2)]
	var si_sq := si_r * si_r
	for si_n in _school_interiors:
		if not is_instance_valid(si_n): continue
		var s_show := (not underground) and (si_n as Node3D).global_position.distance_squared_to(p.global_position) < si_sq
		if (si_n as Node3D).visible != s_show: (si_n as Node3D).visible = s_show
	for gl3 in _chamber_glows:
		if is_instance_valid(gl3) and gl3.visible!=underground: gl3.visible=underground
	var max_item_sq:float=14.0*14.0
	for gi3 in _item_glows:
		if not is_instance_valid(gi3): continue
		var near:bool=(not underground) and gi3.global_position.distance_squared_to(p.global_position)<max_item_sq
		if gi3.visible!=near: gi3.visible=near
	# Smooth distance fade on non-hero world practical lights (Low 22m / Std 34m / High 52m)
	var light_dist:float=[22.0,34.0,52.0][clampi(quality_step,0,2)]
	var fade_begin:float=light_dist*0.72
	for dl3 in _dist_lights:
		if not is_instance_valid(dl3): continue
		var ol3 := dl3 as OmniLight3D
		if underground:
			if ol3.visible: ol3.visible=false
			continue
		var d:float=ol3.global_position.distance_to(p.global_position)
		if d>=light_dist:
			if ol3.visible: ol3.visible=false
		else:
			if not ol3.visible: ol3.visible=true
			var base_e:float=float(_dist_light_base.get(ol3.get_instance_id(), ol3.light_energy))
			var f:float=1.0 if d<=fade_begin else clampf(1.0-(d-fade_begin)/(light_dist-fade_begin),0.0,1.0)
			ol3.light_energy=base_e*f

var surge_clock:=-1.0
var surge_bark_marks:=[]
var coffin_nodes:={}

func carrying_bundle()->String:
	for b in ["bundle_fan","bundle_clothes","bundle_blue"]:
		if ui.inv_items.has(b): return b
	return ""

func wrong_delivery(spot:String):
	# the family knows their own dead — a wrong bundle gets a gentle correction,
	# and after two misses Aom spells it out rather than letting the player wander
	var key:="wrongtry_"+spot
	var tries:=int(get_meta(key,0))+1
	set_meta(key,tries)
	var correct:String={"c2_shed1":"bundle_fan","c2_shed2":"bundle_clothes","c2_sala":"bundle_blue"}[spot]
	if tries>=2:
		var answer:String={"bundle_fan":t("พัดไม้หูเขียนชื่อ","the fan bundle"),"bundle_clothes":t("มัดเสื้อผ้าผูกด้ายคราม","the indigo-tied clothes"),"bundle_blue":t("ผ้าห่อสีฟ้า","the blue wrap")}[correct]
		ui.say(t("อ้อม: ไม่ใช่มัดนี้ต้น ที่นี่รอ%s กลับไปดูที่ลังอีกทีเถอะ","Aom: not this bundle, Ton — this house waits for %s. Check the crate again.")%answer)
	else:
		ui.say(t("เขาไม่รับไว้ — ของมัดนี้ไม่ใช่ของบ้านนี้ ลองนึกจากสิ่งที่เขาเล่าแล้วกลับไปดูที่ลังอีกที","They don't take it — this bundle doesn't belong to this house. Recall what they told you, then look at the crate again."))

func coffins_done()->int:
	var n:=0
	for f in ["sq_coffin_a","sq_coffin_b","sq_coffin_c"]:
		if has_meta(f): n+=1
	return n

func carrying_coffin()->String:
	for c in ["coffin_a","coffin_b","coffin_c"]:
		if ui.inv_items.has(c): return c
	return ""

func refresh_coffin_props():
	# the three plain coffins wait by the old graves once the village agrees to
	# move them; delivered ones rest on the mound, carried ones ride the shoulder
	if not is_inside_tree(): return
	var active:bool=inv.stage=="ch2a3" and has_meta("canon_C2A3_06") and coffins_done()<3
	var grave_pos:={"coffin_a":Vector3(9.2,0.35,91.6),"coffin_b":Vector3(10.4,0.35,92.2),"coffin_c":Vector3(9.6,0.35,93.3)}
	for cid in ["coffin_a","coffin_b","coffin_c"]:
		var flag:String="sq_"+cid
		var node:Node3D=coffin_nodes.get(cid)
		if node==null or not is_instance_valid(node):
			node=Node3D.new();node.name="c2_"+cid
			node.position=grave_pos[cid]
			add_child(node)
			coffin_nodes[cid]=node
			# a simple palm-wood coffin: long low box, rope lashings, white cloth strip
			var body:=MeshInstance3D.new()
			var bm:=BoxMesh.new();bm.size=Vector3(0.55,0.32,1.7)
			body.mesh=bm
			var bmat:=StandardMaterial3D.new();bmat.albedo_color=Color(0.48,0.36,0.2);bmat.roughness=0.85
			body.material_override=bmat
			body.position.y=0.16
			node.add_child(body)
			var cloth:=MeshInstance3D.new()
			var cm:=BoxMesh.new();cm.size=Vector3(0.57,0.05,0.4)
			cloth.mesh=cm
			var cmat2:=StandardMaterial3D.new();cmat2.albedo_color=Color(0.9,0.88,0.8)
			cloth.material_override=cmat2
			cloth.position=Vector3(0,0.33,0.2)
			node.add_child(cloth)
		var should:bool=active and not has_meta(flag) and not ui.inv_items.has(cid)
		node.visible=should
		if should:
			marks["c2_"+cid]=node
		elif marks.has("c2_"+cid):
			marks.erase("c2_"+cid)
	# the mound delivery point exists whenever the evacuation is on
	var drop:Node3D=coffin_nodes.get("drop")
	if drop==null or not is_instance_valid(drop):
		drop=Node3D.new();drop.name="c2_mound_drop"
		drop.position=Vector3(16.5,1.35,92.2)
		add_child(drop)
		coffin_nodes["drop"]=drop
	if active:
		marks["c2_mound_drop"]=drop
	elif marks.has("c2_mound_drop"):
		marks.erase("c2_mound_drop")

func pinned_target()->String:
	if rpg==null or inv.stage in ["entry","fight"]: return ""
	if rpg.pinned_quest_id=="main_story": return ""
	for q in rpg.get_quests(self):
		if q["id"]==rpg.pinned_quest_id and q["status"]!="done":
			var tgt:=str(q["target"])
			if tgt!="" and marks.has(tgt): return tgt
	return ""

func ch2plus_guide_target()->String:
	# next un-fired trigger in the chapter 2-4 chains, mirroring the interact
	# gates exactly — the beacon always points at what actually advances the story
	match inv.stage:
		"ch2a1":
			if not has_meta("canon_C2A1_06"): return "boat_hire"
			# the returns quest — the beacon walks the fetch loop with the player:
			# crate while empty-handed, the right family while carrying their parcel
			if not has_meta("canon_C2A1_07") or not has_meta("canon_C2A1_08") or not has_meta("canon_C2A1_09"):
				if ui.inv_items.has("bundle_fan") and not has_meta("canon_C2A1_07"): return "c2_shed1"
				if ui.inv_items.has("bundle_clothes") and not has_meta("canon_C2A1_08"): return "c2_shed2"
				if ui.inv_items.has("bundle_blue") and not has_meta("canon_C2A1_09"): return "c2_sala"
				return "c2_crate"
			if not has_meta("canon_C2A1_11"): return "c2_teak"
			if not has_meta("canon_C2A1_13"): return "c2_graves"
			if not has_meta("canon_C2A1_14"): return "q_mill"
		"ch2a2":
			if not has_meta("canon_C2A2_02"): return "q_relay"
			if not has_meta("canon_C2A2_04"): return "chamber_hatch"
			if not has_meta("canon_C2A2_08"): return "c2_temple"
			if not has_meta("canon_C2A2_10"): return "c2_shed1"
			if not has_meta("canon_C2A2_12"): return "c2_teak"
		"ch2a3":
			if not has_meta("canon_C2A3_01"): return "c2_sala"
			if not has_meta("canon_C2A3_04"): return "sluice"
			if not has_meta("canon_C2A3_06"): return "c2_graves"
			# the evacuation fetch loop — coffins before the water gate answer
			if coffins_done()<3:
				if carrying_coffin()!="": return "c2_mound_drop"
				for cf in ["a","b","c"]:
					if not has_meta("sq_coffin_"+cf) and not ui.inv_items.has("coffin_"+cf): return "c2_coffin_"+cf
				return "c2_mound_drop"
			if not has_meta("canon_C2A3_07"): return "sluice"
			if not has_meta("canon_C2A3_10"): return "c2_temple"
			if not has_meta("canon_C2A3_14"): return "c2_teak"
		"ch3":
			if not has_meta("canon_C3A1_01"): return "c2_temple"
			if not has_meta("canon_C3A1_04"): return "c2_graves"
			if not has_meta("canon_C3A2_01"): return "c2_teak"
			if not has_meta("canon_C3A2_04"): return "c2_graves"
			if not has_meta("canon_C3A3_01"): return "c2_temple"
			if not has_meta("canon_C3A3_03"): return "c2_graves"
			if not has_meta("canon_C3A3_04"): return "c2_temple"
			if not has_meta("canon_C3A3_05"): return "c2_graves"
		"ch4":
			if not has_meta("canon_C4A1_01"): return "camp_spot"
			if not has_meta("canon_C4A2_01"): return "shrine"
			if not has_meta("canon_C4A3_01"): return "shrine"
			if not has_meta("canon_C4A3_04"): return "camp_spot"
	return ""

func chapter_label()->String:
	match inv.stage:
		"ch2a1","ch2a2","ch2a3": return "บทที่ ๒"
		"ch3": return "บทที่ ๓"
		"ch4": return "บทที่ ๔"
	return "บทที่ ๑"

func chapter_label_en()->String:
	match inv.stage:
		"ch2a1","ch2a2","ch2a3": return "CHAPTER 02"
		"ch3": return "CHAPTER 03"
		"ch4": return "CHAPTER 04"
	return "CHAPTER 01"

func update_objective():
	ui.chapter.text=t("คลองตาล    /    ตุลาคม ๒๕๔๗","KHLONG TAN    /    OCTOBER 2004")
	var obj=""
	match inv.stage:
		"entry":obj=t("ปลดสลักเข้าตลาด","Unbolt the market gate")
		"meet":obj=t("หาร้านของชำ คุยกับป้ามะลิ","Find Mali at the grocery counter")
		"investigate":obj=t("ตรวจสมุด ประกาศ และใบรับข้าว","Check the ledger, pier notice and rice receipt")+"   %d / 3"%inv.facts.size()
		"compare","decide":obj=t("กลับไปเทียบหลักฐานกับป้ามะลิ","Return to Mali and compare the records")
		"listen":obj=t("ตามเสียงไปหาเงาที่ท่าน้ำ","Find the figure by the landing")
		"act3":obj=t("ฝาช่องบริการอยู่ในร้านของป้ามะลิ เลยเคาน์เตอร์ไปมุมหลังร้าน เปิดมันหยุดทางเบี่ยงน้ำ","The service hatch is inside Mali's shop, past the counter in the back corner — open it and stop the diversion")
		"rally":obj=t("กลับไปรวมทีมที่เรือ","Regroup at the moored boat") if inv.rope_choice!="" else t("นำหลักฐานไปที่เรือนัดพบ","Carry the records to the moored boat")
	if inv.stage=="ch2a1":
		if not has_meta("canon_C2A1_06"): obj=t("นั่งเรือรับจ้างลงใต้ไปท่าตาล่าง","Take the hire boat south to Ta Lang pier")
		elif not has_meta("canon_C2A1_14"):
			var seen:=0
			for f in ["canon_C2A1_07","canon_C2A1_08","canon_C2A1_09","canon_C2A1_11","canon_C2A1_13"]:
				if has_meta(f): seen+=1
			if seen>=5: obj=t("ครบแล้ว — กลับไปที่โรงสีคลองตาล","All five done — return to the Khlong Tan mill")
			elif carrying_bundle()!="":
				obj=t("แบก%s — เอาไปส่งให้เจ้าของที่รอมัน","Carrying %s — take it to the one waiting for it")%item_name(carrying_bundle())+"   %d / 5"%seen
			elif not has_meta("canon_C2A1_07") or not has_meta("canon_C2A1_08") or not has_meta("canon_C2A1_09"):
				obj=t("หยิบของจากลังที่ท่าน้ำตาล่าง เอาไปคืนเจ้าของทีละมัด","Fetch bundles from the pier crate — return each to its owner")+"   %d / 5"%seen
			else: obj=t("สำรวจศาลา ตะเคียน และหลุมไร้ชื่อ","Visit the sala, the teak and the nameless graves")+"   %d / 5"%seen
		else: obj=t("กลับไปที่โรงสีคลองตาล","Return to the Khlong Tan mill")
	elif inv.stage=="ch2a2":
		if not has_meta("canon_C2A2_02"): obj=t("หานพที่หอส่งเสียง","Find Nop at the relay tower")
		elif not has_meta("canon_C2A2_04"): obj=t("ลงห้องลับอีกครั้ง ตามหาสมุดรหัสช่าง","Go back down the hidden chamber for the locker ledger")
		elif not has_meta("canon_C2A2_10"): obj=t("ตามเบาะชื่อ: สมุดทำบุญที่วัด กับแม่ครัวโรงสีที่ตาล่าง","Chase the name: the temple merit book and the mill cook at Ta Lang")
		else: obj=t("ไปที่ต้นตะเคียน เรียกชื่อคนที่รอ","Go to the teak and call the waiting one's name")
	elif inv.stage=="ch2a3":
		if not has_meta("canon_C2A3_04"): obj=t("เตรียมรับน้ำคลื่นสอง: ศาลา ประตูน้ำ หลุมศพ","Prepare for the second surge: the sala, the water gate, the graves")
		elif has_meta("canon_C2A3_06") and coffins_done()<3:
			if carrying_coffin()!="": obj=t("แบกโลงขึ้นเนินดินแดง น้ำกำลังขึ้น","Carry the coffin up the red mound — the water is rising")+"   %d / 3"%coffins_done()
			else: obj=t("ขนโลงขึ้นเนินก่อนน้ำมา — หยิบที่หลุมเก่า ทีละใบ","Move the coffins up before the water — fetch them one by one")+"   %d / 3"%coffins_done()
		elif has_meta("canon_C2A3_07") and not has_meta("canon_C2A3_09"): obj=t("ไปที่หอส่งเสียง รับเรื่องการสอบสวน","Go to the relay tower for the inquest")
		elif not has_meta("canon_C2A3_10"): obj=t("ไปที่ศาลาวัด สมุดทำบุญกับจดหมาย","Go to the temple sala — the merit book and the letter")
		else: obj=t("ปิดท้ายที่ตะเคียนกับที่พัก","Close the chapter at the teak and the camp")
	elif inv.stage=="ch3":
		if not has_meta("canon_C3A1_01"): obj=t("พบทีมประเมินที่ศาลาวัด","Meet the assessment team at the temple sala")
		elif not has_meta("canon_C3A1_04"): obj=t("ไปที่หลุมศพ ฟังงานของกล้า","Go to the graves — hear Kla's ledger")
		elif not has_meta("canon_C3A2_01"): obj=t("ไปที่ตะเคียน การเชื่อมของอ้อม","Go to the teak for Aom's communion")
		elif not has_meta("canon_C3A2_04"): obj=t("ถามผู้เฒ่าที่หลุมศพอีกครั้ง","Ask the elders at the graves again")
		elif not has_meta("canon_C3A3_01"): obj=t("ไปหาผู้ดูแลศาลาที่วัด","Go to the caretaker at the temple")
		elif not has_meta("canon_C3A3_03"): obj=t("ถามคนตายที่หลุมที่สี่","Ask the dead man at grave four")
		elif not has_meta("canon_C3A3_04"): obj=t("กลับไปที่วัด เรื่องเข้าแฟ้ม","Return to the temple — the truth enters the file")
		elif not has_meta("canon_C3A3_05"): obj=t("ไปที่เนินดินแดง ป้ายชื่อเสร็จแล้ว","Go to the red mound — the name boards are done")
	elif inv.stage=="ch4":
		if not has_meta("canon_C4A1_01"): obj=t("อ่านจดหมายของฝนที่มุมพัก","Read Fon's letter at the rest corner")
		elif not has_meta("canon_C4A2_01"): obj=t("ไปที่ศาลริมคลอง เริ่มไล่ถามชื่อของผู้เฝ้าคลอง","Go to the canal shrine — start asking the watcher's name")
		elif not has_meta("canon_C4A3_01"): obj=t("กลับไปที่ศาลา คืนเรียกชื่อ","Return to the shrine for the naming night")
		elif not has_meta("canon_C4A3_04"): obj=t("กลับไปที่มุมพัก เขียนบทสุดท้าย","Return to the rest corner and write the last chapter")
	if inv.stage=="act3" and p.global_position.y<-1.5:
		obj=t("สำรวจของที่ผูกไว้ แล้วหมุนวาล์วบานหลัก","Search the bound belongings, then turn the main valve") if not has_meta("canon_A4_done") else t("ขึ้นจากช่องใต้ดิน","Climb back out of the chamber")
	if _hatch_seam_light == null and world != null:
		_hatch_seam_light = world.find_child("hatch_seam_light", true, false) as OmniLight3D
	if is_instance_valid(_hatch_seam_light):
		_hatch_seam_light.light_energy = 0.85 if inv.stage == "act3" else 0.0
	if obj != _last_obj_sig:
		_last_obj_sig = obj
		ui.quest.text = obj

func title_backdrop(id:String)->bool:
	return id in ["cover","online"] or (id in ["settings","controls"] and menu_parent=="cover")

func cover_position()->Vector3:
	# Compose on the original market, with the lantern and aisle kept in open frame.
	return Vector3(0.32,1.91,-1.20+(0.0 if reduced_motion else 0.27*sin(elapsed*0.24)))

func cover_look()->Vector3:
	var area:=get_viewport().get_visible_rect().size
	# On a tall screen the lettering sits below the storefront, not over the lamp.
	return Vector3(-8.20,2.58 if area.x<area.y else 2.68,-2.62 if area.x<area.y else 0.16)

func apply_user_settings():
	if audio_mix!=null:
		audio_mix.master_vol=float(VOL_STEPS[clampi(int(_vol_steps.get("master",0)),0,VOL_STEPS.size()-1)])
		audio_mix.vo_vol=float(VOL_STEPS[clampi(int(_vol_steps.get("vo",0)),0,VOL_STEPS.size()-1)])
		audio_mix.bgm_vol=float(VOL_STEPS[clampi(int(_vol_steps.get("bgm",0)),0,VOL_STEPS.size()-1)])
		audio_mix.sfx_vol=float(VOL_STEPS[clampi(int(_vol_steps.get("sfx",0)),0,VOL_STEPS.size()-1)])
		audio_mix.apply_volumes()
	if rpg!=null:
		rpg.brightness_mult=float(BRIGHT_STEPS[clampi(_brightness_step,0,BRIGHT_STEPS.size()-1)])
	if p!=null:
		p.base_fov=float(FOV_STEPS[clampi(_fov_step,0,FOV_STEPS.size()-1)])
	if ui!=null:
		ui.large_subtitles=_sub_size_large
		ui.fit()

func load_options():
	var config:=ConfigFile.new()
	if config.load(OPTIONS_FILE)==OK:
		ui.th=bool(config.get_value("player","thai",true))
		knock_audio=bool(config.get_value("player","knocks",true))
		quality_step=clampi(int(config.get_value("player","quality",1)),0,2)
		look_step=clampi(int(config.get_value("player","look",1)),0,2)
		reduced_motion=bool(config.get_value("player","reduced_motion",false))
		for vk in ["master","vo","bgm","sfx"]:
			_vol_steps[vk]=clampi(int(config.get_value("audio","vol_"+vk,0)),0,VOL_STEPS.size()-1)
		_brightness_step=clampi(int(config.get_value("player","brightness_step",1)),0,BRIGHT_STEPS.size()-1)
		_fov_step=clampi(int(config.get_value("player","fov_step",0)),0,FOV_STEPS.size()-1)
		_sub_size_large=bool(config.get_value("player","sub_size_large",false))
		if input_cfg!=null: input_cfg.load_from_config(config)
		if touch_controls!=null: touch_controls.load_from_config(config)
	elif OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		quality_step=0
	apply_quality()
	p.look_scale=LOOK_STEPS[look_step]
	ui.reduced_motion=reduced_motion
	apply_user_settings()
	refresh_control_prompts()

func _on_joy_connection_changed(dev_id:int, connected:bool):
	if input_cfg!=null:
		if connected:
			input_cfg.note_device(dev_id)
			combat_pad=true
			input_cfg.rumble_pulse(0.38, 0.28, 0.14, PackedInt32Array([45, 50, 75]), 1)
		else:
			input_cfg.refresh_connected()
			if Input.get_connected_joypads().is_empty():
				combat_pad=false
	refresh_control_prompts()

func _on_thunder_cracked(is_close:bool):
	if ui.modal or canon!=null or input_cfg==null: return
	if is_close:
		input_cfg.rumble_pulse(0.50, 0.72, 0.30, PackedInt32Array([95, 45, 150]), 1)
	else:
		input_cfg.rumble_pulse(0.18, 0.28, 0.16, PackedInt32Array([50]), 0)

func refresh_control_prompts():
	if input_cfg!=null and p!=null:
		p.deadzone=input_cfg.deadzone()
		p.invert_y=input_cfg.invert_y
	if ui!=null and ui.has_method("invalidate_controls_legend"):
		ui.invalidate_controls_legend()
		if page=="controls":
			ui.show_controls_legend(get_viewport().get_visible_rect().size.y<=520 or get_viewport().get_visible_rect().size.x<get_viewport().get_visible_rect().size.y)
	if rpg_ui!=null and rpg_ui.has_method("refresh_hud"):
		rpg_ui.refresh_hud()
	if inv!=null and inv.stage=="fight" and not ui.modal:
		combat_hud()

func apply_quality():
	# low: upscale harder, sparse rain, no dynamic shadows; high: full resolution with capped hero local shadows.
	quality_step=clampi(quality_step,0,2)
	var vp:=get_viewport()
	vp.scaling_3d_scale=[0.62,0.80,1.0][quality_step]
	var rain_scales:Array[float]=[0.35,0.70,1.0]
	var splash_scales:Array[float]=[0.25,0.60,1.0]
	if has_meta("rain_fall"):
		var rf=get_meta("rain_fall")
		if is_instance_valid(rf): rf.set("quality_scale",rain_scales[quality_step])
	if has_meta("rain_splash"):
		var rs=get_meta("rain_splash")
		if is_instance_valid(rs): rs.set("quality_scale",splash_scales[quality_step])
	if world:
		var sun:=world.get("_sun") as DirectionalLight3D if "_sun" in world else null
		if sun==null:
			for dl in world.find_children("*","DirectionalLight3D",true,false):
				sun=dl as DirectionalLight3D;break
		if sun!=null:
			sun.shadow_enabled=(quality_step>0)
			if quality_step>0:
				sun.directional_shadow_max_distance=18.0 if quality_step==1 else 24.0
		for n in world.find_children("*","OmniLight3D",true,false):
			var lamp:=n as OmniLight3D
			if not _is_hero_or_excluded_light(lamp):
				lamp.shadow_enabled=false
		_shadow_clock=0.0
		var vrange:float=[52.0,78.0,98.0][quality_step]
		var hi_vr:float=[14.0,18.0,20.0][quality_step]
		var si_vr:float=[18.0,24.0,28.0][quality_step]
		for dname in ["Outskirts","TaLang","VillageFoliage","ExpansionWest","ExpansionEast","ExpansionNorth","ExpansionSouth"]:
			var dn:=world.find_child(dname,true,false)
			if dn:
				for mi in dn.find_children("*","MeshInstance3D",true,false):
					var m:=mi as MeshInstance3D
					var ml:=m.name.to_lower()
					if m.name=="TaLang_current" or "water" in ml or m.name in ["Ridge_ring","Outskirts_trees","TaLang_banks","TerrainWest","TerrainEast","TerrainNorth","TerrainSouth"]:
						m.visibility_range_end=0.0
					elif m.name=="HouseInterior":
						m.visibility_range_end=hi_vr
					elif m.name=="SchoolInterior":
						m.visibility_range_end=si_vr
					else:
						m.visibility_range_end=vrange
		for hi_m in world.find_children("HouseInterior","MeshInstance3D",true,false):
			(hi_m as MeshInstance3D).visibility_range_end=hi_vr
		for si_m in world.find_children("SchoolInterior","MeshInstance3D",true,false):
			(si_m as MeshInstance3D).visibility_range_end=si_vr
		PbdStyle.set_outlines_enabled(world,false)
		for ak in actors:
			if is_instance_valid(actors[ak]): PbdStyle.set_outlines_enabled(actors[ak],true)
		for gk in ghost_extras:
			if is_instance_valid(ghost_extras[gk]): PbdStyle.set_outlines_enabled(ghost_extras[gk],true)
		if boatman_view and is_instance_valid(boatman_view): PbdStyle.set_outlines_enabled(boatman_view,true)
		set_meta("quality",quality_step)

func save_options():
	var config:=ConfigFile.new()
	config.set_value("player","quality",quality_step)
	config.set_value("player","thai",ui.th)
	config.set_value("player","knocks",knock_audio)
	config.set_value("player","look",look_step)
	config.set_value("player","reduced_motion",reduced_motion)
	for vk in ["master","vo","bgm","sfx"]:
		config.set_value("audio","vol_"+vk,int(_vol_steps.get(vk,0)))
	config.set_value("player","brightness_step",_brightness_step)
	config.set_value("player","fov_step",_fov_step)
	config.set_value("player","sub_size_large",_sub_size_large)
	if input_cfg!=null: input_cfg.save_to_config(config)
	if touch_controls!=null: touch_controls.save_to_config(config)
	var status:=config.save(OPTIONS_FILE)
	if status!=OK:push_warning("Could not save MONSOON preferences: "+error_string(status))

func back_from_sheet():
	if in_online_game():ask_leave_online();return
	if opening and page=="p00":request_pause();return
	if opening and page=="pause":opening.resume();return
	if not ui.modal:request_pause()
	elif page=="online":
		if is_instance_valid(room_lobby):room_lobby.request_back()
		else:back_to_title_from_online()
	elif page=="settings":sheet(menu_parent)
	elif page=="controls":sheet(controls_parent)
	elif page=="restart_confirm":sheet("pause")
	elif page not in ["cover","done","boatman_retry","boatman_rope"]:reopen_world()

func request_pause():
	if in_online_game():ask_leave_online();return
	if opening and page=="p00":
		opening.suspend();sheet("pause");return
	if not ui.modal:
		if input_cfg!=null: input_cfg.stop_rumble()
		sheet("pause")

# Shift the viewpoint, never the player. Holding the contact shot until the bolt
# clears lets the player see the mechanical outcome of their input. The gate
# moves independently; gate collision is controlled by its world component.
func latch_focus()->Vector3:
	if is_instance_valid(latch_view_marker):return latch_view_marker.global_position
	return world.to_global(Vector3(1.25,1.01,10.432))

func frame_latch():
	var at:=latch_focus()
	var area:=get_viewport().get_visible_rect().size
	# Normal-perspective, eye-level cutaway rather than stretching the wrist
	# across a wide lens. Tall screens keep the same physical midpoint.
	view_cam.global_position=at+world.global_basis*Vector3(.32,.27,.50)
	view_cam.set_perspective(49.0 if area.x>=area.y else 61.0,view_cam.near,view_cam.far)
	view_cam.look_at(at+Vector3(-.08,-.065,0),Vector3.UP)
	view_cam.current=true

func grip_hit(where:Vector2)->bool:
	if page!="shutter" or not view_cam.current:return false
	for b:Button in ui.buttons.get_children():
		if b.is_visible_in_tree() and b.get_global_rect().has_point(where):return false
	var at:=latch_focus()
	var a:=view_cam.unproject_position(at+world.global_basis*Vector3(-.22,.035,0))
	var b:=view_cam.unproject_position(at+world.global_basis*Vector3(.22,.035,0))
	var radius:=maxf(24.0,view_cam.unproject_position(at).distance_to(view_cam.unproject_position(at+Vector3.UP*.11)))
	return where.distance_to(Geometry2D.get_closest_point_to_segment(where,a,b))<=radius

func cancel_latch_view():
	if latch_return:
		latch_return.kill()
		latch_return=null
		p.cam.current=true
		p.locked=false
		ui.hud.show();ui.dot.show();ui.field_falloff.show()
		ui.pause_button.visible=DisplayServer.is_touchscreen_available()

func finish_latch_view():
	if not latch_return:return
	cancel_latch_view()
	if input_cfg!=null: input_cfg.rumble(0.28,0.22,0.12)
	if page=="":
		ui.dot.show()
		ui.say(t("เอก: สลักหลุดแล้ว","Ek: The bolt’s free."))

func keep_latch_in_frame():
	# The sheet is already gone and stale choices are cleared. The world sends
	# the release signal after contact; fallback also handles older world files.
	view_cam.current=true;p.locked=true;latch_feet=p.global_position
	ui.prompt.hide();ui.dot.hide();ui.hud.hide();ui.field_falloff.hide();ui.caption.hide();ui.pause_button.hide()
	latch_return=create_tween()
	latch_return.tween_interval(.53 if world.has_signal("gate_unlatched") else .44)
	latch_return.tween_callback(finish_latch_view)

func reopen_world():
	cancel_latch_view()
	if mali_gesture:mali_gesture.cancel()
	p.cam.current=true
	if recorder_view and recorder_view.drawn:recorder_view.set_drawn(false)
	if synth and synth.playing:synth.stop()
	allowed_choices.clear()
	page="";ui.combat_prompt_mode(false);ui.clear_modal();p.touch_walk=-1;p.touch_look=-1;p.stick=Vector2.ZERO;p.locked=boat_riding or moto_riding
	if has_meta("canon_C4A3_01"): spawn_naming_lanterns()
	if not DisplayServer.is_touchscreen_available() and DisplayServer.get_name()!="headless":
		p.ignore_look_until=Time.get_ticks_msec()+330
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_objective()

func frame_shop(k:String,offset:Vector3,fallback_look:Vector3):
	var mount:=shop_marks.get(k+"_camera") as Node3D
	var look:=shop_marks.get(k+"_camera_look") as Node3D
	if mount and look:
		view_cam.global_position=mount.global_position
		view_cam.look_at(look.global_position)
	else:
		view_cam.global_position=marks[k].global_position+offset
		view_cam.look_at(marks[k].global_position+fallback_look)
	view_cam.current=true

# Frame the physical face/page in the largest free part of the actual viewport.
# As on a shift lens, the film gate moves: the camera does NOT move through a wall,
# change its authored aim, or alter the play camera. Programmatic resizing, Thai and
# English text, feedback, and mobile UI may each change the modal card rectangle.
func compose_shop_shot():
	if page not in ["talk","ask","decide","compare","ledger"] or not view_cam.current:return
	var key:="ledger" if page=="ledger" else "mali"
	if not shop_marks.has(key+"_camera"):return
	var film:Rect2=get_viewport().get_visible_rect()
	var card:Rect2=ui.panel.get_global_rect().intersection(film)
	if card==last_card_rect and film==last_film_rect:return
	if not card.has_area() or not film.has_area():return
	last_card_rect=card;last_film_rect=film
	var clear_regions:Array[Rect2]=[
		Rect2(film.position,Vector2(card.position.x-film.position.x,film.size.y)),
		Rect2(Vector2(card.end.x,film.position.y),Vector2(film.end.x-card.end.x,film.size.y)),
		Rect2(film.position,Vector2(film.size.x,card.position.y-film.position.y)),
		Rect2(Vector2(film.position.x,card.end.y),Vector2(film.size.x,film.end.y-card.end.y))]
	# The near ledger can fill an entire phone screen: keep the physical corners
	# (or Mali's face silhouette) together, not just the look marker's single pixel.
	view_cam.set_perspective(STORY_FOV,view_cam.near,view_cam.far)
	var film_key:="ledger_talk" if page=="ask" and shop_marks.has("ledger_talk_camera_look") else key
	var aim:Vector3=shop_marks[film_key+"_camera_look"].global_position
	var center:=view_cam.unproject_position(aim)
	var footprint:Array[Vector3]=[]
	if key=="ledger":
		for x in [-0.22,0.22]:
			for z in [-0.22,0.22]:footprint.append(aim+Vector3(x,0,z))
	elif actors.has("mali"):
		for x in [-0.14,0.14]:
			for y in [1.30,1.66]:footprint.append(actors.mali.to_global(Vector3(x,y,-0.10)))
	var extent:=Vector2.ONE
	if page=="ask" and shop_marks.has("ledger_camera_look"):
		# In this beat the desk and Mali belong to one shot. Fit the two
		# subjects together by shifting the film gate, not the tripod.
		var page_center:Vector3=shop_marks["ledger_camera_look"].global_position
		var points:=footprint.duplicate()
		points.append(aim)
		for dx in [-.23,.23]:
			for dz in [-.18,.18]:points.append(page_center+Vector3(dx,.015,dz))
		var bounds:=Rect2(center,Vector2.ZERO)
		for point in points:bounds=bounds.expand(view_cam.unproject_position(point))
		center=bounds.get_center()
		extent=(bounds.size*.5+Vector2(9,5)).max(Vector2.ONE)
	else:
		for point in footprint:extent=extent.max((view_cam.unproject_position(point)-center).abs())
	var free:=Rect2()
	var best:=-1.0
	for space in clear_regions:
		var room:=space.size-Vector2(16,16)
		var fit:=minf(1.0,minf(room.x/(2.0*extent.x),room.y/(2.0*extent.y)))
		if fit>best or (is_equal_approx(fit,best) and space.get_area()>free.get_area()):
			best=fit;free=space
	if not free.has_area():return
	var subject:=free.get_center()
	var film_height:float=2.0*view_cam.near*tan(deg_to_rad(STORY_FOV)*0.5)/maxf(best,0.05)
	var delta:=subject-film.get_center()-(center-film.get_center())*best
	var shift:=Vector2(-delta.x,delta.y)*film_height/film.size.y
	view_cam.set_frustum(film_height,shift,view_cam.near,view_cam.far)

func sheet(id:String,feedback:String=""):
	cancel_latch_view()
	ui.combat_prompt_mode(false)
	page=id;p.locked=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	last_card_rect=Rect2();last_film_rect=Rect2()
	view_cam.set_perspective(STORY_FOV,view_cam.near,view_cam.far)
	var tag=t("บ้านคลองตาล  /  ตุลาคม ๒๕๔๗","BAN KHLONG TAN  /  OCTOBER 2004")
	var title:="";var body:="";var opts:Array=[]
	match id:
		"cover":
			tag=t("บทที่ ๑","CHAPTER 01")
			title=t("เที่ยวสุดท้าย\nที่ไม่ได้กลับ","The Last\nCrossing")
			body=""
			if get_tree().root.has_meta("monsoon_online_lost"):
				get_tree().root.remove_meta("monsoon_online_lost")
				body=t("การเชื่อมต่อห้องขาด กลับเข้าห้องได้จากเมนูออนไลน์","Room connection lost. Return through Online.")
			opts=[["begin",t("เล่นคนเดียว","Solo")],["online",t("เล่นออนไลน์","Online")],["settings",t("ตั้งค่า","Settings")]]
			if has_save_slot(1):opts.append(["continue",t("เล่นต่อจากที่บันทึก","Continue")])
			for sn in [2,3]:
				if has_save_slot(sn):opts.append(["continue_slot%d"%sn,t("เล่นต่อช่อง %d","Continue slot %d")%sn])
		"online":
			tag=t("มรสุม  /  ออนไลน์","MONSOON  /  ONLINE")
			title=t("เล่นกับเพื่อน","Play with friends")
			body=t("เซิร์ฟเวอร์ห้องยังไม่พร้อมในบิลด์นี้","The room server is not configured in this build.")
			if not feedback.is_empty():body+="\n\n"+feedback
			opts=[["back_online",t("ย้อนกลับ","Back")]]
		"skills":
			title=t("สกิลของต้น","Ton's Skills")
			var rows:Array=[]
			for sk in skill_list():
				var state:String=t("ปลดล็อกแล้ว","unlocked") if sk[3] else t("ยังไม่ปลดล็อก","locked")
				rows.append("%s  —  %s  [%s]"%[sk[0],sk[1],state])
			body="\n".join(rows)
			opts=[["back_pause",t("กลับ","Back")]]
		"moto":
			title=t("มอเตอร์ไซค์ประจำทีม","The party motorbike")
			body=t("รถคันเดียวของพวกเรา น้ำมันพอไปกลับในหมู่บ้าน ถนนโคลนแต่รถไหว","The team's one bike. Fuel enough for village runs. Mud lane, but she handles it.")
			opts=[]
			for dest in [["market","ตลาด หน้าร้านป้ามะลิ","the market, by Mali's shop"],["north_end","ต้นทางหมู่บ้าน","the lane head"],["shrine","ศาลพระภูมิ ทางเข้าวัด","the shrine, temple approach"],["school","สามแยกโรงเรียน","the school junction"]]:
				opts.append(["moto_"+dest[0],t(dest[1],dest[2])])
			opts.append(["back_game",t("ไม่ขับ อยู่นี่แหละ","Not riding — staying")])
		"boat":
			title=t("เรือรับจ้างคลองตาล","Khlong Tan hire boat")
			body=t("คนขับเรือพาย่ามเช้า สายน้ำคืนนี้ไม่แรงนัก จะลงท่าไหนก็บอกมา","The boatman rows through morning dark. The current is gentle tonight — name your landing.")
			opts=[]
			var dests:Array=[["north","ท่าเหนือ ใกล้ตลาด","north pier, by the market"],["south","ท่าใต้ ทางไปโรงสูบน้ำ","south wharf, road to the pump house"],["west","ท่าฝั่งตะวันตก","west landing"],["temple","ท่าวัด","temple pier"]]
			if inv.stage in ["ch2a1","ch2a2","ch2a3","ch3","ch4"]: dests.append(["talang","ท่าตาล่าง ใต้เขื่อน","Ta Lang, below the dam"])
			for dest in dests:
				opts.append(["boat_"+dest[0],t(dest[1],dest[2])])
			opts.append(["back_game",t("ไม่ไปไหน อยู่นี่แหละ","Nowhere — staying here")])
		"naming_teak":
			tag=t("ตาล่าง  /  ต้นตะเคียน","TA LANG  /  THE OLD TEAK")
			title=t("เรียกชื่อคนที่รอ","Speak the waiting one's name")
			body=t("น้ำในคลองนิ่งสนิท เงาตรงโคนตะเคียนหันมาช้าๆ ทั้งปาร์ตี้จ้องมึง — ทุกเบาะที่เก็บมา ตอนนี้คือคำตอบเดียวที่มันรอ เรียกผิด มันจะไม่โกรธ แต่มันจะรอต่อไปอีก","The canal goes dead still. The shape by the teak turns slowly. The whole party is watching you — every clue you gathered comes down to the one answer it waits for. A wrong name will not anger it. It will simply wait on.")
			var nt_opts:Array=[["name_teak_correct",t("น้ำหวาน สุขใจดี","Namwan Sukjaidee")],["name_teak_wrong_a",t("น้ำผึ้ง สุขใจดี","Namphueng Sukjaidee")],["name_teak_wrong_b",t("น้ำหวาน ใจแก้ว","Namwan Jaikaew")],["name_teak_wrong_c",t("น้ำพริ้ม สุขใจดี","Namphrim Sukjaidee")]]
			nt_opts.shuffle()
			nt_opts.append(["back_game",t("ยังไม่เรียก ขอนึกก่อน","Not yet — think it over")])
			opts=nt_opts
		"naming_watcher":
			tag=t("คืนเรียกชื่อ  /  ศาลาริมคลอง","NAMING NIGHT  /  THE CANAL SHRINE")
			title=t("ชื่อของสิ่งที่เฝ้าคลอง","The name of what watches the canal")
			body=t("ตะเกียงลอยเต็มคลอง ทั้งตำบลเงียบ ของเก่ายืนอยู่กลางวงแสง ร้อยปีที่มันเฝ้าคลองนี้โดยไม่มีใครเรียกมัน — เบาะจากทั้งตำบลรวมกันเป็นชื่อเดียว พูดมันออกไปให้คลองได้ยิน","Lanterns crowd the canal. The whole district holds its breath. The old one stands in the ring of light — a hundred years watching this water, unnamed. The clues from every house gather into one name. Say it so the canal can hear.")
			var nw_opts:Array=[["name_watcher_correct",t("ช่างตาล","Tan the woodworker")],["name_watcher_wrong_a",t("ช่างต้น","Ton the woodworker")],["name_watcher_wrong_b",t("ช่างทอง","Thong the woodworker")],["name_watcher_wrong_c",t("ช่างถนอม","Thanom the woodworker")]]
			nw_opts.shuffle()
			nw_opts.append(["back_game",t("ยังไม่เรียก ขอนึกก่อน","Not yet — think it over")])
			opts=nw_opts
		"c2crate":
			tag=t("ตาล่าง  /  ท่าน้ำ","TA LANG  /  THE PIER")
			title=t("ลังของที่เหลือ","The crate of what is left")
			body=t("ลังไม้ฝาเผยอ เชือกขาดครึ่งเส้น ข้างในมัดผ้าเรียงกันเงียบๆ ป้ายกระดาษหลุดไปครึ่ง แต่ละมัดเคยเป็นของใครบ้านหนึ่ง","A slat-sided wooden crate, the rope half-rotted. Inside, cloth bundles wait in rows. The paper tags are half-gone — but each bundle used to belong to someone.")
			opts=[]
			var carried:=carrying_bundle()
			if carried!="":
				body+="\n\n"+t("ตอนนี้มึงแบก%sอยู่","You are carrying %s right now")%item_name(carried)
				opts.append(["bundle_putback",t("วางมัดที่แบกคืนลัง","Put the carried bundle back")])
			else:
				if not has_meta("canon_C2A1_07"):
					opts.append(["bundle_pick_bundle_fan",t("หยิบมัดที่มีพัดไม้ หูพัดเขียนชื่อจางๆ","Take the bundle with the wooden fan — faded name on the handle")])
				if not has_meta("canon_C2A1_08"):
					opts.append(["bundle_pick_bundle_clothes",t("หยิบมัดเสื้อผ้าคนงาน ผูกด้ายคราม","Take the work clothes bundle, tied with indigo thread")])
				if not has_meta("canon_C2A1_09"):
					opts.append(["bundle_pick_bundle_blue",t("หยิบผ้าห่อสีฟ้า ไม่มีชื่อ","Take the blue wrap — no name")])
			opts.append(["back_game",t("ปิดฝาลังไว้ก่อน","Close the crate for now")])
		"ch2_done":
			if has_meta("canon_C4A3_04"):
				tag=t("ตอนจบ    /    คลองตาล","SERIES FINALE    /    KHLONG TAN")
				title=t("สิ่งที่เฝ้าคลอง","The canal watcher")
				body=t("ของเก่าได้ชื่อคืนแล้ว ช่างตาลผู้ลงน้ำหาทางให้พี่น้อง หน้าที่ร้อยปีจบลง คลองต่อจากนี้มีคนเป็นๆเฝ้ากันเอง","The old one has its name back — Tan the woodworker, who went under to find the way. A hundred years of duty, finished. The canal is watched now by the living, for each other.")
			elif has_meta("canon_C3A3_05"):
				tag=t("จบบทสาม    /    เนินดินแดง","CHAPTER THREE COMPLETE    /    THE RED MOUND")
				title=t("หลุมที่ไม่ใช่ของน้ำ","The grave that isn't the flood's")
				body=t("ช่างเที่ยวได้ชื่อและอาชีพคืน ความจริงเข้าแฟ้มโดยไม่ทำลายคนบริสุทธิ์ หมู่บ้านเริ่มจำคนตายของตัวเอง","Thiao has his name and his trade back. The truth entered the file without breaking the innocent. The village has begun remembering its own dead.")
			else:
				tag=t("จบบทสอง    /    ตาล่าง","CHAPTER TWO COMPLETE    /    TA LANG")
				title=t("น้ำที่ยอมลด","The water that fell")
				body=t("ตาล่างรอดเพราะทุกอย่างจริง ชื่อที่หายไปกลับมาทีละชื่อ หลุมที่เหลือยังรอ แต่ไม่มีใครเรียกมันว่าไร้ชื่อแบบเฉยๆอีกแล้ว","Ta Lang survived because everything was real. The lost names return one by one. The remaining graves still wait — but nobody calls them nameless like it is nothing anymore.")
			opts=[["back_game",t("อยู่ต่อในคลองตาล","Stay on in Khlong Tan")],["restart",t("เล่นใหม่ตั้งแต่ต้น","Replay from the start")],["lang",t("English","ภาษาไทย")]]
		"ending_pick":
			# canon final checkpoint: all five endings on the table; E5 gated by spirit care
			title=t("จะเอาความจริงไปไว้ที่ไหน","Where does the truth go")
			body=t("หลักฐานครบอยู่ในมือ ชาวบ้านรอฟังที่ศาลา ฟ้าใกล้สาง — เลือกทางของคืนนี้","The evidence is in your hands. The village waits at the pavilion. Dawn is close — choose how this night ends.")
			opts=[]
			opts.append(["end_E1",t("ประกาศผ่านหอกระจายข่าว","Broadcast it over the tower speakers")])
			opts.append(["end_E2",t("ส่งสำเนาหลักฐานให้คนนอก","Send copies to outsiders")])
			opts.append(["end_E3",t("คืนของให้คนตายก่อน","Return the dead their belongings first")])
			opts.append(["end_E4",t("ปิดห้องพิธี ช่วยคนเป็นก่อน","Seal the ritual room, save the living first")])
			if spirit_care_ready():
				opts.append(["end_E5",t("คืนชื่อให้ทุกคน","Give every name back")])
			else:
				body+=t("\n\n(ทางเลือกสุดท้ายยังปิด — ต้องไหว้ศาลให้ครบและช่วยชาวบ้านมากกว่านี้)","\n\n(The last choice is still closed — the shrine wants its rites, and the village needs more of your help.)")
		"pause":
			tag=t("มรสุม   /   "+chapter_label(),"MONSOON   /   "+chapter_label_en())
			title=t("พักที่ชายคา","Under the Eaves")
			body=feedback
			opts=[["leave",t("เล่นต่อ","Resume")],["settings",t("ตั้งค่า","Settings")],["controls",t("วิธีควบคุม","Controls")],["quit_title",t("บันทึกและออกสู่หน้าเริ่ม","Save and quit to title")],["restart_confirm",t("เริ่มบทใหม่","Restart chapter")],["save2",t("บันทึกลงช่อง 2","Save to slot 2")],["save3",t("บันทึกลงช่อง 3","Save to slot 3")],["dossier",t("แฟ้มภาคสนาม · แผนที่ / เควสต์ / สกิล","Field Dossier · Map / Quests / Skills")],["controller_cfg",t("ตั้งค่าจอย (Xbox / PS)","Controller (Xbox / PS)")],["touch_editor",t("จัดปุ่มมือถือ","Edit Mobile Buttons")]]
		"settings":
			tag=t("เครื่องมือภาคสนาม","FIELD KIT")
			title=t("ตั้งค่า","Settings")
			var tm_id:String=touch_controls.touch_mode if touch_controls!=null else "auto"
			var tm_lbl:String={"auto":t("อัตโนมัติ","Auto"),"on":t("เปิด","On"),"off":t("ปิด","Off")}[tm_id]
			var gm_id:String=input_cfg.glyph_mode if input_cfg!=null else "auto"
			var gm_lbl:String={"auto":t("อัตโนมัติ","Auto"),"xbox":"Xbox","ps":"PS"}[gm_id]
			opts=[
				["sound",t("เสียงเคาะและระฆัง","Knocks and bell"),t("เปิด","On") if knock_audio else t("ปิด","Off"),int(knock_audio)],
				["sensitivity",t("ความไวการมอง","Look sensitivity"),[t("ต่ำ","Low"),t("ปกติ","Normal"),t("สูง","High")][look_step]+"  ·  %d/3"%(look_step+1),look_step],
				["motion",t("การเคลื่อนไหวเมนู","Menu motion"),t("ลดลง","Reduced") if reduced_motion else t("เต็ม","Full"),int(not reduced_motion)],
				["quality",t("คุณภาพภาพ","Visual quality"),[t("ต่ำ","Low"),t("มาตรฐาน","Standard"),t("สูง","High")][quality_step]+"  ·  %d/3"%(quality_step+1),quality_step],
				["lang",t("ภาษา","Language"),"ไทย" if ui.th else "English"],
				["vol_master",t("เสียงรวม","Master volume"),"%d%%"%int(round(VOL_STEPS[int(_vol_steps["master"])]*100.0)),int(_vol_steps["master"])],
				["vol_vo",t("เสียงพากย์","Voice volume"),"%d%%"%int(round(VOL_STEPS[int(_vol_steps["vo"])]*100.0)),int(_vol_steps["vo"])],
				["vol_bgm",t("เสียงดนตรี","Music volume"),"%d%%"%int(round(VOL_STEPS[int(_vol_steps["bgm"])]*100.0)),int(_vol_steps["bgm"])],
				["vol_sfx",t("เสียงเอฟเฟกต์","SFX volume"),"%d%%"%int(round(VOL_STEPS[int(_vol_steps["sfx"])]*100.0)),int(_vol_steps["sfx"])],
				["brightness",t("ความสว่าง","Brightness"),[t("มืดจัด","Dark"),t("ปกติ","Normal"),t("สว่าง","Bright"),t("สว่างมาก","High")][_brightness_step],_brightness_step],
				["fov",t("มุมมองกล้อง (FOV)","Camera FOV"),"%d°"%int(FOV_STEPS[_fov_step]),_fov_step],
				["sub_size",t("ขนาดคำบรรยาย","Subtitle size"),t("ใหญ่","Large") if _sub_size_large else t("ปกติ","Normal"),int(_sub_size_large)],
				["vibration",t("การสั่น (จอยและมือถือ)","Vibration (Pad & Phone)"),{"both":t("จอย + มือถือ","Pad + Phone"),"pad":t("เฉพาะจอย","Pad Only"),"phone":t("เฉพาะมือถือ","Phone Only"),"off":t("ปิด","Off")}[input_cfg.vibration_mode() if input_cfg!=null else "both"],["off","phone","pad","both"].find(input_cfg.vibration_mode() if input_cfg!=null else "both")],
				["controller_cfg",t("ตั้งค่าจอย (Xbox / PS)","Controller (Xbox / PS)"),gm_lbl],
				["touch_mode",t("ปุ่มสัมผัสมือถือ","Mobile touch HUD"),tm_lbl],
				["touch_editor",t("จัดตำแหน่งปุ่มมือถือ","Edit mobile buttons")],
				["controls",t("วิธีควบคุม","Controls")],
				["back_menu",t("ย้อนกลับ","Back")]]
		"controls":
			tag=t("คู่มือภาคสนาม","FIELD GUIDE")
			title=t("วิธีควบคุม","Controls")
			opts=[["controller_cfg",t("ตั้งค่าจอย / เปลี่ยนปุ่ม","Remap controller (Xbox / PS)")],["touch_editor",t("จัดตำแหน่งปุ่มมือถือ","Edit mobile buttons")],["back_controls",t("ย้อนกลับ","Back")]]
		"restart_confirm":
			tag=t("มรสุม   /   "+chapter_label(),"MONSOON   /   "+chapter_label_en())
			title=t("เริ่มบทใหม่?","Restart the chapter?")
			body=t("หลักฐานและความคืบหน้ารอบนี้จะหายไป","Your evidence and progress in this run will be lost.")
			opts=[["back_pause",t("ยกเลิก","Cancel")],["restart",t("เริ่มบทใหม่","Restart chapter")]]
		"replace_confirm":
			tag=t("มรสุม   /   "+chapter_label(),"MONSOON   /   "+chapter_label_en())
			title=t("เขียนทับบันทึกช่อง 1?","Replace the slot 1 save?")
			body=t("มีบันทึกเก่าอยู่ การเล่นใหม่จะเขียนทับเมื่อถึงจุดบันทึกแรก — ยังไม่มีอะไรหายตอนนี้","A previous save exists. The new run overwrites it only at its first checkpoint — nothing is lost yet.")
			opts=[["back_menu",t("ยกเลิก","Cancel")],["replace_begin",t("เริ่มเล่นใหม่","Start new game")]]
		"shutter":
			tag=""
			title=t("สลักประตูตลาด","Market gate bolt")
			body=""
			opts=[["lift",t("เลื่อนสลัก","Slide bolt")],["leave",t("ถอย","Step back")]]
		"talk":
			title=t("มะลิ  /  ร้านของชำ","Mali  /  Grocer")
			body=t("“ป้าไม่อยากให้เอ็งอ่านบัญชีเล่มนี้ต่อหน้าคนทั้งตลาด … เพราะมีชื่อคนที่ยังหายใจอยู่”","“Don't read that ledger aloud in the market. Some of the people in it are still breathing.”")
			opts=[["ask",t("ถามเรื่องเรือที่ยังออกหลังน้ำมา","Ask which boats still ran that night")],["leave",t("ไว้ค่อยคุย","Come back later")]]
		"ask":
			title=t("เรือข้าวของป้า","Her rice boat")
			body=t("“เรือโดยสารท่าบนหยุด แต่เรือข้าวของป้าไม่หยุด ลองดูบัญชีนี้ เทียบกับประกาศที่เสาและใบรับข้าวที่ริมน้ำ”","“The upper-pier passenger boats stopped. My rice boat didn't. Check this ledger against the posted notice and the receipt by the water.”")
			opts=[["meet",t("รับปากว่าจะตรวจเอกสารเอง","Tell her you'll check the records")]]
		"ledger","notice","crate":
			evidence_page=id
			tag=t("เอกสารตัวจริง   /   คืนอพยพ ๒๕๔๖","ORIGINAL RECORD   /   FLOOD NIGHT 2003")
			title=item_name(id)
			if id=="ledger":
				body=t("ท่าตลาด  ๑๘.๑๐ น.\nรถเที่ยวสุดท้ายออกแล้ว · ช่องนับคน: ไม่ได้ลงยอด\nกระดาษคนละหมึกเย็บทับ: “อพยพครบ”","Market landing  18:10\nLast truck departed. Passenger count: left blank.\nA slip in different ink is stapled on top: “Evacuation complete.”")
			elif id=="notice":
				body=t("ติดประกาศ  ๑๗.๓๐ น.\nงดเดินเรือโดยสารที่ท่าบน จนกว่าระดับน้ำจะลด\nนายท่า · หมึกสีน้ำเงิน","Posted  17:30\nPassenger sailings from the UPPER pier suspended until the water recedes.\nSigned by the harbourmaster in blue ink.")
			else:
				body=t("สำเนาใบรับสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่าล่าง · มีตรารับเปียกฝน\nชื่อผู้รับอ่านไม่ออก","Delivery carbon  19:25\nThree rice sacks · LOWER pier · wet receiving stamp\nThe recipient's name is illegible.")
			if inv.facts.has(id):
				opts=[["leave",t("วางเอกสาร","Put it down")]]
			else:
				opts=[["take_"+id,t("หยิบเก็บเป็นหลักฐาน","Take it as evidence")],["leave",t("วางเอกสาร","Put it down")]]
		"compare":
			tag=t("ที่โต๊ะป้ามะลิ    /    เรียงเวลา","MALI'S COUNTER    /    RECONSTRUCTION")
			title=t("สามใบนี้บอกอะไรได้จริง?","What can the three records prove?")
			body=t("๑๗.๓๐ ท่าบนงดเรือโดยสาร  •  ๑๘.๑๐ รถเที่ยวสุดท้ายออก  •  ๑๙.๒๕ ท่าล่างรับข้าว","17:30 Upper passenger service stops  •  18:10 Last truck departs  •  19:25 Lower pier signs for rice")
			opts=MarketVerdict.options(ui.th)
		"decide":
			title=t("บัญชีนี้เป็นของใคร?","Whose record is this?")
			body=MarketVerdict.decision(ui.th)
			opts=[["copy",t("ทำสำเนา ปิดชื่อ เก็บพยานไว้กับป้า","Make a redacted copy; leave the witness with Mali")],["publish",t("นำรายการไปประกาศ แต่ไม่อ่านชื่อออกอากาศ","Release the entries without reading the names")]]
		"tune":
			title=t("เสียงจากท่าล่าง","A voice from below")
			body=t("เสียงเคาะแบ่งเป็นสามกลุ่ม ฟังแล้วเคาะ SPACE ตามจังหวะที่ได้ยินในแต่ละกลุ่ม หรือกดจำนวนครั้งทีละกลุ่ม","Three groups of knocks. Tap SPACE along with what you hear in each group — or enter each group’s count.")+"   %d / 3"%inv.pulse_index
			opts=[["band1",t("I     หนึ่งครั้ง","I     One knock")],["band2",t("II    สองครั้ง","II    Two knocks")],["band3",t("III   สามครั้ง","III   Three knocks")],["leave",t("ลดเครื่องอัดเสียง","Lower the recorder")]]
		"boatman_retry":
			title=t("เชือกเกี่ยวขาต้น","The rope caught Ton")
			body=t("ขิมดึงต้นกลับขึ้นท่า สมุดยังอยู่กับเรา คราวนี้ก้าวพ้นราง หรือยันตัวตอนเชือกมาถึง","Khim pulls Ton back onto the pier. The ledger is safe. Step clear of the track, or brace as the rope reaches you.")
			opts=[["retry_pull",t("ตั้งหลักที่ท่า","Try the crossing again")]]
		"boatman_rope":
			title=t("เชือกดำที่เสาชื่อ","The rope on the memorial post")
			body=t("คนลากเรือ: “…ลูก… รอเรืออยู่”\nอ้อม: เชือกผูกอยู่กับเสาชื่อคนตาย จะเอาไปจริงเหรอ?","Boatman: “…my child… waiting for the boat.”\nAom: That rope is tied to a post bearing the names of the dead. Do we really take it?")
			opts=[["take_rope",t("ถอดเชือกเก็บเป็นหลักฐาน","Untie the rope and keep it as evidence")],["copy_rope",t("ผูกไว้ตามเดิม ลอกเครื่องหมาย","Leave it tied and copy the markings")]]
		"done":
			boatman_view.release_bell_audio()
			tag=t("จบบททดลอง    /    คลองตาล","CHAPTER COMPLETE    /    KHLONG TAN")
			var ending_titles:={"E1":t("เสียงที่ทุกบ้านได้ยิน","The voice every house heard"),"E2":t("หลักฐานที่ไม่หายไปอีก","Evidence that will not vanish again"),"E3":t("คนตายไม่ใช่เครื่องมือ","The dead are not tools"),"E4":t("ปิดห้องไว้ก่อนฟ้าสาง","Sealed before dawn"),"E5":t("คืนชื่อให้ทุกคน","Every name returned")}
			title=ending_titles.get(str(get_meta("ending_id","")),t("สำเนาที่ไม่มีชื่อ","The unsigned copy") if inv.choice=="copy" else t("ข่าวจากท่าล่าง","News from the lower pier"))
			body=MarketVerdict.recapitulation(ui.th,inv.choice=="copy")
			opts=[["ch2_begin",t("สามอาทิตย์ต่อมา — บทสอง: ของที่ต้องคืน","Three weeks on — Chapter 2: What Must Be Returned")],["restart",t("เล่นใหม่ ลองอีกทาง","Replay the crossing")],["lang",t("English","ภาษาไทย")]]
	if feedback!="": body+="\n\n"+feedback
	allowed_choices.clear()
	for opt in opts:allowed_choices[opt[0]]=true
	if recorder_view:
		var show_recorder:=id=="tune"
		if recorder_view.drawn!=show_recorder:recorder_view.set_drawn(show_recorder)
		if show_recorder:recorder_view.set_group(knocks_in_group(),inv.pulse_index,false)
	ui.show_sheet(tag,title,body,opts)
	ui.visual_mode(id)
	ui.show_title_weather(title_backdrop(id))
	if title_backdrop(id):
		view_cam.current=true
		view_cam.global_position=cover_position()
		view_cam.look_at(cover_look())
	elif id=="shutter":frame_latch()
	elif id in ["talk","ask","decide","compare"] and marks.has("mali"):
		var shot:="ledger_talk" if id=="ask" and shop_marks.has("ledger_talk_camera") else "mali"
		frame_shop(shot,Vector3(2.15,1.50,1.60),Vector3(0.59,1.41,-0.80))
		if actors.has("mali"):
			var seat:Vector3=actors.mali.global_position
			var eye:Vector3=view_cam.global_position
			actors.mali.look_at(Vector3(eye.x,seat.y,eye.z),Vector3.UP)
	elif id=="ledger" and marks.has("ledger"):
		frame_shop("ledger",Vector3(1.70,0.8,1.47),Vector3(0.50,0,-0.57))
	elif id in ["notice","crate"] and marks.has(id):
		var at:Vector3=marks[id].global_position
		view_cam.global_position=at+Vector3(1.7,0.8,1.47)
		view_cam.look_at(at+Vector3(0.50,0,-0.57));view_cam.current=true
	elif id=="tune" and marks.has("ghost"):
		var at:Vector3=marks.ghost.global_position+Vector3.UP*1.30
		view_cam.global_position=at+Vector3(1.90,0.30,2.5)
		var size:=get_viewport().get_visible_rect().size
		var aim:=Vector3(.14,0,-.16) if size.x/size.y<.83 else Vector3(.50,0,-.57)
		view_cam.look_at(at+aim);view_cam.current=true
	if mali_gesture:
		if id=="ask":mali_gesture.play(reduced_motion)
		else:mali_gesture.cancel()
	compose_shop_shot()

func canon_kicker()->String:
	var sid:String=(canon.scene_id if canon!=null else "")
	if sid.begins_with("SCN-P"): return t("บ้านคลองตาล  /  ตุลาคม ๒๕๔๗","BAN KHLONG TAN  /  OCTOBER 2004")
	if sid.begins_with("SCN-PM") or sid.begins_with("SCN-M"): return t("ตลาดคลองตาล  /  คืนอพยพ","KHLONG TAN MARKET  /  EVACUATION NIGHT")
	if sid.begins_with("END"): return t("ท่าน้ำคลองตาล  /  ฟ้าใกล้สาง","KHLONG TAN PIER  /  NEAR DAWN")
	if sid.begins_with("SQ-"): return t("รอบตลาดคลองตาล","AROUND KHLONG TAN MARKET")
	return ""
var banter_lines:Array=[]
var banter_line_clock:=0.0

func play_banter(idx:int): play_scene_barks("PARTY-%02d"%(idx+1),true)

func play_scene_barks(sid:String,count_progress:bool=false):
	var db:=DBScript.new()
	if db.load_from(DBScript.PATH)!=OK:return
	banter_lines=db.get_lines(sid).duplicate()
	if banter_lines.size()>4: banter_lines=banter_lines.slice(0,4)
	if banter_lines.is_empty():return
	if count_progress: set_meta("banter_idx",int(get_meta("banter_idx",0))+1)
	banter_line_clock=0.0

func hunt_active()->bool:
	if inv.stage!="listen" or not actors.has("ghost"): return false
	var g2:Node3D=actors.ghost
	if not is_instance_valid(g2) or not g2.visible: return false
	return g2.global_position.distance_to(p.global_position)<12.0

func tick_banter(dt:float):
	if banter_lines.is_empty():return
	if canon!=null:
		banter_lines.clear()
		return
	banter_line_clock-=dt
	if banter_line_clock>0.0:return
	var ln=banter_lines.pop_front()
	if ln==null:return
	var sp:=str(ln.get("speaker","")).strip_edges()
	if not ui.th:
		# english mode must not carry raw thai speaker names — map to canon ids
		var cid:=str(DBScript.new().character_of(ln))
		sp=cid.replace("_"," ").capitalize() if cid not in ["","narrator","bot"] else ""
	elif sp=="Bot": sp=""
	var txt:=str(ln.get("th" if ui.th else "en",""))
	ui.say((sp+": " if sp!="" else "")+txt)
	var vdur:float=play_banter_voice(str(ln.get("id","")))
	banter_line_clock=maxf(clampf(txt.length()*0.07,2.2,5.5),vdur+0.55 if vdur>0.0 else 0.0)

func play_banter_voice(lid:String)->float:
	if lid=="" or canon!=null:return 0.0
	var path:="res://vo/%s/%s.ogg"%["th" if ui.th else "en",lid]
	if not ResourceLoader.exists(path):return 0.0
	if vo_player==null:
		vo_player=AudioStreamPlayer.new();add_child(vo_player)
	if vo_player.playing:
		vo_player.stop()
	var st:AudioStream=load(path)
	if st==null:return 0.0
	vo_player.bus=AudioMix.vo_bus_for_line(lid)
	vo_player.volume_db=0.0
	vo_player.stream=st
	vo_player.play()
	return st.get_length()

var examine_defs:={}

func setup_examine():
	# id: [position, thai, english] — small lore beats that reward wandering.
	examine_defs={
		"x_shrine":[Vector3(0,.6,37.2),"ศาลพระภูมิใต้ต้นมะขาม มีธูปเปียกฝนและดอกไม้สดวางไว้ทุกวัน ใครกันแวะมาตอนเช้าตรู่","A spirit shrine under the tamarind tree. Rain-soaked incense, fresh flowers. Someone comes at dawn, every day."],
		"x_house1":[Vector3(-4.0,.4,16.6),"ใต้ถุนบ้านมีแจกันน้ำฝนใบใหญ่ ข้างๆมีรอยแกะสลักเป็นรูปปลา","Under the stilt house: a big rain jar. Someone carved a fish into the post."],
		"x_house2":[Vector3(3.9,.4,23.6),"เสื้อยามเก่าห้อยอยู่หน้าบันได ปลายแขนขาดเป็นรูปเหมือนถูกดึง","An old guard shirt hangs by the steps. The sleeve is torn, like it was pulled."],
		"x_house3":[Vector3(-4.2,.4,27.9),"หน้าต่างบานนี้ปิดสนิทตลอด แต่เชือกพลาสติกที่ผูกม่านยังไม่เก่า","This window never opens. But the plastic string on the curtain is brand new."],
		"x_cart":[Vector3(3.95,.5,25.9),"รถเข็นขายของเก่า ล้อล็อกไว้ด้วยโซ่ ใต้ถังน้ำมันมีรอยน้ำมันยังไม่แห้ง","An old vendor cart, wheels chained. The oil stain beneath is still wet."],
		"x_bridge":[Vector3(-2.9,.1,24.4),"สะพานไม้ข้ามคูเล็กๆ ไม้แผ่นกลางเปลี่ยนใหม่กว่าแผ่นอื่น","A small plank bridge. The middle plank is newer than the rest — someone replaced it recently."],
		"x_canalwater":[Vector3(-2.0,.3,-13.4),"น้ำในคลองไหลเชี่ยวผิดฤดู มีกลิ่นคาวปนสาหร่ายเน่า","The canal runs too fast for the season. A smell of rot under the algae."],
		"x_nets":[Vector3(-6.3,.4,-11.8),"แหอวนแขวนไว้แต่ไม่มีใครออกหาปลาเป็นอาทิตย์ ตาข่ายยังเปียก","The casting nets hang untouched for weeks, yet the mesh is still wet."],
		"x_boatrepair":[Vector3(12.8,.4,-18.9),"เรือลำนี้รอซ่อมท้องแบน พังแบบค่อยๆ ทรุด ไม่ใช่แบบโดนคลื่นกระแทก","This hull waits for repair. It sagged apart slowly — no wave did this."],
		"x_shophouse":[Vector3(-10.9,1.2,-3.3),"ผนังร้านป้ามะลิมีรอยเขียนสูตรยาเก่าๆ จางๆ ใต้ชั้นของ","Old faded medicine recipes are pencilled on Mali's shop wall under the shelf."],
		"x_templebell":[Vector3(8.8,.9,43.2),"ระฆังวัดสึกตรงตัวกลาง คนในโคลงตาลตีมันนับพันครั้ง ไม่มีใครเล่นแรงหน้าวัดแบบนั้น","The temple bell is worn at its center from thousands of honest strikes."],
		"x_schooldesk":[Vector3(14.6,1.1,51.4),"โต๊ะนักเรียนยังมีกระดาษฉบับหนึ่ง ตัวหนังสือเขียนชื่อนักเรียนไว้ครึ่งเดียว","A copybook still lies open on a desk. A pupil's name written only halfway."],
		"x_ricemill":[Vector3(-13.2,.5,24.5),"โรงสีเงียบ แต่แป้งข้าวบนพื้นยังใหม่ มีคนเพิ่งสีข้าวก่อนฝนมา","The mill is silent, yet the rice dust on the floor is fresh. Someone milled just before the rain."],
		"x_scarecrow":[Vector3(7.2,.6,33.8),"หุ่นไล่กาสวมเสื้อคนเก่า แขนสองข้างถูกผูกไว้กับไม้ ไม่ใช่เย็บ","The scarecrow wears an old shirt. Its arms are BOUND to the pole — not sewn."],
		"x_waterjar":[Vector3(-4.9,.5,16.2),"ไหน้ำข้างบ้านเต็มหมด แปลก — บ้านไม่มีคนอยู่แล้วน้ำจะเต็มได้ยังไง","Every jar by this house is full. Strange — nobody lives here, so how are they full?"],
		"x_clothesline":[Vector3(3.6,1.1,27.8),"เสื้อผ้าบนราวยังไม่มีใครเก็บ ผ้าเปียกหนักกว่าฝนควรทำให้เปียก","Laundry still hangs on the line. It is wetter than rain should make it."],
		"x_flowerbed":[Vector3(-1.8,.2,18.9),"ดอกไม้หน้าบ้านถูกเด็ดมาวางเรียงเป็นแถว ไม่ใช่ร่วงตามลม","Cut flowers lie in a row before the house. Placed there — not fallen."],
		"x_stall1":[Vector3(3.0,1.0,-4.0),"ตะกร้าผักเหลือเต็มใบ คนขายไปไหนก่อนฝนจะมา","A basket of greens left full. The vendor left before the rain — in a hurry."],
		"x_stall2":[Vector3(-3.2,1.0,-6.2),"ตราชั่งสปริงเส้นเล็กพับเก็บในกล่องไม้ เข็มยังค้างไว้ที่เลขสาม","A small spring scale folded in a wooden box. The needle stuck at three."],
		"x_gateview":[Vector3(1.2,.5,12.9),"รอยเท้าโคลนเดินเข้าออกตลาดหลายรอบ บางรอยกลับด้านตลอดทางเดียวกัน","Muddy footprints in and out of the market. Some of them turn back on the same path."],
		"x_lamp":[Vector3(-5.8,1.4,11.9),"ตะเกียงก๊าดนี้ยังอุ่น ใครเพิ่งเป่าดับไปไม่นาน","This pressure lantern is still warm. It was blown out moments ago."],
		"x_school":[Vector3(15.2,.6,52.6),"โรงเรียนร้างสิบปี กระดานยังเขียนบทเรียนค้างไว้ ชั้นวางหนังสือมีรอยมือเล็กๆเป็นฝุ่น","The abandoned school. A half-written lesson still on the board. Small dusty handprints on the shelf."],
		"x_temple":[Vector3(6.6,.6,44.6),"วัดริมทุ่งเงียบผิดปกติ พระไม่มีสักรูป ของถวายยังเรียงอยู่แต่ไม่มีใครแตะ","The temple is too quiet. No monks anywhere. Offerings still laid out, untouched."],
		"x_chedi":[Vector3(11.3,.6,46.5),"ฐานเจดีย์มีรอยแตกลึก มีคนเอาดอกไม้มาวางไว้ใหม่ๆทุกวัน","A deep crack in the stupa base. Fresh flowers appear here every day."],
		"x_pump":[Vector3(-11.9,.5,-5.6),"เครื่องสูบน้ำเก่า ใครบางคนเพิ่งออกแรงหมุนวาล์ว รอยมือสนิมยังเปียก","The old pump. Someone forced the valve recently — the rust smears are still wet."],
		"x_tower":[Vector3(13.2,1.4,-20.5),"หอส่งเสียงสูงเงียบ สายไฟถูกตัดขาดกลาง ลำโพงเอนลงเหมือนหัวคนฟัง","The relay tower stands silent. Its power line cut mid-span. The horns tilt down like listening heads."],
		"x_paddyfar":[Vector3(9.0,.2,34.0),"ทุ่งนาออกไปไกลสุดหมอก มีทางเดินเล็กๆที่ไม่มีในแผนที่ ต้นไม้ใหญ่ปิดทางตอนใต้","Paddies stretch into the mist. A footpath that is on no map. Big trees close off the southern end."],
	}
	for id in examine_defs:
		var pos:Vector3=examine_defs[id][0]
		var m:=Node3D.new();m.name=id;m.position=pos
		add_child(m);marks[id]=m
	# hide spots: under the stilt houses, behind the market jars — the stalker cannot see you there
	# canon side-quest nodes: one interactable object per quest, dialogue straight from canon data
	var quest_nodes:={
		"q_icehouse":[Vector3(-4.9,0.5,-7.6),"ตู้แช่น้ำแข็งห้องเย็น","icehouse chest","SQ-icehouse"],
		"q_looms":[Vector3(4.5,0.15,23.0),"เครื่องทอผ้าใต้ถุนบ้าน","loom under the house","SQ-looms"],
		"q_kiln":[Vector3(-8.9,0.3,33.5),"เตาเผาดินริมหมู่บ้าน","clay kiln at the village edge","SQ-kiln"],
		"q_shadow":[Vector3(6.3,0.6,45.3),"ผนังร้านที่เงาตก","the wall where shadows fall","SQ-shadow"],
		"q_rainlab":[Vector3(17.6,0.4,53.2),"แผงวัดฝนโรงเรียน","school rain gauge panel","SQ-rainlab"],
		"q_observatory":[Vector3(-11.2,0.5,-8.2),"เสาวัดระดับน้ำ","water-level post","SQ-observatory"],
		"q_botany":[Vector3(9.8,0.25,48.4),"สวนสมุนไพรหลังวัด","herb garden behind the temple","SQ-botany"],
		"q_typeset":[Vector3(16.9,0.5,56.1),"ลูกพิมพ์ตกกระจายในโรงเรียน","scattered type blocks in the school","SQ-typeset"],
		"q_masks":[Vector3(15.3,0.9,56.8),"หน้ากากแขวนในโรงเรียน","masks hanging in the school","SQ-masks"],
		"q_paddy":[Vector3(11.5,0.3,36.8),"หุ่นไล่กากลางนา","scarecrow mid-paddy","SQ-paddy"],
		"q_mill":[Vector3(-8.2,0.4,21.5),"โรงสีข้าวเก่า","the old rice mill","SQ-mill"],
		"q_boatyard":[Vector3(5.9,0.2,-12.9),"เรือที่รอซ่อม","the boat awaiting repair","SQ-boatyard"],
		"q_gong":[Vector3(8.7,0.8,44.9),"ฆ้องวัด","temple gong","SQ-gong"],
		"q_relay":[Vector3(13.5,0.6,-20.2),"กล่องทวนสัญญาณ","relay junction box","SQ-relay"],
	}
	# chapter 2 act 1 trigger points in Ta Lang — positions match src/talang.gd
	var c2_nodes:={
		"c2_shed1":Vector3(8.5,0.5,70.5),
		"c2_shed2":Vector3(9.5,0.5,76.8),
		"c2_sala":Vector3(7.6,0.3,77.8),
		"c2_teak":Vector3(10.5,0.4,88.5),
		"c2_graves":Vector3(9.8,0.2,92.5),
		"c2_temple":Vector3(6.6,0.5,44.6),
		"c2_crate":Vector3(4.2,0.3,74.6),
	}
	for c2id in c2_nodes:
		var c2m:=Node3D.new();c2m.name=c2id;c2m.position=c2_nodes[c2id]
		add_child(c2m);marks[c2id]=c2m
	# the returns crate on the Ta Lang pier — weathered wood, rope-lashed,
	# small enough to carry pieces of, heavy enough that nobody did
	if marks.has("c2_crate"):
		var crate:=MeshInstance3D.new()
		var cb:=BoxMesh.new();cb.size=Vector3(0.85,0.52,0.62)
		crate.mesh=cb
		var cmat:=StandardMaterial3D.new();cmat.albedo_color=Color(0.36,0.24,0.13);cmat.roughness=0.9
		crate.material_override=cmat
		crate.position=marks["c2_crate"].position+Vector3(0,0.26,0)
		add_child(crate)
		var lid:=MeshInstance3D.new()
		var lb:=BoxMesh.new();lb.size=Vector3(0.9,0.07,0.67)
		lid.mesh=lb
		lid.material_override=cmat
		lid.position=marks["c2_crate"].position+Vector3(0.04,0.55,0.02)
		lid.rotation.y=0.06
		add_child(lid)
		var glim:=MeshInstance3D.new()
		var gsm:=SphereMesh.new();gsm.radius=0.09;gsm.height=0.18
		glim.mesh=gsm
		var gmat:=StandardMaterial3D.new()
		gmat.albedo_color=Color(1.0,0.75,0.35,0.0)
		gmat.emission_enabled=true;gmat.emission=Color(1.0,0.72,0.3);gmat.emission_energy_multiplier=1.6
		gmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;gmat.albedo_color.a=0.55
		glim.material_override=gmat
		glim.position=marks["c2_crate"].position+Vector3(0,0.72,0)
		add_child(glim)
	for qid in quest_nodes:
		var qm:=Node3D.new();qm.name=qid;qm.position=quest_nodes[qid][0]
		add_child(qm);marks[qid]=qm
		# a faint warm glimmer marks a story object — fireflies of attention, not a neon sign
		var glow:=MeshInstance3D.new()
		var gm:=SphereMesh.new()
		gm.radius=0.045;gm.height=0.09
		glow.mesh=gm
		var gmat:=StandardMaterial3D.new()
		gmat.albedo_color=Color("#ffca7a")
		gmat.emission_enabled=true
		gmat.emission=Color("#ffb85e")
		gmat.emission_energy_multiplier=1.6
		glow.material_override=gmat
		glow.position=Vector3(0,0.28,0)
		qm.add_child(glow)
		var gl:=OmniLight3D.new()
		gl.name="item_pickup_glow"
		gl.light_color=Color("#ffb060")
		gl.light_energy=0.35
		gl.omni_range=2.2
		gl.position=Vector3(0,0.3,0)
		qm.add_child(gl)
	var hide_spots:={"hide_under1":Vector3(-4.6,0.1,16.4),"hide_under2":Vector3(4.5,0.1,24.4),"hide_under3":Vector3(-4.7,0.1,30.0),"hide_jars":Vector3(-5.5,0.15,10.6),"hide_school":Vector3(15.9,0.1,54.0)}
	for hs in hide_spots:
		var hm:=Node3D.new();hm.name=hs;hm.position=hide_spots[hs]
		add_child(hm);marks[hs]=hm

func try_offer_at_shrine():
	if ui.inv_items.has("item_incense") and ui.inv_items.has("item_candle") and not ui.inv_items.has("item_ward") and not has_meta("ward_crafted"):
		set_meta("ward_crafted",true)
		ui.remove_inventory("item_incense")
		ui.remove_inventory("item_candle")
		ui.add_inventory("item_ward",t("ของาการคุ้มผี","spirit ward"))
		ui.say(t("คุณรวมธูปกับเทียนเป็นของาการตามแบบที่อ้อมเคยทำ — กด G เพื่อวางคุ้มกันผี","You bind incense and candle into a ward the way Aom's family once did — press G to place it."))
		return
	var placed:int=int(get_meta("offerings_placed",0))
	var todo:Array=[]
	for oid in ["item_flowers","item_incense","item_candle"]:
		if ui.inv_items.has(oid): todo.append(oid)
	if todo.is_empty():
		ui.say(t("ศาลเงียบๆ ถ้ามีของไหว้คงดี ชาวบ้านยังแวะมาทุกเช้า","The shrine is quiet. It misses its offerings — the villagers still come every dawn."))
		return
	for oid in todo:
		var row=ui.inv_items.get(oid)
		ui.inv_items.erase(oid)
		if row is Control: row.queue_free()
		placed+=1
		# visually rest the offering on the shrine step
		var rest=load("res://src/props.gd").make_item(oid)
		rest.scale=Vector3.ONE*0.8
		rest.position=Vector3(-0.35+0.35*placed,0.42,37.45)
		add_child(rest)
	set_meta("offerings_placed",placed)
	if ambience: ambience.play_event("res://assets/audio/temple_bell.ogg",-13.0)
	if placed>=3:
		ui.say(t("ออม: ...เทียนติดแล้ว ดูสิ ควันธูปลอยตรงขึ้นเลย ทางนี้ยังมีคนดูแลอยู่นะ","Aom: ...the candle is lit. Look — the smoke rises straight. Someone still tends this path."))
		inv.trust+=1
		if rpg!=null:
			rpg.add_xp(50,self,t("ดูแลศาลเพียงตา","Tended Shrine"))
			rpg.discover_bestiary("g07",self)
			rpg.sync_trust_from_inv(inv.trust)
		ui.add_inventory("blessing",t("ศาลที่ได้รับไหว้","Tended shrine"))
		# canon MID01: binding ritual objects draws attention — the team notices the pattern
		if not has_meta("canon_MID01") and canon_scene_exists("SCN-MID01"):
			set_meta("canon_MID01",true)
			await get_tree().create_timer(2.2).timeout
			start_canon(["SCN-MID01"],"plain")
	else:
		ui.say(t("วางของไหว้ลงบนศาล (%d/3)"%placed,"You rest the offering on the shrine (%d/3)."%placed))

func _set_duck(on:bool):
	# audio ducking: delegate to AudioMix smooth bus ducking so gains never stack
	if audio_mix!=null:
		audio_mix.set_canon_duck(on)

func start_canon(scene_ids:Array, after:String):
	canon_queue=scene_ids.duplicate()
	canon_after=after
	_set_duck(true)
	advance_canon_scene()

func advance_canon_scene():
	if canon_queue.is_empty():
		canon=null;finish_canon();return
	var sid=canon_queue.pop_front()
	canon=CanonPlayer.new()
	if not canon.setup(self,sid):
		canon=null;advance_canon_scene();return
	show_canon_line()

var vo_player:AudioStreamPlayer=null
func play_canon_voice():
	if canon==null or canon.index>=canon.lines.size():return
	banter_lines.clear()
	banter_line_clock=0.0
	var lid:=str(canon.lines[canon.index].get("id",""))
	if lid=="":return
	var path:="res://vo/%s/%s.ogg"%["th" if ui.th else "en",lid]
	if not ResourceLoader.exists(path):return
	if vo_player==null:
		vo_player=AudioStreamPlayer.new();add_child(vo_player)
	if vo_player.playing:
		vo_player.stop()
	vo_player.bus=AudioMix.vo_bus_for_line(lid)
	vo_player.volume_db=0.0
	vo_player.stream=load(path)
	vo_player.play()

func show_canon_line():
	p.locked=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	page="canon"
	# the tape machine must never overlap the cinematic frame: completing the
	# pulse sequence hands off to dialogue, and the prop stows with it
	if recorder_view and recorder_view.drawn:recorder_view.set_drawn(false)
	if cinematics:
		if not cinematics.is_active(): cinematics.enter()
		var cid:=str(DBScript.new().character_of(canon.lines[canon.index])) if canon and canon.index<canon.lines.size() else ""
		var npc_nodes:={}
		for nn in world.find_children("npc_*","Node3D",true,false):
			npc_nodes[nn.name]=nn
		cinematics.frame_line(view_cam,cid,actors,p,canon.index if canon else 0,npc_nodes)
	allowed_choices.clear()
	allowed_choices["canon_next"]=true
	# skip-the-scene: canon density is player choice — skipping is exactly equivalent
	# to mashing through the lines, so impatient players aren't trapped in dialogue
	allowed_choices["canon_skip"]=true
	ui.show_sheet("",canon_kicker(),canon.current_text(),[["canon_next",t("ต่อไป","Go on")],["canon_skip",t("ข้ามฉากนี้","Skip scene")]])
	ui.visual_mode("p00")
	var portrait_id:String=str(DBScript.new().character_of(canon.lines[canon.index])) if canon and canon.index<canon.lines.size() else ""
	ui.set_speaker_portrait(portrait_id)
	play_canon_voice()

func finish_canon():
	_set_duck(false)
	if cinematics and cinematics.is_active(): cinematics.exit()
	if vo_player!=null:vo_player.stop()
	if canon_after=="talk":
		sheet("talk");return
	if canon_after=="done":
		sheet("done");return
	if canon_after=="ch2_done":
		sheet("ch2_done");return
	if canon_after=="decide":
		sheet("decide");return
	if canon_after=="knock":
		reopen_world();ui.say(t("มีเสียงเคาะดังมาจากหลังร้าน","Knocking carries from the landing behind the shop."));return
	if canon_after=="rally":
		reopen_world();ui.say(t("ขิม: เสียงมาจากท่าล่างจริง ๆ ต้น เก็บเทปไว้นะ","Khim: It came from the lower pier. Keep that tape, Ton."));return
	if canon_after=="plain":
		reopen_world();return
	if canon_after=="ask":
		sheet("ask");return
	if canon_after=="tune":
		sheet("tune");return
	if canon_after=="compare":
		sheet("compare");return
	if canon_after=="fight":
		boatman.recovery_bonus=side_quest_count()*0.35
		open_fight();return
	if canon_after=="rope_done":
		if rpg!=null:
			rpg.discover_bestiary("g09",self)
			if not has_meta("rpg_rope_xp"):
				set_meta("rpg_rope_xp",true)
				rpg.add_xp(75,self,t("ผ่านการเผชิญหน้าผู้เฝ้าบานเบี่ยง","Gate Warden Encounter"))
		if canon_scene_exists("SCN-A301") and not has_meta("canon_A3_done"):
			inv.stage="act3"
			save_game()
			reopen_world()
			var chain:Array=[]
			for aid in ["SCN-PM06","SCN-A301","SCN-A302","SCN-A303","SCN-A304"]:
				if canon_scene_exists(aid): chain.append(aid)
			ui.say(t("เอก: บาน A มันยังไม่เปิด! ต้องไปที่โรงสูบก่อน","Ek: Gate A still isn't open! We have to get to the pump station first."))
			start_canon(chain,"plain")
			return
		reopen_world()
		ui.say(t("ต้นเก็บเชือก เสาชื่อเหลือแต่รอยผูก","Ton takes the rope. Only its outline remains on the post.") if inv.rope_choice=="take_rope" else t("ต้นลอกเครื่องหมาย เชือกยังผูกอยู่ที่เสาชื่อ","Ton copies the markings. The rope stays on the memorial post."))
		return
	if canon_after.begins_with("clue_"):
		reopen_world()
		match canon_after:
			"clue_ledger":ui.say(t("ขิม: รถออกไปแล้วจริง แต่ในบัญชีไม่ได้ลงยอดคนขึ้นรถ อย่าเพิ่งเชื่อกระดาษที่เย็บทับเลยนะต้น","Khim: That truck left, yes. We have no head count in this ledger. Don't take that stapled slip at its word, Ton."))
			"clue_notice":ui.say(t("เอก: เขางดเรือโดยสารที่ท่าบน ไม่ได้สั่งปิดท่าล่างเสียหน่อย","Ek: They suspended the upper ferry. Nothing here says the lower pier closed."))
			"clue_crate":ui.say(t("อ้อม: ตรารับยังอยู่ แต่น้ำลบชื่อคนเซ็นไปแล้ว","Aom: The stamp is still here. The water took the name."))
		return
	reopen_world()
	ui.say(t("เอก: ต้น มาช่วยกูยกบานที","Ek: Ton, give me a hand with the shutter."))

func district_tick():
	# first-entry canon beats in the outer districts — one-shot per save
	if canon!=null or ui.modal or p==null:return
	if inv.stage not in ["investigate","listen","compare"]:return
	var zones := {
		"z_school":["SCN-S01",Rect2(Vector2(11.0,48.0),Vector2(12.0,10.0))],
		"z_temple":["SCN-S02",Rect2(Vector2(3.0,42.0),Vector2(9.0,7.0))],
		"z_pump":["SCN-S03",Rect2(Vector2(-16.0,-10.0),Vector2(8.0,9.0))],
		"z_tower":["SCN-S04",Rect2(Vector2(9.0,-25.0),Vector2(10.0,8.0))],
	}
	var pp:=Vector2(p.global_position.x,p.global_position.z)
	# school second visit: the teacher's hidden register (canon S05)
	if has_meta("zdone_z_school") and not has_meta("zdone2_school") and canon_scene_exists("SCN-S05"):
		var sr:=Rect2(Vector2(11.0,48.0),Vector2(12.0,10.0))
		if sr.has_point(pp):
			set_meta("zdone2_school",true)
			start_canon(["SCN-S05"],"plain")
			return
	for zid in zones:
		if boat_riding or moto_riding:break
		if has_meta("zdone_"+zid):continue
		var rect:Rect2=zones[zid][1]
		if rect.has_point(pp):
			set_meta("zdone_"+zid,true)
			start_canon([zones[zid][0]],"plain")
			return

func skill_list()->Array:
	# passive skills — unlocked permanently by trust; effects wired where they apply
	return [
		[t("มือหนัก","Heavy Hand"),t("ท่อนข่อยแรงขึ้น และตีเร็วขึ้น (ต้องการความไว้ใจ 3)","harder, faster pipe swings (needs trust 3)"),"trust3",inv.trust>=3],
		[t("แข็งแรงขึ้น","Hardened"),t("ฟาดแรงขึ้นอีกระดับ (ต้องการความไว้ใจ 5)","another tier of swing power (needs trust 5)"),"trust5",inv.trust>=5],
		[t("สตินิ่ง","Steady Nerves"),t("ใจนิ่งกว่าคนทั่วไป ความหวาดผวาคุมง่ายขึ้น (ต้องการความไว้ใจ 2)","dread builds slower (needs trust 2)"),"trust2",inv.trust>=2],
		[t("เท้าเบา","Light Feet"),t("เดินเร็วขึ้นเล็กน้อย เงียบขึ้น (ต้องการความไว้ใจ 4)","move slightly faster (needs trust 4)"),"trust4",inv.trust>=4],
		[t("มือไว","Quick Hands"),t("หยิบของได้ไกลขึ้น (ต้องการความไว้ใจ 6)","reach items farther (needs trust 6)"),"trust6",inv.trust>=6],
	]

func has_skill(idx:int)->bool:
	return idx >= 0 and idx < 5 and inv.trust >= [3, 5, 2, 4, 6][idx]

var _stage_clock:=0.0
func stage_canon_actors(dt:float):
	# while a canon scene plays, gently turn participants toward each other — bodies act even without rigs
	if canon==null: return
	_stage_clock+=dt
	if _stage_clock<0.12: return
	_stage_clock=0.0
	var line:Dictionary=canon.lines[canon.index] if canon.index<canon.lines.size() else {}
	var spk:String=str(line.get("speaker",""))
	var key_map:={"khim":"party_khim","aom":"party_aom","ek":"party_ek","ขิม":"party_khim","อ้อม":"party_aom","เอก":"party_ek"}
	var speaker_node:Node3D=null
	for kk in key_map:
		if kk in spk:
			if actors.has(key_map[kk]) and is_instance_valid(actors[key_map[kk]]):
				speaker_node=actors[key_map[kk]]
			break
	if speaker_node==null: return
	var to_p:Vector3=p.global_position-speaker_node.global_position
	to_p.y=0
	if to_p.length()>0.3:
		var want:=atan2(-to_p.x,-to_p.z)
		speaker_node.rotation.y=lerp_angle(speaker_node.rotation.y,want,0.08)
	for kk in ["party_khim","party_aom","party_ek"]:
		if not actors.has(kk): continue
		var o:Node3D=actors[kk]
		if o==speaker_node or not is_instance_valid(o): continue
		var to_s:Vector3=speaker_node.global_position-o.global_position
		to_s.y=0
		if to_s.length()>0.4:
			var want2:=atan2(-to_s.x,-to_s.z)
			o.rotation.y=lerp_angle(o.rotation.y,want2,0.06)

func canon_scene_exists(sid:String)->bool:
	if not _canon_cache_loaded:
		_canon_cache_loaded = true
		var db = DBScript.new()
		if db.load_from(DBScript.PATH) == OK:
			for scene_id in db.scene_ids():
				_canon_scene_cache[str(scene_id)] = not db.get_lines(str(scene_id)).is_empty()
	return bool(_canon_scene_cache.get(sid, false))

func spirit_care_ready()->bool:
	# canon E5 prerequisite: the shrine rite done and the village's small wrongs mostly righted
	return int(get_meta("offerings_placed",0))>=3 and side_quest_count()>=6

func play_ending(end_id:String):
	var scenes:Array=["END-SHARED"]
	for c in ["C1","C2","C3","C4","C5"]:
		var sid:="END-%s-%s"%[end_id,c]
		if canon_scene_exists(sid): scenes.append(sid)
	for i in range(1,6):
		var pid:="POST-TRUTH-0%d"%i
		if canon_scene_exists(pid): scenes.append(pid)
	# relationship epilogues — reconciled when the bonds held, strained when they frayed
	var rel_pairs:={"REL-TON-KHIM":6,"REL-AOM-EK":4,"REL-FON-TON":5}
	for rel in rel_pairs:
		var variant:="RECONCILED" if inv.trust>=rel_pairs[rel] else "STRAINED"
		var rid:="%s-%s"%[rel,variant]
		if canon_scene_exists(rid): scenes.append(rid)
	start_canon(scenes,"done")

func act(code:String):
	# Never allow a stale UI signal or malformed input to perform another page's action.
	if not ui.modal or not allowed_choices.has(code):return
	if coop_play and coop_play.intercept_act(code):return
	if code.begins_with("bundle_pick_"):
		var bid:=code.trim_prefix("bundle_pick_")
		ui.add_inventory(bid,item_name(bid))
		p.carrying_heavy=true
		save_game()
		back_from_sheet()
		ui.say(t("มัดนั้นหนักกว่าที่คิด ของคนตายไม่เคยเบา","The bundle is heavier than it looks. The dead's things never are light."))
		return
	if code=="bundle_putback":
		var carried2:=carrying_bundle()
		if carried2!="":
			ui.remove_inventory(carried2)
			p.carrying_heavy=false
			save_game()
		back_from_sheet()
		ui.say(t("วางมัดคืนลังอย่างระวัง","You set the bundle back in the crate, carefully."))
		return
	if code.begins_with("name_teak_") or code.begins_with("name_watcher_"):
		var site:="teak" if code.begins_with("name_teak_") else "watcher"
		if code.ends_with("_correct"):
			back_from_sheet()
			if site=="teak":
				set_meta("canon_C2A2_12",true)
				var climax_seq:Array=[]
				for cid in ["C2A2-12","C2A2-13","C2A2-14","C2A2-15"]:
					if canon_scene_exists(cid): climax_seq.append(cid)
				inv.trust+=2
				if rpg!=null:
					rpg.add_xp(75,self,t("คืนชื่อให้วิญญาณตะเคียน","Teak Spirit Named"))
					rpg.discover_bestiary("g08",self)
					rpg.sync_trust_from_inv(inv.trust)
				inv.stage="ch2a3"
				save_game()
				start_canon(climax_seq,"plain")
			else:
				set_meta("canon_C4A3_01",true)
				var naming_seq:Array=[]
				for cid in ["C4A3-01","C4A3-02","C4A3-03"]:
					if canon_scene_exists(cid): naming_seq.append(cid)
				inv.trust+=2
				if rpg!=null:
					rpg.add_xp(100,self,t("เรียกชื่อผู้ไร้ชื่อในท้องน้ำ","Unnamed Spirit Pacified"))
					rpg.discover_bestiary("g10",self)
					rpg.sync_trust_from_inv(inv.trust)
				save_game()
				spawn_naming_lanterns()
				start_canon(naming_seq,"plain")
			return
		# a wrong name is not a failure state — the dead are patient, the water is not
		var wkey:="namewrong_"+site
		var wtries:=int(get_meta(wkey,0))+1
		set_meta(wkey,wtries)
		back_from_sheet()
		if code=="name_watcher_wrong_a":
			ui.say(t("เงานั้นสั่นเบาๆ แล้วนิ่งไป ขิมกระซิบ: นั่นชื่อมึงต้น ไม่ใช่ของมัน ชื่อของมันอยู่ในสิ่งที่หมู่บ้านนี้ตั้งไว้ทุกวัน","The shape shivers, then stills. Khim whispers: that is YOUR name, Ton, not its name. Its name hides in what this village built every single day."))
		elif wtries>=2:
			var hint2:=t("อ้อม: ต้น ระวังๆ — นึกจากเบาะก่อน ครึ่งแรกของชื่ออยู่ในสมุดรหัสช่าง ครึ่งหลังพ่อเขาตั้งไว้","Aom: Ton, careful — recall the clues first. Half the name is in the locker ledger; the other half her father gave her.") if site=="teak" else t("อ้อม: ลองนึกสิ หมู่บ้านนี้ชื่ออะไร คลองนี้ชื่ออะไร ชื่อมันอยู่ตรงหน้าเรามาร้อยปีแล้ว","Aom: think — what is this village called, what is this canal called. Its name has been in front of us for a hundred years.")
			ui.say(hint2)
		else:
			ui.say(t("เงานั้นหดลงเล็กน้อย เหมือนคนถูกเรียกผิดชื่อแล้วได้แต่ยืนรอ น้ำในคลองสั่นเป็นระลอก ไม่มีใครกล้าหายใจ","The shape shrinks a little, like someone called by the wrong name who can only wait on. The canal shivers in rings. Nobody dares breathe."))
		return
	if code.begins_with("boat_") and code.length()>5:
		boat_travel(code.trim_prefix("boat_"))
		back_from_sheet()
		return
	if code.begins_with("moto_") and code.length()>5:
		moto_travel(code.trim_prefix("moto_"))
		back_from_sheet()
		return
	match code:
		"back_game":reopen_world();return
		"online":open_online_lobby();return
		"back_online":back_to_title_from_online();return
		"settings":menu_parent=page;sheet("settings");return
		"controls":
			controls_parent=page
			if page=="pause":menu_parent="pause"
			sheet("controls");return
		"controller_cfg":
			if controls_ui!=null:
				_controls_return_page=page
				controls_ui.open(_controls_return_page)
			return
		"touch_mode":
			if touch_controls!=null:
				touch_controls.cycle_touch_mode()
				save_options()
				sheet(page)
				ui.focus_choice(code)
			return
		"vibration":
			if input_cfg!=null:
				input_cfg.cycle_vibration_mode()
				if input_cfg.vibration:
					input_cfg.test_vibration()
				save_options()
				sheet(page)
				ui.focus_choice(code)
			return
		"touch_editor":
			if touch_controls!=null:
				_touch_return_page=page
				touch_controls.open_editor(_touch_return_page)
			return
		"back_pause":sheet("pause");return
		"back_menu":sheet(menu_parent);return
		"back_controls":sheet(controls_parent);return
		"restart_confirm":sheet("restart_confirm");return
		"lang":ui.th=not ui.th;save_options();sheet(page);ui.focus_choice(code);return
		"sound":
			knock_audio=not knock_audio
			if not knock_audio:
				if synth.playing:synth.stop()
				boatman_view.bell_strike.stop()
			save_options();sheet(page);ui.focus_choice(code);return
		"sensitivity":
			look_step=(look_step+1)%LOOK_STEPS.size()
			p.look_scale=LOOK_STEPS[look_step]
			save_options();sheet(page);ui.focus_choice(code);return
		"quality":
			quality_step=(quality_step+1)%3
			apply_quality()
			save_options();sheet(page);ui.focus_choice(code);return
		"motion":
			reduced_motion=not reduced_motion;ui.reduced_motion=reduced_motion
			save_options();sheet(page);ui.focus_choice(code);return
		"vol_master","vol_vo","vol_bgm","vol_sfx":
			var vk:=code.trim_prefix("vol_")
			_vol_steps[vk]=(int(_vol_steps[vk])+1)%VOL_STEPS.size()
			apply_user_settings()
			save_options();sheet(page);ui.focus_choice(code);return
		"brightness":
			_brightness_step=(_brightness_step+1)%BRIGHT_STEPS.size()
			apply_user_settings()
			save_options();sheet(page);ui.focus_choice(code);return
		"fov":
			_fov_step=(_fov_step+1)%FOV_STEPS.size()
			apply_user_settings()
			save_options();sheet(page);ui.focus_choice(code);return
		"sub_size":
			_sub_size_large=not _sub_size_large
			apply_user_settings()
			save_options();sheet(page);ui.focus_choice(code);return
		"retry_pull":
			if inv.retry_boatman():open_fight()
			return
		"take_rope","copy_rope":
			if inv.choose_rope(code):
				boatman_view.present_fixture(code=="copy_rope")
				if not has_meta("canon_M06"):
					set_meta("canon_M06",true)
					start_canon(["SCN-M06"],"rope_done")
					return
				reopen_world()
				ui.say(t("ต้นเก็บเชือก เสาชื่อเหลือแต่รอยผูก","Ton takes the rope. Only its outline remains on the post.") if code=="take_rope" else t("ต้นลอกเครื่องหมาย เชือกยังผูกอยู่ที่เสาชื่อ","Ton copies the markings. The rope stays on the memorial post."))
			return
		"begin":
			if has_save_slot(1):
				sheet("replace_confirm")
				return
			opening=Opening.new();add_child(opening);opening.setup(self)
			return
		"ch2_begin":
			# chapter 2 entry: POST-TRUTH continuation on the same world.
			# the party is back in Khlong Tan three weeks on; act 1 opens at the
			# village lane with the tape-deck mystery, then Sek's signoff and the
			# crate scene chain before the boat south unlocks.
			inv.stage="ch2a1"
			set_meta("ending_id",str(get_meta("ending_id","")))
			p.global_position=Vector3(0.5,-0.42,18.0)
			p.velocity=Vector3.ZERO
			var c2open:Array=[]
			for cid in ["C2A1-01","C2A1-02","C2A1-03","C2A1-04"]:
				if canon_scene_exists(cid): c2open.append(cid)
			if c2open.is_empty():
				reopen_world()
			else:
				start_canon(c2open,"plain")
			return
		"replace_begin":
			# the old save file is deliberately left untouched here: it is only
			# replaced when the new run commits its first validated checkpoint write
			opening=Opening.new();add_child(opening);opening.setup(self)
			return
		"continue":
			save_slot=1
			restore_save()
			return
		"continue_slot2":
			save_slot=2
			restore_save()
			return
		"continue_slot3":
			save_slot=3
			restore_save()
			return
		"end_E1","end_E2","end_E3","end_E4","end_E5":
			var eid:String=code.trim_prefix("end_")
			set_meta("ending_id",eid)
			reopen_world()
			play_ending(eid)
			return
		"skills":
			sheet("skills")
			return
		"dossier":
			reopen_world()
			if rpg_ui!=null: rpg_ui.open_dossier("map")
			return
		"save2":
			save_slot=2
			save_game()
			sheet("pause",t("บันทึกลงช่อง 2 แล้ว","Saved to slot 2."))
			return
		"save3":
			save_slot=3
			save_game()
			sheet("pause",t("บันทึกลงช่อง 3 แล้ว","Saved to slot 3."))
			return
		"p00_skipall":
			if opening:
				opening.finish();opening=null
				start_canon(["SCN-P01"],"market")
			return
		"p00_next":
			var exhausted:bool=opening.next()
			if exhausted:
				opening.finish();opening=null
				start_canon(["SCN-P01"],"market")
			return
		"canon_next":
			if canon!=null:
				if canon.next():advance_canon_scene()
				else:show_canon_line()
			return
		"canon_skip":
			if canon!=null:advance_canon_scene()
			return
		"p00_replay":opening.replay();return
		"leave":
			if opening and page=="pause":opening.resume()
			else:reopen_world()
			return
		"restart":get_tree().reload_current_scene();return
		"quit_title":
			if input_cfg!=null: input_cfg.stop_rumble()
			save_game()
			get_tree().reload_current_scene()
			return
		"lift":
			if ambience: ambience.play_event("res://assets/audio/gate_metal.ogg",-9.0)
			if inv.enter_market():
				for method in ["open_shutter","open_barrier","lift_shutter"]:
					if world.has_method(method):world.call(method);break
				reopen_world();keep_latch_in_frame();return
		"ask":
			if not has_meta("canon_M01"):
				set_meta("canon_M01",true)
				start_canon(["SCN-M01"],"ask")
			else:sheet("ask")
			return
		"meet":
			if inv.meet():
				if rpg!=null:
					rpg.add_xp(30,self,t("พบป้ามะลิ","Met Aunt Mali"))
					rpg.sync_trust_from_inv(inv.trust)
				if not has_meta("canon_M02"):
					set_meta("canon_M02",true)
					start_canon(["SCN-M02"],"plain")
				else:reopen_world()
				return
	if page in ["ledger","notice","crate"]:
		var source:=page
		if code=="take_"+page:
			animate_evidence_pickup(page)
			ui.add_inventory(page,item_name(page))
			if rpg!=null: rpg.add_xp(25,self,item_name(page))
			code=inv.CORRECT[page]
		if inv.mark_fact(page,code):
			var scn:String={"ledger":"SCN-PM03","notice":"SCN-PM01","crate":"SCN-PM02"}[source]
			if not has_meta("canon_"+scn.replace("-","_")):
				set_meta("canon_"+scn.replace("-","_"),true)
				start_canon([scn],"clue_"+source)
				return
			reopen_world()
			match source:
				"ledger":ui.say(t("ขิม: รถออกไปแล้วจริง แต่ในบัญชีไม่ได้ลงยอดคนขึ้นรถ อย่าเพิ่งเชื่อกระดาษที่เย็บทับเลยนะต้น","Khim: That truck left, yes. We have no head count in this ledger. Don't take that stapled slip at its word, Ton."))
				"notice":ui.say(t("เอก: เขางดเรือโดยสารที่ท่าบน ไม่ได้สั่งปิดท่าล่างเสียหน่อย","Ek: They suspended the upper ferry. Nothing here says the lower pier closed."))
				"crate":ui.say(t("อ้อม: ตรารับยังอยู่ แต่น้ำลบชื่อคนเซ็นไปแล้ว","Aom: The stamp is still here. The water took the name."))
		else:
			sheet(page,t("ต้น: ตัวหนังสือตรงไหนยืนยันข้อสรุปนั้น?","Ton: Which words actually support that reading?"))
		return
	if page=="compare":
		place_evidence_on_counter()
		if inv.deduce(code):
			if rpg!=null: rpg.add_xp(60,self,t("ปะติดปะต่อหลักฐาน","Case Deduction"))
			if not has_meta("canon_PM04"):
				set_meta("canon_PM04",true)
				start_canon(["SCN-PM04"],"decide")
			else:sheet("decide")
		else:sheet("compare",MarketVerdict.retry(ui.th))
		return
	if page=="decide":
		if inv.decide(code):
			if rpg!=null:
				rpg.add_xp(60,self,t("ตัดสินใจเก็บหลักฐาน","Evidence Decision"))
				rpg.sync_trust_from_inv(inv.trust)
			if not has_meta("canon_PM05"):
				set_meta("canon_PM05",true)
				start_canon(["SCN-PM05","SCN-P05"],"knock")
				return
			reopen_world();ui.say(t("มีเสียงเคาะดังมาจากหลังร้าน","Knocking carries from the landing behind the shop."))
		return
	if page=="tune" and code in ["band1","band2","band3"]:
		var pass_step:bool=inv.tune({"band1":1,"band2":2,"band3":3}[code])
		if recorder_view:recorder_view.set_group(knocks_in_group(),inv.pulse_index,inv.stage=="rally")
		if not pass_step:wave_clock=0.0;last_bell=-1
		if inv.stage=="rally":
			if rpg!=null:
				rpg.add_xp(55,self,t("ถอดรหัสจังหวะเคาะท่าน้ำ","Decoded Pier Knock Pattern"))
				rpg.discover_bestiary("g01",self)
			if actors.has("party_khim"):
				var khim:Node3D=actors.party_khim
				khim.global_position=boatman_view.to_global(Vector3(1.49,.03,2.40))
				var bell_at:Vector3=boatman_view.to_global(boatman.POST+Vector3(-.32,0,.02))
				khim.look_at(Vector3(bell_at.x,khim.global_position.y,bell_at.z),Vector3.UP)
			if not has_meta("canon_P06"):
				set_meta("canon_P06",true)
				start_canon(["SCN-P06"],"rally")
			else:
				reopen_world();ui.say(t("ขิม: เสียงมาจากท่าล่างจริง ๆ ต้น เก็บเทปไว้นะ","Khim: It came from the lower pier. Keep that tape, Ton."))
		else:
			sheet("tune","" if pass_step else t("คลื่นขาด ลองฟังจังหวะแรกใหม่","Signal lost. Listen from the first group again."))
		return

func animate_evidence_pickup(id:String):
	if ambience: ambience.play_event("res://assets/audio/paper_rustle.ogg",-10.0)
	if not marks.has(id):return
	var paper:=MeshInstance3D.new()
	var quad:=PlaneMesh.new();quad.size=Vector2(.21,.30);paper.mesh=quad
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#d9ca9a");mat.roughness=.95;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	paper.material_override=mat
	add_child(paper)
	paper.global_position=(marks[id] as Node3D).global_position+Vector3(0,.32,0)
	var cam:Camera3D=get_viewport().get_camera_3d()
	var dest:Vector3=paper.global_position
	if cam: dest=cam.global_position+cam.global_transform.basis*Vector3(.28,-.22,-.62)
	var tw:=create_tween()
	tw.set_parallel(true)
	tw.tween_property(paper,"global_position",dest,.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(paper,"scale",Vector3(.25,.25,.25),.55)
	tw.set_parallel(false)
	tw.tween_callback(paper.queue_free)
	tw.tween_callback(func():_hide_evidence_visual(id))

func _hide_evidence_visual(id:String):
	if id=="ledger":
		# the ledger is printed into the shop counter mesh: blank it to bare wood
		var house=world.find_child("MaliHouse",true,false) if world else null
		if house==null:
			for c in world.get_children() if world else []:
				if c.has_method("hide_ledger"): house=c;break
		if house and house.has_method("hide_ledger"): house.hide_ledger()
		else:
			var cover:=MeshInstance3D.new()
			var b:=BoxMesh.new()
			b.size=Vector3(0.34,0.03,0.26)
			var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#6b5138");mat.roughness=.86
			b.material=mat
			cover.mesh=b
			add_child(cover)
			if marks.has("ledger"): cover.global_position=(marks["ledger"] as Node3D).global_position+Vector3(0,0.018,0)
		return
	if world==null:return
	for n in world.find_children("EvidenceVisual_"+id,"MeshInstance3D",true,false):
		n.visible=false
	for n in world.find_children("EvidenceLine_"+id,"MeshInstance3D",true,false):
		n.visible=false

func place_evidence_on_counter():
	if has_meta("evidence_placed"):return
	set_meta("evidence_placed",true)
	var base:=Vector3.ZERO
	if actors.has("mali"):
		base=(actors.mali as Node3D).global_position+Vector3(.55,.92,.35)
	elif marks.has("mali"):
		base=(marks.mali as Node3D).global_position+Vector3(0,.9,.4)
	for i in 3:
		var paper:=MeshInstance3D.new()
		var quad:=PlaneMesh.new();quad.size=Vector2(.19,.27);paper.mesh=quad
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color(["#d9ca9a","#cbbd9c","#e2d3a8"][i]);mat.roughness=.95
		paper.material_override=mat
		paper.rotation.x=-PI/2;paper.rotation.z=[0.13,-0.09,0.42][i]
		add_child(paper)
		paper.global_position=base+Vector3((i-1)*.24,.005+i*.004,(i-1)*.06)
		paper.scale=Vector3.ZERO
		var tw:=create_tween()
		tw.tween_property(paper,"scale",Vector3.ONE,.34).set_delay(i*.14).set_trans(Tween.TRANS_BACK)

func take_world_item(id:String):
	if not has_meta("loot_barked") and inv.stage=="investigate" and id in ["item_pipe","item_knife"]:
		set_meta("loot_barked",true)
		if canon_scene_exists("SYS-LOOT-PERMISSION"): play_scene_barks("SYS-LOOT-PERMISSION")
	if not marks.has(id):return
	var node:Node3D=marks[id]
	var tw:=create_tween()
	tw.tween_property(node,"scale",Vector3.ZERO,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():node.visible=false)
	marks.erase(id)
	var label:String={"item_gear":t("เฟืองสนิม","Rusty gear"),"item_oil":t("กระป๋องน้ำมัน","Oil can"),"item_flowers":t("พวงดอกไม้","Flower garland"),"item_incense":t("ธูปหอม","Incense sticks"),"item_candle":t("เทียนเล่ม","Votive candle"),"item_kite":t("ว่าวของโอ๊ต","the kite"),"item_trap":t("ลอบที่ผูกด้ายดำ","Black-thread fish trap"),"item_tape_small":t("ม้วนเทปเล็กในกล่องส่งสัญญาณ","Small tape from the transmitter box"),"item_battery":t("แบตเตอรี่หอส่งเสียง","Tower battery"),"item_pipe":t("ท่อนข่อยสนามหนักๆ จับถนัดมือ","A heavy dockyard pipe. Good grip."),"item_flaregun":t("ปืนพลุสัญญาณของคนเดินเรือ สนิมแต่ยังใช้ได้","A boatman's flare pistol. Rusted, but it works."),"item_flare_a":t("ลูกพลุสีแดงหนึ่งนัด","One red flare shell."),"item_flare_b":t("ลูกพลุสีแดงหนึ่งนัด","One red flare shell."),"item_flare_c":t("ลูกพลุสีแดงหนึ่งนัด","One red flare shell."),"item_heal":t("สมุนไพรสดๆ ห้ามเลือดได้","Fresh staunching herbs."),"item_heal2":t("สมุนไพรสดๆ ห้ามเลือดได้","Fresh staunching herbs."),"item_heal3":t("สมุนไพรสดๆ ห้ามเลือดได้","Fresh staunching herbs."),"item_heal4":t("สมุนไพรสดๆ ห้ามเลือดได้","Fresh staunching herbs."),"item_heal5":t("สมุนไพรสดๆ ห้ามเลือดได้","Fresh staunching herbs."),"item_knife":t("มีดหมอเล่มเดิมของร้าน คมยังอยู่","The shop’s old kitchen knife. Still sharp.")}[id]
	ui.add_inventory(id,label)
	if ambience and ambience.has_method("play_sfx"): ambience.play_sfx("res://assets/audio/pickup_item.ogg", -9.5, 0.06, 0.05)
	if id == "item_pipe":
		equipped_weapon = "club"; vm_equip_t = 0.24; ensure_viewmodel()
	elif id == "item_knife":
		equipped_weapon = "knife"; vm_equip_t = 0.24; ensure_viewmodel()
	elif id == "item_flaregun":
		equipped_weapon = "flaregun"; vm_equip_t = 0.24; ensure_viewmodel()
	save_game()
	ui.say(t("เก็บ%sใส่กระเป๋า","%s goes into the bag.")%label)
	if id in ["item_pipe","item_knife"] and not has_meta("melee_taught"):
		set_meta("melee_taught",true)
		var h_msg:=t("คลิกซ้ายฟาด / กดค้างฟาดหนัก · [V] สลับอาวุธ · [X] หันหลัง 180°","LMB swing / hold heavy smash · [V] cycle weapon · [X] 180° quick-turn")
		if rpg!=null: rpg.mark_hint_once("hint_pipe",self,h_msg)
		else: ui.say(h_msg)
	# physical combine: oil + gear = greased gear
	if ui.inv_items.has("item_gear") and ui.inv_items.has("item_oil") and not ui.inv_items.has("greased_gear"):
		await get_tree().create_timer(1.1).timeout
		ui.add_inventory("greased_gear",t("เฟืองหยอดน้ำมันแล้ว","Greased gear"))
		ui.say(t("เอก: เอาน้ำมันหยอดใส่เฟืองเลย ง่ายดี น่าจะหมุนได้แล้ว","Ek: Oil the gear right away. There — it should turn now."))

func place_greased_gear():
	set_meta("sluice_fixed",true)
	if rpg!=null: rpg.add_xp(50,self,t("ซ่อมเฟืองประตูระบายน้ำ","Backup Sluice Repaired"))
	for cid in ["greased_gear","item_gear","item_oil"]:
		ui.remove_inventory(cid)
	# mount the gear visibly on the sluice post
	var gear=load("res://src/props.gd").make_item("item_gear")
	gear.name="sluice_mounted_gear"
	world.add_child(gear)
	if marks.has("sluice"):
		gear.global_position=(marks.sluice as Node3D).global_position+Vector3(0,.72,0)
	gear.scale=Vector3.ZERO
	var tw:=create_tween()
	tw.tween_property(gear,"scale",Vector3.ONE*1.3,.4).set_trans(Tween.TRANS_BACK)
	# slow turn-in-place spin as the mechanism frees up
	var spin:=create_tween()
	spin.tween_property(gear,"rotation:y",TAU*2,2.6).set_delay(.6)
	if ambience and ambience.has_method("play_sfx"):
		ambience.play_sfx("res://assets/audio/flood_water.ogg", -8.0, 0.03, 0.20)
	save_game()
	ui.say(t("เฟืองเข้าที่ หมุนได้ทีละนิด น้ำในคลองเริ่มไหลผ่านทางระบายรอง","The gear seats, turns little by little. Canal water starts moving through the backup sluice."))
	start_canon(["SQ-sluice"],"plain")

var hidden_in:String=""
func _hide_open_dir(spot:Vector3)->Vector3:
	# the lane centerline runs near x=0 — the open side of any hide spot is the
	# direction back toward it
	var d:=Vector3(-spot.x,0,0)
	if d.length()<0.1:d=Vector3(1,0,0)
	return d.normalized()

func enter_hide(id:String):
	if not marks.has(id):return
	hidden_in=id
	p.locked=true
	var spot:Vector3=(marks[id] as Node3D).global_position
	var out:=_hide_open_dir(spot)
	# sit at the edge, facing out: the player can watch the streetlight sweep past
	p.global_position=spot+out*0.55+Vector3(0,0.02,0)
	p.face(p.global_position+out*3.0)
	p.hide_peeking=true
	p.hide_base_yaw=p.yaw
	p.holding_breath=false
	ui.say(t("หลบซ่อนแล้ว · หันมองได้ · กดค้าง [Shift/Space] กลั้นหายใจ · [E] ออก","Hidden — peek around, hold [Shift/Space] to hold breath, press [E] to exit."))

func exit_hide():
	if marks.has(hidden_in):
		var spot:Vector3=(marks[hidden_in] as Node3D).global_position
		var out:=_hide_open_dir(spot)
		p.global_position=spot+out*1.9+Vector3(0,0.02,0)
		p.face(p.global_position+out*3.0)
	hidden_in=""
	p.hide_peeking=false
	p.holding_breath=false
	p.locked=false
	ui.say(t("คุณค่อยๆไถลออกจากที่ซ่อน","You slip back out of hiding."))

func is_player_hidden()->bool:
	return hidden_in!=""

func enter_chamber():
	ui.say(t("บันไดเหล็กลื่น กลิ่นน้ำเน่าและเทียนลอยขึ้นมา","The iron ladder is slick. A smell of stagnant water and candle wax rises."))
	if rpg!=null:
		rpg.discover_bestiary("g08",self)
		if not has_meta("rpg_chamber_xp"):
			set_meta("rpg_chamber_xp",true)
			rpg.add_xp(40,self,t("พบห้องลับใต้โรงสูบ","Hidden Chamber Discovered"))
	if not has_meta("canon_S06") and canon_scene_exists("SCN-S06"):
		set_meta("canon_S06",true)
		start_canon(["SCN-S06"],"plain")
	p.global_position=Vector3(-10.0,-5.9,-4.2)
	p.face(Vector3(-12.5,-6.2,-8.5))
	if horror: horror.jumpscare(0.45,"sting")

func exit_chamber():
	p.global_position=Vector3(-11.2,0.15,-4.6)
	p.face(Vector3(-12.5,0,-6.0))
	ui.say(t("ขึ้นมารอดแล้ว แสงจ้าของฝนรู้สึกแปลกตา","Back topside. Even the rain-light feels strange now."))

func turn_main_valve():
	if not has_meta("canon_FB02") and canon_scene_exists("SCN-FB02"):
		set_meta("canon_FB02",true)
	ui.say(t("คุณออกแรงหมุนวาล์วบานหลัก มันขยับทีละน้อย เสียงน้ำดังขึ้นในท่อ","You heave the main valve. It gives, little by little — the pipes answer with moving water."))
	set_meta("canon_A4_done",true)
	inv.trust+=1
	if canon_scene_exists("SCN-A401"):
		var chain:Array=[]
		if canon_scene_exists("SCN-FB02"): chain.append("SCN-FB02")
		for aid in ["SCN-A401","SCN-A402","SCN-A403","SCN-A404","SCN-A405","SCN-A406"]:
			if canon_scene_exists(aid): chain.append(aid)
		set_meta("canon_A3_done",true)
		inv.stage="rally"
		save_game()
		start_canon(chain,"plain")

const RALLY_BEATS:={
	"SCN-R04":Vector3(0.6,0.0,4.2),
	"SCN-R01":Vector3(-3.4,0.0,18.5),
	"SCN-R02":Vector3(-7.9,0.0,24.4),
	"SCN-R03":Vector3(1.4,0.0,-3.6),
	"SCN-R05":Vector3(1.35,0.0,3.4),
	"SCN-R06":Vector3(2.8,0.0,32.0),
}
var p03_done:=false
func prologue_beats_tick():
	if canon!=null or ui.modal: return
	# P03: the first deep step into the village lanes — the smell of home after a year away
	if not p03_done and inv.stage in ["investigate","listen"] and p.global_position.z>16.0 and absf(p.global_position.x)<5.5:
		p03_done=true
		if canon_scene_exists("SCN-P03"): start_canon(["SCN-P03"],"plain")
		return
	# P04: the fuse-box sting — first time the player enters the market dark at night listen
	if not has_meta("canon_P04") and inv.stage=="listen" and p.global_position.z<4.0 and p.global_position.z>-6.0 and absf(p.global_position.x)<4.0:
		set_meta("canon_P04",true)
		if canon_scene_exists("SCN-P04"): start_canon(["SCN-P04"],"plain")
	# unarmed at listen: the party notices — the hunt is unfair if the player never
	# learns weapons exist, and the pipe/knife are small props in a dark lane
	if inv.stage=="listen" and not has_meta("weapon_hinted") and not ui.inv_items.has("item_pipe") and not ui.inv_items.has("item_knife"):
		set_meta("weapon_hinted",true)
		ui.say(t("ขิม: ต้น—ถ้ามันเข้ามาอีก เราต้องมีอะไรในมือ ในสนามเคยเห็นท่อนข่อยอยู่แถวร้าน มีดในครัวพวกบ้านก็ยังพอใช้ได้","Khim: Ton—if it comes at you again, you need something in your hands. There is a dockyard pipe lying by the shop lane, and the houses still have kitchen knives."))

func rally_tick():
	if inv.stage!="rally" or canon!=null or ui.modal: return
	for rid in RALLY_BEATS:
		if has_meta("zdone_"+rid): continue
		var spot:Vector3=RALLY_BEATS[rid]
		if Vector2(p.global_position.x-spot.x,p.global_position.z-spot.z).length()<3.4:
			set_meta("zdone_"+rid,true)
			if canon_scene_exists(rid):
				start_canon([rid],"plain")
			return

var _ghost_twitch:Dictionary={}
func _tick_ghost_horror(node:Node3D, key:String, dt:float, allow_light:bool=true):
	if not is_instance_valid(node) or not node.visible: return
	var pd:float=node.global_position.distance_to(p.global_position)
	if pd>16.0: return
	if allow_light and (key!="main" or rush_state!=1):
		var gl:OmniLight3D=node.find_child("ghost_corpse_light",true,false) as OmniLight3D
		if gl:
			var flk:float=sin(elapsed*6.7+float(key.hash()%17))*0.18+sin(elapsed*17.3)*0.11
			var stutter:float=-0.45 if fmod(elapsed+float(absi(key.hash())%5)*0.7,3.4)<0.09 else 0.0
			gl.light_energy=clampf(1.32+flk+stutter,0.45,1.85)
	if reduced_motion or pd>14.0:
		node.rotation.z=lerpf(node.rotation.z,0.0,minf(1.0,dt*10.0))
		node.rotation.x=lerpf(node.rotation.x,0.0,minf(1.0,dt*10.0))
		node.scale=Vector3.ONE
		return
	var target_rx:float=0.24 if (key=="main" and rush_state==2) else (-0.18 if float(node.get_meta("knock_t",0.0))>0.0 else 0.0)
	node.rotation.x=lerpf(node.rotation.x,target_rx,minf(1.0,dt*10.0))
	var br:float=1.0+0.025*sin(elapsed*2.4+float(absi(key.hash())%7))
	node.scale=Vector3(1.0,br,1.0)
	var st:Dictionary=_ghost_twitch.get(key,{"cd":randf_range(2.5,5.0),"t":0.0,"rz":0.0,"ry":0.0,"base_ry":node.rotation.y})
	if float(st.t)>0.0:
		st.t=float(st.t)-dt
		var snap:float=1.0 if float(st.t)>0.0 else 0.0
		node.rotation.z=float(st.rz)*snap
		node.rotation.y=float(st.base_ry)+float(st.ry)*snap
	else:
		node.rotation.z=lerpf(node.rotation.z,0.0,minf(1.0,dt*14.0))
		st.cd=float(st.cd)-dt
		if float(st.cd)<=0.0:
			st.cd=randf_range(2.5,5.0)
			st.t=0.08
			st.base_ry=node.rotation.y
			st.rz=randf_range(0.09,0.19)*(1.0 if randi()%2==0 else -1.0)
			st.ry=randf_range(0.11,0.28)*(1.0 if randi()%2==0 else -1.0)
	_ghost_twitch[key]=st

func ghost_extras_tick(dt:float):
	if actors.has("ghost") and is_instance_valid(actors.ghost):
		_tick_ghost_horror(actors.ghost,"main",dt,true)
	if _name_waiter == null and world != null:
		_name_waiter = world.find_child("name_waiter", true, false) as Node3D
	if is_instance_valid(_name_waiter):
		var should:bool=inv.stage in ["ch2a1","ch2a2"] and not has_meta("canon_C2A2_12")
		if _name_waiter.visible!=should: _name_waiter.visible=should
	# stepsire: present on first descent; approaching within 2.2m or turning the valve releases it
	if ghost_extras.has("stepsire"):
		var g03:Node3D=ghost_extras.stepsire
		if is_instance_valid(g03) and g03.visible:
			g03.position.y=0.05*sin(elapsed*1.3)
			_tick_ghost_horror(g03,"stepsire",dt,false)
			var dd:float=g03.global_position.distance_to(p.global_position)
			if dd<2.2 or has_meta("canon_A4_done"):
				g03.visible=false
				if dd<2.2 and horror:
					if rpg!=null: rpg.discover_bestiary("g08",self)
					horror.jumpscare(0.75,"sting2")
					ui.say(t("เงาบวมเปลื่อยตรงมุมห้อง—หายไปกับลมหายใจที่ติดคอ","The bloated shape in the corner—gone with the breath caught in your throat."))
	# many-hands shadow: pulses onto village walls through the listen stage
	if ghost_extras.has("hands"):
		var g04:Node3D=ghost_extras.hands
		if is_instance_valid(g04):
			if g04.visible: _tick_ghost_horror(g04,"hands",dt,false)
			hands_clock-=dt
			if inv.stage=="listen" and not ui.modal and canon==null and hands_clock<=0.0:
				hands_clock=randf_range(24.0,50.0)
				var spots2:=[Vector3(-4.35,0.1,22.6),Vector3(4.4,0.1,25.8),Vector3(-4.4,0.1,29.0)]
				g04.position=spots2[randi()%spots2.size()]
				# only manifest when the player is near the village but not already watching
				var pd2:float=g04.global_position.distance_to(p.global_position)
				if pd2<16.0 and pd2>4.0:
					g04.visible=true
					if rpg!=null: rpg.discover_bestiary("g04",self)
					if horror: horror.dread=minf(1.0,horror.dread+0.08)
					await get_tree().create_timer(randf_range(2.5,4.5)).timeout
					if is_instance_valid(g04): g04.visible=false
	# preta: after the temple canon, it stands in the treeline exactly once — until faced
	if ghost_extras.has("preta"):
		var g02:Node3D=ghost_extras.preta
		if is_instance_valid(g02) and not g02.visible and has_meta("zdone_z_temple") and not has_meta("preta_seen") and inv.stage in ["investigate","listen"]:
			g02.visible=true
		elif is_instance_valid(g02) and g02.visible and not has_meta("preta_seen"):
			g02.position.y=-0.2+0.08*sin(elapsed*0.9)
			_tick_ghost_horror(g02,"preta",dt,false)
			var fwd2:=Vector3(sin(p.yaw),0,cos(p.yaw))*-1.0
			var tog:Vector3=g02.global_position-p.global_position
			if tog.length()<11.0 and fwd2.dot(tog.normalized())>0.7:
				set_meta("preta_seen",true)
				if rpg!=null: rpg.discover_bestiary("g02",self)
				if horror: horror.jumpscare(0.6,"sting")
				g02.visible=false
				ui.say(t("ร่างสูงผอมแหลมระหว่างต้นไม้—พริบตาเดียวก็ไม่มีแล้ว","The gaunt spire of a figure among the trees—one blink and it is gone."))

var mimic_clock:=0.0
func mimic_tick(dt:float):
	# GHOST-MIMIC: something in the dark imitates the voices of people you trust.
	if inv.stage!="listen" or canon!=null or ui.modal:return
	mimic_clock-=dt
	if mimic_clock>0.0:return
	mimic_clock=randf_range(50.0,90.0)
	if p.global_position.z<12.0 or p.global_position.z>34.0:return
	var spots:=[Vector3(-4.6,1.2,17.0),Vector3(4.5,1.2,24.2),Vector3(-4.7,1.2,28.5)]
	spots.shuffle()
	var at:Vector3=spots[0]
	if at.distance_to(p.global_position)>14.0:return
	if canon_scene_exists("GHOST-MIMIC-01"):
		play_scene_barks("GHOST-MIMIC-01")
	if horror:
		horror.dread=minf(1.0,horror.dread+0.12)
	if ambience and ambience.has_method("play_sfx_3d"):
		ambience.play_sfx_3d("res://assets/audio/whisper_close.ogg", at, -6.0, 0.04, 24.0)
	# the mimic is not only a voice: Belle's ghost stands in the lane dark for a
	# few seconds, then is gone when you look again or dare closer
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/belle.glb"):
		var bg:Node3D=load("res://assets/models/enemies/ghosts/belle.glb").instantiate()
		bg.name="mimic_belle"
		bg.position=at-Vector3(0,1.1,0)
		world.add_child(bg)
		PbdStyle.apply_tree(bg,0.011,true)
		if is_instance_valid(p):
			var to_p:Vector3=p.global_position-bg.global_position
			bg.rotation.y=atan2(to_p.x,to_p.z)
		var tw:=create_tween()
		tw.tween_interval(4.5)
		tw.tween_callback(func():
			if is_instance_valid(bg):
				bg.queue_free())

func interact():
	if coop_play and coop_play.intercept_interact():return
	if ui.modal:return
	if hidden_in!="":
		exit_hide()
		return
	nearest=nearest_to_player()
	var cpn=climb_near()
	if should_climb_override(cpn, nearest):
		climb_house(cpn)
		return
	if nearest.begins_with("hide_"):
		enter_hide(nearest)
		return
	if nearest.begins_with("ch4_lantern_") and haunt_director!=null:
		haunt_director.ignite_ch4_lantern(nearest)
		return
	if open_world!=null and (nearest.begins_with("lore_") or nearest.begins_with("supply_") or nearest.begins_with("stash_") or nearest.begins_with("lamp_gen_") or nearest.begins_with("totem_") or nearest=="watchtower_lamp"):
		open_world.try_interact(nearest)
		return
	# chapter 2: the rice mill holds the Namwan thread — once the graves scene
	# has fired, the mill owner is the act-1 closeout instead of the ch1 side quest
	if nearest=="q_mill" and inv.stage=="ch2a1" and has_meta("canon_C2A1_13") and not has_meta("canon_C2A1_14"):
		set_meta("canon_C2A1_14",true)
		var mill_seq:Array=[]
		for cid in ["C2A1-14","C2A1-15"]:
			if canon_scene_exists(cid): mill_seq.append(cid)
		inv.trust+=1
		inv.stage="ch2a2"
		save_game()
		start_canon(mill_seq,"plain")
		return
	# act 2 opens the next time the party is back on Khlong Tan ground — Rit
	# points them at the tower. zone-free: fired by the first interact anywhere
	# in ch2a2 that is not itself a scene trigger, so nothing ever softlocks.
	if nearest=="q_relay" and inv.stage=="ch2a3" and has_meta("canon_C2A3_07") and not has_meta("canon_C2A3_09"):
		set_meta("canon_C2A3_09",true)
		save_game()
		start_canon(["C2A3-09"],"plain")
		return
	if nearest=="q_relay" and inv.stage in ["ch2a1","ch2a2"] and not has_meta("canon_C2A2_02"):
		if not has_meta("canon_C2A2_01"):
			set_meta("canon_C2A2_01",true)
			set_meta("canon_C2A2_02",true)
			var tower_seq:Array=[]
			for cid in ["C2A2-01","C2A2-02","C2A2-03"]:
				if canon_scene_exists(cid): tower_seq.append(cid)
			save_game()
			start_canon(tower_seq,"plain")
			return
		set_meta("canon_C2A2_02",true)
		var tower_seq2:Array=[]
		for cid in ["C2A2-02","C2A2-03"]:
			if canon_scene_exists(cid): tower_seq2.append(cid)
		save_game()
		start_canon(tower_seq2,"plain")
		return
	# chamber re-entry carries the registry hunt: after Nop talks, the hatch is the way back down
	if nearest=="chamber_hatch" and inv.stage=="ch2a2" and has_meta("canon_C2A2_02") and not has_meta("canon_C2A2_04"):
		set_meta("canon_C2A2_04",true)
		var hatch_seq:Array=[]
		for cid in ["C2A2-04","C2A2-05","C2A2-06","C2A2-07"]:
			if canon_scene_exists(cid): hatch_seq.append(cid)
		save_game()
		start_canon(hatch_seq,"plain")
		return
	if nearest.begins_with("q_") and nearest in QUEST_SCENES:
		var sq_scene:String=QUEST_SCENES[nearest]
		var done_key:="done_"+nearest
		if has_meta(done_key):
			ui.say(t("เรื่องนี้จัดการไปแล้ว","This one's already settled."))
			return
		set_meta(done_key,true)
		inv.trust+=1
		if nearest in ["q_shadow","q_paddy","q_kiln","q_observatory"] and has_meta("echo_sq_"+nearest) and rpg!=null:
			rpg.add_xp(30,self,t("เบาะแสเสียงสะท้อน","Echo Clue Bonus"))
			ui.say(t("ข้อมูลจากคลื่นเทปช่วยไขความจริงได้เร็วขึ้น! (+30 XP)","Your tape echo clue reveals extra truth! (+30 XP)"))
		save_game()
		start_canon([sq_scene],"plain")
		return
	if nearest=="npc_fon":
		if ui.inv_items.has("item_tape_small") and not has_meta("sq_antenna_done"):
			set_meta("sq_antenna_done",true)
			ui.remove_inventory("item_tape_small")
			inv.trust+=1
			play_scene_barks("SQ-antenna")
			if marks.has(nearest) and is_instance_valid(marks[nearest]):
				marks[nearest].set_meta("pause_left",16.0)
			save_game()
			return
	if nearest=="npc_khwan":
		if ui.inv_items.has("item_trap") and not has_meta("sq_pots_done"):
			set_meta("sq_pots_done",true)
			ui.remove_inventory("item_trap")
			inv.trust+=1
			save_game()
			play_scene_barks("SQ-pots")
			if marks.has(nearest) and is_instance_valid(marks[nearest]):
				marks[nearest].set_meta("pause_left",16.0)
			return
		elif has_meta("sq_pots_done"):
			ui.say(t("ลุงขวัญ: ข้าเอาไปเผาทิ้งแล้ว ปลาก็เข้าเหมือนเดิม ดีแล้ว","Uncle Khwan: I burned it. The fish come same as before — better this way."))
			return
		else:
			ui.say(t("ลุงขวัญ: ลอบข้าขาดไปใบนึง ใครเอาไปผูกด้ายดำไว้ก็ไม่รู้ เห็นแถวพุ่มริมคลองฝั่งตลาดนะ","Uncle Khwan: One of my traps went missing. Someone bound it with black thread — I saw it in the bank shrubs on the market side."))
			return
	if nearest=="npc_oat":
		if ui.inv_items.has("item_kite") and not has_meta("sq_kites_done"):
			set_meta("sq_kites_done",true)
			ui.remove_inventory("item_kite")
			inv.trust+=1
			save_game()
			play_scene_barks("SQ-kites")
			if marks.has(nearest) and is_instance_valid(marks[nearest]):
				marks[nearest].set_meta("pause_left",16.0)
			return
		elif has_meta("sq_kites_done"):
			ui.say(t("โอ๊ต: ขอบคุณนะพี่! คืนนี้ผมจะไม่ปล่อยว่าวแล้ว ลมมันแปลกๆ","Oat: Thanks! I won't fly it tonight though — the wind feels wrong."))
			return
		else:
			ui.say(t("โอ๊ต: พี่ๆ เห็นว่าวผมไหม มันติดอยู่แถวพุ่มไม้ข้างทางน่ะ ผมเอาลงไม่ได้","Oat: Have you seen my kite? It's tangled in the shrubs by the road. I can't reach it."))
			return
	if nearest.begins_with("npc_"):
		var bark_key:="bark_"+nearest
		var bidx:int=int(get_meta(bark_key,0))
		var npc_pre:="NPC-"+nearest.trim_prefix("npc_").to_upper()
		var bid:="%s-%d"%[npc_pre,bidx]
		if canon_scene_exists(bid):
			set_meta(bark_key,bidx+1)
			play_scene_barks(bid)
			return
	if nearest=="npc_chuen" and has_meta("canon_MID01") and not has_meta("canon_MID02") and inv.stage in ["listen","rally","compare","decide"] and canon_scene_exists("SCN-MID02"):
		set_meta("canon_MID02",true)
		start_canon(["SCN-MID02"],"plain")
		if marks.has(nearest) and is_instance_valid(marks[nearest]):
			marks[nearest].set_meta("pause_left",20.0)
		return
	if nearest.begins_with("npc_"):
		var npc_scene:="NPC-"+nearest.trim_prefix("npc_").to_upper()
		var idx:int={"entry":0,"meet":0,"investigate":1,"compare":1,"decide":1,"listen":2,"rally":2}.get(inv.stage,0)
		var try_scene:="%s-%d"%[npc_scene,idx]
		var db:=DBScript.new()
		db.load_from(DBScript.PATH)
		if db.get_lines(try_scene).is_empty(): try_scene=npc_scene+"-0"
		if db.get_lines(try_scene).is_empty(): try_scene=npc_scene
		play_scene_barks(try_scene)
		if marks.has(nearest) and is_instance_valid(marks[nearest]):
			marks[nearest].set_meta("pause_left",14.0)
		return
	if nearest.begins_with("x_") and examine_defs.has(nearest):
		var ex=examine_defs[nearest]
		ui.say(t(ex[1],ex[2]))
		if banter_lines.is_empty()==false: pass
		return
	match nearest:
		"chamber_hatch":
			if inv.stage!="act3":
				ui.say(t("ฝาช่องล็อกแน่น สนิมผูกติดกับขอบ ตอนนี้ยังไม่มีเหตุต้องเปิด","The hatch is rusted shut. No reason to force it — yet."))
			else:
				enter_chamber()
		"chamber_exit":
			exit_chamber()
		"chamber_bundles":
			if not has_meta("canon_A305") and canon_scene_exists("SCN-A305"):
				set_meta("canon_A305",true)
				var chain2:Array=[]
				for aid in ["SCN-A305","SCN-A306","SCN-A307","SCN-A308","SCN-A309","SCN-A310","SCN-A311"]:
					if canon_scene_exists(aid): chain2.append(aid)
				start_canon(chain2,"plain")
			else:
				ui.say(t("ผ้าของคนตายผูกด้ายดำเรียงเป็นชั้น บางมัดมีชื่อเขียนไว้ บางมัดไม่มี","Cloth bundles bound in black thread, row on row. Some carry written names. Some don't."))
		"chamber_tapes":
			if not has_meta("canon_FB01") and canon_scene_exists("SCN-FB01"):
				set_meta("canon_FB01",true)
				start_canon(["SCN-FB01"],"plain")
			else:
				ui.say(t("เทปบันทึกเสียงพวกเขาไว้หมด ใครเอามารวมกันที่นี่ — และทำไม","Every voice recorded. Who gathered them down here — and why?"))
		"chamber_valve":
			if not has_meta("canon_A305"):
				ui.say(t("วาล์วหนักเกินจะหมุนคนเดียว ควรสำรวจห้องนี้ให้เข้าใจก่อน","The valve is too heavy to turn carelessly. Understand this room first."))
			elif not has_meta("canon_A4_done"):
				turn_main_valve()
			else:
				ui.say(t("วาล์วเปิดค้างไว้แล้ว เสียงน้ำในท่อเปลี่ยนไป","The valve stands open. The water in the pipes sounds different now."))
		"motorbike":
			if inv.stage in ["entry","meet"]:
				ui.say(t("รถยังไม่พร้อม กุญแจอยู่กับคนขับเรือ","The bike isn't ready — the key is with the boatman."))
			else:sheet("moto")
		"boat_hire":
			if inv.stage in ["entry","meet"]:
				if canon_scene_exists("SYS-BOAT-MISSING"): play_scene_barks("SYS-BOAT-MISSING")
				else: ui.say(t("เรือยังไม่แล่น คนขับบอกให้รอ","The boat isn't running yet — the boatman says wait."))
			else:
				sheet("boat")
		"c2_crate":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_09"):
				var any_left:bool=not has_meta("canon_C2A1_07") or not has_meta("canon_C2A1_08") or not has_meta("canon_C2A1_09")
				var carried:=carrying_bundle()
				if any_left or carried!="":
					sheet("c2crate")
				else:
					ui.say(t("ลังว่างแล้ว ของทุกชิ้นกลับไปอยู่กับเจ้าของมัน","The crate stands empty. Everything is back with its owner."))
			elif inv.stage=="ch2a1":
				ui.say(t("ลังว่างแล้ว เหลือแต่กลิ่นไม้โดนน้ำ","The crate is empty now. Just wet wood smell."))
		"c2_shed1":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_07"):
				if ui.inv_items.has("bundle_fan"):
					ui.remove_inventory("bundle_fan")
					p.carrying_heavy=false
					set_meta("canon_C2A1_07",true)
					save_game()
					start_canon(["C2A1-07"],"plain")
				elif carrying_bundle()!="":
					wrong_delivery("c2_shed1")
				else:
					ui.say(t("เสียงในบ้าน: ถ้ามันยังอยู่ในลังนั่น พัดไม้ใบเดิมของลูกข้า หูพัดเขียนชื่อไว้ ช่วยเอามาให้แม่มันเถอะ","A voice inside: if it is still in that crate — my girl's wooden fan, her name written on the handle — please bring it to her mother."))
					ui.say(t("(ของของเขาควรอยู่ในลังที่ท่าน้ำ หยิบมาทีละมัด)","(their things should be in the pier crate — fetch one bundle at a time)"))
			elif inv.stage=="ch2a2" and has_meta("canon_C2A2_08") and not has_meta("canon_C2A2_10"):
				set_meta("canon_C2A2_10",true)
				var cook_seq:Array=[]
				for cid in ["C2A2-10","C2A2-11"]:
					if canon_scene_exists(cid): cook_seq.append(cid)
				save_game()
				start_canon(cook_seq,"plain")
		"c2_shed2":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_08"):
				if ui.inv_items.has("bundle_clothes"):
					ui.remove_inventory("bundle_clothes")
					p.carrying_heavy=false
					set_meta("canon_C2A1_08",true)
					save_game()
					start_canon(["C2A1-08"],"plain")
				elif carrying_bundle()!="":
					wrong_delivery("c2_shed2")
				else:
					ui.say(t("คนงานที่นั่งอยู่หน้ากระท่อม: เสื้อผ้าเขาอะ มัดผูกด้ายคราม ของที่เขาใส่ขุดคลองมาตั้งแต่หนุ่ม ...เอามาสิ ข้าจะเก็บไว้ให้เขาเอง","The workman by the shed: his clothes, yes — the bundle tied with indigo thread, what he wore digging canals since he was young. Bring it. I will keep them for him myself."))
					ui.say(t("(ของของเขาควรอยู่ในลังที่ท่าน้ำ หยิบมาทีละมัด)","(his things should be in the pier crate — fetch one bundle at a time)"))
		"c2_sala":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_09"):
				if ui.inv_items.has("bundle_blue"):
					ui.remove_inventory("bundle_blue")
					p.carrying_heavy=false
					set_meta("canon_C2A1_09",true)
					var sala_seq:Array=[]
					for cid in ["C2A1-09","C2A1-10"]:
						if canon_scene_exists(cid): sala_seq.append(cid)
					save_game()
					start_canon(sala_seq,"plain")
				elif carrying_bundle()!="":
					wrong_delivery("c2_sala")
				else:
					ui.say(t("ขิม: มัดสุดท้าย ผ้าห่อสีฟ้าใบนั้น มันไม่ควรค้างอยู่ในลังนะต้น เอามาเปิดที่ศาลานี่เถอะ ที่นี่เงียบดี","Khim: the last bundle — that blue wrap — it should not sit in the crate, Ton. Bring it and open it here at the sala. It is quiet here."))
					ui.say(t("(ผ้าห่อสีฟ้าอยู่ในลังที่ท่าน้ำ)","(the blue wrap is in the pier crate)"))
			elif inv.stage=="ch2a3" and not has_meta("canon_C2A3_01"):
				set_meta("canon_C2A3_01",true)
				var open3_seq:Array=[]
				for cid in ["C2A3-01","C2A3-02","C2A3-03"]:
					if canon_scene_exists(cid): open3_seq.append(cid)
				save_game()
				start_canon(open3_seq,"plain")
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_07") and not has_meta("canon_C2A3_12"):
				set_meta("canon_C2A3_12",true)
				var rest_seq:Array=[]
				for cid in ["C2A3-12","C2A3-13"]:
					if canon_scene_exists(cid): rest_seq.append(cid)
				save_game()
				start_canon(rest_seq,"plain")
			else:
				if haunt_director!=null and inv.stage not in ["entry","meet"]:
					haunt_director.trigger_phi_am_check("c2_sala")
		"c2_teak":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_11"):
				set_meta("canon_C2A1_11",true)
				var teak_seq:Array=[]
				for cid in ["C2A1-11","C2A1-12"]:
					if canon_scene_exists(cid): teak_seq.append(cid)
				start_canon(teak_seq,"plain")
			elif inv.stage=="ch2a2" and has_meta("canon_C2A2_10") and not has_meta("canon_C2A2_12"):
				# canon: the unnamed dead cannot be fought — they are named.
				# the name is the player's to speak; the clues were the chapter.
				sheet("naming_teak")
			elif inv.stage=="ch3" and has_meta("canon_C3A1_04") and not has_meta("canon_C3A2_01"):
				set_meta("canon_C3A2_01",true)
				var commun_seq:Array=[]
				for cid in ["C3A2-01","C3A2-02","C3A2-03"]:
					if canon_scene_exists(cid): commun_seq.append(cid)
				save_game()
				start_canon(commun_seq,"plain")
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_10") and not has_meta("canon_C2A3_14"):
				# the chapter close: Ek's honest ledger and what returns
				set_meta("canon_C2A3_14",true)
				var close_seq:Array=[]
				for cid in ["C2A3-14","C2A3-15"]:
					if canon_scene_exists(cid): close_seq.append(cid)
				inv.trust+=2
				inv.stage="ch3"
				save_game()
				start_canon(close_seq,"ch2_done")
		"c2_coffin_a","c2_coffin_b","c2_coffin_c":
			if inv.stage=="ch2a3":
				if carrying_coffin()!="" or carrying_bundle()!="":
					ui.say(t("แบกอยู่แล้ว — ทีละชิ้น ของคนตายไม่ควรแบกซ้อน","Already carrying — one at a time. The dead should not be stacked."))
				else:
					var cid2:=nearest.trim_prefix("c2_")
					ui.add_inventory(cid2,t("โลงไม้ไร้ชื่อ ห่อผ้าขาว","a nameless palm-wood coffin, white cloth strip"))
					p.carrying_heavy=true
					refresh_coffin_props()
					save_game()
					ui.say(t("โลงเบากว่าที่คิด — กล้าเคยพูดไว้ เบาเพราะมีคนช่วยแบกเยอะ แต่ตอนนี้มึงแบกคนเดียว ขึ้นเนินไปทีละก้าว","The coffin is lighter than expected — Kla once said it is light because many hands share it. Right now it is yours alone. Up the mound, one step at a time."))
		"c2_mound_drop":
			if inv.stage=="ch2a3":
				var carried_c:=carrying_coffin()
				if carried_c=="":
					ui.say(t("หลุมใหม่รออยู่บนเนิน พร้อมป้ายไม้ที่ยังว่าง — ไปหยิบโลงที่หลุมเก่าก่อน","The fresh plots wait up here, blank wooden boards beside them — fetch a coffin from the old graves first."))
				else:
					ui.remove_inventory(carried_c)
					p.carrying_heavy=false
					set_meta("sq_"+carried_c,true)
					var moved:=coffins_done()
					refresh_coffin_props()
					if moved>=3:
						var fast:bool=surge_clock>=0.0 and surge_clock<300.0
						if fast:
							inv.trust+=1
							ui.say(t("ครบสามแล้ว น้ำยังไม่ทันขึ้นถึงข้อเท้าเลย กล้าหอบยืนมอง: ทันเว้ย ทั้งหมู่บ้านขึ้นเนินก่อนน้ำ ครั้งแรกในประวัติศาสตร์ของตาล่าง","All three — and the water has not even reached your ankles. Kla stands panting: made it. The whole village up the mound before the water. First time in Ta Lang history."))
						else:
							ui.say(t("ครบสามแล้ว น้ำเลียรอยเท้าอยู่ข้างล่าง อีกนิดเดียว — แต่ของทุกชิ้นอยู่บนเนินแล้ว ไม่มีใครนอนค้างใต้น้ำอีกต่อไป","All three — the water is licking at footprints below. Close — but everything that matters is up the mound now. Nobody sleeps under the water again."))
						ui.say(t("(น้ำกำลังมา — กลับไปที่ประตูน้ำ)","(the water is coming — get back to the water gate)"))
					else:
						ui.say(t("วางโลงลงหลุมใหม่ ข้างๆป้ายไม้ที่รอเขียนชื่อ ยังเหลืออีก %d ใบที่หลุมเก่า"%(3-moved),"You lower the coffin into the fresh plot beside a blank name board. %d more wait at the old graves."%(3-moved)))
					save_game()
		"c2_graves":
			if inv.stage=="ch2a1" and not has_meta("canon_C2A1_13"):
				set_meta("canon_C2A1_13",true)
				start_canon(["C2A1-13"],"plain")
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_04") and not has_meta("canon_C2A3_06"):
				set_meta("canon_C2A3_06",true)
				save_game()
				start_canon(["C2A3-06"],"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A1_01") and not has_meta("canon_C3A1_04"):
				set_meta("canon_C3A1_04",true)
				var read_seq:Array=[]
				for cid in ["C3A1-04","C3A1-05","C3A1-06"]:
					if canon_scene_exists(cid): read_seq.append(cid)
				save_game()
				start_canon(read_seq,"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A2_01") and not has_meta("canon_C3A2_04"):
				set_meta("canon_C3A2_04",true)
				var elder_seq:Array=[]
				for cid in ["C3A2-04","C3A2-05"]:
					if canon_scene_exists(cid): elder_seq.append(cid)
				save_game()
				start_canon(elder_seq,"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A3_01") and not has_meta("canon_C3A3_03"):
				set_meta("canon_C3A3_03",true)
				save_game()
				start_canon(["C3A3-03"],"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A3_04") and not has_meta("canon_C3A3_05"):
				set_meta("canon_C3A3_05",true)
				inv.trust+=2
				inv.stage="ch4"
				save_game()
				start_canon(["C3A3-05"],"ch2_done")
		"c2_temple":
			if inv.stage=="ch2a2" and has_meta("canon_C2A2_04") and not has_meta("canon_C2A2_08"):
				set_meta("canon_C2A2_08",true)
				var temple_seq:Array=[]
				for cid in ["C2A2-08","C2A2-09"]:
					if canon_scene_exists(cid): temple_seq.append(cid)
				save_game()
				start_canon(temple_seq,"plain")
			elif inv.stage=="ch3" and not has_meta("canon_C3A1_01"):
				set_meta("canon_C3A1_01",true)
				var assess_seq:Array=[]
				for cid in ["C3A1-01","C3A1-02","C3A1-03"]:
					if canon_scene_exists(cid): assess_seq.append(cid)
				save_game()
				start_canon(assess_seq,"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A2_04") and not has_meta("canon_C3A3_01"):
				set_meta("canon_C3A3_01",true)
				var door_seq:Array=[]
				for cid in ["C3A3-01","C3A3-02"]:
					if canon_scene_exists(cid): door_seq.append(cid)
				save_game()
				start_canon(door_seq,"plain")
			elif inv.stage=="ch3" and has_meta("canon_C3A3_03") and not has_meta("canon_C3A3_04"):
				set_meta("canon_C3A3_04",true)
				save_game()
				start_canon(["C3A3-04"],"plain")
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_07") and not has_meta("canon_C2A3_10"):
				set_meta("canon_C2A3_10",true)
				var merit_seq:Array=[]
				for cid in ["C2A3-10","C2A3-11"]:
					if canon_scene_exists(cid): merit_seq.append(cid)
				save_game()
				start_canon(merit_seq,"plain")
		"camp_spot":
			if inv.stage=="ch4" and not has_meta("canon_C4A1_01"):
				set_meta("canon_C4A1_01",true)
				var letter_seq:Array=[]
				for cid in ["C4A1-01","C4A1-02","C4A1-03"]:
					if canon_scene_exists(cid): letter_seq.append(cid)
				save_game()
				start_canon(letter_seq,"plain")
				return
			if inv.stage=="ch4" and has_meta("canon_C4A3_01") and not has_meta("canon_C4A3_04"):
				set_meta("canon_C4A3_04",true)
				var last_seq:Array=[]
				for cid in ["C4A3-04","C4A3-05"]:
					if canon_scene_exists(cid): last_seq.append(cid)
				inv.trust+=2
				save_game()
				start_canon(last_seq,"ch2_done")
				return
			# the safe room: the party catches its breath; canon CAMP scenes in sequence
			var camp_seq:Array=[]
			for cid in ["SCN-CAMP01","SCN-CAMP02","SCN-CAMP03","SCN-CAMP04"]:
				if canon_scene_exists(cid): camp_seq.append(cid)
			var cidx:int=int(get_meta("camp_idx",0))
			if cidx<camp_seq.size():
				set_meta("camp_idx",cidx+1)
				if horror: horror.dread=maxf(0.0,horror.dread-0.5)
				save_game()
				start_canon([camp_seq[cidx]],"plain")
			else:
				ui.say(t("มุมพักที่คุ้นเคย กลิ่นข้าวหุงและไม้เก่า ใจนิ่งลงหน่อย","The familiar corner. Rice steam and old wood. Your nerves settle a little."))
				if haunt_director!=null and inv.stage not in ["entry","meet"]:
					if haunt_director.trigger_phi_am_check("camp_spot"):
						return
				if horror: horror.dread=maxf(0.0,horror.dread-0.3)
		"radio":
			# canon MID03: Sek's voice comes over the wireless once the team has the tapes
			if not has_meta("canon_MID03") and inv.stage in ["compare","decide","listen"] and canon_scene_exists("SCN-MID03"):
				set_meta("canon_MID03",true)
				start_canon(["SCN-MID03"],"plain")
			elif inv.stage in ["rally","act3"]:
				# after Sek makes contact the wireless keeps carrying live traffic
				var radio_seq:Array=["RADIO-LIVE-01","RADIO-LIVE-02","RADIO-LIVE-03","RADIO-BOUND-01","RADIO-BOUND-02","RADIO-BOUND-03","RADIO-EDIT-01","RADIO-EDIT-02","RADIO-NOP-01"]
				var ridx:int=int(get_meta("radio_idx",0))
				var played:=false
				while ridx<radio_seq.size():
					if canon_scene_exists(radio_seq[ridx]):
						set_meta("radio_idx",ridx+1)
						start_canon([radio_seq[ridx]],"plain")
						played=true
						break
					ridx+=1
				if not played:
					ui.say(t("วิทยุส่งสัญญาณเงียบๆ มีแต่เสียงซ่าฝน","The wireless hisses with rain-static. Nothing more tonight."))
			else:
				ui.say(t("วิทยุส่งสัญญาณเงียบๆ มีแต่เสียงซ่าฝน","The wireless hisses with rain-static. Nothing yet."))
		"barrier":sheet("shutter")
		"mali":
			if inv.stage=="meet":
				if not has_meta("canon_p02_done"):
					set_meta("canon_p02_done",true)
					start_canon(["SCN-P02"],"talk")
				else:sheet("talk")
			elif inv.stage=="compare":
				if not has_meta("canon_M04"):
					set_meta("canon_M04",true)
					start_canon(["SCN-M04"],"compare")
				else:sheet("compare")
			elif inv.stage=="decide":sheet("decide")
		"ledger","notice","crate":sheet(nearest)
		"weighhouse":start_canon(["SQ-weighhouse"],"plain")
		"item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","item_pipe","item_flaregun","item_flare_a","item_flare_b","item_heal","item_heal2","item_heal3","item_heal4","item_heal5","item_knife":take_world_item(nearest)
		"shrine":
			if inv.stage=="ch4" and has_meta("canon_C4A1_01") and not has_meta("canon_C4A2_01"):
				set_meta("canon_C4A2_01",true)
				var ask_seq:Array=[]
				for cid in ["C4A2-01","C4A2-02"]:
					if canon_scene_exists(cid): ask_seq.append(cid)
				save_game()
				start_canon(ask_seq,"plain")
			elif inv.stage=="ch4" and has_meta("canon_C4A2_01") and not has_meta("canon_C4A3_01"):
				# the last naming of the series — the player speaks it themselves
				sheet("naming_watcher")
			else:try_offer_at_shrine()
		"sluice":
			if inv.stage=="ch2a3" and has_meta("canon_C2A3_01") and not has_meta("canon_C2A3_04"):
				set_meta("canon_C2A3_04",true)
				var sluice_seq:Array=[]
				for cid in ["C2A3-04","C2A3-05"]:
					if canon_scene_exists(cid): sluice_seq.append(cid)
				save_game()
				start_canon(sluice_seq,"plain")
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_06") and not has_meta("canon_C2A3_07") and coffins_done()<3:
				ui.say(t("เอกส่ายหน้า: ประตูน้ำรอได้อีกนิด แต่หลุมรอไม่ได้ — ขนโลงขึ้นเนินให้หมดก่อน น้ำมันไม่เลือกว่าจะท่วมใคร","Ek shakes his head: the gate can wait a little — the graves cannot. Move the coffins up the mound first. The water does not choose who it covers."))
				ui.say(t("(ขนโลงทั้งสามขึ้นเนินดินแดงก่อน แล้วค่อยกลับมา)","(move all three coffins up the red mound first, then come back)"))
			elif inv.stage=="ch2a3" and has_meta("canon_C2A3_06") and not has_meta("canon_C2A3_07"):
				set_meta("canon_C2A3_07",true)
				var surge_seq:Array=[]
				for cid in ["C2A3-07","C2A3-08"]:
					if canon_scene_exists(cid): surge_seq.append(cid)
				inv.trust+=2
				save_game()
				start_canon(surge_seq,"plain")
			elif ui.inv_items.has("item_battery") and not has_meta("sq_battery_done"):
				set_meta("sq_battery_done",true)
				ui.remove_inventory("item_battery")
				inv.trust+=1
				save_game()
				play_scene_barks("SQ-battery")
			elif ui.inv_items.has("greased_gear") and not has_meta("sluice_fixed"):
				place_greased_gear()
			else:start_canon(["SQ-sluice"],"plain")
		"ghost":
			wave_clock=0.0;last_bell=-1
			if not has_meta("canon_M03"):
				set_meta("canon_M03",true)
				start_canon(["SCN-M03"],"tune")
			else:sheet("tune")
		"dock":
			if inv.start_boatman():
				if not has_meta("canon_M05"):
					set_meta("canon_M05",true)
					start_canon(["SCN-M05"],"fight")
				else:open_fight()
			elif inv.finish():
				sheet("ending_pick")

func handle_pad_action(action_id:String, raw_ev:InputEvent=null)->bool:
	if action_id=="": return false
	if is_instance_valid(room_exit) and room_exit.visible: return false
	if in_online_game():
		if action_id=="pause":
			ask_leave_online(); return true
	if rpg_ui!=null and rpg_ui.dossier_open:
		return rpg_ui.handle_dossier_pad(action_id)
	if rpg_ui!=null and rpg_ui.wheel_open:
		return rpg_ui.handle_wheel_pad(action_id, raw_ev)
	if page=="p00" and opening:
		if action_id=="pause":
			request_pause(); return true
		if action_id=="interact":
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit()
			else:
				act("p00_next")
			return true
		if action_id=="back":
			request_pause(); return true
		return false
	if inv.stage=="fight" and not ui.modal:
		if action_id=="bell_strike":
			combat_action("bell"); return true
		if action_id=="brace_ward":
			combat_action("guard"); return true
	if page=="tune" and ui.modal:
		if action_id=="melee":
			register_tap(); return true
		if action_id=="interact":
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit(); return true
		if action_id in ["back","pause"]:
			back_from_sheet(); return true
		return false
	if page=="shutter":
		if action_id=="interact":
			var chosen:=get_viewport().gui_get_focus_owner()
			act(str(chosen.get_meta("choice","lift")) if chosen else "lift")
			return true
		if action_id in ["back","pause"]:
			back_from_sheet(); return true
		return false
	if ui.modal:
		if action_id=="interact":
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit()
				return true
		if action_id in ["back","pause"] and page not in ["cover","done"]:
			back_from_sheet(); return true
		return false
	# Free-roam actions
	if haunt_director!=null and haunt_director.phi_am_active and action_id in ["interact","use_tool"]:
		haunt_director.break_phi_am(); return true
	if action_id=="interact" and not latch_return:
		if nearest_to_player()=="": set_meta("ibuf",0.18)
		interact(); return true
	if action_id=="back" and hidden_in!="":
		interact(); return true
	if action_id=="back" and canon==null and hidden_in=="" and inv.stage not in ["","entry"] and page not in ["cover","online","p00","done"] and p!=null:
		var sdir:=Vector2(p.stick.x, p.stick.y)
		if sdir.length() <= 0.25:
			sdir = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if sdir.length() > 0.25:
			p.try_evade(sdir); return true
	if action_id=="quick_turn" and canon==null and hidden_in=="" and inv.stage not in ["","entry"] and page not in ["cover","online","p00","done"] and p!=null:
		p.start_quick_turn(); return true
	if action_id=="pause":
		sheet("pause"); return true
	if canon==null and not latch_return and inv.stage not in ["","entry","fight"] and page not in ["cover","online","p00","done"]:
		match action_id:
			"bell_strike","melee":
				try_melee_swing(); return true
			"flare":
				try_fire_flare(); return true
			"heal":
				try_heal(); return true
			"brace_ward":
				try_place_ward(); return true
			"use_tool":
				if rpg!=null:
					rpg.use_active_tool(self)
					if rpg_ui!=null: rpg_ui.refresh_hud()
				return true
			"tool_prev","tool_next":
				if rpg!=null:
					var order:=["tape","bell","lantern","thread"]
					var idx:=order.find(rpg.active_tool)
					var step:=-1 if action_id=="tool_prev" else 1
					rpg.select_tool(order[posmod(idx+step,order.size())],self)
					if rpg_ui!=null: rpg_ui.refresh_hud()
				return true
			"command_wheel":
				if rpg_ui!=null: rpg_ui.toggle_command_wheel()
				return true
			"dossier":
				if rpg_ui!=null: rpg_ui.open_dossier("map")
				return true
	return false

func _input(ev):
	if not is_node_ready() or not ui.is_inside_tree(): return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_F10 and rpg_ui!=null:
		rpg_ui.toggle_fps_overlay()
		get_viewport().set_input_as_handled()
		return
	if haunt_director!=null and haunt_director.phi_am_active and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SPACE, KEY_F]:
		haunt_director.break_phi_am()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseButton and not ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT and melee_charging:
		var do_heavy := melee_charge_t >= 0.32
		melee_charging = false
		melee_charge_t = 0.0
		if canon==null and not ui.modal and inv.stage not in ["fight","entry",""] and page not in ["cover","online","p00","done"]:
			try_melee_swing(do_heavy)
		get_viewport().set_input_as_handled()
		return
	if controls_ui!=null and controls_ui.is_open:
		if controls_ui.handle_input(ev):
			get_viewport().set_input_as_handled()
		return
	if touch_controls!=null and touch_controls.edit_mode:
		if touch_controls.handle_input(ev):
			get_viewport().set_input_as_handled()
		return
	if ev is InputEventScreenTouch and touch_controls!=null:
		touch_controls.note_touch()
	if rpg_ui!=null and rpg_ui.dossier_open:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE,KEY_TAB]:
			rpg_ui.close_dossier();get_viewport().set_input_as_handled()
			return
		if (ev is InputEventJoypadButton and ev.pressed) or (ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]):
			if input_cfg!=null:
				var dtok:String=input_cfg.token_from_event(ev)
				var daid:String=input_cfg.action_for_token(dtok)
				if daid!="" and rpg_ui.handle_dossier_pad(daid):
					get_viewport().set_input_as_handled()
		return
	if rpg_ui!=null and rpg_ui.wheel_open:
		if ev is InputEventKey and ev.pressed and not ev.echo and rpg_ui.handle_wheel_key(ev.keycode):
			get_viewport().set_input_as_handled()
			return
		if (ev is InputEventJoypadButton and ev.pressed) or (ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]):
			if input_cfg!=null:
				var wtok:String=input_cfg.token_from_event(ev)
				var waid:String=input_cfg.action_for_token(wtok)
				if rpg_ui.handle_wheel_pad(waid,ev):
					get_viewport().set_input_as_handled()
		return
	if touch_controls!=null and touch_controls.handle_input(ev):
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_SPACE and tune_sheet_open():
		register_tap()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_SPACE and canon==null and not ui.modal and hidden_in=="" and inv.stage not in ["","entry"] and page not in ["cover","online","p00","done"] and p!=null:
		p.try_evade()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_X and canon==null and not ui.modal and hidden_in=="" and inv.stage not in ["","entry"] and page not in ["cover","online","p00","done"] and p!=null:
		p.start_quick_turn()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and combat_input_key(ev.keycode):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(room_exit) and room_exit.visible:return
	if in_online_game():
		var wants_exit:bool=ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE
		if wants_exit:
			ask_leave_online();get_viewport().set_input_as_handled();return
	if ev is InputEventJoypadButton and ev.pressed:combat_pad=true
	elif (ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed:combat_pad=false
	if page=="p00" and opening:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_E:
			act("p00_next");get_viewport().set_input_as_handled();return
		if (ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT)) and ev.pressed:
			if opening.hit(ev.position):
				act("p00_next");get_viewport().set_input_as_handled();return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and canon==null and not ui.modal and not latch_return and inv.stage not in ["fight","entry",""] and page not in ["cover","online","p00","done"] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		cycle_weapon(-1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT and canon==null and not ui.modal and inv.stage not in ["fight","entry",""] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var w_act := equipped_weapon if (equipped_weapon != "" and equipped_weapon in owned_weapons()) else vm_kind
		if w_act == "pbd_flashlight":
			try_flashlight_dazzle()
		elif w_act == "flaregun":
			try_fire_flare()
		elif w_act == "club":
			melee_charging = true
			melee_charge_t = 0.0
		else:
			try_melee_swing(false)
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_RIGHT and canon==null and not ui.modal and inv.stage not in ["fight","entry",""] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		try_fire_flare()
		get_viewport().set_input_as_handled()
		return
	if inv.stage=="fight" and not ui.modal:
		var button:=""
		if ev is InputEventMouseButton and ev.pressed and not DisplayServer.is_touchscreen_available():
			combat_pad=false
			if ev.button_index==MOUSE_BUTTON_LEFT:button="bell"
			if ev.button_index==MOUSE_BUTTON_RIGHT:button="guard"
		elif ev is InputEventKey and ev.pressed and not ev.echo:
			combat_pad=false
			if ev.keycode==KEY_F:button="bell"
			if ev.keycode==KEY_G:button="guard"
		if button!="":
			combat_action(button);get_viewport().set_input_as_handled();return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if page=="tune" and ev.keycode in [KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3]:
			var idx:int=([KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3].find(ev.keycode) % 3)+1
			act("band"+str(idx));get_viewport().set_input_as_handled()
		elif rpg_ui!=null and rpg!=null and not ui.modal and canon==null and not latch_return and inv.stage not in ["","entry","fight"] and page not in ["cover","online","p00","done"] and ev.keycode in [KEY_TAB,KEY_M,KEY_J,KEY_I,KEY_K,KEY_B,KEY_C,KEY_V,KEY_1,KEY_2,KEY_3,KEY_4,KEY_F]:
			match ev.keycode:
				KEY_TAB,KEY_M: rpg_ui.open_dossier("map")
				KEY_J: rpg_ui.open_dossier("quests")
				KEY_I: rpg_ui.open_dossier("inventory")
				KEY_K: rpg_ui.open_dossier("party")
				KEY_B: rpg_ui.open_dossier("evidence")
				KEY_C: rpg_ui.toggle_command_wheel()
				KEY_V: cycle_weapon(1)
				KEY_1: rpg.select_tool("tape",self)
				KEY_2: rpg.select_tool("bell",self)
				KEY_3: rpg.select_tool("lantern",self)
				KEY_4: rpg.select_tool("thread",self)
				KEY_F: rpg.use_active_tool(self)
			get_viewport().set_input_as_handled()
		elif ev.keycode==KEY_E and page=="canon":act("canon_next");get_viewport().set_input_as_handled()
		elif ev.keycode==KEY_E and page=="shutter":act("lift");get_viewport().set_input_as_handled()
		elif ev.keycode==KEY_E and not ui.modal and not latch_return:
			if nearest_to_player()=="": set_meta("ibuf",0.18)
			interact();get_viewport().set_input_as_handled()
		elif ev.keycode==KEY_ESCAPE and inv.stage!="done":
			back_from_sheet();get_viewport().set_input_as_handled()
	if (ev is InputEventJoypadButton and ev.pressed) or (ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]):
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index==JOY_BUTTON_LEFT_STICK and canon==null and not ui.modal and hidden_in=="" and inv.stage not in ["","entry"] and page not in ["cover","online","p00","done"] and p!=null and Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) > 0.65:
			p.start_quick_turn()
			get_viewport().set_input_as_handled()
			return
		if input_cfg!=null:
			var tok:String=input_cfg.token_from_event(ev)
			var aid:String=input_cfg.action_for_token(tok)
			if tok!="":
				combat_pad=true
				if handle_pad_action(aid,ev):
					get_viewport().set_input_as_handled()
					return
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_RIGHT_STICK] and canon==null and not ui.modal and not latch_return and inv.stage not in ["","entry","fight"] and page not in ["cover","online","p00","done"]:
			cycle_weapon(1)
			get_viewport().set_input_as_handled()
			return
	if page=="shutter" and ((ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch):
		if ev.pressed and grip_hit(ev.position):
			act("lift");get_viewport().set_input_as_handled()
			return
	if ev is InputEventMouseButton and ev.pressed and not ui.modal and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not DisplayServer.is_touchscreen_available() and not (touch_controls!=null and touch_controls.is_play_hud_active()):
		p.ignore_look_until=Time.get_ticks_msec()+330
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

# No encounter camera, auto-turn or teleport. Retries restart the pull at the same feet.
func side_quest_count()->int:
	var n:int=0
	for f in ["sq_kites_done","sq_pots_done","sq_antenna_done","sq_battery_done","sluice_fixed"]:
		if has_meta(f): n+=1
	if int(get_meta("offerings_placed",0))>=3: n+=1
	return n

func spawn_dock_crowd():
	if has_meta("crowd_spawned"):return
	set_meta("crowd_spawned",true)
	var n:int=side_quest_count()
	if n<2 or not world:return
	var outsk=world.find_child("Outskirts",true,false)
	if outsk==null or not outsk.has_method("_make_villager"):return
	var dock_pos:Vector3=(marks["dock"] as Node3D).global_position if marks.has("dock") else Vector3(-2.2,0.08,-13.6)
	var outfits:Array=[{"shirt":"#7a5b74","wrap":"#41435c"},{"shirt":"#5c6e52","wrap":"#4d3f33"},{"shirt":"#8a6d4f","wrap":"#37424e"},{"shirt":"#6b5151","wrap":"#555f43"},{"shirt":"#4e6470","wrap":"#5e4632"},{"shirt":"#a08c5a","wrap":"#3f4a3a"}]
	for i in range(min(n+1,6)):
		var v=outsk._make_villager(outfits[i%outfits.size()],i,true)
		v.position=dock_pos+Vector3(-1.6+0.62*i,0,0.9+0.28*(i%2))
		v.rotation.y=-0.3+0.12*i
		v.set_meta("pause_left",9999.0)
		world.add_child(v)
	ui.say(t("ชาวบ้านที่เราช่วยไว้มาส่งที่ท่าน้ำ ลุงฤทธิ์โหยหาพวกเรา","The villagers you helped come to see you off at the pier."))

const SAVE_PATH:="user://monsoon_save.json"
static func slot_path(n:int)->String:
	return "user://monsoon_save.json" if n==1 else "user://monsoon_save_slot%d.json"%n
var _last_saved_stage:=""
var save_slot:=1

func save_game():
	if page in ["cover","online"] or inv.stage in ["","entry"]:return
	if boat_riding or moto_riding:return
	var data:Dictionary={
		"version":2,
		"stage":inv.stage,"facts":inv.facts,"trust":inv.trust,"choice":inv.choice,
		"rope_choice":inv.rope_choice,
		"pulse_index":inv.pulse_index,"items":ui.inv_items.keys(),
		"offerings":int(get_meta("offerings_placed",0)),
		"hp":hp,
		"rpg":rpg.serialize() if rpg!=null else {},
		"flags":[],
	}
	# progression flags persist as written: canon beats never replay after a restore,
	# and chamber/sluice state comes back with the rest of the objective
	var flags:Array=[]
	for mk in get_meta_list():
		var key:=str(mk)
		if key.begins_with("canon_") or key.begins_with("sq_") or key in ["sluice_fixed","ending_id"]:
			flags.append(key)
	data["flags"]=flags
	# commit through a temporary file so the previous save survives a failed write:
	# the original stays byte-for-byte intact until the replacement is validated
	var final_path:=slot_path(save_slot)
	var tmp_path:=final_path+".tmp"
	var file:=FileAccess.open(tmp_path,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		var check_file:=FileAccess.open(tmp_path,FileAccess.READ)
		var valid:=false
		if check_file:
			var back:Variant=JSON.parse_string(check_file.get_as_text())
			check_file.close()
			valid=typeof(back)==TYPE_DICTIONARY and back.get("stage","")==inv.stage
		if valid:
			DirAccess.rename_absolute(tmp_path,final_path)
			if rpg_ui!=null and rpg_ui.has_method("notify_saved"): rpg_ui.notify_saved()
		else:
			DirAccess.remove_absolute(tmp_path)
			push_warning("save write validation failed; previous save preserved")

func has_save()->bool:
	return FileAccess.file_exists(slot_path(save_slot))

func has_save_slot(n:int)->bool:
	return FileAccess.file_exists(slot_path(n))

func restore_save()->bool:
	if not has_save():return false
	var file:=FileAccess.open(slot_path(save_slot),FileAccess.READ)
	if file==null:return false
	var data:Variant=JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data)!=TYPE_DICTIONARY or not data.has("stage"):return false
	if int(data.get("version",1))>2:return false
	# start the world fresh through the opening shell, then skip straight to the checkpoint
	opening=Opening.new();add_child(opening);opening.setup(self)
	opening.finish();opening=null
	await get_tree().process_frame
	await get_tree().process_frame
	reopen_world()
	inv.stage=str(data["stage"])
	inv.facts=data.get("facts",{})
	inv.trust=int(data.get("trust",0))
	inv.choice=str(data.get("choice",""))
	inv.rope_choice=str(data.get("rope_choice",""))
	inv.pulse_index=int(data.get("pulse_index",0))
	if rpg!=null:
		var rpg_data=data.get("rpg",{})
		if typeof(rpg_data)==TYPE_DICTIONARY:
			rpg.deserialize(rpg_data)
		rpg.apply_stat_bonuses(self)
	hp=clampf(float(data.get("hp",100.0)),0.0,hp_max)
	for f in data.get("flags",[]):
		set_meta(str(f),true)
	# a fight checkpoint never resumes mid-swing: the boatman waits at a readable
	# approach so the player re-enters the exchange on purpose
	if inv.stage in ["fight","rope","rally"]:
		boatman.begin()
	set_meta("offerings_placed",int(data.get("offerings",0)))
	if inv.stage=="ch2a3" and inv.facts.has("surge_clock"):
		surge_clock=float(inv.facts.get("surge_clock",0.0))
		for msec in [120,270,360]:
			if surge_clock>=float(msec) and not surge_bark_marks.has(msec): surge_bark_marks.append(msec)
	# rebuild inventory, hide already-taken world props
	for id in data.get("items",[]):
		var label:String=item_name(str(id)) if item_name(str(id))!="" else str(id)
		ui.add_inventory(str(id),label)
	if p!=null: p.carrying_heavy=carrying_bundle()!="" or carrying_coffin()!=""
	# hide props for items that are carried or already delivered
	for id in ["item_gear","item_oil","item_flowers","item_incense","item_candle","item_kite","item_trap","item_tape_small","item_battery","item_pipe"]:
		var carried:bool=ui.inv_items.has(id)
		var delivered:bool=(id=="item_kite" and has_meta("sq_kites_done")) or (id=="item_trap" and has_meta("sq_pots_done")) or (id=="item_tape_small" and has_meta("sq_antenna_done")) or (id=="item_battery" and has_meta("sq_battery_done")) or (id in ["item_flowers","item_incense","item_candle"] and int(get_meta("offerings_placed",0))>=3)
		if (carried or delivered) and marks.has(id):
			(marks[id] as Node3D).visible=false
			marks.erase(id)
	# combined greased gear state
	if ui.inv_items.has("item_gear") and ui.inv_items.has("item_oil") and not ui.inv_items.has("greased_gear"):
		ui.add_inventory("greased_gear",t("เฟืองหยอดน้ำมันแล้ว","Greased gear"))
	# park the player at the stage-appropriate spot
	var spawns:Dictionary={
		"meet":Vector3(0,0.1,8.5),"investigate":Vector3(0,0.1,6.0),"compare":Vector3(0,0.1,4.0),
		"decide":Vector3(0,0.1,4.0),"listen":Vector3(-4.0,0.1,-12.0),"rally":Vector3(-3.0,0.1,-12.5),
		"fight":Vector3(-3.0,0.1,-12.5),"rope":Vector3(-3.0,0.1,-12.5),
		"act3":Vector3(-7.0,0.1,-2.0),"chamber":Vector3(-7.0,0.1,-2.0),
		# chapter 2-4 resume at the party's rest corner — safe ground in either
		# village, and every ch2+ trigger chain re-derives from meta flags, so the
		# exact body position never gates progress
		"ch2a1":Vector3(0,0.1,6.0),"ch2a2":Vector3(0,0.1,6.0),"ch2a3":Vector3(0,0.1,6.0),
		"ch3":Vector3(0,0.1,6.0),"ch4":Vector3(0,0.1,6.0),
	}
	if spawns.has(inv.stage):
		p.global_position=spawns[inv.stage]
		p.face(Vector3(0,0,-13.5))
	# fan the party out around the player — restoring must never overlap bodies
	var fan:Array=[Vector3(-1.4,0,1.7),Vector3(1.4,0,1.8),Vector3(0.1,0,2.6)]
	var fi:=0
	for member in ["party_khim","party_aom","party_ek"]:
		if actors.has(member) and is_instance_valid(actors[member]) and actors[member].is_inside_tree():
			actors[member].global_position=p.global_position+(fan[fi] as Vector3)
		fi+=1
	ui.say(t("กลับมาที่บ้านคลองตาลแล้ว ความคืบหน้าถูกบันทึกไว้","Back at Ban Khlong Tan — your progress was restored."))
	return true

func open_fight():
	if rpg!=null: rpg.discover_bestiary("g09",self)
	reopen_world();boatman_view.show()
	boatman_view.present(boatman.phase,boatman.progress())
	ui.say(t("ขิม: มันมองสมุดอยู่! ต้น บอกให้เราตีระฆังตอนเชือกตกนะ","Khim: It wants the ledger! Ton, call for the bell when the rope drops."))
	ui.caption_age=boatman.DURATIONS["approach"]
	combat_hud()

func field_prompt():
	if inv.stage=="fight" and not ui.modal:
		if boatman.phase=="recovery":combat_action("bell")
		elif boatman.phase in ["warning","sweep"]:combat_action("guard")
	else:interact()

func can_reach_post()->bool:
	var local:=boatman_view.to_local(p.global_position)
	if not p.is_on_floor() or not boatman.near_bell(local):return false
	# The bell call must reach across the actual pier, on foot; not from another floor or through a wall.
	var post:Vector3=boatman_view.to_global(boatman.POST+Vector3(-.32,1.50,.02))
	var query:=PhysicsRayQueryParameters3D.create(p.cam.global_position,post,1,[p.get_rid()])
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func melee_cooldown()->float:
	var cd:=0.72
	if equipped_weapon=="knife" or (ui.inv_items.has("item_knife") and not ui.inv_items.has("item_pipe")): cd=0.72*0.72
	elif not ui.inv_items.has("item_pipe"): cd=0.55
	if inv.trust>=3: cd*=0.78
	if rpg!=null: cd*=rpg.melee_cd_mult()
	return cd

func boat_travel(dest:String):
	if boat_riding or moto_riding:return
	var spots:={"north":Vector3(1.2,0.02,-9.8),"south":Vector3(-2.6,0.0,-13.2),"west":Vector3(-8.8,0.0,-3.2),"temple":Vector3(5.9,0.0,40.4),"talang":Vector3(3.4,0.18,76.0)}
	if not spots.has(dest):return
	if canon_scene_exists("SYS-BOAT-BOARD"): play_scene_barks("SYS-BOAT-BOARD")
	start_boat_ride(spots[dest])

func spawn_naming_lanterns():
	# the naming night: villagers' lanterns on the canal in front of the temple.
	# canon C4A3-03 says nobody collects them — they persist after the ceremony
	if world==null or world.find_child("naming_lanterns",false,false)!=null: return
	var grp:=Node3D.new()
	grp.name="naming_lanterns"
	var lm:=StandardMaterial3D.new()
	lm.albedo_color=Color(0.9,0.62,0.28)
	lm.emission_enabled=true
	lm.emission=Color(1.0,0.62,0.25)
	lm.emission_energy_multiplier=2.2
	var rm:=StandardMaterial3D.new()
	rm.albedo_color=Color(0.32,0.2,0.12)
	var rng:=RandomNumberGenerator.new()
	rng.seed=2547
	for i in range(14):
		var ln:=Node3D.new()
		var base:=MeshInstance3D.new()
		var bm:=BoxMesh.new();bm.size=Vector3(0.22,0.05,0.22)
		base.mesh=bm;base.material_override=rm
		ln.add_child(base)
		var glow:=MeshInstance3D.new()
		var gm:=BoxMesh.new();gm.size=Vector3(0.13,0.18,0.13)
		glow.mesh=gm;glow.material_override=lm
		glow.position=Vector3(0,0.13,0)
		ln.add_child(glow)
		var z:=42.0+rng.randf()*10.0
		ln.position=Vector3(sin(z*0.31)*0.55+sin(z*0.83+1.7)*0.3+rng.randf_range(-0.7,0.7),-0.33,z)
		ln.set_meta("drift",rng.randf_range(0.05,0.12))
		ln.set_meta("phase",rng.randf()*PI*2)
		grp.add_child(ln)
	world.add_child(grp)

func tick_naming_lanterns(dt:float):
	var grp:=world.find_child("naming_lanterns",false,false) if world!=null else null
	if grp==null:return
	for ln in grp.get_children():
		var ph:float=float(ln.get_meta("phase",0.0))+dt
		ln.set_meta("phase",ph)
		ln.position.y=-0.33+sin(ph*1.7)*0.02
		ln.rotation.y+=dt*0.1
		# slow downstream drift, wrapping inside the temple stretch
		ln.position.z-=dt*float(ln.get_meta("drift",0.08))
		if ln.position.z<40.5: ln.position.z=52.5

func setup_motorbike():
	# the party's shared bike, parked on the village lane by the market steps.
	# procedural cub — canon says 1-2 riders per bike; bots pile on in fiction,
	# the ride carries the whole party like the boat does.
	if moto_node and is_instance_valid(moto_node): return
	moto_node=Node3D.new()
	moto_node.name="motorbike"
	var frame_m:=StandardMaterial3D.new()
	frame_m.albedo_color=Color(0.32,0.10,0.08);frame_m.roughness=0.6;frame_m.metallic=0.3
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color(0.08,0.08,0.09);dark.roughness=0.9
	var chrome:=StandardMaterial3D.new()
	chrome.albedo_color=Color(0.5,0.52,0.55);chrome.metallic=0.8;chrome.roughness=0.35
	var body:=MeshInstance3D.new()
	var bm:=BoxMesh.new();bm.size=Vector3(0.28,0.3,1.15)
	body.mesh=bm;body.material_override=frame_m
	body.position=Vector3(0,0.62,0)
	moto_node.add_child(body)
	for wz in [-0.62,0.62]:
		var wheel:=MeshInstance3D.new()
		var wm:=CylinderMesh.new();wm.top_radius=0.26;wm.bottom_radius=0.26;wm.height=0.09;wm.radial_segments=14
		wheel.mesh=wm;wheel.material_override=dark
		wheel.rotation.z=PI/2
		wheel.position=Vector3(0,0.26,wz)
		moto_node.add_child(wheel)
	var bar:=MeshInstance3D.new()
	var cm:=CylinderMesh.new();cm.top_radius=0.02;cm.bottom_radius=0.02;cm.height=0.5
	bar.mesh=cm;bar.material_override=chrome
	bar.rotation.z=PI/2
	bar.position=Vector3(0,1.0,-0.55)
	moto_node.add_child(bar)
	var seat:=MeshInstance3D.new()
	var sm:=BoxMesh.new();sm.size=Vector3(0.24,0.08,0.6)
	seat.mesh=sm;seat.material_override=dark
	seat.position=Vector3(0,0.85,0.15)
	moto_node.add_child(seat)
	world.add_child(moto_node)
	moto_node.global_position=Vector3(1.6,-0.06,13.2)
	moto_node.rotation.y=0.4
	var mk:=Node3D.new();mk.name="motorbike";mk.position=moto_node.global_position
	add_child(mk);marks["motorbike"]=mk

func start_moto_ride(target:Vector3):
	# the road wanders — waypoints follow the same organic centerline the lane
	# geometry was laid on in khlong_tan (wx sine pair), so the ride tracks the
	# visible road instead of cutting the banks
	moto_riding=true
	moto_exit_lock=p.locked
	p.locked=true
	var start:Vector3=p.global_position
	var pts:Array=[start]
	var z0:=start.z
	var z1:=target.z
	var step:=2.0 if z1>z0 else -2.0
	var z:=z0
	while absf(z1-z)>2.2:
		z+=step
		var wx:=sin(z*0.31)*0.55+sin(z*0.83+1.7)*0.3
		pts.append(Vector3(wx,-0.06,z))
	pts.append(target)
	moto_path=PackedVector3Array(pts)
	moto_arrive=target
	var total:=0.0
	for i in range(1,moto_path.size()):
		total+=moto_path[i].distance_to(moto_path[i-1])
	moto_dur=maxf(3.0,total/6.5)
	moto_t=0.0
	if ResourceLoader.exists("res://assets/audio/boat_engine.ogg"):
		var ap:=AudioStreamPlayer3D.new()
		ap.bus=AudioMix.bus_name("SFX")
		ap.stream=load("res://assets/audio/boat_engine.ogg")
		if ap.stream is AudioStreamOggVorbis: ap.stream.loop=true
		ap.volume_db=-14.0
		ap.pitch_scale=1.5
		ap.name="ride_audio"
		ap.unit_size=3.0
		world.add_child(ap)
		ap.global_position=p.global_position
		ap.play()
	ui.say(t("เครื่องยนต์ติดลั่น รถแล่นไปตามคันเลนโคลน ล้อสะท้านเป็นจังหวะ","The engine catches. The bike rattles down the mud lane in rhythm."))

func tick_moto_ride(dt):
	if not moto_riding:return
	moto_t+=dt/moto_dur
	var ratio:=clampf(moto_t,0,1)
	var eased:=ratio*ratio*(3.0-2.0*ratio)
	var pos:=ride_sample(moto_path,eased)
	pos.y=maxf(pos.y,-0.10)+absf(sin(moto_t*22.0))*0.02
	var ahead:=ride_sample(moto_path,minf(1.0,eased+0.02))
	p.global_position=pos
	if is_instance_valid(moto_node) and moto_node:
		moto_node.global_position=Vector3(pos.x,pos.y-0.35,pos.z)
		var dir:=ahead-pos
		if dir.length_squared()>0.0001:
			moto_node.rotation.y=atan2(dir.x,dir.z)
			p.rotation.y=moto_node.rotation.y
	if ratio>=1.0:
		p.global_position=moto_arrive
		moto_riding=false
		for nd in world.find_children("ride_audio","AudioStreamPlayer3D",true,false):
			nd.queue_free()
		p.locked=moto_exit_lock
		ui.say(t("ดับเครื่อง รถจอดนิ่ง สะโพกชาเล็กน้อย","Engine off. The bike ticks as it cools. Your hips are numb."))
		# the bike stays where you left it — the interact marker follows
		if marks.has("motorbike") and is_instance_valid(moto_node):
			(marks["motorbike"] as Node3D).global_position=moto_node.global_position

func moto_travel(dest:String):
	if moto_riding or boat_riding:return
	var spots:={"market":Vector3(0.8,-0.06,8.0),"shrine":Vector3(0.3,-0.42,36.5),"school":Vector3(11.0,-0.42,48.0),"north_end":Vector3(0.5,-0.06,14.0)}
	if not spots.has(dest):return
	start_moto_ride(spots[dest])

func start_boat_ride(target:Vector3):
	# canon: the canal is the village artery — the ride is the atmosphere, not a teleport.
	# path runs the khlong centerline (x~0) between banks, boat hull carries the seated party.
	boat_riding=true
	ride_glimpse_done=false
	ride_exit_lock=p.locked
	p.locked=true
	p.boat_free_look=true
	var start:Vector3=p.global_position
	# waypoints: slide to canal center, run the channel, then ease to the dock
	var enter:=Vector3(0.0,-0.30,start.z)
	var exit:=Vector3(0.0,-0.30,target.z)
	ride_path=PackedVector3Array([start,enter,exit,target])
	# drop degenerate legs when already centered or aligned
	if absf(start.x)<0.6: ride_path.remove_at(1)
	ride_arrive=target
	var total:=0.0
	for i in range(1,ride_path.size()):
		total+=ride_path[i].distance_to(ride_path[i-1])
	ride_dur=maxf(4.0,total/3.2)
	# face down-canal at launch — most of the ride should read forward, the
	# player keeps free look from there
	if ride_path.size()>=2:
		# fixed path indices don't survive waypoint removal — when boarding near
		# canal center the sideways slide leg is dropped and the indices shift.
		# the canal run is always the leg with the largest z-travel; the two
		# sideways legs (slide-to-center, dock approach) are mostly x.
		var launch_dir:=Vector3(0,0,1)
		var best_dz:=-1.0
		for i in range(1,ride_path.size()):
			var leg:Vector3=ride_path[i]-ride_path[i-1]
			if absf(leg.z)>best_dz:
				best_dz=absf(leg.z)
				launch_dir=leg
		if launch_dir.length_squared()>0.001:
			p.yaw=atan2(-launch_dir.x,-launch_dir.z)
			p.rotation.y=p.yaw
	ride_t=0.0
	# visible hull under the party
	if ride_boat and is_instance_valid(ride_boat): ride_boat.queue_free()
	ride_boat=null
	if ResourceLoader.exists("res://assets/models/props/boat_hull.glb"):
		ride_boat=(load("res://assets/models/props/boat_hull.glb") as PackedScene).instantiate()
		world.add_child(ride_boat)
		ride_boat.global_position=Vector3(start.x,-0.42,start.z)
		PbdStyle.apply_tree(ride_boat,0.012,true)
	# ride audio: hull engine chug + canal water against the bow, looped positional on the boat
	for aid in ["res://assets/audio/boat_engine.ogg","res://assets/audio/canal_water.ogg"]:
		if ResourceLoader.exists(aid):
			var ap:=AudioStreamPlayer3D.new()
			ap.bus=AudioMix.bus_name("SFX")
			ap.stream=load(aid)
			if ap.stream is AudioStreamOggVorbis: ap.stream.loop=true
			ap.volume_db=-9.0 if "engine" in aid else -12.0
			ap.name="ride_audio"
			ap.unit_size=4.0
			if ride_boat: ride_boat.add_child(ap)
			else: world.add_child(ap); ap.global_position=p.global_position
			ap.play()
	ui.say(t("เรือแล่นไปตามคลอง น้ำตีใต้ท้องเรือดังก้อง — หันมองรอบข้างได้","The boat slides along the canal — look around freely; flare or dazzle any shadows!"))

func ride_sample(path:PackedVector3Array,ratio:float)->Vector3:
	if path.size()<2: return path[0] if path.size()>0 else Vector3.ZERO
	var lens:Array[float]=[]
	var total:=0.0
	for i in range(1,path.size()):
		var l:float=path[i].distance_to(path[i-1])
		lens.append(l);total+=l
	if total<=0.0: return path[path.size()-1]
	var want:=ratio*total
	var acc:=0.0
	for i in lens.size():
		if acc+lens[i]>=want and lens[i]>0.0:
			var f:=(want-acc)/lens[i]
			return path[i].lerp(path[i+1],f)
		acc+=lens[i]
	return path[path.size()-1]

var ride_glimpse_done:=false
func tick_boat_ride(dt:float):
	if not boat_riding:return
	ride_t+=dt
	# bank glimpse & interactive river stalker: fire flare or flashlight dazzle to repel!
	if not ride_glimpse_done and ride_t/ride_dur>0.4 and ride_t/ride_dur<0.75:
		var ahead_g:=ride_sample(ride_path,minf(1.0,ride_t/ride_dur+0.1))
		var gpos:=Vector3(ahead_g.x+2.8,-0.1,ahead_g.z+1.5)
		ride_glimpse_done=true
		if haunt_director!=null:
			haunt_director.spawn_ride_stalker(gpos)
		if inv.stage in ["compare","decide","rally"] and actors.has("ghost"):
			var gg:Node3D=actors["ghost"]
			if is_instance_valid(gg) and not gg.visible:
				gg.global_position=gpos
				gg.visible=true
		if horror: horror.dread=minf(1.0,horror.dread+0.12)
	# end of glimpse: hide again once the boat is past
	if ride_glimpse_done and actors.has("ghost"):
		var gg2:Node3D=actors["ghost"]
		if is_instance_valid(gg2) and gg2.visible and ride_t/ride_dur>0.85:
			gg2.visible=false
	var ratio:=minf(1.0,ride_t/ride_dur)
	# smooth acceleration and deceleration
	var eased:=ratio*ratio*(3.0-2.0*ratio)
	var pos:=ride_sample(ride_path,eased)
	# seat height: low on the water, gunwale at the waist
	pos.y=maxf(pos.y,-0.30)+0.18
	var ahead:=ride_sample(ride_path,minf(1.0,eased+0.02))
	p.global_position=pos
	if is_instance_valid(ride_boat) and ride_boat:
		ride_boat.global_position=Vector3(pos.x,-0.42,pos.z)
		var dir:=ahead-pos
		if dir.length_squared()>0.0001:
			ride_boat.rotation.y=atan2(dir.x,dir.z)
	if ratio>=1.0:
		p.global_position=ride_arrive
		boat_riding=false
		p.boat_free_look=false
		if haunt_director!=null:
			haunt_director.clear_ride_stalker()
		for nd in world.find_children("ride_audio","AudioStreamPlayer3D",true,false):
			nd.queue_free()
		if ride_boat and is_instance_valid(ride_boat):
			ride_boat.queue_free()
			ride_boat=null
		p.locked=ride_exit_lock
		ui.say(t("เรือจอดสนิท คนขับยันเสาไว้ให้ขึ้นฝั่ง","The boat settles. The boatman holds the post steady for you."))
		# chapter 2: first landing at Ta Lang plays the mid-ride memory then the
		# arrival scene as one chain — the canal beat and the pier welcome belong
		# back to back, and the ride lock has already released cleanly
		if inv.stage=="ch2a1" and ride_arrive.distance_to(Vector3(3.4,0.18,76.0))<1.0 and not has_meta("canon_C2A1_06"):
			set_meta("canon_C2A1_06",true)
			var arr:Array=[]
			for cid in ["C2A1-05","C2A1-06"]:
				if canon_scene_exists(cid): arr.append(cid)
			if not arr.is_empty(): start_canon(arr,"plain")

func combat_input_key(keycode:int)->bool:
	if ui.modal: return false
	# never steal the boatman brace/bell keys during the fight encounter
	if inv.stage=="fight": return false
	match keycode:
		KEY_H:
			try_heal(); return true
		KEY_G:
			try_place_ward(); return true
		KEY_5:
			party_order("follow"); return true
		KEY_6:
			party_order("hold"); return true
		KEY_7:
			party_order("defend"); return true
		KEY_8:
			party_order("attack"); return true
	return false

var equipped_weapon := ""
var vm_equip_t := 0.0
var vm_recoil_t := 0.0
var torch_dazzle_t := 0.0
var torch_dazzle_cd := 0.0
var melee_charging := false
var melee_charge_t := 0.0
var _melee_charge_pulsed := false
var combo_idx := 0
var combo_reset_t := 0.0
var heavy_swing_active := false
var _swing_dur := 0.30
var _active_flares: Array = []
var _knockback_targets: Array = []
var _hit_sparks: GPUParticles3D = null
var _ghost_hit_arc_cd := 0.0

func owned_weapons() -> Array[String]:
	var out: Array[String] = []
	if ui == null:
		return out
	if ui.inv_items.has("item_pipe"): out.append("club")
	if ui.inv_items.has("item_knife"): out.append("knife")
	if ui.inv_items.has("item_flaregun"): out.append("flaregun")
	if not opening and page == "": out.append("pbd_flashlight")
	return out

func cycle_weapon(step: int) -> String:
	var list := owned_weapons()
	if list.is_empty():
		return ""
	var cur := equipped_weapon if equipped_weapon in list else (vm_kind if vm_kind in list else list[0])
	var idx := list.find(cur)
	var next_w: String = list[posmod(idx + step, list.size())]
	if next_w != equipped_weapon or vm_kind != next_w:
		equipped_weapon = next_w
		vm_equip_t = 0.24
		melee_charging = false
		melee_charge_t = 0.0
		ensure_viewmodel()
		if ambience and ambience.has_method("play_sfx"): ambience.play_sfx("res://assets/audio/weapon_draw.ogg", -9.5, 0.06, 0.05)
		if rpg_ui != null: rpg_ui.refresh_hud()
	return equipped_weapon

func try_flashlight_dazzle() -> bool:
	if torch_dazzle_cd > 0.0 or stamina < 10.0 or p == null or not is_instance_valid(p):
		return false
	stamina = maxf(0.0, stamina - 10.0)
	torch_dazzle_t = 0.65
	torch_dazzle_cd = 2.6
	if input_cfg != null: input_cfg.rumble(0.22, 0.30, 0.10)
	if ambience and ambience.has_method("play_sfx") and ResourceLoader.exists("res://assets/audio/torch_dazzle.ogg"):
		ambience.play_sfx("res://assets/audio/torch_dazzle.ogg", -8.5, 0.05, 0.12)
	elif melee_player and ResourceLoader.exists("res://assets/audio/swing_whoosh.ogg"):
		melee_player.stream = load("res://assets/audio/swing_whoosh.ogg")
		melee_player.volume_db = -10.0
		melee_player.pitch_scale = 1.45
		melee_player.play()
	var fwd: Vector3 = Vector3(sin(p.yaw), 0.0, cos(p.yaw)) * -1.0
	var cands: Array = []
	if actors.has("ghost") and is_instance_valid(actors.ghost): cands.append(actors.ghost)
	for gk in ghost_extras:
		if is_instance_valid(ghost_extras[gk]): cands.append(ghost_extras[gk])
	if haunt_director != null:
		for hn in haunt_director.active_ghost_nodes():
			if is_instance_valid(hn) and hn not in cands: cands.append(hn)
	var stunned := false
	if haunt_director != null:
		haunt_director.expose_near(p.global_position, 8.5, "lantern", self)
		if boat_riding: haunt_director.repel_ride_stalker(self)
	if party_ai != null and party_ai.has_method("clear_panic"):
		party_ai.clear_panic()
	for cand in cands:
		if not (cand is Node3D) or not cand.is_inside_tree() or not cand.visible: continue
		var to_c: Vector3 = (cand as Node3D).global_position - p.global_position
		to_c.y = 0.0
		var d: float = to_c.length()
		if d > 0.1 and d < 8.5 and fwd.dot(to_c.normalized()) > 0.62:
			stunned = true
			(cand as Node3D).set_meta("knock_vel", to_c.normalized() * 14.0)
			(cand as Node3D).set_meta("knock_t", 0.26)
			if cand not in _knockback_targets: _knockback_targets.append(cand)
			(cand as Node3D).set_meta("flash_t", 0.55)
			if cand == actors.get("ghost") and rush_state in [1, 2]:
				rush_state = 0
				rush_clock = randf_range(22.0, 36.0)
				rush_telegraphed = false
			if horror: horror.dread = maxf(0.0, horror.dread - 0.12)
			if rpg_ui != null: rpg_ui.flash_hit_confirm(false)
			_spawn_hit_sparks((cand as Node3D).global_position + Vector3(0, 1.2, 0), false)
	if stunned:
		ui.say(t("แสงไฟฉายพุ่งวาบ เงานั้นชะงักถอย!", "The flashlight flares bright — the figure recoils!"))
	return true

func _spawn_hit_sparks(pos: Vector3, heavy: bool) -> void:
	if world == null or not is_instance_valid(world): return
	if _hit_sparks == null or not is_instance_valid(_hit_sparks):
		_hit_sparks = GPUParticles3D.new()
		_hit_sparks.name = "HitSparks"
		_hit_sparks.one_shot = true
		_hit_sparks.explosiveness = 0.92
		_hit_sparks.amount = 18
		_hit_sparks.lifetime = 0.34
		_hit_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.5, 0)
		pm.spread = 160.0
		pm.initial_velocity_min = 2.6
		pm.initial_velocity_max = 6.2
		pm.gravity = Vector3(0, -10.5, 0)
		pm.scale_min = 0.6
		pm.scale_max = 1.4
		pm.color = Color("#ffcf56")
		_hit_sparks.process_material = pm
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.045, 0.045, 0.11)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("#ffe066")
		mesh.material = mat
		_hit_sparks.draw_pass_1 = mesh
		world.add_child(_hit_sparks)
	var pm_cur := _hit_sparks.process_material as ParticleProcessMaterial
	if pm_cur != null:
		pm_cur.color = Color("#ff6b35") if heavy else Color("#ffdf66")
		pm_cur.initial_velocity_max = 8.4 if heavy else 5.8
	_hit_sparks.global_position = pos
	_hit_sparks.emitting = false
	_hit_sparks.restart()
	_hit_sparks.emitting = true

func _tick_ghost_knockback(dt: float) -> void:
	var i := _knockback_targets.size() - 1
	while i >= 0:
		var node = _knockback_targets[i]
		if node == null or not is_instance_valid(node) or not (node is Node3D) or not (node as Node3D).is_inside_tree():
			_knockback_targets.remove_at(i)
			i -= 1
			continue
		var n3 := node as Node3D
		var kt: float = float(n3.get_meta("knock_t", 0.0))
		if kt <= 0.0:
			n3.remove_meta("knock_vel")
			n3.remove_meta("knock_t")
			_knockback_targets.remove_at(i)
			i -= 1
			continue
		var vel: Vector3 = n3.get_meta("knock_vel", Vector3.ZERO) as Vector3
		n3.global_position += vel * dt
		vel *= exp(-7.0 * dt)
		kt -= dt
		if kt <= 0.0:
			n3.remove_meta("knock_vel")
			n3.remove_meta("knock_t")
			_knockback_targets.remove_at(i)
		else:
			n3.set_meta("knock_vel", vel)
			n3.set_meta("knock_t", kt)
		i -= 1

func _tick_active_flares(dt: float) -> void:
	var i := _active_flares.size() - 1
	while i >= 0:
		var f: Dictionary = _active_flares[i]
		var fnode: Node3D = f.get("node") as Node3D
		var flight: OmniLight3D = f.get("light") as OmniLight3D
		if fnode == null or not is_instance_valid(fnode):
			_active_flares.remove_at(i)
			i -= 1
			continue
		var bt: float = float(f["burn_t"]) - dt
		f["burn_t"] = bt
		var pos: Vector3 = f["pos"] as Vector3
		var vel: Vector3 = f["vel"] as Vector3
		var stuck: bool = bool(f["stuck"])
		if not stuck:
			vel.y -= 12.0 * dt
			var next_pos: Vector3 = pos + vel * dt
			var hit_floor := false
			if world != null and world.is_inside_tree() and world.get_world_3d() != null:
				var sp := world.get_world_3d().direct_space_state
				if sp != null:
					var q := PhysicsRayQueryParameters3D.create(pos, next_pos)
					if p != null and is_instance_valid(p): q.exclude = [p.get_rid()]
					var res := sp.intersect_ray(q)
					if not res.is_empty():
						next_pos = (res["position"] as Vector3) + (res["normal"] as Vector3) * 0.08
						if int(f["bounces"]) < 1 and vel.length() > 2.5:
							f["bounces"] = int(f["bounces"]) + 1
							vel = vel.bounce(res["normal"] as Vector3) * 0.36
						else:
							stuck = true
							vel = Vector3.ZERO
						hit_floor = true
			if not hit_floor and next_pos.y <= 0.14:
				next_pos.y = 0.14
				stuck = true
				vel = Vector3.ZERO
			pos = next_pos
			f["pos"] = pos
			f["vel"] = vel
			f["stuck"] = stuck
			fnode.global_position = pos
		if is_instance_valid(flight):
			var fade := clampf(bt / 2.0, 0.0, 1.0)
			var flick := 0.85 + 0.15 * sin(elapsed * 37.0 + float(i) * 2.1)
			flight.light_energy = 6.5 * fade * flick
		# Active burning flare repels ghosts within 6.5m and sears stability
		var f_targets: Array = []
		if actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.is_inside_tree() and actors.ghost.visible:
			f_targets.append(actors.ghost)
		if haunt_director != null:
			for hn_f in haunt_director.active_ghost_nodes():
				if is_instance_valid(hn_f) and hn_f not in f_targets: f_targets.append(hn_f)
		for ftg in f_targets:
			var away: Vector3 = (ftg as Node3D).global_position - pos
			away.y = 0.0
			var dl := away.length()
			if dl > 0.05 and dl < 6.5:
				(ftg as Node3D).global_position += away.normalized() * 2.8 * dt
				if haunt_director != null and dl < 6.0:
					haunt_director.apply_stability_damage(ftg as Node3D, 8.0 * dt, self, "flare")
		if bt <= 0.0:
			fnode.queue_free()
			_active_flares.remove_at(i)
		i -= 1

func try_fire_flare():
	if not ui.inv_items.has("item_flaregun"):return
	var shell:=""
	for cid in ["item_flare_a","item_flare_b","item_flare_c"]:
		if ui.inv_items.has(cid): shell=cid;break
	if shell=="":
		ui.say(t("คลิกแห้งๆ — ลูกพลุหมดแล้ว","A dry click — no flare shells left."))
		if ambience and ambience.has_method("play_sfx"): ambience.play_sfx("res://assets/audio/dry_click.ogg", -4.0, 0.04, 0.08)
		return
	var upg_flare: bool = (rpg != null and rpg.unlocked_upgrades.has("upg_flare"))
	var spared := upg_flare and randf() < 0.30
	if not spared:
		ui.remove_inventory(shell)
	else:
		ui.say(t("ปลอกพลุอัปเกรดประหยัดกระสุนไว้ได้ 1 นัด!", "Upgraded breech spares your flare shell!"))
	vm_recoil_t = 0.25
	save_game()
	if ambience and ambience.has_method("play_sfx"): ambience.play_sfx("res://assets/audio/flare_bang.ogg", -3.0, 0.03, 0.10)
	if input_cfg!=null: input_cfg.rumble(0.75,0.65,0.22)
	if horror:
		horror.flash_rect.color=Color(1.0,0.75,0.6,0.85)
		horror.dread=maxf(0.0,horror.dread-0.35)
	if party_ai != null and party_ai.has_method("clear_panic"):
		party_ai.clear_panic()
	var fwd:Vector3=-p.global_transform.basis.z.normalized()
	var start_pos:Vector3=p.global_position+Vector3(0,1.45,0)+fwd*0.55
	var fnode:=Node3D.new()
	fnode.name="ActiveFlare"
	world.add_child(fnode)
	fnode.global_position=start_pos
	var flare_core:=MeshInstance3D.new()
	var sm:=SphereMesh.new()
	sm.radius=0.065;sm.height=0.13
	var cmat:=StandardMaterial3D.new()
	cmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color=Color(1.0,0.42,0.22)
	sm.material=cmat
	flare_core.mesh=sm
	flare_core.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fnode.add_child(flare_core)
	var flare_light:=OmniLight3D.new()
	flare_light.light_color=Color(1.0,0.28,0.15)
	flare_light.light_energy=6.5
	flare_light.omni_range=12.0
	flare_light.shadow_enabled=false
	fnode.add_child(flare_light)
	var embers:=GPUParticles3D.new()
	embers.amount=20;embers.lifetime=0.55
	embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var epm:=ParticleProcessMaterial.new()
	epm.direction=Vector3(0,1,0);epm.spread=75.0
	epm.initial_velocity_min=0.8;epm.initial_velocity_max=2.4
	epm.gravity=Vector3(0,-2.8,0)
	epm.color=Color(1.0,0.42,0.18)
	embers.process_material=epm
	var emesh:=BoxMesh.new();emesh.size=Vector3(0.035,0.035,0.035);emesh.material=cmat
	embers.draw_pass_1=emesh
	fnode.add_child(embers)
	if ResourceLoader.exists("res://assets/audio/flare_hiss.ogg"):
		var hiss:=AudioStreamPlayer3D.new()
		hiss.bus=AudioMix.bus_name("SFX")
		var hst:AudioStream=load("res://assets/audio/flare_hiss.ogg")
		if hst!=null and "loop" in hst: hst.set("loop",true)
		hiss.stream=hst
		hiss.unit_size=5.0
		fnode.add_child(hiss)
		hiss.play()
	_active_flares.append({
		"node":fnode,
		"light":flare_light,
		"pos":start_pos,
		"vel":fwd*13.5+Vector3.UP*3.8,
		"burn_t":9.1 if upg_flare else 6.5,
		"stuck":false,
		"bounces":0,
	})
	if haunt_director != null:
		haunt_director.expose_near(start_pos, 12.0, "flare", self)
		if boat_riding: haunt_director.repel_ride_stalker(self)
		for hn_fl in haunt_director.active_ghost_nodes():
			if is_instance_valid(hn_fl) and hn_fl.global_position.distance_to(p.global_position) < 12.0:
				var fto: Vector3 = hn_fl.global_position - p.global_position
				fto.y = 0.0
				hn_fl.set_meta("knock_vel", fto.normalized() * 28.0)
				hn_fl.set_meta("knock_t", 0.28)
				if hn_fl not in _knockback_targets: _knockback_targets.append(hn_fl)
				haunt_director.apply_stability_damage(hn_fl, 45.0, self, "flare")
	# Immediate recoil if the ghost is dangerously close at muzzle flash
	if actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.is_inside_tree() and actors.ghost.visible:
		var to:Vector3=actors.ghost.global_position-p.global_position
		to.y=0
		if to.length()<12.0:
			actors.ghost.set_meta("knock_vel",to.normalized()*34.0)
			actors.ghost.set_meta("knock_t",0.30)
			if actors.ghost not in _knockback_targets: _knockback_targets.append(actors.ghost)
			if haunt_director != null: haunt_director.apply_stability_damage(actors.ghost, 45.0, self, "flare")
			ui.say(t("แสงพลุแดงฉาน เงานั้นร้องโหยหวนแล้วถอยลับเข้าความมืด","The red glare floods the dark. The figure shrieks and recoils into the black."))
		else:
			ui.say(t("พลุลอยไฟแดงเหนือคลอง แสงสะท้อนน้ำเป็นทางยาว","The flare arcs red over the canal, its light smearing a long path on the water."))
	else:
		ui.say(t("พลุลอยไฟแดงเหนือคลอง แสงสะท้อนน้ำเป็นทางยาว","The flare arcs red over the canal, its light smearing a long path on the water."))

func try_melee_swing(heavy: bool = false):
	if swing_cd>0.0 or swing_anim>0.0:
		# input buffering: a press slightly ahead of the recovery still fires —
		# dropped inputs read as unresponsive, buffered ones read as intentional
		set_meta("melee_buffer",0.25)
		return
	var is_knife:bool=(equipped_weapon=="knife" and ui.inv_items.has("item_knife"))
	var cost := (14.0 if is_knife else 16.0) if heavy else (10.0 if is_knife else 11.0)
	if stamina < (cost + 1.0):
		ui.say(t("แขนคุณหนักอึ้ง ไม่มีแรงจะฟาด","Your arms are leaden — no strength to swing."))
		return
	stamina=maxf(0.0,stamina-cost)
	heavy_swing_active=heavy
	_swing_dur=0.36 if heavy else 0.30
	swing_cd=melee_cooldown()*(1.22 if heavy else 1.0)
	swing_anim=_swing_dur
	swing_hit_pending=true
	combo_idx=(combo_idx+1)%2
	combo_reset_t=1.0
	if input_cfg!=null: input_cfg.rumble(0.55 if heavy else 0.30, 0.72 if heavy else 0.45, 0.16 if heavy else 0.12)
	if melee_player and ResourceLoader.exists("res://assets/audio/swing_whoosh.ogg"):
		melee_player.stream=load("res://assets/audio/swing_whoosh.ogg")
		melee_player.volume_db=-5.0 if heavy else -8.0
		melee_player.pitch_scale=(0.76 if heavy else randf_range(0.92,1.12))
		melee_player.play()

var hp_bar:ProgressBar=null
var st_bar:ProgressBar=null
func ensure_combat_hud_bars():
	if hp_bar!=null or ui==null: return
	hp_bar=ProgressBar.new()
	hp_bar.max_value=100.0; hp_bar.value=100.0
	hp_bar.position=Vector2(18,14); hp_bar.size=Vector2(150,9)
	hp_bar.show_percentage=false
	hp_bar.modulate=Color(0.85,0.25,0.2)
	ui.add_child(hp_bar)
	st_bar=ProgressBar.new()
	st_bar.max_value=100.0; st_bar.value=100.0
	st_bar.position=Vector2(18,27); st_bar.size=Vector2(110,6)
	st_bar.show_percentage=false
	st_bar.modulate=Color(0.3,0.7,0.5)
	ui.add_child(st_bar)

var rush_state:=0  # 0 idle, 1 telegraph, 2 rushing
var rush_clock:=0.0
var rush_telegraphed:=false

func tick_ghost_rush(dt:float):
	if not (inv.stage in ["listen","act3"]) or canon!=null or ui.modal or downed:
		rush_state=0
		return
	if not (actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.visible):
		rush_state=0
		return
	var g:Node3D=actors.ghost
	rush_clock-=dt
	if rush_state==0:
		if rush_clock<=0.0:
			var d0:float=g.global_position.distance_to(p.global_position)
			if d0<9.0 and d0>3.5 and not is_player_hidden():
				rush_state=1
				rush_clock=1.4
				if not rush_telegraphed and canon_scene_exists("SYS-BOSS-TELEGRAPH"):
					play_scene_barks("SYS-BOSS-TELEGRAPH")
				rush_telegraphed=true
				if rpg!=null: rpg.mark_hint_once("hint_rush",self,t("ไฟฉาย [V]/คลิก หรือ [Space] หลบก่อนสวนกลับ!","Flashlight dazzle, [Space] evade, or counter-strike!"))
				ui.say(t("มันกำลังจะพุ่ง! เตรียมสวนหรือหลบ","It is about to RUSH! Counter or evade!"))
				if horror: horror.dread=minf(1.0,horror.dread+0.18)
				if input_cfg!=null: input_cfg.rumble_pulse(0.30, 0.42, 0.16, PackedInt32Array([45, 45, 70]), 1)
	elif rush_state==1:
		# the corpse-light flares hard during the telegraph — a readable visual
		# beat to match the caption, even peripheral
		var gl2:=g.find_child("ghost_corpse_light",true,false) as OmniLight3D
		if gl2: gl2.light_energy=1.35+sin(rush_clock*22.0)*0.5+1.2
		if rush_clock<=0.0:
			rush_state=2
			rush_clock=1.8
			if gl2: gl2.light_energy=1.35
			if input_cfg!=null: input_cfg.rumble(0.55, 0.65, 0.18, 2)
			if ambience and ambience.has_method("sting"):
				ambience.sting()
	elif rush_state==2:
		# the rush: fast straight approach — a landed melee hit in this window repels hard
		var to_p:Vector3=p.global_position-g.global_position
		to_p.y=0
		var dd:float=to_p.length()
		if dd>0.7 and not is_player_hidden():
			g.global_position+=to_p.normalized()*3.4*dt
		if rush_clock<=0.0 or is_player_hidden():
			rush_state=0
			rush_clock=randf_range(20.0,38.0)
			rush_telegraphed=false
			var gl3:=g.find_child("ghost_corpse_light",true,false) as OmniLight3D
			if gl3: gl3.light_energy=1.35

var swim_barked:={"shallow":false,"deep":false}
var ambient_sys_barked:={"water":false,"farm":false}
func tick_ghost_safehouse():
	if has_meta("barked_safehouse") or inv.stage!="listen" or canon!=null: return
	if actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.visible:
		var shop:=Vector3(0.9,0.0,4.2)
		if actors.ghost.global_position.distance_to(shop)<7.5 and canon_scene_exists("SYS-GHOST-AT-SAFEHOUSE"):
			set_meta("barked_safehouse",true)
			play_scene_barks("SYS-GHOST-AT-SAFEHOUSE")

func tick_ambient_sys():
	if canon!=null or ui.modal: return
	if hunt_active(): return
	var zp2:Vector3=p.global_position
	# canal water current lore — first time close to the channel edge
	if not ambient_sys_barked.water and absf(zp2.x)<6.5 and zp2.z>-12.0 and zp2.z<12.0 and inv.stage in ["investigate","listen"]:
		ambient_sys_barked.water=true
		if canon_scene_exists("SYS-WATER-CURRENT"): play_scene_barks("SYS-WATER-CURRENT")
	# paddy field work memory — first time out east toward the fields
	if not ambient_sys_barked.farm and zp2.z>44.0 and inv.stage in ["investigate","listen"]:
		ambient_sys_barked.farm=true
		if canon_scene_exists("SYS-FARM-WORK"): play_scene_barks("SYS-FARM-WORK")
func tick_swim():
	if inv.stage in ["entry","fight"] or canon!=null or ui.modal: return
	var pos:Vector3=p.global_position
	# the canal channel runs north-south through the village at |x|<4.8, z in -12..12 roughly — waist deep at edges, deep mid-channel
	if absf(pos.x)<5.0 and pos.z>-12.5 and pos.z<12.5 and pos.y<-0.25:
		var deep:=absf(pos.x)<2.6
		if deep:
			if not swim_barked.deep:
				swim_barked.deep=true
				if canon_scene_exists("SYS-SWIM-DEEP"): play_scene_barks("SYS-SWIM-DEEP")
				ui.say(t("กระแสกลางคลองแรงกว่าที่คิด เท้าแทบไม่ถึงพื้น ควรรีบขึ้นฝั่ง","The mid-channel current is stronger than it looked — your feet barely touch. Best climb out."))
			if horror: horror.dread=minf(1.0,horror.dread+0.04*get_process_delta_time())
		elif not swim_barked.shallow:
			swim_barked.shallow=true
			if canon_scene_exists("SYS-SWIM-SHALLOW"): play_scene_barks("SYS-SWIM-SHALLOW")

func tick_combat(dt:float):
	ensure_combat_hud_bars()
	if hp_bar:
		var show:bool=inv.stage in ["listen","fight","act3","rally"] and rpg_ui==null
		hp_bar.visible=show; st_bar.visible=show
		hp_bar.value=hp; st_bar.value=stamina
	if ui.modal or canon!=null:
		return
	if _trauma_t > 0.0:
		_trauma_t = maxf(0.0, _trauma_t - dt)
		if horror: horror.dread = minf(1.0, maxf(float(horror.dread), 0.35) + 0.015 * dt)
	if _ghost_hit_arc_cd>0.0: _ghost_hit_arc_cd=maxf(0.0,_ghost_hit_arc_cd-dt)
	# stamina regen
	var st_regen:float=11.5 if (rpg!=null and rpg.has_skill_id("ek_eng_1")) else 9.0
	stamina=minf(stamina_max,stamina+st_regen*dt)
	var wr:float=rpg.ward_radius() if rpg!=null else 4.5
	var wp_mult:float=rpg.ward_push_mult() if rpg!=null else 1.0
	if order_mode=="defend":
		wp_mult*=1.25
	# ghost contact hurts — canon SYS-HP-LOW / downed / revive; never a softlock
	var evading_now:bool=(p!=null and p.has_method("is_evading") and p.is_evading())
	if not downed and not evading_now and inv.stage in ["listen","act3","rally"] and actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.visible and not is_player_hidden():
		var gd:float=actors.ghost.global_position.distance_to(p.global_position)
		var ward_safe:=false
		for w in ward_positions:
			if actors.ghost.global_position.distance_to(w)<wr: ward_safe=true
		if gd<1.35 and not ward_safe:
			var dmg_m:float=rpg.spirit_damage_mult() if rpg!=null else 1.0
			if order_mode=="defend": dmg_m*=0.75
			hp-=13.0*dmg_m*dt
			if horror:
				horror.dread=minf(1.0,horror.dread+0.5*dt)
				if _ghost_hit_arc_cd<=0.0 and horror.has_method("notify_hit"):
					_ghost_hit_arc_cd=0.6
					horror.notify_hit(actors.ghost.global_position)
			if hp<=30.0 and not hp_low_barked:
				hp_low_barked=true
				play_scene_barks("SYS-HP-LOW")
			if hp<=0.0:
				hp=0.0
				downed=true
				revive_progress=0.0
				play_scene_barks("SYS-ALLY-DOWN")
				ui.say(t("คุณล้มลง หายใจแฮ่กๆ—แก๊งวิ่งเข้ามาหาม","You collapse, wheezing — the gang rushes to you."))
	if downed:
		revive_progress+=dt
		var fast_rev:bool=rpg!=null and rpg.has_skill_id("khim_med_2")
		if revive_progress>(2.3 if fast_rev else 3.5):
			downed=false
			hp=hp_max*(0.6 if fast_rev else 0.4)
			hp_low_barked=false
			_trauma_t=10.0
			if rpg!=null:
				if int(rpg.batteries)>0: rpg.batteries-=1
				elif float(rpg.lamp_oil)>0.0: rpg.lamp_oil=maxf(0.0,float(rpg.lamp_oil)-15.0)
			if inv.stage!="listen" and p!=null:
				var safe_pos:Vector3=marks.camp_spot.global_position if marks.has("camp_spot") else p.global_position
				var best_bd:=INF
				if rpg!=null:
					for bid in rpg.lit_beacons:
						if marks.has(bid):
							var bp:Vector3=(marks[bid] as Node3D).global_position
							var d_b:float=bp.distance_to(p.global_position)
							if d_b<best_bd:
								best_bd=d_b
								safe_pos=bp+Vector3(1.2,0.1,0.0)
				p.global_position=safe_pos
				p.velocity=Vector3.ZERO
			play_scene_barks("SYS-REVIVE-SUCCESS")
			ui.say(t("ขิมพยุงคุณลุกขึ้น “ยังไม่ตายนะต้น” — แต่เสียแรงไปมาก","Khim hauls you upright. “Not dead yet, Ton.” — shaken, supplies lost."))
	# slow heal in the safe room corner
	if inv.stage in ["investigate","listen","rally","compare","decide"] and marks.has("camp_spot") and p.global_position.distance_to(marks.camp_spot.global_position)<2.5 and hp<hp_max:
		hp=minf(hp_max,hp+4.0*dt)
	# wards actively repel the ghost
	if not ward_positions.is_empty() and actors.has("ghost") and is_instance_valid(actors.ghost) and actors.ghost.visible:
		for w in ward_positions:
			var to_w:Vector3=actors.ghost.global_position-w
			if to_w.length()<wr:
				actors.ghost.global_position+=to_w.normalized()*1.4*wp_mult*dt

func damage_player(amount:float):
	if downed: return
	if p!=null and p.has_method("is_evading") and p.is_evading(): return
	if rpg!=null: amount*=rpg.spirit_damage_mult()
	if order_mode=="defend": amount*=0.75
	# oneshot protection: a single hit never takes a healthy player from over half
	# to zero — being deleted without a reaction window reads as unfair, not scary
	if hp>=hp_max*0.5 and amount>=hp:
		hp=1.0
	else:
		hp=maxf(0.0,hp-amount)
	if hp<=30.0 and not hp_low_barked:
		hp_low_barked=true
		play_scene_barks("SYS-HP-LOW")
	if hp<=0.0:
		hp=0.0
		downed=true
		revive_progress=0.0
		if input_cfg!=null: input_cfg.rumble_pulse(0.80, 1.0, 0.36, PackedInt32Array([120, 60, 180]), 3)
		play_scene_barks("SYS-ALLY-DOWN")
		ui.say(t("คุณล้มลง หายใจแฮ่กๆ—แก๊งวิ่งเข้ามาหาม","You collapse, wheezing — the gang rushes to you."))
	elif input_cfg!=null:
		input_cfg.rumble(clampf(0.45 + amount * 0.015, 0.50, 0.88), clampf(0.60 + amount * 0.018, 0.65, 1.0), clampf(0.16 + amount * 0.004, 0.18, 0.32), 2)

func try_heal():
	var hid:=""
	for cand in ["item_heal","item_heal2","item_heal3","item_heal4","item_heal5"]:
		if ui.inv_items.has(cand): hid=cand; break
	if hid=="":
		for k in ui.inv_items.keys():
			if str(k).begins_with("item_poultice_"):
				hid=str(k); break
	if hid!="":
		ui.remove_inventory(hid)
		var bonus:float=rpg.heal_bonus() if rpg!=null else 0.0
		hp=minf(hp_max,hp+45.0+bonus)
		hp_low_barked=false
		if input_cfg!=null: input_cfg.rumble(0.18, 0.15, 0.08, 1)
		play_scene_barks("SYS-HEAL-SUCCESS")
	elif canon_scene_exists("SYS-HEAL-NO-MEDS") and hp<hp_max*0.6:
		play_scene_barks("SYS-HEAL-NO-MEDS")

func try_place_ward():
	# canon SYS-WARD-PLACED: incense+candle at the shrine craft a ward bundle
	if ui.inv_items.has("item_ward"):
		ui.remove_inventory("item_ward")
		ward_positions.append(p.global_position+Vector3(sin(p.yaw),0,cos(p.yaw))*-1.2)
		if ambience and ambience.has_method("play_sfx"): ambience.play_sfx("res://assets/audio/ward_chime.ogg", -8.5, 0.04, 0.15)
		if input_cfg!=null: input_cfg.rumble(0.28, 0.24, 0.10, 1)
		play_scene_barks("SYS-WARD-PLACED")
		ui.say(t("คุณวางเครื่องรางกันผีลงบนพื้น อากาศรอบตัวหนักขึ้นเย็นลง","You set the ward on the ground. The air turns heavier, colder."))

func party_order(order:String):
	order_mode=order
	var bark:="SYS-ORDER-"+order.to_upper()
	if canon_scene_exists(bark): play_scene_barks(bark)
	for pid in ["party_khim","party_aom","party_ek"]:
		if actors.has(pid) and is_instance_valid(actors[pid]):
			actors[pid].set_meta("order",order)

var vm_root:Node3D=null
var vm_mesh:Node3D=null
var vm_kind:="???"
var vm_bob_t:=0.0
var vm_prev_yaw:=0.0
var vm_sway:=Vector2.ZERO
var vm_fov_kick:=0.0
var vm_base_fov:=0.0
func ensure_viewmodel():
	if p==null or not is_instance_valid(p) or p.cam==null or ui==null: return
	if vm_root==null:
		vm_root=Node3D.new()
		vm_root.name="weapon_viewmodel"
		p.cam.add_child(vm_root)
		vm_root.position=Vector3(0.37,-0.17,-0.46)
		var vm_key:=OmniLight3D.new()
		vm_key.position=Vector3(-0.34,0.34,0.24)
		vm_key.light_color=Color("#ffe0b8")
		vm_key.light_energy=0.30
		vm_key.omni_range=1.5
		vm_key.shadow_enabled=false
		vm_root.add_child(vm_key)
		vm_prev_yaw=float(p.yaw)
	var owned := owned_weapons()
	var want := ""
	if equipped_weapon != "" and equipped_weapon in owned:
		want = equipped_weapon
	elif not owned.is_empty():
		want = owned[0]
		equipped_weapon = want
	if want==vm_kind: return
	vm_kind=want
	if vm_mesh!=null and is_instance_valid(vm_mesh): vm_mesh.queue_free()
	vm_mesh=null
	if want=="": return
	var path:="res://assets/models/props/%s.glb"%want
	if ResourceLoader.exists(path):
		vm_mesh=Node3D.new()
		vm_mesh.name="vm_rig"
		vm_root.add_child(vm_mesh)
		var wp:Node3D=(load(path) as PackedScene).instantiate()
		wp.name="vm_weapon"
		vm_mesh.add_child(wp)
		if want=="flaregun":
			wp.position=Vector3(0.0,0.08,-0.08)
			wp.rotation_degrees=Vector3(10.0,0.0,0.0)
			wp.scale=Vector3.ONE*0.95
		elif want=="pbd_flashlight":
			wp.scale=Vector3.ONE*0.84
		else:
			wp.scale=Vector3.ONE*(0.72 if want=="club" else 0.80)
		var arm_path:="res://assets/models/props/fp_melee_arm.glb"
		if ResourceLoader.exists(arm_path):
			var arm:Node3D=(load(arm_path) as PackedScene).instantiate()
			arm.name="vm_arm"
			vm_mesh.add_child(arm)
		for m in vm_mesh.find_children("*","MeshInstance3D",true,false):
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vm_mesh.rotation_degrees=Vector3(8.0,-18.0,5.0)
		PbdStyle.apply_tree(vm_mesh,0.005,true)

func pose_viewmodel():
	if vm_root==null: return
	# tucked away while hiding, during opening prologue, or inside full modals
	vm_root.visible=(hidden_in=="" and not opening and (ui==null or not ui.modal))
	var bob_off:=Vector3.ZERO
	var sway_rot:=Vector3.ZERO
	if not reduced_motion and p!=null and is_instance_valid(p):
		var spd:=Vector2(p.velocity.x,p.velocity.z).length()
		var dt:=get_process_delta_time()
		if spd>0.25:
			vm_bob_t+=dt*clampf(spd*2.3,4.5,11.0)
			bob_off=Vector3(sin(vm_bob_t)*0.018,absf(cos(vm_bob_t))*-0.022,0.0)
		var dyaw:=wrapf(float(p.yaw)-vm_prev_yaw,-PI,PI)
		vm_prev_yaw=float(p.yaw)
		vm_sway=vm_sway.lerp(Vector2(clampf(dyaw*2.8,-0.08,0.08),0.0),minf(1.0,dt*10.0))
		sway_rot=Vector3(0.0,vm_sway.x*180.0*0.35,-vm_sway.x*90.0)
	var eq_frac := clampf(vm_equip_t / 0.24, 0.0, 1.0)
	var eq_off := Vector3(0.0, -0.24 * eq_frac * eq_frac, 0.08 * eq_frac)
	var eq_rot := Vector3(-18.0 * eq_frac, 0.0, -8.0 * eq_frac)
	var rec_frac := clampf(vm_recoil_t / 0.25, 0.0, 1.0)
	var rec_off := Vector3(0.0, 0.06 * rec_frac, 0.14 * rec_frac)
	var rec_rot := Vector3(26.0 * rec_frac, 0.0, -4.0 * rec_frac)
	if swing_anim>0.0:
		var dur := maxf(0.1, _swing_dur)
		var t:=clampf((dur-swing_anim)/dur,0.0,1.0)
		var f:=sin(t*PI)
		if heavy_swing_active:
			# Heavy overhead smash arc
			vm_root.rotation_degrees=Vector3(-82.0*f,-10.0*f,18.0*f)+sway_rot*0.25+eq_rot+rec_rot
			vm_root.position=Vector3(0.37-0.18*f,-0.17+0.15*f-0.10*pow(t,2.0),-0.46-0.34*f)+bob_off*0.2+eq_off+rec_off
		else:
			# Alternating 2-hit diagonal slash arc
			var side := 1.0 if combo_idx == 1 else -1.0
			var cross:=sin((t-0.18)*PI*1.3)*side
			vm_root.rotation_degrees=Vector3(-56.0*f,-28.0*cross,32.0*f*side)+sway_rot*0.3+eq_rot+rec_rot
			vm_root.position=Vector3(0.37-0.22*f*side,-0.17+0.09*f,-0.46-0.26*f)+bob_off*0.25+eq_off+rec_off
	elif melee_charging:
		var cf := clampf(melee_charge_t / 0.32, 0.0, 1.0)
		vm_root.rotation_degrees=Vector3(34.0*cf,14.0*cf,-16.0*cf)+sway_rot*0.4+eq_rot+rec_rot
		vm_root.position=Vector3(0.37+0.06*cf,-0.17+0.10*cf,-0.46+0.11*cf)+bob_off*0.3+eq_off+rec_off
	else:
		vm_root.rotation_degrees=sway_rot+eq_rot+rec_rot
		vm_root.position=Vector3(0.37,-0.17,-0.46)+bob_off+eq_off+rec_off
	for vc in vm_root.get_children():
		if vc is OmniLight3D:
			var blessed_on:bool=(rpg!=null and float(rpg.blessed_weapon_t)>0.0)
			(vc as OmniLight3D).light_color=Color("#ffd257") if blessed_on else Color("#ffe0b8")
			(vc as OmniLight3D).light_energy=0.68 if blessed_on else 0.30
			break

func tick_melee(dt:float):
	if vm_equip_t>0.0: vm_equip_t=maxf(0.0,vm_equip_t-dt)
	if vm_recoil_t>0.0: vm_recoil_t=maxf(0.0,vm_recoil_t-dt)
	if melee_charging:
		melee_charge_t=minf(1.2,melee_charge_t+dt)
		if melee_charge_t>=0.32 and not _melee_charge_pulsed:
			_melee_charge_pulsed=true
			if input_cfg!=null: input_cfg.rumble(0.32, 0.48, 0.10, 1)
	else:
		_melee_charge_pulsed=false
	if combo_reset_t>0.0:
		combo_reset_t=maxf(0.0,combo_reset_t-dt)
		if combo_reset_t<=0.0: combo_idx=0
	if vm_fov_kick > 0.0:
		vm_fov_kick = maxf(0.0, vm_fov_kick - dt * 26.0)
	# hitstop: a few frames of frozen swing timing after contact sells the weight
	if has_meta("hitstop_t"):
		var ht:float=float(get_meta("hitstop_t"))-dt
		if ht<=0.0: remove_meta("hitstop_t")
		else:
			set_meta("hitstop_t",ht)
			return
	if has_meta("cam_kick_x") or has_meta("cam_kick_z"):
		var kcx:float=float(get_meta("cam_kick_x",0.0))
		var kcz:float=float(get_meta("cam_kick_z",0.0))
		var decay:float=minf(1.0,dt*7.0)
		var kcam:Camera3D=view_cam if (view_cam and view_cam.current) else (p.cam if p else null)
		if kcam:
			kcam.rotation.x-=kcx*decay
			kcam.rotation.z-=kcz*decay
		kcx*=(1.0-decay); kcz*=(1.0-decay)
		if absf(kcx)<0.0006 and absf(kcz)<0.0006:
			remove_meta("cam_kick_x"); remove_meta("cam_kick_z")
		else:
			set_meta("cam_kick_x",kcx); set_meta("cam_kick_z",kcz)
	if swing_cd>0.0: swing_cd-=dt
	if has_meta("melee_buffer"):
		var mb:float=float(get_meta("melee_buffer"))-dt
		if mb<=0.0: remove_meta("melee_buffer")
		else:
			set_meta("melee_buffer",mb)
			if swing_cd<=0.0 and swing_anim<=0.0 and stamina>=12.0:
				remove_meta("melee_buffer")
				try_melee_swing(false)
	if swing_anim>0.0:
		swing_anim-=dt
		# camera dip-and-twist: inject only the envelope DELTA per frame, so the
		# total tilt sums to zero across the swing — the horizon never stays rolled
		var active_cam:Camera3D=view_cam if (view_cam and view_cam.current) else (p.cam if p else null)
		if active_cam:
			var dur := maxf(0.1, _swing_dur)
			var f:float=sin(clampf((dur-swing_anim)/dur,0.0,1.0)*PI)
			var df:float=f-float(get_meta("swing_f_prev",0.0))
			set_meta("swing_f_prev",f)
			if swing_anim<=dt*1.5:
				# closing frame: whatever residual remains gets removed exactly
				active_cam.rotation.x-=float(get_meta("swing_f_prev",0.0))*0.05
				active_cam.rotation.z-=float(get_meta("swing_f_prev",0.0))*0.02
				remove_meta("swing_f_prev")
			else:
				active_cam.rotation.x+=df*0.05
				active_cam.rotation.z+=df*0.02
		if swing_hit_pending and swing_anim<_swing_dur*0.6:
			swing_hit_pending=false
			resolve_melee_hit()

func melee_power()->float:
	var pw:=0.45
	if equipped_weapon=="club" and ui.inv_items.has("item_pipe"): pw=1.20
	elif equipped_weapon=="knife" and ui.inv_items.has("item_knife"): pw=0.68
	elif ui.inv_items.has("item_pipe"): pw=1.0
	elif ui.inv_items.has("item_knife"): pw=0.6
	if inv.trust>=5: pw*=1.5
	elif inv.trust>=3: pw*=1.25
	if rpg!=null: pw*=rpg.melee_power_mult()
	return pw

func _delayed_guardian_barks():
	await get_tree().create_timer(2.2).timeout
	if canon_scene_exists("GHOST-GUARDIAN-01"): play_scene_barks("GHOST-GUARDIAN-01")
	if canon_scene_exists("SYS-GHOST-IMMUNE"): play_scene_barks("SYS-GHOST-IMMUNE")

func resolve_melee_hit():
	var fwd:Vector3=Vector3(sin(p.yaw),0,cos(p.yaw))*-1.0
	var is_club:bool=(equipped_weapon=="club" and ui.inv_items.has("item_pipe"))
	var is_knife:bool=(equipped_weapon=="knife" and ui.inv_items.has("item_knife"))
	var hit:=false
	var target:Node3D=null
	var candidates:Array=[]
	if actors.has("ghost") and is_instance_valid(actors.ghost): candidates.append(actors.ghost)
	for gk in ghost_extras:
		if is_instance_valid(ghost_extras[gk]): candidates.append(ghost_extras[gk])
	if haunt_director!=null:
		for hn in haunt_director.active_ghost_nodes():
			if is_instance_valid(hn) and hn not in candidates: candidates.append(hn)
	if world:
		for ch in world.find_children("mimic_belle*","Node3D",true,false):
			candidates.append(ch)
	var best_dist:=999.0
	var best_to:=Vector3.ZERO
	var heavy := heavy_swing_active
	var rng:float=(3.4+(0.4 if inv.trust>=5 else 0.0))*(1.25 if heavy else 1.0)
	var cone_min:float=0.24 if is_club else 0.32
	# Allow shattering cursed totems or padlocks with a single melee blow!
	if open_world!=null and open_world.has_method("try_smash_totem"):
		if open_world.try_smash_totem(p.global_position, fwd, rng):
			if input_cfg!=null: input_cfg.rumble(0.50, 0.68, 0.20, 2)
			_spawn_hit_sparks(p.global_position + fwd * 1.4 + Vector3(0, 1.2, 0), true)
			if rpg_ui!=null: rpg_ui.flash_hit_confirm(true)
			heavy_swing_active = false
			return
	if open_world!=null and open_world.has_method("try_smash_padlock"):
		if open_world.try_smash_padlock(p.global_position, fwd, rng):
			if input_cfg!=null: input_cfg.rumble(0.42, 0.55, 0.16, 2)
			_spawn_hit_sparks(p.global_position + fwd * 1.3 + Vector3(0, 0.7, 0), true)
			if rpg_ui!=null: rpg_ui.flash_hit_confirm(true)
			heavy_swing_active = false
			return
	for cand in candidates:
		if not (cand is Node3D) or not cand.is_inside_tree() or not cand.visible: continue
		var toc:Vector3=cand.global_position-p.global_position
		toc.y=0
		var dc:float=toc.length()
		if dc<rng and dc<best_dist and fwd.dot(toc.normalized())>cone_min:
			best_dist=dc
			best_to=toc
			target=cand
	if target!=null:
		hit=true
		var knife_crit:=false
		if is_knife:
			knife_combo_hits+=1
			if knife_combo_hits%3==0: knife_crit=true
		var to:=best_to
		var rush_counter := (rush_state == 2) or (heavy and rush_state == 1)
		var knife_parry := is_knife and (rush_state == 2 or float(target.get_meta("loom", 0.0)) > 1.0)
		if horror:
			horror.blood_flash((0.50 if (heavy or knife_crit or knife_parry) else 0.35)*melee_power())
			if knife_crit or knife_parry: horror.dread=maxf(0.0,horror.dread-0.12)
		if input_cfg!=null:
			if heavy or rush_counter or knife_crit or knife_parry:
				input_cfg.rumble_pulse(0.65, 0.90, 0.22, PackedInt32Array([95, 35, 70]), 2)
			else:
				input_cfg.rumble(0.42, 0.58, 0.14, 2)
		var shake_cam:Camera3D=view_cam if (view_cam and view_cam.current) else (p.cam if p else null)
		if shake_cam:
			var kx:float=(0.052 if (heavy or knife_crit or knife_parry) else 0.035)*melee_power()
			var kz:float=(randf()-0.5)*(0.08 if heavy else 0.05)
			shake_cam.rotation.x+=kx
			shake_cam.rotation.z+=kz
			set_meta("cam_kick_x",float(get_meta("cam_kick_x",0.0))+kx)
			set_meta("cam_kick_z",float(get_meta("cam_kick_z",0.0))+kz)
		set_meta("hitstop_t",0.095 if (heavy or rush_counter or knife_crit or knife_parry) else 0.055)
		if rpg_ui!=null: rpg_ui.flash_hit_confirm(heavy or rush_counter or knife_crit or knife_parry)
		_spawn_hit_sparks(target.global_position + Vector3(0, 1.2, 0), heavy or rush_counter or knife_crit or knife_parry)
		if not reduced_motion and p!=null and p.cam!=null:
			vm_fov_kick=5.8 if (heavy or knife_crit or knife_parry) else 4.0
		stamina=maxf(0.0,stamina-((14.0 if is_knife else 18.0) if heavy else (10.0 if is_knife else 14.0)))
		if melee_player and ResourceLoader.exists("res://assets/audio/melee_hit.ogg"):
			melee_player.stream=load("res://assets/audio/melee_hit.ogg")
			melee_player.volume_db=0.0 if (heavy or knife_crit or knife_parry) else -2.0
			melee_player.pitch_scale=(1.22 if knife_parry else (1.18 if knife_crit else (0.82 if heavy else randf_range(0.9,1.08))))
			melee_player.play()
		if knife_parry and ambience and ambience.has_method("play_sfx"):
			ambience.play_sfx("res://assets/audio/ward_chime.ogg", -4.0, 0.05, 0.06)
		if not has_meta("ghost_struck_once"):
			set_meta("ghost_struck_once",true)
			_delayed_guardian_barks()
		var mult:=1.6*(1.75 if heavy else 1.0)*(1.65 if knife_crit else 1.0)
		if rush_counter or knife_parry:
			mult=5.0*(1.2 if heavy else 1.0)
			rush_state=0
			rush_clock=randf_range(24.0,40.0)
			rush_telegraphed=false
			if canon_scene_exists("SYS-BOSS-WINDOW"): play_scene_barks("SYS-BOSS-WINDOW")
			ui.say(t("ปัดป้องสวนกลับเต็มคม! เงาเซถอยเปิดช่องว่าง","Counter-parry! The blade shatters the lunge!")) if knife_parry else ui.say(t("ท่อนสวนเข้าเต็มๆ กลางความเร็วของมัน เงากระเด็นถอยห่างออกไป","The counter catches it mid-rush — the figure is hurled back."))
		var stab_dmg := 70.0 if knife_parry else (62.0 if heavy else (52.0 if knife_crit else 32.0))
		var stab_src := "parry" if knife_parry else ("knife_crit" if knife_crit else ("club" if is_club else "melee"))
		if haunt_director!=null:
			haunt_director.apply_stability_damage(target, stab_dmg, self, stab_src)
		var push:Vector3=to.normalized()*mult*melee_power()
		target.set_meta("knock_vel",push*8.8)
		target.set_meta("knock_t",0.22)
		if target not in _knockback_targets: _knockback_targets.append(target)
		target.set_meta("flash_t",0.55 if (heavy or knife_crit or knife_parry) else 0.5)
		if not rush_counter and not knife_parry:
			if knife_crit:
				ui.say(t("ฟันคริติคอลจังหวะ 3! คมมีดกรีดผ่านเงาจนสะท้านถอย","Critical 3rd slash! The blade tears through cold shadow!"))
			elif heavy:
				ui.say(t("ฟาดหนักเต็มแรง! เงามันกระเด็นถอยไปไกล","A crushing overhead blow — the figure reels far back!"))
			elif ui.inv_items.has("item_pipe"):
				ui.say(t("ท่อนไม้ปะทะเนื้อเย็น เงามันถอยไปครู่หนึ่ง","The blow connects with cold flesh. The figure recoils for a moment."))
			elif ui.inv_items.has("item_knife"):
				ui.say(t("คมมีดฟันผ่านเนื้อเย็นเหมือนตัดน้ำ แต่มันสะดุ้งถอย","The blade passes through cold flesh like cutting water — yet it flinches back."))
			else:
				ui.say(t("หมัดเปล่าๆ ผ่านเนื้อเย็นฉ่ำน้ำ มันสั่นแล้วถอยนิดหน่อย","Your bare fist passes through cold waterlogged flesh — it shudders back a step."))
	heavy_swing_active = false
	if not hit:
		# feedback on a close whiff — without it the reach is unteachable
		var nearest_miss:=999.0
		var facing_miss:=false
		for cand2 in candidates:
			if not (cand2 is Node3D) or not cand2.is_inside_tree() or not cand2.visible: continue
			var tm:Vector3=cand2.global_position-p.global_position
			tm.y=0
			var dm:float=tm.length()
			if dm<nearest_miss:
				nearest_miss=dm
				facing_miss=fwd.dot(tm.normalized())>0.42
		if nearest_miss<5.0:
			if facing_miss:
				ui.say(t("ท่อนตัดอากาศห่างจากมันไปนิดเดียว","The swing cuts the rain a step short of it."))
			else:
				ui.say(t("หันไม่ทัน ท่อนฟาดผ่านข้างมันไป","You turn too slow — the swing passes wide of it."))

func combat_action(action:String):
	if coop_play and coop_play.intercept_combat(action):return
	if inv.stage!="fight" or ui.modal:return
	if action=="guard":
		if boatman.guard():
			if input_cfg!=null: input_cfg.rumble(0.35,0.20,0.12)
			combat_hud()
		return
	if not can_reach_post():
		ui.say(t("ขิม: มายืนใกล้เสาระฆังก่อน","Khim: Come closer to the bell post."));return
	if boatman.ring(boatman_view.to_local(p.global_position)):
		if knock_audio:boatman_view.bell_strike.play()
		if boatman_view!=null and boatman_view.has_method("play_bell_ring_vfx"): boatman_view.play_bell_ring_vfx()
		if input_cfg!=null: input_cfg.rumble(0.65,0.85,0.28)
		ui.say(t("เสียงระฆังตัดจังหวะ คนลากเรือปล่อยเชือก","The bell breaks his rhythm. His hands let go."))
	elif boatman.outcome=="early":
		ui.say(t("ขิม: ยังตึงอยู่ รอให้เชือกตกก่อน","Khim: Still taut. Wait for the rope to drop."))
	combat_hud()

func _physics_process(dt:float):
	if coop_play and coop_play.block_local_action():return
	if inv.stage!="fight" or ui.modal:return
	var prev:String=boatman.phase
	var blocked:bool=boatman.braced
	var evading_sweep:bool=(p!=null and p.has_method("is_evading") and p.is_evading() and boatman.phase=="sweep")
	var prev_guard:float=boatman.guard_time
	if evading_sweep: boatman.guard_time=maxf(boatman.guard_time,0.08)
	boatman.tick(dt,boatman_view.to_local(p.global_position))
	if evading_sweep and boatman.outcome=="guarded" and prev_guard<=0.0:
		ui.say(t("ต้นกลิ้งหลบเชือกกวาดพ้น!","Ton rolls clean past the sweeping rope!"))
	elif evading_sweep and not boatman.braced:
		boatman.guard_time=prev_guard
	if boatman.phase=="failed":
		if input_cfg!=null: input_cfg.rumble(0.85, 0.95, 0.34, 3)
		boatman_view.present("sweep",clampf((boatman_view.to_local(p.global_position).z-boatman.FRONT_NEAR)/(boatman.FRONT_FAR-boatman.FRONT_NEAR),0,1))
		sheet("boatman_retry");return
	boatman_view.present(boatman.phase,boatman.progress())
	combat_hud()
	if not blocked and boatman.braced and not evading_sweep:ui.say(t("ต้นยันเท้าไว้ เชือกผ่านแล้ว","Ton holds his footing. The rope passes."))
	if prev!="cleared" and inv.reveal_rope():
		boatman_view.present_fixture(true)
		sheet("boatman_rope")

func combat_hud():
	# One objective, one current input. Touch reuses the existing large field button.
	nearest="";ui.combat_prompt_mode(true)
	var cue:=""
	var line:=""
	var touch:bool=DisplayServer.is_touchscreen_available() or (touch_controls!=null and touch_controls.is_play_hud_active())
	var b_glyph:String=input_cfg.glyph_for("brace_ward") if input_cfg!=null else "[LB]"
	var x_glyph:String=input_cfg.glyph_for("bell_strike") if input_cfg!=null else "[X]"
	var brace_key:="" if touch else (("  "+b_glyph) if combat_pad else "  [RMB / G]")
	var bell_key:="" if touch else (("  "+x_glyph) if combat_pad else "  [LMB / F]")
	match boatman.phase:
		"approach":
			line=t("กันคนลากเรือออกจากสมุด","Keep the boatman away from the ledger")
		"warning":
			line=t("เชือกยกขึ้นเหนือราง","The rope lifts above the track")
			cue=t("ก้าวออกข้าง หรือยันตัว","Step aside or brace")+brace_key
		"sweep":
			line=t("เชือกกวาดมาตามพื้น!","The rope is sweeping!")
			cue=t("ยันตัว","Brace")+brace_key if not boatman.braced else t("เชือกผ่านแล้ว","Rope cleared")
			if boatman.guard_time>0.0:cue=t("กำลังยันตัว","Bracing")
		"recovery":
			line=t("เชือกตกแล้ว","The rope falls slack")
			cue=t("ให้ขิมตีระฆัง","Call Khim’s bell")+bell_key if boatman.near_bell(boatman_view.to_local(p.global_position)) else t("กลับไปใกล้เสาระฆัง","Move closer to the bell post")
		"stagger":
			line=t("คนลากเรือคลายมือ","The boatman loosens his grip")
	# Bilingual diegetic cue for approaching from the side, without turning the player.
	var target:Vector3=boatman_view.to_global(Vector3.UP*1.2)
	var local_view:Vector3=p.cam.to_local(target)
	var direction:=""
	if not p.cam.is_position_in_frustum(target):direction="  ›" if local_view.x>=0 else "  ‹"
	ui.chapter.text=t("ท่าล่าง  /  คุ้มกันสมุด","LOWER PIER  /  DEFEND THE LEDGER")+direction
	var counter:="   %d / %d"%[boatman.interrupts,boatman.REQUIRED]
	ui.quest.text=line+counter
	ui.prompt.visible=cue!=""
	if cue!="":ui.prompt.text=cue

func setup_knock_sound():
	# Original hollow timber taps: impulse-excited damped wood modes, no voice recording.
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=PackedByteArray()
	samples.resize(4400*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=715
	for i in 4400:
		var sec:float=float(i)/22050.0
		var val:=0.30*sin(TAU*173.0*sec)*exp(-sec*35.0)+0.16*sin(TAU*427.0*sec)*exp(-sec*62.0)+0.13*rng.randf_range(-1.,1.)*exp(-sec*240.0)
		samples.encode_s16(i*2,roundi(val*32767.0))
	stream.data=samples
	synth=AudioStreamPlayer.new();synth.bus=AudioMix.bus_name("SFX");synth.stream=stream;synth.volume_db=-5.0;add_child(synth)

var tap_counts:Array=[0,0,0]
var tap_window_done:Array=[false,false,false]

func tune_sheet_open()->bool:
	return ui.modal and page=="tune"

func register_tap():
	if not tune_sheet_open():return
	if inv.stage!="listen":return
	var g:=knock_group()
	tap_counts[g-1]+=1

func update_knocks(dt:float):
	var prev:=wave_clock
	wave_clock+=dt
	var phase:=fmod(wave_clock,5.0)
	if floori(prev/5.0)!=floori(wave_clock/5.0):last_bell=-1
	for i in KNOCK_TIMES.size():
		if phase>=KNOCK_TIMES[i] and i>last_bell:
			last_bell=i
			if knock_audio:synth.play()
	var group:=knock_group()
	var count:=knocks_in_group()
	if recorder_view:recorder_view.set_group(count,inv.pulse_index,false)
	# physical tap-along: evaluate each group window as it ends
	var expected:Array=[2,1,3]
	for gi in 3:
		var end_phase:float=[1.42,2.44,4.95][gi]
		if not tap_window_done[gi] and phase>=end_phase:
			tap_window_done[gi]=true
			var tapped:int=tap_counts[gi]
			if tapped>0:
				var before:int=inv.pulse_index
				if inv.stage=="listen":
					inv.tune(tapped)
					if inv.pulse_index>before:
						ui.say(t("เข็มเครื่องอัดกระดกรับ — ถูกต้อง","The recorder needle jumps — correct."))
					elif tapped!=expected[gi]:
						ui.say(t("เสียงในจังหวะเพี้ยนไป ลองฟังอีกครั้ง","The rhythm slips. Listen again."))
	if floori(prev/5.0)!=floori(wave_clock/5.0):
		tap_counts=[0,0,0]
		tap_window_done=[false,false,false]
	ui.eyebrow.text=(t("ชุด %d/3 · เคาะ %d ครั้ง","Group %d/3 · Knocks: %d") % [group,count])

func knock_group()->int:
	var phase:=fmod(wave_clock,5.0)
	return 1 if phase<1.42 else (2 if phase<2.44 else 3)

func knocks_in_group()->int:
	match knock_group():
		1:return clampi(last_bell+1,0,2)
		2:return 1 if last_bell>=2 else 0
	return clampi(last_bell-2,0,3)
