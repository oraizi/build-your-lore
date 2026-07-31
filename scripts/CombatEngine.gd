extends Node

const COMBAT_RANGE: float = 1.5
const THRESHOLD:    float = 1.2

func resolve(p_units: Array, o_units: Array,
			 p_moral: float, o_moral: float,
			 p_choice: String, o_choice: String) -> Dictionary:

	var log_lines:    Array = []
	var p_casualties: Array = []
	var o_casualties: Array = []
	var p_score_total: float = 0.0
	var o_score_total: float = 0.0
	var fights: int = 0

	for pu: Dictionary in p_units:
		if not bool(pu.get("alive", false)): continue
		for ou: Dictionary in o_units:
			if not bool(ou.get("alive", false)): continue

			var dist: int = absi(int(pu.get("col", 0)) - int(ou.get("col", 0))) \
						  + absi(int(pu.get("row", 0)) - int(ou.get("row", 0)))
			if float(dist) > COMBAT_RANGE: continue
			fights += 1

			var pu_type: int = int(pu.get("type", 4))
			var ou_type: int = int(ou.get("type", 4))

			# Factor 1 — type advantage
			var p_type_mult: float = 1.0
			if GameConstants.TYPE_ADV.has(pu_type):
				var adv: Dictionary = GameConstants.TYPE_ADV[pu_type]
				if adv.has(ou_type):
					p_type_mult = float(adv[ou_type])

			var o_type_mult: float = 1.0
			if GameConstants.TYPE_ADV.has(ou_type):
				var adv: Dictionary = GameConstants.TYPE_ADV[ou_type]
				if adv.has(pu_type):
					o_type_mult = float(adv[pu_type])

			# Factor 2 — terrain
			var p_t: int = GameConstants.get_terrain_at(int(pu.get("col",0)), int(pu.get("row",0)))
			var o_t: int = GameConstants.get_terrain_at(int(ou.get("col",0)), int(ou.get("row",0)))
			var p_terrain_bonus: float = 1.0 + float(GameConstants.TERRAIN_BONUS.get(p_t, 0.0))
			var o_terrain_bonus: float = 1.0 + float(GameConstants.TERRAIN_BONUS.get(o_t, 0.0))

			# Factor 3 — spread
			var p_spread: float = _calc_spread(p_units)
			var o_spread: float = _calc_spread(o_units)
			var p_spread_mult: float = 1.0 + (o_spread - p_spread) * 0.05
			var o_spread_mult: float = 1.0 + (p_spread - o_spread) * 0.05

			# Factor 4 — moral (0.7–1.3)
			var p_moral_factor: float = 0.7 + (p_moral / 100.0) * 0.6
			var o_moral_factor: float = 0.7 + (o_moral / 100.0) * 0.6

			# Factor 5 — decision bonus
			var p_decision: float = float(GameConstants.DECISION_BONUS.get(p_choice, 1.0))
			var o_decision: float = float(GameConstants.DECISION_BONUS.get(o_choice, 1.0))

			var p_score: float = p_type_mult * p_terrain_bonus * p_spread_mult * p_moral_factor * p_decision
			var o_score: float = o_type_mult * o_terrain_bonus * o_spread_mult * o_moral_factor * o_decision

			p_score_total += p_score
			o_score_total += o_score

			var clash_ratio: float = p_score / maxf(o_score, 0.01)
			var winner: String
			if clash_ratio > THRESHOLD:
				winner = "player"
			elif (1.0 / clash_ratio) > THRESHOLD:
				winner = "opponent"
			else:
				winner = "player" if p_moral >= o_moral else "opponent"

			var pu_id: String = str(pu.get("id", ""))
			var ou_id: String = str(ou.get("id", ""))
			log_lines.append("%s vs %s → %s" % [
				_type_name(pu_type), _type_name(ou_type),
				"Victoire" if winner == "player" else "Défaite"
			])

			if winner == "player" and ou_type != GameConstants.UnitType.LEADER:
				if not o_casualties.has(ou_id): o_casualties.append(ou_id)
			elif winner == "opponent" and pu_type != GameConstants.UnitType.LEADER:
				if not p_casualties.has(pu_id): p_casualties.append(pu_id)

	if fights == 0:
		log_lines.append("Aucun affrontement ce tour.")

	var p_delta: int = 0
	var o_delta: int = 0
	if fights > 0:
		var total_ratio: float = p_score_total / maxf(o_score_total, 0.01)
		if total_ratio > 1.0:
			p_delta = randi_range(3, 8)
			o_delta = -randi_range(5, 12)
		elif total_ratio < 1.0:
			p_delta = -randi_range(5, 12)
			o_delta = randi_range(3, 8)

	p_delta -= p_casualties.size() * 3
	o_delta -= o_casualties.size() * 3

	return {"p_delta": p_delta, "o_delta": o_delta,
			"p_casualties": p_casualties, "o_casualties": o_casualties,
			"log": log_lines}

func apply_choice(units: Array, choice: String, is_player: bool) -> Array:
	var move_data: Dictionary = GameConstants.MOVE_VECTORS.get(choice, {"dx": 0, "dy": 0})
	var dx: int = int(move_data.get("dx", 0))
	var dy: int = int(move_data.get("dy", 0))
	var y_dir: int = 1 if is_player else -1
	var result: Array = []
	for u: Dictionary in units:
		var nu: Dictionary = u.duplicate()
		if bool(u.get("alive", false)):
			nu["col"] = clampi(int(u.get("col", 0)) + dx, 0, GameConstants.GRID_COLS - 1)
			nu["row"] = clampi(int(u.get("row", 0)) + dy * y_dir, 0, GameConstants.GRID_ROWS - 1)
		result.append(nu)
	return result

func _calc_spread(units: Array) -> float:
	var alive: Array = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)): alive.append(u)
	if alive.is_empty(): return 0.0
	var avg_col: float = 0.0
	var avg_row: float = 0.0
	for u: Dictionary in alive:
		avg_col += float(u.get("col", 0))
		avg_row += float(u.get("row", 0))
	avg_col /= float(alive.size())
	avg_row /= float(alive.size())
	var spread: float = 0.0
	for u: Dictionary in alive:
		spread += absf(float(u.get("col", 0)) - avg_col) + absf(float(u.get("row", 0)) - avg_row)
	return spread / float(alive.size())

func _type_name(t: int) -> String:
	match t:
		GameConstants.UnitType.LEADER:  return "Leader"
		GameConstants.UnitType.TANK:    return "Tank"
		GameConstants.UnitType.ARCHER:  return "Archer"
		GameConstants.UnitType.HEALER:  return "Soigneur"
		GameConstants.UnitType.PAWN:    return "Fantassin"
	return "Unité"
