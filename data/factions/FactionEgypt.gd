class_name FactionEgypt
extends RefCounted

const ID:    String = "egypt"
const LABEL: String = "Armée d'Égypte"
const COLOR: Color  = Color(0.961, 0.620, 0.043)
const COLOR_DARK: Color = Color(0.471, 0.208, 0.059)

const TONE: String = "imperial"

const VOCAB: Dictionary = {
	"soldier": "Légionnaire",
	"tank":    "Char de guerre",
	"archer":  "Archer du Nil",
	"healer":  "Prêtre guérisseur",
	"leader":  "Pharaon",
	"enemy":   "le barbare",
	"victory": "la gloire d'Égypte est assurée",
	"defeat":  "les dieux nous ont abandonnés",
}

const PERSONALITY_CLOSINGS: Dictionary = {
	"arrogant": [
		"L'Égypte ne plie pas. Jamais.",
		"Qu'ils contemple notre magnificence avant de tomber.",
		"Notre destin est d'écraser les barbares. Exécutez.",
	],
	"humble": [
		"Que les dieux guident nos pas.",
		"Agissons avec sagesse — l'Égypte a survécu des millénaires.",
		"La précipitation a tué des pharaons. Soyons prudents.",
	],
	"impitoyable": [
		"Les barbares ne méritent aucune clémence.",
		"Le Nil est rouge de sang ennemi. Qu'il le reste.",
		"Avancez. Leurs vies ne valent pas notre hésitation.",
	],
	"honorable": [
		"Combattons avec la dignité des fils d'Osiris.",
		"L'Égypte honore ses guerriers en les faisant combattre avec noblesse.",
		"La victoire sans honneur est une défaite déguisée.",
	],
}

const REACTIVE_CONTEXTS: Dictionary = {
	"opp_offensive": [
		"Les barbares osent charger. Qu'ils subissent la colère du Nil.",
		"Leur attaque était prévisible. Répondez avec force.",
		"Ils nous défient ? L'arrogance des ignares.",
	],
	"opp_defensive": [
		"Ils se protègent comme des lâches. Forçons leur position.",
		"Leur repli est une faiblesse. Exploitons-la.",
		"Ils hésitent. L'Égypte n'hésite jamais.",
	],
	"we_lost_units": [
		"Du sang égyptien a été versé. Cela se paie.",
		"Nos légionnaires sont tombés. Ils seront vengés.",
		"La perte est réelle. La réponse le sera davantage.",
	],
	"opp_gained_ground": [
		"Ils avancent sur nos terres. Inadmissible.",
		"Chaque pas qu'ils font sur notre sol est une insulte.",
		"Ils croient progresser. Arrêtons cette illusion.",
	],
	"we_winning": [
		"La victoire est proche. Ne relâchons pas.",
		"Ils s'effondrent. La gloire d'Égypte approche.",
		"Le Nil célébrera notre victoire ce soir.",
	],
	"opening": [
		"Que les dieux d'Égypte bénissent cette bataille.",
		"Legionnaires — pour la gloire du Pharaon.",
		"L'Égypte entre en guerre. Que l'ennemi tremble.",
	],
	"opp_flanking_right": [
		"Ils contournent par la droite — une tactique de barbares sans mémoire.",
		"Ce flanc droit encore. Thoth a écrit leur destin avant même la bataille.",
		"Toujours la droite. L'Égypte a vu cela mille fois. Répondons.",
		"Leur angle droit est leur seule idée. Nous avons des légions entières.",
	],
	"opp_flanking_left": [
		"La gauche, encore. Ces barbares manquent d'originalité.",
		"Ils reviennent par la gauche. Le Pharaon anticipe leurs mouvements.",
		"Ce flanc gauche leur appartient, croyaient-ils. Reprenons-le.",
		"Encore la gauche. L'Égypte s'adapte. Les barbares, non.",
	],
	"opp_always_offensive": [
		"Ils attaquent sans cesse — leur rage est leur faiblesse.",
		"Agressivité permanente. L'Égypte a brisé des empires plus forts.",
		"Toujours charger. C'est l'instinct des peuples sans civilisation.",
		"Leur offensive ne cesse pas. Laissons-les s'épuiser sur nos lignes.",
	],
	"opp_always_defensive": [
		"Ils se murèrent derrière leurs lignes. Cela ne les sauvera pas.",
		"Défense totale. Une posture d'esclave, pas d'un peuple libre.",
		"Ils attendent. L'Égypte n'attend pas — elle conquiert.",
		"Leur passivité est un aveu. Prenons ce qu'ils refusent de défendre.",
	],
}

static func get_data() -> Dictionary:
	return {
		"id": ID, "label": LABEL, "color": COLOR, "color_dark": COLOR_DARK,
		"tone": TONE, "vocab": VOCAB,
		"personality_closings": PERSONALITY_CLOSINGS,
		"reactive_contexts": REACTIVE_CONTEXTS,
	}
