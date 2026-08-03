extends Node

const STALEMATE_THRESHOLD: float = 10.0

func resolve(p_units: Array, o_units: Array,
			 p_moral: float, o_moral: float,
			 p_choice: Dictionary, o_choice: Dictionary) -> Dictionary:

	var moral_diff: float = p_moral - o_moral
	var abs_diff: float   = absf(moral_diff)

	if abs_diff < STALEMATE_THRESHOLD:
		return {
			"p_delta": randi_range(-2, 2),
			"o_delta": randi_range(-2, 2),
			"p_casualties": [],
			"o_casualties": [],
			"log": [
				"Les lignes se heurtent sans résultat décisif.",
				"Les armées restent en position — la bataille continue.",
			]
		}

	var player_stronger: bool = moral_diff > 0.0
	var win_prob: float = 0.5 + clampf(abs_diff / 100.0, 0.0, 0.45)
	var player_wins: bool
	if player_stronger:
		player_wins = randf() < win_prob
	else:
		player_wins = randf() >= win_prob

	var severity: int = int(clampf(abs_diff / 20.0, 1.0, 3.0))

	var p_dec: float = float(GameConstants.DECISION_BONUS.get(p_choice.get("type", "tactical"), 1.0))
	var o_dec: float = float(GameConstants.DECISION_BONUS.get(o_choice.get("type", "tactical"), 1.0))
	var p_mod: float = float(p_choice.get("morale_mod", 0.0))
	var o_mod: float = float(o_choice.get("morale_mod", 0.0))

	var p_casualties: Array[String] = []
	var o_casualties: Array[String] = []

	if player_wins:
		o_casualties = _pick_casualties(o_units, randi_range(1, severity))
		if not player_stronger:
			p_casualties = _pick_casualties(p_units, randi_range(0, 1))
	else:
		p_casualties = _pick_casualties(p_units, randi_range(1, severity))
		if player_stronger:
			o_casualties = _pick_casualties(o_units, randi_range(0, 1))

	var base: int = randi_range(5, 12)
	var p_delta: int
	var o_delta: int
	if player_wins:
		p_delta =  int(float(base) * p_dec + p_mod * 0.4)
		o_delta = -int(float(base) * o_dec + o_mod * 0.2)
	else:
		p_delta = -int(float(base) * p_dec + p_mod * 0.2)
		o_delta =  int(float(base) * o_dec + o_mod * 0.4)

	p_delta -= p_casualties.size() * 4
	o_delta -= o_casualties.size() * 4

	var winner_name: String = "LÉZARDS" if player_wins else "EGYPT"
	var p_label: String = str(p_choice.get("label", "?"))
	var entries: Array = [
		"%s l'emporte (écart moral : %d%%)" % [winner_name, int(abs_diff)],
		"→ Ordre joueur : %s" % p_label,
	]
	if p_casualties.size() > 0:
		entries.append("Lézards : %d unité(s) hors combat." % p_casualties.size())
	if o_casualties.size() > 0:
		entries.append("Egypt : %d unité(s) hors combat." % o_casualties.size())

	return {
		"p_delta":      p_delta,
		"o_delta":      o_delta,
		"p_casualties": p_casualties,
		"o_casualties": o_casualties,
		"log":          entries,
	}

func _pick_casualties(units: Array[Dictionary], count: int) -> Array[String]:
	var alive_ids: Array[String] = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			if int(u.get("type", 0)) != GameConstants.UnitType.LEADER:
				alive_ids.append(str(u.get("id", "")))
	alive_ids.shuffle()
	return alive_ids.slice(0, mini(count, alive_ids.size()))

func apply_choice(units: Array[Dictionary], choice: Dictionary, is_player: bool) -> Array[Dictionary]:
	var y_dir: int = 1 if is_player else -1
	var groups: Array = choice.get("groups", [])
	var result: Array[Dictionary] = []

	for u: Dictionary in units:
		var nu: Dictionary = u.duplicate()
		if bool(u.get("alive", false)):
			var unit_type: int = int(u.get("type", 0))
			for group: Dictionary in groups:
				if unit_type in (group.get("types", []) as Array):
					nu["col"] = clampi(int(nu.get("col", 0)) + int(group.get("dx", 0)),
									   0, GameConstants.GRID_COLS - 1)
					nu["row"] = clampi(int(nu.get("row", 0)) + int(group.get("dy", 0)) * y_dir,
									   0, GameConstants.GRID_ROWS - 1)
					break
		result.append(nu)

	return result
