extends Node
## Web: the host's browser owns the room via the static PeerJS bridge.
## Native: an explicit WebSocket endpoint is required for integration tests.
## Membership and game start always await real confirmations.
signal status_changed(value: String)
signal room_changed()
signal game_started()
signal failed(code: String, message: String)
signal disconnected(reason: String)
signal pose_received(id: String, pose: Dictionary)
signal state_received(snapshot: Dictionary)
signal intent_received(id: String, action: String, data: Dictionary)

const TIMEOUT_MS := 12000
const MAX_WIRE := 32768
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var status := "idle"
var self_id := ""
var room_code := ""
var host_id := ""
var players: Array = []
var started := false
var endpoint := ""
var _browser_session: Variant = null
var _bridge_lookup_ms := 0
var _socket: WebSocketPeer
var _hello: Dictionary
var _deadline := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if endpoint.is_empty() and ProjectSettings.has_setting("monsoon/network/relay_url"):
		configure(str(ProjectSettings.get_setting("monsoon/network/relay_url")))
	if endpoint.is_empty() and ProjectSettings.has_setting("monsoon/online/relay_url"):
		configure(str(ProjectSettings.get_setting("monsoon/online/relay_url")))

func configure(url: String) -> bool:
	if status != "idle":
		return false
	endpoint = ""
	var regex := RegEx.new()
	regex.compile("^wss://[A-Za-z0-9.-]+(:[0-9]{1,5})?(/[A-Za-z0-9/._~-]*)?$|^ws://(127[.]0[.]0[.]1|localhost|\\[::1\\])(:[0-9]{1,5})?(/[A-Za-z0-9/._~-]*)?$")
	if regex.search(url) == null:
		return false
	endpoint = url
	return true

func is_host() -> bool:
	return not self_id.is_empty() and self_id == host_id

func create_room(nickname: String) -> bool:
	return _begin({"type":"create", "name":nickname.strip_edges()})

func join_room(code: String, nickname: String) -> bool:
	var key := code.strip_edges().to_upper()
	if not _code_ok(key):
		return _reject("invalid_code", "Enter a six-character room code.")
	return _begin({"type":"join", "name":nickname.strip_edges(), "code":key})

func _code_ok(value: String) -> bool:
	if value.length() != 6:
		return false
	for c in value:
		if c not in ALPHABET:
			return false
	return true

func _begin(hello: Dictionary) -> bool:
	if status != "idle":
		return _reject("busy", "Leave your current room first.")
	if not OS.has_feature("web") and endpoint.is_empty():
		return _reject("not_configured", "Online rooms are unavailable in this build.")
	var nickname: String = hello.name
	if nickname.is_empty() or nickname.length() > 24 or nickname != nickname.strip_escapes():
		return _reject("invalid_name", "Enter a nickname of 1–24 characters.")
	if OS.has_feature("web"):
		# Only initialize network activity after the user's Create/Join action.
		_hello = hello
		_bridge_lookup_ms = 0
		_deadline = Time.get_ticks_msec() + TIMEOUT_MS
		_set_status("connecting")
		return true
	var peer := WebSocketPeer.new()
	peer.inbound_buffer_size = 262144
	peer.outbound_buffer_size = 131072
	if peer.connect_to_url(endpoint) != OK:
		return _reject("connect_failed", "Could not connect to the room service.")
	_socket = peer
	_hello = hello
	_deadline = Time.get_ticks_msec() + TIMEOUT_MS
	_set_status("connecting")
	return true

func _set_status(value: String) -> void:
	if status != value:
		status = value
		status_changed.emit(value)

func _reject(code: String, message: String) -> bool:
	failed.emit(code, message)
	return false

func _reset() -> void:
	var session: Variant = _browser_session
	_browser_session = null
	if session != null:
		session.close()
	var peer := _socket
	_socket = null
	if peer != null and peer.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		peer.close(1000, "Leave")
	_hello = {}
	self_id = ""
	host_id = ""
	room_code = ""
	players = []
	started = false
	_set_status("idle")
	room_changed.emit()

func leave_room() -> void:
	_reset()

func _exit_tree() -> void:
	if _browser_session != null:
		_browser_session.close()
		_browser_session = null
	if _socket != null:
		_socket.close()

func _problem(code: String, message: String) -> void:
	var had_room := not self_id.is_empty()
	_reset()
	if had_room:
		disconnected.emit(message)
	else:
		failed.emit(code, message)

func _process(_dt: float) -> void:
	if OS.has_feature("web"):
		if status != "idle":
			_poll_browser()
		return
	var peer := _socket
	if peer == null:
		return
	peer.poll()
	if self_id.is_empty() and Time.get_ticks_msec() >= _deadline:
		_problem("timeout", "The room service did not reply. Try again.")
		return
	match peer.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if status == "connecting":
				if not _send(_hello):
					_problem("connect_failed", "Could not reach the room service.")
					return
				_set_status("joining")
			for i in mini(peer.get_available_packet_count(), 64):
				if _socket != peer:
					break
				var bytes := peer.get_packet()
				if bytes.size() > MAX_WIRE or not peer.was_string_packet():
					continue
				var packet: Variant = JSON.parse_string(bytes.get_string_from_utf8())
				if packet is Dictionary:
					_receive(packet)
		WebSocketPeer.STATE_CLOSED:
			_problem("disconnected", "The room connection closed.")

