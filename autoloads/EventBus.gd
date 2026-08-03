extends Node

# ── Navigation ─────────────────────────────────────────────────────
signal scene_requested(scene_id: String)

# ── Onboarding ─────────────────────────────────────────────────────
signal onboarding_complete()

# ── Battle lifecycle ───────────────────────────────────────────────
signal battle_started(map_id: String)
signal phase_changed(phase: String)          # "decision" | "reveal" | "combat"
signal turn_ended(result: Dictionary)
signal game_over(winner: String)             # "player" | "opponent"

# ── Choice interaction ─────────────────────────────────────────────
signal choice_hovered(choice: Dictionary)    # for board preview
signal choice_confirmed(choice: Dictionary)
signal opponent_choice_resolved(choice: Dictionary)

# ── Moral & casualties ─────────────────────────────────────────────
signal moral_changed(is_player: bool, new_value: float, delta: float)
signal casualties_occurred(is_player: bool, unit_ids: Array)

# ── Post-battle ────────────────────────────────────────────────────
signal post_battle_loser_acted(action_id: String)
signal post_battle_winner_responded(response_id: String)
signal post_battle_complete(outcome: Dictionary)

# ── Reputation ─────────────────────────────────────────────────────
signal reputation_changed(faction_id: String, new_elo: float, delta: float)
