class_name FactionRobots
extends RefCounted

const ID:    String = "robots"
const LABEL: String = "Armée des Samouraïs Mécaniques"
const COLOR: Color  = Color(0.6, 0.6, 0.8)
const COLOR_DARK: Color = Color(0.2, 0.2, 0.35)

const TONE: String = "stoic"

const VOCAB: Dictionary = {
	"soldier": "Unité de combat",
	"tank":    "Blindé lourd",
	"archer":  "Tireur de précision",
	"healer":  "Unité de soutien",
	"leader":  "Maître Samouraï",
	"enemy":   "la cible",
	"victory": "l'objectif est atteint",
	"defeat":  "le protocole a échoué",
}

const PERSONALITY_CLOSINGS: Dictionary = {
	"arrogant": [
		"Notre supériorité technologique n'est pas discutable. Exécutez.",
		"Ils ne peuvent pas gagner. C'est calculé. Avancez.",
		"Notre analyse est sans faille. La victoire est certaine.",
	],
	"humble": [
		"Les calculs ne sont jamais parfaits. Restons adaptables.",
		"L'humilité est un algorithme. Observons avant d'agir.",
		"Aucun protocole ne remplace la prudence. Soyons mesurés.",
	],
	"impitoyable": [
		"Efficacité maximale. Sentiments : hors protocole.",
		"L'objectif prime. Les pertes collatérales sont calculées.",
		"Exécution sans hésitation. C'est ce qui nous définit.",
	],
	"honorable": [
		"Le Bushido mécanique exige intégrité dans le combat.",
		"Même les machines peuvent avoir du code éthique.",
		"Nous combattons avec précision ET avec honneur.",
	],
}

const REACTIVE_CONTEXTS: Dictionary = {
	"opp_offensive": [
		"Attaque ennemie détectée. Protocole de réponse activé.",
		"Leur assaut est dans nos paramètres. Répondons.",
		"Charge ennemie confirmée. Ajustement tactique en cours.",
	],
	"opp_defensive": [
		"Retrait ennemi détecté. Exploitons cette position.",
		"Ils se replient. Données favorables. Avançons.",
		"Leur hésitation est une donnée exploitable. Agissons.",
	],
	"we_lost_units": [
		"Unités perdues. Recalcul en cours. Continuons.",
		"Pertes enregistrées. L'objectif reste prioritaire.",
		"Nos unités sont tombées. Le protocole continue.",
	],
	"opp_gained_ground": [
		"Terrain perdu calculé. Correction nécessaire.",
		"Leur avance est temporaire. Rééquilibrage activé.",
		"Paramètres défavorables détectés. Correction immédiate.",
	],
	"we_winning": [
		"Avantage tactique confirmé. Finalisons l'objectif.",
		"Données favorables. Maintenir la pression.",
		"Victoire à 78% de probabilité. Continuons ce protocole.",
	],
	"opening": [
		"Systèmes en ligne. Protocole de combat activé.",
		"Analyse du terrain complète. Début des hostilités.",
		"Initialisation du combat. Tous les systèmes sont opérationnels.",
	],
	"opp_flanking_right": [
		"Pattern détecté : contournement droit récurrent. Contre-mesure chargée.",
		"Flanc droit utilisé 2+ fois. Probabilité de récurrence : élevée. Anticipons.",
		"Leur boucle tactique droite est identifiée. Exploitation en cours.",
		"Déviation droite répétée confirmée. Repositionnement optimal calculé.",
	],
	"opp_flanking_left": [
		"Pattern détecté : contournement gauche récurrent. Adaptation engagée.",
		"Flanc gauche réutilisé. Données suffisantes pour neutralisation.",
		"Leur boucle tactique gauche est dans nos paramètres. Répondons.",
		"Contournement gauche indexé. Contre-protocole en attente d'exécution.",
	],
	"opp_always_offensive": [
		"Mode offensif permanent détecté. Protocole d'absorption et contre-attaque activé.",
		"L'ennemi attaque à chaque cycle. Données exploitables. Préparons la réponse.",
		"Agressivité systématique confirmée. Vulnérabilité calculée : flancs exposés.",
		"Boucle offensive ennemie identifiée. Redirection de leurs vecteurs d'attaque.",
	],
	"opp_always_defensive": [
		"Posture défensive permanente détectée. Pression maximale recommandée.",
		"L'ennemi ne contre-attaque pas. Avance méthodique activée.",
		"Défense statique confirmée. Initiative totale disponible. Exploitons-la.",
		"Passivité ennemie indexée. Protocole d'encerclement progressif engagé.",
	],
}

static func get_data() -> Dictionary:
	return {
		"id": ID, "label": LABEL, "color": COLOR, "color_dark": COLOR_DARK,
		"tone": TONE, "vocab": VOCAB,
		"personality_closings": PERSONALITY_CLOSINGS,
		"reactive_contexts": REACTIVE_CONTEXTS,
	}
