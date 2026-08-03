class_name FactionLizards
extends RefCounted

const ID:    String = "lizards"
const LABEL: String = "Armée des Lézards"
const COLOR: Color  = Color(0.133, 0.773, 0.369)
const COLOR_DARK: Color = Color(0.078, 0.325, 0.173)

# Ton : brutal, territorial, survie du plus fort
const TONE: String = "brutal"

# Vocabulaire spécifique à la faction
const VOCAB: Dictionary = {
	"soldier": "Fantassin",
	"tank":    "Char de combat",
	"archer":  "Tireur embusqué",
	"healer":  "Guérisseur des marais",
	"leader":  "Seigneur des Lézards",
	"enemy":   "l'intrus",
	"victory": "notre territoire est défendu",
	"defeat":  "les marais nous réclament",
}

# Préfixes de formulation selon personnalité
const PERSONALITY_CLOSINGS: Dictionary = {
	"arrogant": [
		"Ces terres nous appartiennent. Qu'ils l'apprennent.",
		"Aucun intrus ne quitte notre territoire debout.",
		"Notre supériorité n'est pas en question.",
	],
	"humble": [
		"Nos ancêtres ont défendu ces marais. Nous ferons de même.",
		"Chaque décision compte. Ne gaspillons pas nos forces.",
		"La prudence est notre armure la plus solide.",
	],
	"impitoyable": [
		"Laissez les faibles tomber. Les forts avanceront.",
		"Aucune pitié. C'est la loi des marais.",
		"Écrasez-les. Tout le reste est secondaire.",
	],
	"honorable": [
		"Défendons notre peuple avec dignité.",
		"Nous combattons pour protéger, pas pour détruire.",
		"Que nos actes honorent les anciens.",
	],
}

# Contextes réactifs — faction-flavored
const REACTIVE_CONTEXTS: Dictionary = {
	"opp_offensive": [
		"Ils nous attaquent — que les marais les avalent.",
		"Leur audace est leur faiblesse. Répondons.",
		"Ils chargent. Parfait — nous les attendions.",
	],
	"opp_defensive": [
		"Ils reculent dans leurs coques. L'occasion est là.",
		"Leur hésitation est notre victoire. Avançons.",
		"Ils se terrent — c'est leur erreur.",
	],
	"we_lost_units": [
		"Du sang a coulé. Cela ne restera pas sans réponse.",
		"Nos camarades sont tombés. Ce n'est pas fini.",
		"La perte nous coûte, mais pas notre volonté.",
	],
	"opp_gained_ground": [
		"Ils avancent sur notre territoire. Inacceptable.",
		"Chaque mètre qu'ils prennent, on le reprend double.",
		"Ils croient avoir gagné du terrain. Erreur.",
	],
	"we_winning": [
		"Le momentum est nôtre. Ne le laissons pas filer.",
		"Ils fléchissent. C'est le moment de finir.",
		"La bataille penche. Assurons la victoire.",
	],
	"opening": [
		"Les marais observent. Montrons-leur notre puissance.",
		"Que la bataille commence. Nous sommes prêts.",
		"Territoire défendu. Que les intrus avancent.",
	],
}

static func get_data() -> Dictionary:
	return {
		"id": ID, "label": LABEL, "color": COLOR, "color_dark": COLOR_DARK,
		"tone": TONE, "vocab": VOCAB,
		"personality_closings": PERSONALITY_CLOSINGS,
		"reactive_contexts": REACTIVE_CONTEXTS,
	}
