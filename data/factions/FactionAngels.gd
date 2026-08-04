class_name FactionAngels
extends RefCounted

const ID:    String = "angels"
const LABEL: String = "Armée des Anges"
const COLOR: Color  = Color(0.95, 0.95, 1.0)
const COLOR_DARK: Color = Color(0.4, 0.4, 0.7)

const TONE: String = "prophetic"

const VOCAB: Dictionary = {
	"soldier": "Soldat de lumière",
	"tank":    "Gardien céleste",
	"archer":  "Veilleur",
	"healer":  "Séraphin soignant",
	"leader":  "Archange",
	"enemy":   "les ténèbres",
	"victory": "la lumière l'emporte",
	"defeat":  "nous avons failli à notre mission",
}

const PERSONALITY_CLOSINGS: Dictionary = {
	"arrogant": [
		"La lumière ne connaît pas la défaite. Avancez.",
		"Nous sommes l'ordre. Ils sont le chaos. C'est sans appel.",
		"Notre victoire est écrite dans les cieux. Exécutez-la.",
	],
	"humble": [
		"Nous ne combattons pas pour la gloire, mais pour la paix.",
		"Que chaque pas soit mesuré. Notre mission est sacrée.",
		"La lumière ne s'impose pas — elle éclaire. Soyons sages.",
	],
	"impitoyable": [
		"Les ténèbres ne méritent aucune miséricorde.",
		"Notre mission exige des sacrifices. Que ce soit fait.",
		"Chaque hésitation coûte des âmes. Agissez maintenant.",
	],
	"honorable": [
		"Combattons avec la grâce de ceux qui servent le bien.",
		"Notre force vient de notre intégrité. Ne la trahissons pas.",
		"Que nos actes méritent les ailes que nous portons.",
	],
}

const REACTIVE_CONTEXTS: Dictionary = {
	"opp_offensive": [
		"Les ténèbres chargent. La lumière ne recule pas.",
		"Ils nous attaquent — notre foi est notre bouclier.",
		"Leur assaut était attendu. Répondons avec clarté.",
	],
	"opp_defensive": [
		"Ils se terrent dans l'ombre. Que la lumière les force à sortir.",
		"Leur repli est une faiblesse déguisée. Exploitons-la.",
		"Ils hésitent. Notre certitude est notre avantage.",
	],
	"we_lost_units": [
		"Des soldats de lumière sont tombés. Leur sacrifice ne sera pas vain.",
		"Nos frères sont tombés. Leur mémoire nous guide.",
		"La perte est réelle. Notre détermination l'est davantage.",
	],
	"opp_gained_ground": [
		"Les ténèbres avancent. Nous devons les repousser.",
		"Chaque terrain qu'ils prennent assombrit ce monde. Reprenons-le.",
		"Ils progressent. Notre mission est d'en finir.",
	],
	"we_winning": [
		"La lumière triomphe. Ne relâchons pas.",
		"Ils s'effondrent devant la clarté. Achevons cette mission.",
		"La victoire est proche. Restons dignes jusqu'à la fin.",
	],
	"opening": [
		"Soldats de lumière — que cette bataille soit juste.",
		"Nos ailes portent le poids de la mission. En avant.",
		"Que les ténèbres connaissent aujourd'hui leur limite.",
	],
	"opp_flanking_right": [
		"Les ténèbres glissent toujours par la droite — leur chemin est connu.",
		"Ce flanc droit répété trahit leur âme. Fermons-le avec grâce.",
		"Ils reviennent par la droite. La lumière voit au-delà de leurs ruses.",
		"Encore la droite. Leur schéma est prévisible ; notre réponse, non.",
	],
	"opp_flanking_left": [
		"La gauche encore. Les ténèbres répètent leurs erreurs.",
		"Ce flanc gauche est leur refuge habituel. Illuminons-le.",
		"Ils reviennent par la gauche. La lumière anticipe ce qu'ils croient cacher.",
		"Encore cette gauche. Notre mission est de les guider hors de leurs ombres.",
	],
	"opp_always_offensive": [
		"Ils attaquent sans relâche — la rage des ténèbres est sans sagesse.",
		"Leur furie offensive ne connaît pas la raison. La lumière, si.",
		"Toujours charger. C'est le signe d'une âme sans paix.",
		"Leur agressivité est constante. Que notre calme soit notre force.",
	],
	"opp_always_defensive": [
		"Ils se réfugient dans l'ombre. Que la lumière les en extirpe.",
		"Passivité totale. Ce n'est pas la paix — c'est la peur.",
		"Ils se terrent. Nous devons porter la lumière jusque dans leurs lignes.",
		"Leur repli permanent est une invitation. Avançons avec certitude.",
	],
}

static func get_data() -> Dictionary:
	return {
		"id": ID, "label": LABEL, "color": COLOR, "color_dark": COLOR_DARK,
		"tone": TONE, "vocab": VOCAB,
		"personality_closings": PERSONALITY_CLOSINGS,
		"reactive_contexts": REACTIVE_CONTEXTS,
	}
