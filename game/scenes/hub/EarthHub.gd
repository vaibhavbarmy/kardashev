extends Control

const ThemeKit := preload("res://scripts/ui/ThemeKit.gd")

@onready var _meters: VBoxContainer = %Meters
@onready var _stations: VBoxContainer = %Stations
@onready var _k_label: Label = %KLabel
@onready var _buddy_box: VBoxContainer = %BuddyBox


func _ready() -> void:
	theme = ThemeKit.theme()
	RenderingServer.set_default_clear_color(ConfigRoot.color("void"))
	I18n.set_locale(str(SaveStore.data.get("locale", "en")))
	if I18n.is_rtl():
		_stations.alignment = BoxContainer.ALIGNMENT_END
	_rebuild()
	Ledger.changed.connect(func(_s: Dictionary) -> void: _rebuild())


func _rebuild() -> void:
	_k_label.text = "%s  %.3f" % [I18n.t("hub.k"), Ledger.k()]
	_fill_meters()
	_fill_stations()
	_fill_buddy()
	if Ledger.k() >= 0.999:
		_show_threshold()


func _fill_meters() -> void:
	for child in _meters.get_children():
		child.queue_free()
	_meters.add_child(ThemeKit.muted(I18n.t("hub.ledger")))
	for key in ["energy", "peace", "fair_share", "habitat", "health", "kinship"]:
		var row := HBoxContainer.new()
		var name := ThemeKit.label(I18n.t("hub.%s" % key), 14)
		name.custom_minimum_size.x = 110
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 1
		bar.value = Ledger.meter(key)
		bar.custom_minimum_size = Vector2(160, 14)
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = ConfigRoot.color("earth_teal" if Ledger.meter(key) >= 0.35 else "mars_rust")
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(name)
		row.add_child(bar)
		_meters.add_child(row)


func _fill_stations() -> void:
	for child in _stations.get_children():
		child.queue_free()
	_stations.add_child(ThemeKit.title(I18n.t("app.name")))
	_stations.add_child(ThemeKit.muted(I18n.t("app.tagline")))
	var order := ["energy", "peace", "habitat", "health", "fair_share", "knowledge", "kinship"]
	for station_id in order:
		var station: Dictionary = ConfigRoot.item("stations", station_id)
		if station.is_empty():
			continue
		var playable := bool(station.get("playable", false))
		var locked := Ledger.is_locked(station_id) or not _chapter_open(station)
		var label := I18n.t(str(station.get("i18n_title", station_id)))
		var btn := ThemeKit.button(label)
		if not playable:
			btn.disabled = true
			btn.text = "%s — %s" % [label, I18n.t("hub.stub")]
		elif locked:
			btn.disabled = true
			btn.text = "%s — %s" % [label, I18n.t("hub.locked")]
		else:
			btn.pressed.connect(func() -> void:
				Sfx.play("ui_confirm")
				App.go_station(station_id)
			)
		_stations.add_child(btn)
		_stations.add_child(ThemeKit.muted(I18n.t(str(station.get("i18n_blurb", "")))))
	var share := ThemeKit.button(I18n.t("hub.share"))
	share.pressed.connect(_on_share)
	_stations.add_child(share)
	var board := ThemeKit.button(I18n.t("hub.board"))
	board.pressed.connect(_on_board)
	_stations.add_child(board)
	var motion := ThemeKit.button(I18n.t("hub.reduced_motion"))
	motion.pressed.connect(func() -> void:
		SaveStore.data["reduced_motion"] = not bool(SaveStore.data.get("reduced_motion", false))
		SaveStore.save_game()
	)
	_stations.add_child(motion)
	for egg_id in App.maybe_unlock_eggs():
		var egg_btn := ThemeKit.button(I18n.t(str(ConfigRoot.item("eggs", egg_id).get("i18n_title", egg_id))))
		egg_btn.pressed.connect(func() -> void: App.go_egg(egg_id))
		_stations.add_child(egg_btn)


func _chapter_open(station: Dictionary) -> bool:
	var chapter_id := str(station.get("unlocks_from_chapter", ""))
	if chapter_id.is_empty() or bool(station.get("stub", false)):
		return bool(station.get("playable", false))
	for chapter in ConfigRoot.file("story.json").get("chapters", []):
		if str(chapter.get("id")) != chapter_id:
			continue
		for req in chapter.get("requires_stations", []):
			if not (SaveStore.data.get("stations_cleared", []) as Array).has(str(req)):
				return false
	return true


func _fill_buddy() -> void:
	for child in _buddy_box.get_children():
		child.queue_free()
	_buddy_box.add_child(ThemeKit.muted(I18n.t("hub.buddy")))
	var input := LineEdit.new()
	input.placeholder_text = I18n.t("buddy.prompt")
	input.custom_minimum_size = Vector2(280, 44)
	var ask := ThemeKit.button(I18n.t("buddy.send"))
	var reply := ThemeKit.label(I18n.t("buddy.empty"), 14, "text_muted")
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.custom_minimum_size.x = 280
	ask.pressed.connect(func() -> void:
		reply.text = Buddy.ask(input.text)
		input.text = ""
	)
	_buddy_box.add_child(input)
	_buddy_box.add_child(ask)
	_buddy_box.add_child(reply)
	for emote in ConfigRoot.file("emotes.json").get("presets", []):
		var ebtn := ThemeKit.button(I18n.t(str(emote.get("i18n"))))
		var eid := str(emote.get("id"))
		ebtn.pressed.connect(func() -> void: NetSession.send_emote(eid))
		_buddy_box.add_child(ebtn)


func _on_share() -> void:
	var code := NetSession.request_share_code()
	DisplayServer.clipboard_set(code)
	_stations.add_child(ThemeKit.muted("%s %s" % [I18n.t("share.copied"), code]))


func _on_board() -> void:
	for child in _stations.get_children():
		if child is Label and (child as Label).text.begins_with("#"):
			child.queue_free()
	_stations.add_child(ThemeKit.label(I18n.t("board.title"), 18, "solar_gold"))
	var rows := Score.scoped_board()
	if rows.is_empty():
		_stations.add_child(ThemeKit.muted(I18n.t("board.empty")))
		return
	var i := 1
	for row in rows:
		_stations.add_child(ThemeKit.muted("#%d  %s  %s" % [i, str(row.get("game_id")), str(row.get("points"))]))
		i += 1


func _show_threshold() -> void:
	_stations.add_child(ThemeKit.title(I18n.t("end.threshold")))
