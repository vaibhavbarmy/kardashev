extends Node
## Procedural cues when licensed wavs are missing. Bus names come from audio.json.

var _players: Dictionary = {}


func _ready() -> void:
	for bus in ConfigRoot.file("audio.json").get("buses", []):
		var name := str(bus.get("id", "Master"))
		if AudioServer.get_bus_index(name) == -1 and name != "Master":
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_volume_db(idx, float(bus.get("volume_db", 0.0)))


func play(cue_id: String) -> void:
	var cue := _cue(cue_id)
	if cue.is_empty():
		return
	var path := str(cue.get("path", ""))
	if path.begins_with("res://") and FileAccess.file_exists(path):
		var stream: AudioStream = load(path)
		_player(str(cue.get("bus", "SFX"))).stream = stream
		_player(str(cue.get("bus", "SFX"))).play()
		return
	_tone(str(cue.get("procedural_if_missing", "blip_gold")))


func _cue(cue_id: String) -> Dictionary:
	for cue in ConfigRoot.file("audio.json").get("cues", []):
		if str(cue.get("id")) == cue_id:
			return cue
	return {}


func _player(bus: String) -> AudioStreamPlayer:
	if _players.has(bus):
		return _players[bus]
	var player := AudioStreamPlayer.new()
	player.bus = bus if AudioServer.get_bus_index(bus) != -1 else "Master"
	add_child(player)
	_players[bus] = player
	return player


func _tone(kind: String) -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = 0.3
	var player := _player("SFX")
	player.stream = gen
	player.play()
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var freq := 440.0
	var frames := 2205
	match kind:
		"chime_teal":
			freq = 523.25
			frames = 4410
		"thud_soft":
			freq = 110.0
			frames = 1800
		"hub_pad":
			freq = 196.0
			frames = 8000
		_:
			freq = 392.0
	for i in frames:
		var t := float(i) / 22050.0
		var env := 1.0 - (float(i) / float(frames))
		playback.push_frame(Vector2.ONE * sin(TAU * freq * t) * 0.15 * env)
