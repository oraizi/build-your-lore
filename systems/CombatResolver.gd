class_name CombatResolver
extends RefCounted

const STALEMATE_THRESHOLD: float = 8.0

static func resolve(
		p_units: Array, o_units: Array,
		p_moral: float, o_moral: float,
		p_choice: Dictionary, o_choice: Dictionary,
		map_id: String,
		situation: Dictionary) -> Dictionary:

	# ── Qualité de décision → delta moral ─────────────────────────
	var p_quality_delta: float = MoralSystem.compute_decision_quality_delta(p_choice, situation)
	var o_situation: Dictionary = {}  # adversaire IA sans lecture de situation complète
	var o_quality_delta: float  = float(o_choice.get("morale_mod", 0.0))

	var moral_diff: float = p_moral - o_moral
	var abs_diff:   float = absf(moral_diff)

	# ── Vainqueur ─────────────────────────────────────────────────
	var player_wins: bool
	if abs_diff < STALEMATE_THRESHOLD:
		# Égalité → tirage légèrement aléatoire
		player_wins = randf() < 0.5
	else:
		var player_stronger: bool = moral_diff > 0.0
		var win_prob: float = 0.5 + clampf(abs_diff / 100.0, 0.0, 0.45)
		player_wins = randf() < win_prob if player_stronger else randf() >= win_prob

	# ── Sévérité → pertes ─────────────────────────────────────────
	var severity: int = int(clampf(abs_diff / 20.0, 1.0, 3.0))
	var p_casualties: Array[String] = []
	var o_casualties: Array[String] = []

	if player_wins:
		o_casualties = _pick_casualties(o_units, randi_range(1, severity))
		if not (moral_diff > 0.0):
			p_casualties = _pick_casualties(p_units, randi_range(0, 1))
	else:
		p_casualties = _pick_casualties(p_units, randi_range(1, severity))
		if moral_diff > 0.0:
			o_casualties = _pick_casualties(o_units, randi_range(0, 1))

	# ── Deltas moraux finaux ───────────────────────────────────────
	var base: int  = randi_range(4, 10)
	var p_delta: float
	var o_delta: float
	if player_wins:
		p_delta =  float(base) + p_quality_delta
		o_delta = -float(base) + o_quality_delta * 0.3
	else:
		p_delta = -float(base) + p_quality_delta * 0.3
		o_delta =  float(base) + o_quality_delta

	p_delta -= float(p_casualties.size()) * 4.0
	o_delta -= float(o_casualties.size()) * 4.0

	# ── Log ───────────────────────────────────────────────────────
	var log_entries: Array = []
	if abs_diff < STALEMATE_THRESHOLD:
		log_entries.append("Les lignes se heurtent sans résultat décisif.")
	else:
		var winner_label: String = "JOUEUR" if player_wins else "ADVERSAIRE"
		log_entries.append("%s l'emporte (écart moral : %d%%)" % [winner_label, int(abs_diff)])
	if p_casualties.size() > 0:
		log_entries.append("Joueur : %d unité(s) hors combat." % p_casualties.size())
	if o_casualties.size() > 0:
		log_entries.append("Adversaire : %d unité(s) hors combat." % o_casualties.size())

	# Signal de qualité de décision (affiché à l'écran)
	var quality_signal: String = ""
	if p_quality_delta < -2.0:
		quality_signal = "bad"    # moral descend + troupes perdues visibles
	elif p_quality_delta > 4.0:
		quality_signal = "good"
	else:
		quality_signal = "neutral"

	return {
		"player_wins":   player_wins,
		"p_delta":       p_delta,
		"o_delta":       o_delta,
		"p_casualties":  p_casualties,
		"o_casualties":  o_casualties,
		"quality_signal": quality_signal,
		"log":           log_entries,
	}

static func apply_choice(units: Array, choice: Dictionary, is_player: bool) -> Array:
	var y_dir: int  = 1 if is_player else -1
	var groups: Array = choice.get("groups", [])
	var result: Array = []

	for u: Dictionary in units:
		var nu: Dictionary = u.duplicate()
		if bool(u.get("alive", false)):
			var utype: int = int(u.get("type", 0))
			for group: Dictionary in groups:
				if utype in (group.get("types", []) as Array):
					nu["col"] = clampi(int(nu.get("col", 0)) + int(group.get("dx", 0)), 0, GameConstants.GRID_COLS - 1)
					nu["row"] = clampi(int(nu.get("row", 0)) + int(group.get("dy", 0)) * y_dir, 0, GameConstants.GRID_ROWS - 1)
					break
		result.append(nu)
	return result

static func apply_casualties(units: Array, ids: Array) -> Array:
	for u: Dictionary in units:
		if str(u.get("id", "")) in ids:
			u["alive"] = false
	return units

static func is_leader_dead(units: Array) -> bool:
	for u: Dictionary in units:
		if int(u.get("type", -1)) == GameConstants.UnitType.LEADER:
			return not bool(u.get("alive", true))
	return false

static func _pick_casualties(units: Array, count: int) -> Array[String]:
	var alive_ids: Array[String] = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)) and int(u.get("type", 0)) != GameConstants.UnitType.LEADER:
			alive_ids.append(str(u.get("id", "")))
	alive_ids.shuffle()
	return alive_ids.slice(0, mini(count, alive_ids.size()))
