extends Node

const COMBAT_RANGE  := 1.5  # grid distance to trigger combat
const THRESHOLD     := 1.2  # score ratio for decisive victory vs moral tiebreaker

# Resolves one turn of combat between two armies.
# Returns { p_delta, o_delta, p_casualties, o_casualties, log }
func resolve(p_units: Array, o_units: Array,
			 p_moral: float, o_moral: float,
			 p_choice: String, o_choice: String) -> Dictionary:

	var GD := get_node("/root/GameData")
	var log_lines := []
	var p_casualties := []
	var o_casualties := []
	var p_score_total := 0.0
	var o_score_total := 0.0
	var fights := 0

	for pu in p_units:
		if not pu.alive: continue
		for ou in o_units:
			if not ou.alive: continue

			var dist := abs(pu.col - ou.col) + abs(pu.row - ou.row)
			if dist > COMBAT_RANGE: continue

			fights += 1

			# Factor 1 — type advantage
			var p_type_mult := 1.0
			var adv = GD.TYPE_ADV.get(pu.type, {})
			if adv.has(ou.type):
				p_type_mult = adv[ou.type]

			var o_type_mult := 1.0
			adv = GD.TYPE_ADV.get(ou.type, {})
			if adv.has(pu.type):
				o_type_mult = adv[pu.type]

			# Factor 2 — terrain
			var p_terrain := GD.get_terrain_at(pu.col, pu.row)
			var o_terrain := GD.get_terrain_at(ou.col, ou.row)
			var p_terrain_bonus := 1.0 + GD.TERRAIN_BONUS[p_terrain]
			var o_terrain_bonus := 1.0 + GD.TERRAIN_BONUS[o_terrain]

			# Factor 3 — relative spread (lower spread = more concentrated = stronger)
			var p_spread := _calc_spread(p_units)
			var o_spread := _calc_spread(o_units)
			var p_spread_mult := 1.0 + (o_spread - p_spread) * 0.05
			var o_spread_mult := 1.0 + (p_spread - o_spread) * 0.05

			# Factor 4 — moral (0.7 to 1.3)
			var p_moral_factor := 0.7 + (p_moral / 100.0) * 0.6
			var o_moral_factor := 0.7 + (o_moral / 100.0) * 0.6

			# Factor 5 — decision bonus
			var p_decision := GD.DECISION_BONUS.get(p_choice, 1.0)
			var o_decision := GD.DECISION_BONUS.get(o_choice, 1.0)

			var p_score := p_type_mult * p_terrain_bonus * p_spread_mult * p_moral_factor * p_decision
			var o_score := o_type_mult * o_terrain_bonus * o_spread_mult * o_moral_factor * o_decision

			p_score_total += p_score
			o_score_total += o_score

			# Determine winner of this clash
			var ratio := p_score / max(o_score, 0.01)
			var winner := ""
			if ratio > THRESHOLD:
				winner = "player"
			elif (1.0 / ratio) > THRESHOLD:
				winner = "opponent"
			else:
				# Moral tiebreaker
				winner = "player" if p_moral >= o_moral else "opponent"

			var p_name := _type_name(pu.type)
			var o_name := _type_name(ou.type)
			log_lines.append("%s vs %s → %s" % [p_name, o_name, "Victoire" if winner == "player" else "Défaite"])

			if winner == "player" and ou.type != GameData.UnitType.LEADER:
				if not o_casualties.has(ou.id):
					o_casualties.append(ou.id)
			elif winner == "opponent" and pu.type != GameData.UnitType.LEADER:
				if not p_casualties.has(pu.id):
					p_casualties.append(pu.id)

	if fights == 0:
		log_lines.append("Aucun affrontement ce tour.")

	# Compute moral deltas
	var p_delta := 0
	var o_delta := 0

	if fights > 0:
		var ratio := p_score_total / max(o_score_total, 0.01)
		if ratio > 1.0:
			p_delta = randi_range(3, 8)
			o_delta = -randi_range(5, 12)
		elif ratio < 1.0:
			p_delta = -randi_range(5, 12)
			o_delta = randi_range(3, 8)

	p_delta -= p_casualties.size() * 3
	o_delta -= o_casualties.size() * 3

	return {
		"p_delta": p_delta,
		"o_delta": o_delta,
		"p_casualties": p_casualties,
		"o_casualties": o_casualties,
		"log": log_lines,
	}

func apply_choice(units: Array, choice: String, is_player: bool) -> Array:
	var GD := get_node("/root/GameData")
	var move := GD.MOVE_VECTORS.get(choice, {"dx": 0, "dy": 0})
	var y_dir := 1 if is_player else -1
	var result := []
	for u in units:
		var new_u := u.duplicate()
		if u.alive:
			new_u.col = clampi(u.col + move.dx, 0, GD.GRID_COLS - 1)
			new_u.row = clampi(u.row + move.dy * y_dir, 0, GD.GRID_ROWS - 1)
		result.append(new_u)
	return result

func _calc_spread(units: Array) -> float:
	var alive := units.filter(func(u): return u.alive)
	if alive.size() == 0: return 0.0
	var avg_col := 0.0
	var avg_row := 0.0
	for u in alive:
		avg_col += u.col
		avg_row += u.row
	avg_col /= alive.size()
	avg_row /= alive.size()
	var spread := 0.0
	for u in alive:
		spread += abs(u.col - avg_col) + abs(u.row - avg_row)
	return spread / alive.size()

func _type_name(t: int) -> String:
	match t:
		GameData.UnitType.LEADER:  return "Leader"
		GameData.UnitType.TANK:    return "Tank"
		GameData.UnitType.ARCHER:  return "Archer"
		GameData.UnitType.HEALER:  return "Soigneur"
		GameData.UnitType.PAWN:    return "Fantassin"
	return "Unité"
