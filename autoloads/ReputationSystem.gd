extends Node

signal elo_changed(faction_id: String, new_elo: float, delta: float)

# ELO par faction. Démarre à 1000 pour la faction active, 0 pour les autres.
var _elo: Dictionary = {
	"lizards": 0.0,
	"egypt":   0.0,
	"angels":  0.0,
	"robots":  0.0,
}

const ELO_START:        float = 1000.0
const ELO_WIN:          float = 25.0
const ELO_LOSS:         float = 20.0
const ELO_HONORABLE:    float = 10.0   # bonus choix post-bataille honorable
const ELO_DISHONORABLE: float = -8.0   # malus choix post-bataille déloyal
const ELO_MIN:          float = 0.0

# ── Initialise la faction active ───────────────────────────────────
func init_faction(faction_id: String) -> void:
	if _elo[faction_id] == 0.0:
		_elo[faction_id] = ELO_START

func get_elo(faction_id: String) -> float:
	return _elo.get(faction_id, 0.0)

func get_rank_label(faction_id: String) -> String:
	var elo := get_elo(faction_id)
	if elo >= 2000: return "Légendaire"
	if elo >= 1600: return "Maître"
	if elo >= 1400: return "Élite"
	if elo >= 1200: return "Vétéran"
	if elo >= 1000: return "Soldat"
	return "Recrue"

# ── Modification ──────────────────────────────────────────────────
func apply_battle_result(faction_id: String, won: bool) -> void:
	var delta := ELO_WIN if won else -ELO_LOSS
	_apply(faction_id, delta)

func apply_post_battle(faction_id: String, moral_delta: float) -> void:
	_apply(faction_id, moral_delta)

func _apply(faction_id: String, delta: float) -> void:
	if not _elo.has(faction_id):
		return
	var prev: float = _elo[faction_id]
	_elo[faction_id] = maxf(ELO_MIN, prev + delta)
	var real_delta: float = _elo[faction_id] - prev
	elo_changed.emit(faction_id, _elo[faction_id], real_delta)
	EventBus.reputation_changed.emit(faction_id, _elo[faction_id], real_delta)

# ── Serialization ─────────────────────────────────────────────────
func to_dict() -> Dictionary:
	return _elo.duplicate()

func from_dict(data: Dictionary) -> void:
	for key: String in _elo:
		if data.has(key):
			_elo[key] = float(data[key])
