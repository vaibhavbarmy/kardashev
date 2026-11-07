extends Node
## Offline field notes + guardrails. Live LLM only with a parent key later.

signal replied(text: String)


func ask(text: String) -> String:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		var empty := I18n.t("buddy.empty")
		replied.emit(empty)
		return empty
	var refuse := _guard(cleaned)
	if not refuse.is_empty():
		replied.emit(refuse)
		return refuse
	var hit := _faq(cleaned)
	if hit.is_empty():
		hit = I18n.t("buddy.off_goal") if _looks_off_goal(cleaned) else I18n.t("buddy.empty")
	replied.emit(hit)
	return hit


func _guard(text: String) -> String:
	var lowered := text.to_lower()
	for guard_id in ConfigRoot.collection("guardrails").keys():
		var guard: Dictionary = ConfigRoot.item("guardrails", str(guard_id))
		for needle in guard.get("match", []):
			if lowered.contains(str(needle).to_lower()):
				var key := str(guard.get("refuse_i18n", "buddy.off_goal"))
				return I18n.t(key)
	return ""


func _faq(text: String) -> String:
	var lowered := text.to_lower()
	for know_id in ConfigRoot.collection("knowledge").keys():
		var pack: Dictionary = ConfigRoot.item("knowledge", str(know_id))
		if not pack.has("entries"):
			continue
		for entry in pack.get("entries", []):
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			for needle in entry.get("match", []):
				if lowered.contains(str(needle).to_lower()):
					return I18n.t(str(entry.get("answer_i18n")))
	return ""


func _looks_off_goal(text: String) -> bool:
	var lowered := text.to_lower()
	return lowered.contains("nuke") or lowered.contains("conquer") or lowered.contains("for points")
