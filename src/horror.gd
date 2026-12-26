extends Node
## Horror layer: jumpscare flashes, camera shake, pressure vignette, heartbeat and
## breathing that scale with dread, lamp flicker, ambient scare events. The goal is
## pressure — the player should feel watched long before anything actually happens.

var g = null
var layer: CanvasLayer
var flash_rect: ColorRect
var vig_rect: ColorRect
var shake := 0.0
var _znoise:=0.0
var dread := 0.0          # 0 calm .. 1 terrified — drives vignette/heartbeat/breath
var heartbeat: AudioStreamPlayer
var breath_player: AudioStreamPlayer
var scare_player: AudioStreamPlayer
var flicker_left := 0.0
var ambient_clock := 0.0
var whisper_count := 0

const SFX := {
	"sting": "res://assets/audio/scare_sting.ogg",
	"sting2": "res://assets/audio/scare_sting2.ogg",
	"shriek": "res://assets/audio/ghost_shriek.ogg",
	"whisper": "res://assets/audio/whisper_close.ogg",
	"steps": "res://assets/audio/footsteps_behind.ogg",
	"slam": "res://assets/audio/door_slam.ogg",
	"grab": "res://assets/audio/water_grab.ogg",
}

func setup(game) -> void:
	g = game
	layer = CanvasLayer.new()
	layer.layer = 20
	g.add_child(layer)
	# pressure vignette: edges of vision close in as dread rises
	vig_rect = ColorRect.new()
	vig_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vshader := Shader.new()
	vshader.code = """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float pulse = 0.0;
uniform float storm_rim : hint_range(0.0, 1.0) = 0.0;
uniform float grain_on : hint_range(0.0, 1.0) = 1.0;
void fragment(){
	vec2 uv = UV - 0.5;
	float d = length(uv) * (1.55 - strength * 0.5 - pulse * 0.1);
	float dark = smoothstep(0.32, 0.85, d) * (0.35 + strength * 0.6);
	float edge = smoothstep(0.36, 0.72, length(uv)) * storm_rim;
	float streak = sin(UV.x * 55.0 + TIME * 1.4) * sin(UV.y * 28.0 - TIME * 4.5);
	float gmask = smoothstep(0.45, 1.0, strength) * smoothstep(0.28, 0.72, length(uv)) * grain_on;
	float n = fract(sin(dot(floor(UV * 260.0) + floor(TIME * 18.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 tint = mix(vec3(0.01, 0.0, 0.02), vec3(0.28, 0.44, 0.52), max(0.0, streak) * edge * 0.35);
	tint += vec3(0.09, 0.11, 0.11) * (n - 0.5) * gmask;
	COLOR = vec4(tint, clamp(dark + edge * 0.14 + gmask * 0.08 * n, 0.0, 0.88));
}
"""
	var vmat := ShaderMaterial.new()
	vmat.shader = vshader
	vig_rect.material = vmat
	layer.add_child(vig_rect)
	# full-screen flash for jumpscares
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	layer.add_child(flash_rect)
	# audio channels
	heartbeat = _player("res://assets/audio/heartbeat.ogg", true)
	breath_player = _player("res://assets/audio/breath_fear.ogg", true)
	scare_player = AudioStreamPlayer.new()
	scare_player.bus = AudioMix.bus_name("SFX")
	add_child(scare_player)
	# positional whisper channel: the stalking figure must be audible IN SPACE —
	# a flat 2D hiss gives no direction and the grab reads as cheating
	ghost_voice = AudioStreamPlayer3D.new()
	ghost_voice.bus = AudioMix.bus_name("VO_Ghost")
	ghost_voice.unit_size = 5.0
	ghost_voice.max_distance = 30.0
	add_child(ghost_voice)

func _player(path: String, loop: bool) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var st = load(path)
		if st is AudioStreamOggVorbis:
			st.loop = loop
		pl.stream = st
	pl.bus = AudioMix.bus_name("Ambience")
	pl.volume_db = -80.0
	add_child(pl)
	return pl

func _play_scare(key: String, db: float = 0.0) -> void:
	var path: String = SFX.get(key, "")
	if path == "" or not ResourceLoader.exists(path):
		return
	scare_player.stream = load(path)
	scare_player.volume_db = db
	scare_player.play()

var _hb_rumble_cd := 0.0

