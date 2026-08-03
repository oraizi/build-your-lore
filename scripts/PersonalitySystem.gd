extends Node

signal onboarding_complete(leader_name: String)

var leader_name: String = "Commandant"
var onboarding_done: bool = false

var traits: Dictionary = {
	"arrogant":    25.0,
	"humble":      25.0,
	"impitoyable": 25.0,
	"honorable":   25.0,
}

# ── Dilemmes d'onboarding ──────────────────────────────────────────
# Chaque dilemme : { "situation", "choices": [{ "label", "delta" }] }
const DILEMMAS: Array = [
	{
		"situation": "Votre meilleur capitaine a fui devant l'ennemi, abandonnant ses hommes. Il revient, repentant.",
		"choices": [
			{"label": "L'exécuter. La peur est contagieuse.",
			 "delta": {"impitoyable": 25, "honorable": -10}},
			{"label": "Lui accorder une seconde chance. Tout homme peut se racheter.",
			 "delta": {"humble": 20, "honorable": 15}},
			{"label": "L'ignorer. Ce qui est fait est fait.",
			 "delta": {"arrogant": 20}},
		]
	},
	{
		"situation": "Un clan allié est encerclé. Les secourir vous coûtera du temps et des ressources précieuses.",
		"choices": [
			{"label": "Nous les sauvons. Nous avons juré protection.",
			 "delta": {"honorable": 25, "humble": 10}},
			{"label": "Qu'ils se débrouillent. Nous avons nos propres batailles.",
			 "delta": {"impitoyable": 25, "arrogant": 10}},
			{"label": "Envoyer un petit détachement — juste assez pour paraître.",
			 "delta": {"arrogant": 20, "impitoyable": 10}},
		]
	},
	{
		"situation": "Vous capturez un général adverse. Il offre des informations vitales contre sa liberté.",
		"choices": [
			{"label": "Le libérer selon les lois de la guerre. Sa parole a de la valeur.",
			 "delta": {"honorable": 25, "humble": 5}},
			{"label": "Prendre ses informations, puis l'emprisonner quand même.",
			 "delta": {"impitoyable": 20, "arrogant": 10}},
			{"label": "Refuser tout marchandage. Les ennemis n'ont aucun droit.",
			 "delta": {"honorable": 10, "impitoyable": 15}},
		]
	},
]

# ── Labels des boutons de choix selon la personnalité ─────────────
const CHOICE_LABELS: Dictionary = {
	"impitoyable": {
		"offensive": "⚔  Écrasez-les",
		"tactical":  "⚡  Tenez coûte que coûte",
		"defensive": "🛡  Sacrifice l'avant-garde",
	},
	"arrogant": {
		"offensive": "⚔  Montrez leur puissance",
		"tactical":  "⚡  Qu'ils viennent à nous",
		"defensive": "🛡  Retraite calculée",
	},
	"honorable": {
		"offensive": "⚔  Charge noble",
		"tactical":  "⚡  Tenir la ligne",
		"defensive": "🛡  Couvrir les flancs",
	},
	"humble": {
		"offensive": "⚔  Progresser avec soin",
		"tactical":  "⚡  Observer et s'adapter",
		"defensive": "🛡  Resserrer les rangs",
	},
}

func get_choice_labels() -> Dictionary:
	var dom: String = get_dominant()
	if CHOICE_LABELS.has(dom):
		return CHOICE_LABELS[dom]
	return {"offensive": "⚔  Offensive", "tactical": "⚡  Tactique", "defensive": "🛡  Défensive"}

# ── Poids pour l'auto-sélection ────────────────────────────────────
func get_auto_weights() -> Dictionary:
	var dom: String = get_dominant()
	match dom:
		"impitoyable": return {"offensive": 65, "tactical": 25, "defensive": 10}
		"arrogant":    return {"offensive": 55, "tactical": 35, "defensive": 10}
		"honorable":   return {"offensive": 25, "tactical": 45, "defensive": 30}
		"humble":      return {"offensive": 15, "tactical": 50, "defensive": 35}
	return {"offensive": 33, "tactical": 34, "defensive": 33}

# ── Trait dominant ─────────────────────────────────────────────────
func get_dominant() -> String:
	var best: String = "humble"
	var best_val: float = 0.0
	for key: String in traits:
		if traits[key] > best_val:
			best_val = traits[key]
			best = key
	return best

# ── Application d'un delta + renormalisation ───────────────────────
func apply_delta(delta: Dictionary) -> void:
	for key: String in delta:
		if traits.has(key):
			traits[key] = maxf(0.0, traits[key] + float(delta[key]))
	_normalize()

func _normalize() -> void:
	var total: float = 0.0
	for key: String in traits:
		total += traits[key]
	if total <= 0.0:
		return
	for key: String in traits:
		traits[key] = (traits[key] / total) * 100.0

# ── Formulation incarnée d'un choix tactique ──────────────────────
func flavor_order(choice_type: String) -> String:
	var dom: String = get_dominant()
	match choice_type:
		"offensive":
			match dom:
				"arrogant":    return "Montrons-leur notre supériorité. Avancez et écrasez-les."
				"humble":      return "L'offensive est risquée — mais l'occasion est là. En avant."
				"impitoyable": return "Frappez. Qu'importe qui tombe en chemin."
				"honorable":   return "Nous attaquons — droit et sans pitié pour les hésitants."
		"tactical":
			match dom:
				"arrogant":    return "Tenez la position. Qu'ils viennent à nous — comme il se doit."
				"humble":      return "Observons et adaptons-nous. Maintenons la ligne."
				"impitoyable": return "Économisez vos forces. Le moment venu, soyez impitoyables."
				"honorable":   return "Nous tenons le terrain. Notre devoir l'exige."
		"defensive":
			match dom:
				"arrogant":    return "Une retraite tactique — pas une fuite. La différence est capitale."
				"humble":      return "Consolidons nos rangs. La prudence est une force."
				"impitoyable": return "Que les faibles absorbent les coups. Les forts survivront."
				"honorable":   return "Protégeons les nôtres. Tel est notre serment."
	return choice_type

# ── Description du profil (visible dans le Hub) ───────────────────
func get_profile_description() -> String:
	var dom: String = get_dominant()
	match dom:
		"arrogant":
			return "Un conquérant sûr de sa destinée.\nSa confiance intimide — et aveugle parfois."
		"humble":
			return "Un stratège qui écoute avant d'agir.\nSa sagesse inspire, sa prudence protège."
		"impitoyable":
			return "Un chef qui ne recule devant rien.\nLa victoire à tout prix est sa seule loi."
		"honorable":
			return "Un commandant droit et loyal.\nSes hommes le suivraient jusqu'au dernier souffle."
	return "Un dirigeant aux multiples facettes."
