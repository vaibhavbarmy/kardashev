extends Node
## WebSocket client. Server is authority. No free-text chat.

signal connected
signal disconnected
signal message_received(payload: Dictionary)
signal share_code_ready(code: String)

var peer: WebSocketPeer = WebSocketPeer.new()
var _active: bool = false
var last_share: String = ""


func endpoint() -> String:
	var multi: Dictionary = ConfigRoot.file("multiplayer.json")
	if OS.has_feature("editor") or OS.is_debug_build():
		return str(multi.get("urls", {}).get("local", "ws://127.0.0.1:8080/ws"))
	return str(multi.get("urls", {}).get("prod", "wss://kardashev-civilisation.fly.dev/ws"))


func connect_authority() -> Error:
	if str(SaveStore.data.get("social", "solo")) == "solo":
		return ERR_UNAVAILABLE
	var err := peer.connect_to_url(endpoint())
	if err == OK:
		_active = true
	return err


func send_packet(payload: Dictionary) -> void:
	payload["v"] = int(ConfigRoot.file("multiplayer.json").get("protocol_version", 1))
	if _active:
		peer.send_text(JSON.stringify(payload))


func request_share_code() -> String:
	if last_share.is_empty():
		last_share = _local_code()
		SaveStore.data["share_code"] = last_share
		SaveStore.save_game()
	send_packet({"t": "share_create", "code": last_share, "scope": Score.scope_key(), "k": Ledger.k()})
	share_code_ready.emit(last_share)
	return last_share


func submit_score(entry: Dictionary) -> void:
	send_packet({"t": "score_submit", "entry": entry, "scope": Score.scope_key()})


func send_emote(emote_id: String) -> void:
	send_packet({"t": "emote", "id": emote_id})


func _process(_delta: float) -> void:
	if not _active:
		return
	peer.poll()
	var state := peer.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		while peer.get_available_packet_count() > 0:
			var text := peer.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(text)
			if typeof(parsed) == TYPE_DICTIONARY:
				_handle(parsed as Dictionary)
	elif state == WebSocketPeer.STATE_CLOSED:
		_active = false
		disconnected.emit()


func _handle(payload: Dictionary) -> void:
	var kind := str(payload.get("t", ""))
	if kind == "welcome":
		connected.emit()
	elif kind == "share_code":
		last_share = str(payload.get("code", last_share))
		share_code_ready.emit(last_share)
	message_received.emit(payload)


func _local_code() -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for i in 6:
		code += alphabet[randi() % alphabet.length()]
	return code