## full jumpscare: flash + shake + sting. intensity 0..1 scales everything.
func jumpscare(intensity: float = 0.7, key: String = "sting") -> void:
	respite = maxf(respite, 20.0 * intensity)
	flash_rect.color = Color(0.92, 0.88, 0.95, 0.35 + intensity * 0.5)
	shake = maxf(shake, 0.35 + intensity * 0.65)
	_play_scare(key, -6.0 + intensity * 6.0)
	dread = minf(1.0, dread + 0.45 * intensity)
	flicker_left = maxf(flicker_left, 0.7)
	if g != null and g.get("input_cfg") != null:
		g.input_cfg.rumble_pulse(clampf(0.45 + intensity * 0.5, 0.0, 1.0), clampf(0.55 + intensity * 0.45, 0.0, 1.0), 0.16 + intensity * 0.18, PackedInt32Array([65, 35, int(90 + intensity * 90)]), 3)

## red-tinged flash for violent/ghost-contact scares
func blood_flash(intensity: float = 0.8) -> void:
	respite = maxf(respite, 16.0 * intensity)
	flash_rect.color = Color(0.45, 0.02, 0.02, 0.3 + intensity * 0.45)
	shake = maxf(shake, 0.5 + intensity * 0.5)
	dread = minf(1.0, dread + 0.5 * intensity)
	if g != null and g.get("input_cfg") != null:
		g.input_cfg.rumble(clampf(0.40 + intensity * 0.45, 0.0, 1.0), clampf(0.55 + intensity * 0.45, 0.0, 1.0), 0.14 + intensity * 0.12, 2)

func _ghost_whisper(db: float = -8.0) -> void:
	var path: String = SFX.get("whisper", "")
	if path == "" or not ResourceLoader.exists(path) or ghost_voice == null:
		return
	ghost_voice.stream = load(path)
	base_db = db
	base_pitch = randf_range(0.85, 1.0)
	ghost_voice.volume_db = db
	ghost_voice.pitch_scale = base_pitch
	ghost_voice.play()

func shriek_far(db: float = -8.0) -> void:
	_play_scare("shriek", db)
	dread = minf(1.0, dread + 0.2)

var since_calm := 0.0    # director: cumulative low-dread time — habituation pressure
var respite := 0.0       # director: enforced quiet after a big scare so peaks land
var stalk_anchor := Vector3.ZERO
var stalk_ready := false

