extends Node
## Browser-only transport. Gameplay must still validate role, position, damage & progression.
signal net_event(kind: String, sender: String, data: Dictionary)
signal status(info: String)

var _bridge: JavaScriptObject

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_bridge = JavaScriptBridge.get_interface("MonsoonRoom")
	set_process(_bridge != null)

func _process(_dt: float) -> void:
	var raw := str(_bridge.poll())
	if raw.is_empty():
		return
	var decoded: Variant = JSON.parse_string(raw)
	if not decoded is Array:
		return
	for entry: Variant in decoded:
		if entry is Dictionary and entry.get("d") is Dictionary:
			var kind := str(entry.get("k", ""))
			if kind == "_status":
				status.emit(str(entry.d.get("message", "")))
			else:
				net_event.emit(kind, str(entry.get("s", "")), entry.d)

func supported() -> bool:
	return _bridge != null

func host_room() -> void:
	if _bridge: _bridge.hostRoom()
	else: status.emit("Browser co-op is unavailable here. Open the Web edition or play solo.")

func join_room(code: String) -> void:
	if _bridge: _bridge.joinRoom(code.strip_edges().to_upper())
	else: status.emit("Join is available in the Web edition.")

func copy_link() -> void:
	if _bridge: _bridge.copyLink()
	else: status.emit("Open a Web room to share an invite.")

func leave() -> void:
	if _bridge: _bridge.leave()

func send(kind: String, data: Dictionary, peer_id: String = "") -> bool:
	if not _bridge: return false
	return bool(_bridge.send(kind, JSON.stringify(data), peer_id))

func invite_code() -> String:
	return str(_bridge.inviteCode()) if _bridge else ""

func invite_link() -> String:
	return str(_bridge.inviteLink()) if _bridge else ""

func state_name() -> String:
	return str(_bridge.stateName()) if _bridge else "idle"

func is_host() -> bool:
	return bool(_bridge.isHost()) if _bridge else false

func online() -> bool:
	return bool(_bridge.online()) if _bridge else false

func self_id() -> String:
	return str(_bridge.selfId()) if _bridge else ""

func count() -> int:
	return int(_bridge.count()) if _bridge else 0

func _exit_tree() -> void:
	if _bridge: _bridge.leave()
