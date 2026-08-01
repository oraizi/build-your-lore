extends Node

var dirigeant_name: String = ""
var faction: String = "lizards"
var coins: int = 0
var reputation: int = 0

const SAVE_PATH: String = "user://bylsave.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save() -> void:
	var data: Dictionary = {
		"name": dirigeant_name,
		"faction": faction,
		"coins": coins,
		"reputation": reputation,
		"traits": PersonalitySystem.traits,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_save() -> bool:
	if not has_save(): return false
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f: return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary): return false
	var data: Dictionary = parsed as Dictionary
	dirigeant_name = str(data.get("name", ""))
	faction        = str(data.get("faction", "lizards"))
	coins          = int(data.get("coins", 0))
	reputation     = int(data.get("reputation", 0))
	if data.has("traits") and data["traits"] is Dictionary:
		for key: String in PersonalitySystem.traits:
			if (data["traits"] as Dictionary).has(key):
				PersonalitySystem.traits[key] = float((data["traits"] as Dictionary)[key])
	return true

func add_battle_reward(won: bool) -> void:
	coins      += 50 if won else 10
	reputation += 10 if won else 2
	save()