func stalk_tick(dt: float, stage: String) -> void:
	# only during free-roam listen — scripted canon moments own the ghost transform
	if g == null or not g.actors.has("ghost"):
		return
	if stage != "listen" or g.canon != null or g.ui.modal:
		stalk_ready = false
		loom = 0.0
		return
	var ghost: Node3D = g.actors.ghost
	if not ghost.is_inside_tree() or not ghost.visible:
		return
	if not stalk_ready:
		stalk_anchor = ghost.global_position
		stalk_ready = true
	var gp: Vector3 = ghost.global_position
	var pp: Vector3 = g.p.global_position
	var to_player := Vector3(pp.x - gp.x, 0, pp.z - gp.z)
	var dist := to_player.length()
	if dist < 0.05:
		return
	# does the player face the figure? being watched freezes it
	var fwd := Vector3(sin(g.p.yaw), 0, cos(g.p.yaw)) * -1.0
	var watched: bool = fwd.dot((gp - pp).normalized()) > 0.45
	# hard cover between them also hides the player — raycast at chest height
	var covered := false
	if dist < 14.0:
		var a: Vector3 = pp + Vector3(0, 1.1, 0)
		var b: Vector3 = gp + Vector3(0, 1.1, 0)
		var query := PhysicsRayQueryParameters3D.create(a, b, 1, [g.p.get_rid()])
		query.hit_from_inside = true
		covered = not g.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	# a hidden player is invisible to it — it loses the scent and drifts back
	if g.has_method("is_player_hidden") and g.is_player_hidden():
		covered = true
	if ghost_voice and ghost.is_inside_tree():
		ghost_voice.global_position = ghost.global_position + Vector3(0, 1.4, 0)
	if g.has_method("is_player_hidden") and g.is_player_hidden():
		if dist > 6.0:
			# it knows roughly where the scent vanished — and it COMES. a slow
			# walk from thirty meters out means the player never sees the hunt:
			# the approach must close the gap inside ten seconds or it isn't a threat
			search_clock = 0.0
			ghost.global_position += to_player.normalized() * (1.7 + dread * 1.1) * dt
			ghost.rotation.y = lerp_angle(ghost.rotation.y, atan2(to_player.x, to_player.z), minf(1.0, dt * 2.0))
		else:
			# searching: sweep across the OPEN side of the hide spot — the side the
			# hiding player faces. pure circles around the player put half the arc
			# behind the house walls, where the hunt reads as nothing happening.
			search_clock += dt
			var open_dir := Vector3(-pp.x, 0, 0).normalized()
			if open_dir.length() < 0.1: open_dir = Vector3(1, 0, 0)
			var tangent := Vector3(-open_dir.z, 0, open_dir.x)
			var front: Vector3 = pp + open_dir * 3.2 + tangent * sin(search_clock * 0.9) * 2.6
			var to_front := Vector3(front.x - gp.x, 0, front.z - gp.z)
			if to_front.length() > 0.3:
				ghost.global_position += to_front.normalized() * 1.9 * dt
			ghost.rotation.y = lerp_angle(ghost.rotation.y, atan2(to_player.x, to_player.z), minf(1.0, dt * 2.0))
		if whisper_cd <= 0.0:
			_ghost_whisper(-6.0)
			whisper_cd = 4.0
	elif not watched and not covered:
		search_clock = 0.0
		var speed := 0.42 + dread * 0.5
		ghost.global_position += to_player.normalized() * speed * dt
		# face the player as it drifts
		ghost.rotation.y = lerp_angle(ghost.rotation.y, atan2(to_player.x, to_player.z), minf(1.0, dt * 3.0))
	elif watched:
		# watched is a crawl, not a freeze: a hard stop creates a standoff where
		# the loom-lunge sequence can only happen off-screen. it keeps coming —
		# slowly — and the player watches the whole telegraph unfold.
		ghost.global_position += to_player.normalized() * (0.10 + dread * 0.08) * dt
		ghost.rotation.y = lerp_angle(ghost.rotation.y, atan2(to_player.x, to_player.z), minf(1.0, dt * 2.0))
		dread = minf(1.0, dread + dt * 0.05)
	whisper_cd = maxf(0.0, whisper_cd - dt)
	# contact: violent flash, shriek, and the figure is simply gone — back at the water
	var ndist: float = Vector3(ghost.global_position.x - pp.x, 0, ghost.global_position.z - pp.z).length()
	var hidden: bool = g.has_method("is_player_hidden") and g.is_player_hidden()
	# sound occlusion: walls between the player and the figure should swallow the
	# whisper — hearing it flat through plywood taught players audio means nothing
	# about position. throttled raycast, smoothed, applied as volume loss + a low
	# pitch droop which reads as muffling through walls.
	_occ_clock -= dt
	if _occ_clock <= 0.0:
		_occ_clock = 0.18
		var space = g.get_world_3d().direct_space_state if g.is_inside_tree() else null
		if space != null and is_instance_valid(ghost):
			var ear: Vector3 = pp + Vector3.UP * 1.4
			var mouth: Vector3 = ghost.global_position + Vector3.UP * 1.5
			var q := PhysicsRayQueryParameters3D.create(ear, mouth, 1)
			var hit: Dictionary = space.intersect_ray(q)
			var target_occ := 0.0
			if not hit.is_empty():
				var hp3: Vector3 = hit["position"]
				if hp3.distance_to(mouth) > 0.6:
					target_occ = 1.0
			occ = lerpf(occ, target_occ, 0.45)
	if ghost_voice != null and ghost_voice.playing:
		ghost_voice.volume_db = base_db - occ * 9.0
		ghost_voice.pitch_scale = base_pitch * (1.0 - occ * 0.16)
	# looming telegraph: inside 2.6m the figure halts and the whisper swells for
	# ~1.4s before contact is allowed — watched or not, the player gets a beat
	# to spin around, back off, or brace
	if ndist < 2.6 and not hidden:
		loom += dt
		# swelling whisper loop for the whole loom — a one-shot hiss is too easy to miss
		if not ghost_voice.playing:
			_ghost_whisper(-4.0 + minf(1.0, loom / 1.4) * 4.0)
		# the freeze window is the counter chance — but once the whisper has
		# swollen full the figure COMMITS: it lunges in, and only a landed swing
		# (which preempts the grab) saves the shoulder. before the fix it backed
		# off forever and the grab could only happen by the player walking in.
		if ndist < 2.1:
			if loom < 1.4:
				ghost.global_position -= to_player.normalized() * dt * 0.55
			else:
				ghost.global_position += to_player.normalized() * dt * 1.6
	else:
		loom = 0.0
	# evade grace or an active swing preempts the grab
	var evading: bool = g.p != null and g.p.has_method("is_evading") and g.p.is_evading()
	if ndist < 1.15 and not hidden and not evading and loom > 1.4 and g.get("swing_anim") != null and g.swing_anim <= 0.0:
		jumpscare(1.0, "grab")
		blood_flash(1.0)
		notify_hit(ghost.global_position)
		ghost.global_position = stalk_anchor
		g.inv.trust = maxi(0, g.inv.trust - 1)
		g.ui.say(g.t("เย็นแฉะแตะไหล่—หันไปทันแค่น้ำกระเพื่อม ความไว้ใจ -1","A wet cold touches your shoulder—you spin around to ripples only. Trust -1"))

