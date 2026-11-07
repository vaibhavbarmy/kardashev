extends Node
## Planetary Energy Ledger. K = (log10(P) - 6) / 10. Force drops K.

signal changed(snapshot: Dictionary)

const METER_KEYS: Array[String] = ["energy", "peace", "fair_share", "habitat", "health", "kinship"]


func snapshot() -> Dictionary:
	return (SaveStore.data.get("ledger", {}) as Dictionary).duplicate(true)


func k() -> float:
	var power: float = maxf(power_watts(), 1.000001)
	return (log(power) / log(10.0) - 6.0) / 10.0


func power_watts() -> float:
	return float(snapshot().get("power_watts", 1.995262314968879e13))


func meter(name: String) -> float:
	var meters: Dictionary = snapshot().get("meters", {})
	return clampf(float(meters.get(name, 0.0)), 0.0, 1.0)


func is_locked(station_id: String) -> bool:
	var locks: Array = snapshot().get("locks", [])
	return locks.has(station_id)


func apply_event(event: Dictionary) -> Dictionary:
	var ledger: Dictionary = snapshot()
	var force_list: Array = ConfigRoot.file("scoring.json").get("force_actions", [])
	var action := str(event.get("action", ""))
	var is_force := bool(event.get("force", false)) or force_list.has(action)
	var power := float(ledger.get("power_watts", 1.995262314968879e13))
	var multiply := float(event.get("power_multiply", 1.0))
	if multiply != 1.0:
		power = max(power * multiply, 1.0e9)
	if event.has("power_add"):
		power = max(power + float(event.get("power_add")), 1.0e9)
	ledger["power_watts"] = power
	var meters: Dictionary = ledger.get("meters", {})
	var meter_delta: Dictionary = event.get("meters", {})
	for key in meter_delta.keys():
		meters[key] = clampf(float(meters.get(key, 0.0)) + float(meter_delta[key]), 0.0, 1.0)
	ledger["meters"] = meters
	var locks: Array = ledger.get("locks", []).duplicate()
	var lock_floor := float(ConfigRoot.file("scoring.json").get("lock_station_if_meter_below", 0.15))
	var just_locked: Array[String] = []
	if bool(event.get("lock_station", false)) and event.has("station_id"):
		var sid := str(event.get("station_id"))
		if not locks.has(sid):
			locks.append(sid)
		just_locked.append(sid)
	for station_id in ConfigRoot.collection("stations").keys():
		var station: Dictionary = ConfigRoot.item("stations", str(station_id))
		var sid := str(station_id)
		for meter_name in station.get("meters", []):
			if float(meters.get(meter_name, 1.0)) < lock_floor:
				if not locks.has(sid):
					locks.append(sid)
			elif locks.has(sid) and not just_locked.has(sid) and float(meters.get(meter_name, 1.0)) >= lock_floor + 0.1:
				locks.erase(sid)
	ledger["locks"] = locks
	if is_force:
		ledger["last_force"] = action
	SaveStore.data["ledger"] = ledger
	SaveStore.save_game()
	var snap := snapshot()
	changed.emit(snap)
	return snap


func apply_game_result(game_cfg: Dictionary, cleared: bool, force: bool) -> Dictionary:
	var payload: Dictionary = {}
	if force and game_cfg.has("ledger_on_force"):
		payload = (game_cfg.get("ledger_on_force", {}) as Dictionary).duplicate(true)
		payload["force"] = true
	elif cleared and game_cfg.has("ledger_on_clear"):
		payload = (game_cfg.get("ledger_on_clear", {}) as Dictionary).duplicate(true)
		payload["force"] = false
	else:
		return snapshot()
	payload["station_id"] = str(game_cfg.get("station_id", ""))
	return apply_event(payload)
