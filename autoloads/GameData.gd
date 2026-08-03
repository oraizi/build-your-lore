extends Node

const SAVE_PATH := "user://save.json"

var leader_name:  String = "Commandant"
var faction_id:   String = ""
var onboarding_done: bool = false

var last_battle_winner:      String = ""
var last_battle_opp_faction: String = ""
var last_battle_opp_morale:  float  = 50.0
var pending_carry_over:      Dictionary = {}

# ── Save / Load ────────────────────────────────────────────────────
func save() -> void:
	var data := {
		"leader_name":       leader_name,
		"faction_id":        faction_id,
		"onboarding_done":   onboarding_done,
		"personality":       PersonalitySystem.to_dict(),
		"reputation":        ReputationSystem.to_dict(),
		"pending_carry_over": pending_carry_over,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var txt := f.get_as_text()
	f.close()
	var result: Variant = JSON.parse_string(txt)
	if not result is Dictionary:
		return false
	var data: Dictionary = result
	leader_name     = str(data.get("leader_name",     "Commandant"))
	faction_id      = str(data.get("faction_id",      ""))
	onboarding_done = bool(data.get("onboarding_done", false))
	if data.has("personality"):
		PersonalitySystem.from_dict(data["personality"])
	if data.has("reputation"):
		ReputationSystem.from_dict(data["reputation"])
	if data.has("pending_carry_over"):
		pending_carry_over = data["pending_carry_over"]
	return true

func reset() -> void:
	leader_name          = "Commandant"
	faction_id           = ""
	onboarding_done      = false
	pending_carry_over   = {}
	PersonalitySystem.from_dict({"arrogant":25.0,"humble":25.0,"impitoyable":25.0,"honorable":25.0})
	ReputationSystem.from_dict({})
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