var ghost_voice: AudioStreamPlayer3D = null
var whisper_cd := 0.0
var base_db := -8.0
var base_pitch := 1.0
var occ := 0.0
var _occ_clock := 0.0
var loom := 0.0
var search_clock := 0.0
var threat_angle := 0.0
var threat_intensity := 0.0
var damage_dir_t := 0.0
var damage_angle := 0.0

func notify_hit(from_pos: Vector3) -> void:
	damage_dir_t = 0.65
	if g != null and g.p != null and is_instance_valid(g.p):
		var rel: Vector3 = from_pos - g.p.global_position
		var fwd: Vector3 = Vector3(sin(g.p.yaw), 0.0, cos(g.p.yaw)) * -1.0
		var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
		damage_angle = atan2(right.dot(rel), fwd.dot(rel))

func tick(dt: float, stage: String, ghost_visible: bool, ghost_dist: float) -> void:
	stalk_tick(dt, stage)
	damage_dir_t = maxf(0.0, damage_dir_t - dt)
	# Directional threat arc from nearest active ghost or rushing encounter
	threat_intensity = 0.0
	if g != null and g.p != null and is_instance_valid(g.p):
		var t_src: Node3D = null
		if stage == "fight" and g.get("boatman_view") != null and is_instance_valid(g.boatman_view):
			t_src = g.boatman_view
			if g.get("boatman") != null and g.boatman.phase in ["warning", "sweep"]:
				threat_intensity = 0.85 if g.boatman.phase == "sweep" else 0.55
		elif ghost_visible and g.actors.has("ghost") and is_instance_valid(g.actors.ghost) and ghost_dist < 10.5:
			t_src = g.actors.ghost
			threat_intensity = clampf(1.0 - (ghost_dist - 1.8) / 8.7, 0.0, 1.0)
			if g.get("rush_state") != null and int(g.rush_state) > 0:
				threat_intensity = maxf(threat_intensity, 0.85)
		if t_src != null and threat_intensity > 0.01:
			var rel: Vector3 = t_src.global_position - g.p.global_position
			rel.y = 0.0
			if rel.length_squared() > 0.01:
				var fwd: Vector3 = Vector3(sin(g.p.yaw), 0.0, cos(g.p.yaw)) * -1.0
				var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
				threat_angle = atan2(right.dot(rel), fwd.dot(rel))
	# close whispers: the thing is near enough to hear breathing with you
	whisper_cd -= dt
	if ghost_visible and ghost_dist < 5.5 and whisper_cd <= 0.0:
		whisper_cd = randf_range(6.0, 11.0)
		_play_scare("whisper", -10.0 + (5.5 - ghost_dist) * 1.6)
	# dread targets by situation
	var target := 0.0
	var calm: bool = g.has_method("has_skill") and g.has_skill(2)
	if stage == "listen":
		target = 0.55
	elif stage in ["rally", "fight"]:
		target = 0.7
	elif stage in ["investigate", "compare", "decide"]:
		target = 0.22
	if calm:
		target *= 0.8
	if ghost_visible:
		target = maxf(target, 0.65)
	if ghost_dist < 7.0:
		target = maxf(target, 0.85 - ghost_dist * 0.05)
	var d_rate := 0.7
	if g != null and g.get("rpg") != null:
		d_rate *= g.rpg.dread_build_mult() if target > dread else g.rpg.dread_decay_mult()
	var holding_b: bool = g != null and g.p != null and bool(g.p.get("holding_breath"))
	if holding_b and target > dread:
		d_rate *= 0.30
	dread = lerpf(dread, target, minf(1.0, dt * d_rate))
	# vignette + pulse with heartbeat cadence + peripheral storm rain rim + dread grain
	if vig_rect and vig_rect.material:
		var pulse := 0.5 + 0.5 * sin(g.elapsed * (2.0 + dread * 4.0))
		var smat := vig_rect.material as ShaderMaterial
		smat.set_shader_parameter("strength", dread)
		smat.set_shader_parameter("pulse", pulse * dread)
		var red_m: bool = bool(g.get("reduced_motion")) if g != null else false
		var q_ok: bool = g.get("quality_step") != null and int(g.quality_step) > 0 and not red_m
		var rlvl: float = float(g.ambience.rain_level) if g.get("ambience") != null else 0.0
		smat.set_shader_parameter("storm_rim", (rlvl * 0.7 + dread * 0.3) if (q_ok and stage not in ["", "entry"]) else 0.0)
		smat.set_shader_parameter("grain_on", 0.0 if red_m else 1.0)
	# flash decay
	if flash_rect.color.a > 0.001:
		var c := flash_rect.color
		c.a = maxf(0.0, c.a - dt * 2.8)
		flash_rect.color = c
	# camera shake decay — small rotational noise so shots stay readable
	if g.view_cam and is_instance_valid(g.view_cam):
		# z-roll noise must be net-zero: the player controller resets rotation.x
		# every frame but never z, so unmanaged += noise random-walks into a
		# permanent tilt. restore last frame's offset before applying a new one.
		g.view_cam.rotation.z -= _znoise
		_znoise = 0.0
		if shake > 0.001:
			var s := shake * shake * 0.03
			g.view_cam.rotation.x += randf_range(-s, s) * dt * 60
			_znoise = randf_range(-s, s) * 0.6
			g.view_cam.rotation.z += _znoise
			shake = maxf(0.0, shake - dt * 1.9)
	# heartbeat volume follows dread; audible from 0.4 up (quieter while holding breath)
	var b_quiet := -12.0 if holding_b else 0.0
	if heartbeat.stream:
		if dread > 0.4:
			if not heartbeat.playing:
				heartbeat.play()
			heartbeat.volume_db = -26.0 + (dread - 0.4) * 30.0 + b_quiet
			heartbeat.pitch_scale = 0.9 + dread * 0.45
		else:
			heartbeat.volume_db = -80.0
	if dread > 0.62 and not holding_b and g != null and not g.ui.modal and g.canon == null and g.get("input_cfg") != null:
		_hb_rumble_cd -= dt
		if _hb_rumble_cd <= 0.0:
			var ht := clampf((dread - 0.62) / 0.38, 0.0, 1.0)
			_hb_rumble_cd = lerpf(1.35, 0.72, ht)
			g.input_cfg.rumble_pulse(lerpf(0.10, 0.26, ht), lerpf(0.15, 0.36, ht), 0.09, PackedInt32Array([28, 65, 42]), 0)
	else:
		_hb_rumble_cd = 0.0
	# fearful breathing close to terror
	if breath_player.stream:
		if dread > 0.72:
			if not breath_player.playing:
				breath_player.play()
			breath_player.volume_db = -24.0 + (dread - 0.72) * 38.0 + b_quiet
		else:
			breath_player.volume_db = -80.0
	# lamp flicker events while scared
	if flicker_left > 0.0:
		flicker_left -= dt
		if g.field_effect:
			g.field_effect.light_energy = maxf(0.05, g.field_effect.light_energy * (0.4 + randf() * 0.9))
	# ambient scares directed across Chapters 1-4 (no 6-whisper cap)
	respite = maxf(0.0, respite - dt)
	if dread < 0.3:
		since_calm += dt
	else:
		since_calm = maxf(0.0, since_calm - dt * 2.0)
	if respite <= 0.0:
		ambient_clock -= dt
	if ambient_clock <= 0.0:
		var pressure := clampf(since_calm / 45.0, 0.0, 1.0)
		ambient_clock = randf_range(24.0, 48.0) * (1.0 - pressure * 0.45)
		since_calm = 0.0
		if stage in ["listen", "act3", "ch2a2", "ch2a3", "ch3", "ch4"]:
			whisper_count += 1
			respite = maxf(respite, 18.0)
			var pick := randf()
			var key := "whisper" if pick < 0.48 else ("steps" if pick < 0.80 else "slam")
			_play_scare(key, -14.0 + pressure * 3.0)
			dread = minf(1.0, dread + 0.12)
		elif stage in ["investigate", "compare", "ch2a1"] and randf() < 0.45 + pressure * 0.25:
			respite = maxf(respite, 18.0)
			_play_scare("slam" if randf() < 0.45 else "whisper", -18.0 + pressure * 3.0)
			dread = minf(1.0, dread + 0.06)
