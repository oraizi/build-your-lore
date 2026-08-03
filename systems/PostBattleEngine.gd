class_name PostBattleEngine
extends RefCounted

# Pilote la séquence post-bataille en 2 étapes :
# 1. Perdant choisit (se rendre / insulter / fuir)
# 2. Gagnant répond
# Calcule les conséquences sur ELO, personnalité et carry-over.

static func get_loser_actions() -> Array:
	return OutcomeTree.LOSER_ACTIONS

static func get_winner_responses(loser_action_id: String) -> Array:
	return OutcomeTree.WINNER_RESPONSES.get(loser_action_id, [])

static func resolve(
		loser_action_id: String,
		winner_response_id: String,
		winner_faction: String,
		player_won: bool) -> Dictionary:

	var responses: Array = OutcomeTree.WINNER_RESPONSES.get(loser_action_id, [])
	var response: Dictionary = {}
	for r: Dictionary in responses:
		if str(r.get("id", "")) == winner_response_id:
			response = r
			break

	if response.is_empty():
		return {}

	# Appliquer les conséquences si le joueur est le gagnant
	if player_won:
		# Personnalité
		var pdelta: Dictionary = response.get("personality_delta", {})
		if not pdelta.is_empty():
			PersonalitySystem.apply_delta(pdelta)

		# ELO
		var elo_delta: float = float(response.get("elo_delta", 0.0))
		ReputationSystem.apply_post_battle(winner_faction, elo_delta)

	return {
		"loser_action_id":    loser_action_id,
		"winner_response_id": winner_response_id,
		"carry_over":         response.get("carry_over", {}),
		"loser_phrase":       _get_loser_phrase(loser_action_id),
		"winner_phrase":      _get_winner_phrase(loser_action_id, winner_response_id),
		"elo_delta":          float(response.get("elo_delta", 0.0)),
		"personality_delta":  response.get("personality_delta", {}),
	}

# ── Choix IA du perdant ───────────────────────────────────────────
static func ai_loser_choice(opponent_faction: String, opponent_morale: float) -> String:
	var dom: String = _faction_dominant(opponent_faction)
	return OutcomeTree.ai_loser_choice(dom, opponent_morale)

# ── Phrases ───────────────────────────────────────────────────────
static func _get_loser_phrase(action_id: String) -> String:
	for a: Dictionary in OutcomeTree.LOSER_ACTIONS:
		if str(a.get("id", "")) == action_id:
			var phrases: Array = a.get("phrases", [])
			if not phrases.is_empty():
				return str(phrases[randi() % phrases.size()])
	return ""

static func _get_winner_phrase(loser_action_id: String, winner_response_id: String) -> String:
	var responses: Array = OutcomeTree.WINNER_RESPONSES.get(loser_action_id, [])
	for r: Dictionary in responses:
		if str(r.get("id", "")) == winner_response_id:
			var phrases: Array = r.get("phrases", [])
			if not phrases.is_empty():
				return str(phrases[randi() % phrases.size()])
	return ""

static func _faction_dominant(faction_id: String) -> String:
	match faction_id:
		"egypt":  return "arrogant"
		"angels": return "honorable"
		"robots": return "impitoyable"
	return "humble"
