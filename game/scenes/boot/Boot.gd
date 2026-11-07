extends Control
## Gate tree walker. Options come from config, not match/case on topic names.

const ThemeKit := preload("res://scripts/ui/ThemeKit.gd")

@onready var _root: VBoxContainer = %Root


func _ready() -> void:
	theme = ThemeKit.theme()
	RenderingServer.set_default_clear_color(ConfigRoot.color("void"))
	if "--headless" in OS.get_cmdline_args() or "--verify" in OS.get_cmdline_user_args():
		print("BOOT_READY verify")
		_verify_and_quit()
		return
	if not ConfigRoot.ready_ok:
		_show_error()
		return
	if bool(SaveStore.data.get("gates_done", false)):
		I18n.set_locale(str(SaveStore.data.get("locale", "en")))
		App.go_hub()
		return
	I18n.set_locale(str(SaveStore.data.get("locale", "en")))
	_render()


func _show_error() -> void:
	_clear()
	_root.add_child(ThemeKit.title(I18n.t("app.name")))
	_root.add_child(ThemeKit.label(ConfigRoot.error_message))


func _render() -> void:
	_clear()
	var node := GateTree.current()
	if node.is_empty():
		_show_error()
		return
	_root.add_child(ThemeKit.title(I18n.t(str(node.get("i18n_title", "app.name")))))
	_root.add_child(ThemeKit.muted(I18n.t(str(node.get("i18n_body", "app.tagline")))))
	var kind := str(node.get("kind", "info"))
	if kind == "done":
		var go := ThemeKit.button(I18n.t("gate.ready.go"))
		go.pressed.connect(_on_ready_pressed)
		_root.add_child(go)
		return
	if kind == "info":
		var nxt := ThemeKit.button(I18n.t("gate.boot.continue"))
		nxt.pressed.connect(_advance)
		_root.add_child(nxt)
		return
	var options := GateTree.options_for(node)
	if options.is_empty():
		_root.add_child(ThemeKit.muted(I18n.t("gate.empty_options")))
	if kind == "multi_select":
		var none := ThemeKit.button(I18n.t("gate.topics.none"))
		none.pressed.connect(func() -> void:
			GateTree.apply_choice(str(node.get("save_key", "")), [])
			_advance()
		)
		_root.add_child(none)
	for option in options:
		_root.add_child(_option_button(node, option, kind == "multi_select"))
	if GateTree.cursor != str(ConfigRoot.file("gates.json").get("root", "boot")):
		var back := ThemeKit.button(I18n.t("gate.back"))
		back.pressed.connect(func() -> void:
			GateTree.go_back()
			_render()
		)
		_root.add_child(back)


func _option_button(node: Dictionary, option: Dictionary, as_list: bool) -> Button:
	var option_id := str(option.get("id"))
	var label_key := str(option.get("i18n", ""))
	var text := str(option.get("label", ""))
	if text.is_empty():
		text = I18n.t(label_key) if not label_key.is_empty() else option_id
	var blurb_key := str(option.get("blurb", ""))
	if not blurb_key.is_empty():
		text = "%s\n%s" % [text, I18n.t(blurb_key)]
	var btn := ThemeKit.button(text)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.pressed.connect(func() -> void:
		var save_key := str(node.get("save_key", ""))
		if as_list:
			GateTree.apply_choice(save_key, [option_id])
		else:
			GateTree.apply_choice(save_key, option_id)
		_advance()
	)
	return btn


func _advance() -> void:
	Sfx.play("ui_confirm")
	GateTree.advance()
	if GateTree.is_ready() and str(GateTree.current().get("kind")) == "done":
		_render()
		return
	_render()


func _on_ready_pressed() -> void:
	SaveStore.data["gates_done"] = true
	SaveStore.save_game()
	Sfx.play("align")
	App.go_hub()


func _clear() -> void:
	for child in _root.get_children():
		child.queue_free()


func _verify_and_quit() -> void:
	var ok := ConfigRoot.ready_ok
	ok = ok and abs(Ledger.k() - 0.73) < 0.02
	var before := Ledger.k()
	Ledger.apply_event({"action": "detonate_warhead", "force": true, "power_multiply": 0.7, "meters": {"peace": -0.2}})
	ok = ok and Ledger.k() < before
	SaveStore.data = SaveStore.default_data()
	print("HEADLESS_VERIFY ", "OK" if ok else "FAIL", " k=", Ledger.k())
	get_tree().quit(0 if ok else 1)
