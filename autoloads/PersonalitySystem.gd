extends Node

signal traits_changed(traits: Dictionary)

var traits: Dictionary = {
	"arrogant":    25.0,
	"humble":      25.0,
	"impitoyable": 25.0,
	"honorable":   25.0,
}

# ── Dominant trait ─────────────────────────────────────────────────
func get_dominant() -> String:
	var best := "humble"
	var best_val := 0.0
	for key: String in traits:
		if traits[key] > best_val:
			best_val = traits[key]
			best = key
	return best

# ── Apply delta + renormalize ──────────────────────────────────────
func apply_delta(delta: Dictionary) -> void:
	for key: String in delta:
		if traits.has(key):
			traits[key] = maxf(0.0, traits[key] + float(delta[key]))
	_normalize()
	traits_changed.emit(traits.duplicate())

# ── Moral state tag from morale value ─────────────────────────────
static func moral_state(morale: float) -> String:
	if morale >= 75.0: return "confident"
	if morale >= 50.0: return "stable"
	if morale >= 25.0: return "shaken"
	return "desperate"

# ── Leader intervention available? ────────────────────────────────
func can_intervene(morale: float, casualties: int, turn: int) -> bool:
	return morale < 30.0 or (casualties >= 4 and turn >= 5)

# ── Profile description for Hub ───────────────────────────────────
func get_profile_description() -> String:
	match get_dominant():
		"arrogant":    return "Un conquérant sûr de sa destinée.\nSa confiance intimide — et aveugle parfois."
		"humble":      return "Un stratège qui écoute avant d'agir.\nSa sagesse inspire, sa prudence protège."
		"impitoyable": return "Un chef qui ne recule devant rien.\nLa victoire à tout prix est sa seule loi."
		"honorable":   return "Un commandant droit et loyal.\nSes hommes le suivraient jusqu'au dernier souffle."
	return "Un dirigeant aux multiples facettes."

# ── Serialization ─────────────────────────────────────────────────
func to_dict() -> Dictionary:
	return traits.duplicate()

func from_dict(data: Dictionary) -> void:
	for key: String in traits:
		if data.has(key):
			traits[key] = float(data[key])
	_normalize()

func _normalize() -> void:
	var total := 0.0
	for key: String in traits:
		total += traits[key]
	if total <= 0.0:
		return
	for key: String in traits:
		traits[key] = (traits[key] / total) * 100.0
