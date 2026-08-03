class_name Dilemmas
extends RefCounted

# 5 dilemmes d'onboarding.
# Chaque choix applique un delta de traits sur PersonalitySystem.
# Format : { "situation", "choices": [{ "label", "delta" }] }

const ALL: Array = [

	# ── Dilemme 1 — La trahison ────────────────────────────────────
	{
		"situation": "Votre meilleur capitaine a fui devant l'ennemi, abandonnant ses hommes sous les flèches. Il revient, repentant, la tête basse.",
		"choices": [
			{
				"label": "L'exécuter devant les troupes. La peur est contagieuse.",
				"delta": {"impitoyable": 25, "honorable": -10}
			},
			{
				"label": "Lui accorder une dernière chance. Tout homme peut se racheter.",
				"delta": {"humble": 20, "honorable": 15}
			},
			{
				"label": "L'ignorer. Ce qui est fait est fait — inutile d'y perdre du temps.",
				"delta": {"arrogant": 20, "humble": -5}
			},
		]
	},

	# ── Dilemme 2 — L'allié encerclé ──────────────────────────────
	{
		"situation": "Un clan allié est encerclé à trois jours de marche. Les secourir vous coûtera du temps, des ressources et peut-être des vies.",
		"choices": [
			{
				"label": "Nous allons les chercher. Nous avons juré de les protéger.",
				"delta": {"honorable": 25, "humble": 10}
			},
			{
				"label": "Qu'ils se débrouillent. Nous avons nos propres batailles à mener.",
				"delta": {"impitoyable": 25, "arrogant": 10}
			},
			{
				"label": "Envoyer un petit détachement — juste assez pour paraître solidaire.",
				"delta": {"arrogant": 20, "impitoyable": 10}
			},
		]
	},

	# ── Dilemme 3 — Le prisonnier ──────────────────────────────────
	{
		"situation": "Vous capturez un général ennemi. Il offre des informations vitales sur les positions adverses en échange de sa liberté.",
		"choices": [
			{
				"label": "Accepter le marché et le libérer. Sa parole a de la valeur.",
				"delta": {"honorable": 25, "humble": 5}
			},
			{
				"label": "Prendre ses informations, puis l'emprisonner. La guerre n'a pas de règles.",
				"delta": {"impitoyable": 20, "arrogant": 10}
			},
			{
				"label": "Refuser tout marchandage. Les ennemis n'ont aucun droit.",
				"delta": {"honorable": 10, "impitoyable": 15}
			},
		]
	},

	# ── Dilemme 4 — Le village neutre ─────────────────────────────
	{
		"situation": "Votre armée traverse un village neutre. Vos troupes sont épuisées et affamées. Le village a des réserves suffisantes pour les nourrir.",
		"choices": [
			{
				"label": "Réquisitionner ce dont nous avons besoin. La guerre l'exige.",
				"delta": {"impitoyable": 20, "arrogant": 10}
			},
			{
				"label": "Négocier un échange équitable. Leur neutralité mérite le respect.",
				"delta": {"honorable": 20, "humble": 15}
			},
			{
				"label": "Passer sans rien demander. La faim forge les meilleurs soldats.",
				"delta": {"humble": 15, "honorable": 10}
			},
		]
	},

	# ── Dilemme 5 — La victoire facile ────────────────────────────
	{
		"situation": "Vous repérez une opportunité : attaquer l'ennemi pendant qu'il dort, sans défense. Une victoire certaine — mais sans gloire.",
		"choices": [
			{
				"label": "Frapper maintenant. La victoire est la seule chose qui compte.",
				"delta": {"impitoyable": 25, "honorable": -15}
			},
			{
				"label": "Attendre l'aube et les affronter en combat loyal.",
				"delta": {"honorable": 25, "humble": 10}
			},
			{
				"label": "Envoyer un messager les prévenir. Nous voulons une vraie victoire.",
				"delta": {"honorable": 20, "arrogant": 10}
			},
		]
	},
]

# Phrase résumé selon le trait dominant post-onboarding
const SUMMARY_PHRASES: Dictionary = {
	"arrogant":    "Vos décisions révèlent un chef sûr de lui, qui ne doute pas de sa supériorité.",
	"humble":      "Vos décisions révèlent un stratège mesuré, qui écoute et observe avant d'agir.",
	"impitoyable": "Vos décisions révèlent un commandant sans compromis, pour qui la victoire justifie tout.",
	"honorable":   "Vos décisions révèlent un dirigeant droit et loyal, guidé par un code strict.",
}

const FACTION_PROMPT: String = "Il est maintenant temps de choisir quelle armée vous allez mener au combat."
