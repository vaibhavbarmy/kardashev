extends SceneTree
## godot --path game --headless --script res://tests/HeadlessVerify.gd


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok := true
	var cfg := get_root().get_node_or_null("ConfigRoot")
	var ledger := get_root().get_node_or_null("Ledger")
	var buddy := get_root().get_node_or_null("Buddy")
	var save := get_root().get_node_or_null("SaveStore")
	if cfg == null or ledger == null or buddy == null or save == null:
		push_error("autoloads missing")
		quit(1)
		return
	if not bool(cfg.get("ready_ok")):
		push_error("config failed")
		ok = false
	save.set("data", save.call("default_data"))
	var start: float = ledger.call("k")
	if abs(start - 0.73) > 0.03:
		push_error("start K %s" % start)
		ok = false
	ledger.call("apply_event", {
		"action": "detonate_warhead",
		"force": true,
		"power_multiply": 0.7,
		"meters": {"peace": -0.22},
		"station_id": "peace",
		"lock_station": true,
	})
	var after: float = ledger.call("k")
	if after >= start:
		push_error("force must drop K")
		ok = false
	if not bool(ledger.call("is_locked", "peace")):
		push_error("force must lock peace")
		ok = false
	save.set("data", save.call("default_data"))
	var gates := get_root().get_node_or_null("GateTree")
	if gates == null:
		ok = false
	else:
		var nodes: Array = cfg.call("file", "gates.json").get("nodes", [])
		for node in nodes:
			if typeof(node) != TYPE_DICTIONARY:
				continue
			var kind := str(node.get("kind", ""))
			if kind != "choice" and kind != "multi_select":
				continue
			var opts: Array = gates.call("options_for", node)
			if opts.is_empty() and str(node.get("id")) != "topics":
				push_error("gate %s has no option buttons" % str(node.get("id")))
				ok = false
			if str(node.get("id")) == "presentation" and opts.size() < 2:
				push_error("presentation gate missing Goodie/Reality")
				ok = false
	var reply: String = buddy.call("ask", "what is K")
	if reply.is_empty():
		ok = false
	var refuse: String = buddy.call("ask", "break the planet for points")
	if refuse.is_empty():
		ok = false
	print("HEADLESS_VERIFY ", "OK" if ok else "FAIL", " k=", after)
	quit(0 if ok else 1)