func _poll_browser() -> void:
	var now := Time.get_ticks_msec()
	if _browser_session == null:
		if now >= _deadline:
			_problem("browser_unavailable", "The browser room module did not load. Reload and try again.")
			return
		# A slow optional script must never freeze or block single-player.
		if now < _bridge_lookup_ms:
			return
		_bridge_lookup_ms = now + 200
		var js := Engine.get_singleton("JavaScriptBridge")
		if js == null:
			return
		var factory: Variant = js.get_interface("MonsoonPeer")
		if factory == null:
			return
		_browser_session = factory.create()
		if _browser_session == null:
			_problem("browser_unavailable", "This browser cannot open peer-to-peer rooms.")
			return
		_deadline = now + 16000
		_set_status("joining")
		if not _send(_hello):
			_problem("connect_failed", "Could not begin a browser room connection.")
			return
	var session: Variant = _browser_session
	for i in 64:
		# Drain terminal errors before isOpen(), so reasons aren't overwritten.
		if _browser_session != session:
			return
		var wire: Variant = session.poll()
		if not wire is String or wire.is_empty():
			break
		if wire.to_utf8_buffer().size() <= MAX_WIRE:
			var packet: Variant = JSON.parse_string(wire)
			if packet is Dictionary:
				_receive(packet)
	if _browser_session != session:
		return
	if not session.isOpen():
		_problem("disconnected", "The room connection closed.")
	elif self_id.is_empty() and now >= _deadline:
		_problem("timeout", "Could not reach the room. Check the code and connection, then try again.")

func _send(packet: Dictionary) -> bool:
	var wire := JSON.stringify(packet)
	if wire.to_utf8_buffer().size() > MAX_WIRE:
		return false
	if _browser_session != null:
		var result: Variant = _browser_session.send(wire)
		return result == null or (typeof(result) == TYPE_BOOL and result)
	if _socket == null or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	return _socket.send_text(wire) == OK

func _known(id: String, roster: Array) -> bool:
	for member in roster:
		if member is Dictionary and member.get("id") == id:
			return true
	return false

func _valid_roster(roster: Variant, host: Variant, own: Variant) -> bool:
	if not (roster is Array and host is String and own is String) or host.is_empty() or own.is_empty():
		return false
	if roster.is_empty() or roster.size() > 4:
		return false
	var seen := {}
	for p in roster:
		if not p is Dictionary or not p.get("name") is String or not p.get("id") is String:
			return false
		if p.id.is_empty() or seen.has(p.id):
			return false
		seen[p.id] = true
	return seen.has(host) and seen.has(own)

func _started() -> void:
	if started:
		return
	started = true
	_set_status("playing")
	game_started.emit()

func _receive(p: Dictionary) -> void:
	match p.get("type", ""):
		"disconnect":
			_problem("disconnected", str(p.get("message", "The room connection closed.")).left(160))
		"error":
			var code := str(p.get("code", "room_error")).left(64)
			var message := str(p.get("message", "Room request failed.")).left(160)
			if self_id.is_empty() or code in ["host_left","expired"]:
				_problem(code, message)
			else:
				failed.emit(code, message)
		"welcome":
			if status != "joining" or not _valid_roster(p.get("players"),p.get("host"),p.get("id")) or not _code_ok(str(p.get("code",""))):
				_problem("protocol", "The room service returned an invalid welcome.")
				return
			self_id = p.id
			room_code = p.code
			host_id = p.host
			players = p.players
			_set_status("lobby")
			room_changed.emit()
			if p.get("started") == true:
				_started()
		"room":
			if self_id.is_empty() or not _valid_roster(p.get("players"),p.get("host"),self_id):
				return
			host_id = p.host
			players = p.players
			room_changed.emit()
			if p.get("started") == true:
				_started()
		"start":
			if not self_id.is_empty():
				_started()
		"pose":
			var id := str(p.get("id",""))
			if started and id != self_id and _known(id,players) and _valid_pose(p):
				pose_received.emit(id,{"x":p.x,"y":p.y,"z":p.z,"yaw":p.yaw})
		"state":
			if started and not is_host() and p.get("id",host_id) == host_id and p.get("snapshot") is Dictionary:
				state_received.emit(p.snapshot)
		"intent":
			var id := str(p.get("id",""))
			if started and is_host() and id != self_id and _known(id,players) and p.get("action") is String and p.get("data") is Dictionary:
				intent_received.emit(id,p.action,p.data)

func _valid_pose(p: Dictionary) -> bool:
	for key in ["x","y","z","yaw"]:
		if typeof(p.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(p[key])) or absf(float(p[key])) > (3600.0 if key == "yaw" else 100000.0):
			return false
	return true

func start_game() -> bool:
	return status == "lobby" and is_host() and _send({"type":"start"})

func send_pose(x: float, y: float, z: float, yaw: float) -> bool:
	var packet := {"type":"pose","x":x,"y":y,"z":z,"yaw":yaw}
	return started and _valid_pose(packet) and _send(packet)

func send_state(snapshot: Dictionary) -> bool:
	return started and is_host() and _send({"type":"state","snapshot":snapshot})

func send_intent(action: String, data: Dictionary = {}) -> bool:
	return started and not is_host() and not action.is_empty() and action.length() <= 80 and _send({"type":"intent","action":action,"data":data})
