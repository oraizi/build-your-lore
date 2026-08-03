class_name OutcomeTree
extends RefCounted

# ══════════════════════════════════════════════════════════════════
#  ARBRE POST-BATAILLE — MATRICE 3×3
#
#  Étape 1 : le PERDANT choisit (se rendre / insulter / fuir)
#  Étape 2 : le GAGNANT répond selon le choix du perdant
#
#  Chaque combinaison → { phrases, deltas, effets carry-over }
# ══════════════════════════════════════════════════════════════════

# ── Choix du PERDANT ───────────────────────────────────────────────
const LOSER_ACTIONS: Array = [
	{
		"id":    "surrender",
		"label": "Se rendre",
		"desc":  "Vous déposez les armes. La bataille est perdue.",
		"phrases": [
			"Nous nous rendons. La bataille est vôtre.",
			"C'est terminé. Nous déposons les armes.",
			"Je reconnais votre victoire. Nous nous rendons.",
			"La défaite est acceptée. Faites de nous ce que vous voulez.",
		],
	},
	{
		"id":    "insult",
		"label": "Insulter",
		"desc":  "Même vaincu, vous refusez de vous soumettre.",
		"phrases": [
			"Vous avez gagné cette fois. Profitez-en bien.",
			"La chance était de votre côté. Rien de plus.",
			"Vous n'avez pas gagné — vous avez survécu. Pour l'instant.",
			"Cette défaite ne sera pas la dernière fois qu'on se voit.",
		],
	},
	{
		"id":    "flee",
		"label": "Fuir",
		"desc":  "Vous ordonnez la retraite immédiate.",
		"phrases": [
			"Retraite ! Sauvez ce qui peut l'être.",
			"On se replie. Maintenant.",
			"Nous reviendrons. Retraite immédiate.",
			"Dispersez-vous. On se retrouve au camp.",
		],
	},
]

# ── Réponses du GAGNANT selon le choix du perdant ─────────────────
const WINNER_RESPONSES: Dictionary = {

	# ── Si le perdant se rend ─────────────────────────────────────
	"surrender": [
		{
			"id":    "accept_noble",
			"label": "Accepter noblement",
			"desc":  "Vous honorez la reddition. La guerre a des règles.",
			"phrases": [
				"Votre courage à vous rendre mérite le respect. Vous êtes libres.",
				"La défaite n'efface pas la bravoure. Partez avec votre honneur.",
				"Reddition acceptée. Les lois de la guerre seront respectées.",
				"Je vous accorde la vie. Partez — et ne revenez pas.",
			],
			"personality_delta": {"honorable": 15, "humble": 5},
			"elo_delta": 12.0,
			"carry_over": {"morale_bonus_next": 5.0, "desc": "+5 moral au prochain combat (acte honorable)"},
		},
		{
			"id":    "execute",
			"label": "Exécuter quand même",
			"desc":  "Leur reddition ne change rien. La guerre n'a pas de pitié.",
			"phrases": [
				"La reddition ne suffit pas. Votre faiblesse a des conséquences.",
				"Vous avez perdu. Les vaincus ne font pas de règles.",
				"Déposé les armes ne vous sauve pas. Exécutez-les.",
				"Pas de prisonniers. La guerre est simple.",
			],
			"personality_delta": {"impitoyable": 20, "honorable": -10},
			"elo_delta": -5.0,
			"carry_over": {"morale_penalty_next": -3.0, "desc": "-3 moral au prochain combat (réputation ternie)"},
		},
		{
			"id":    "tribute",
			"label": "Réclamer un tribut",
			"desc":  "La victoire mérite une compensation.",
			"phrases": [
				"Votre liberté a un prix. Vous savez ce que nous voulons.",
				"Je vous offre la vie — en échange de ce qui nous est dû.",
				"Reddition acceptée. Mais rien n'est gratuit.",
				"La défaite coûte. Vous paierez le prix de votre liberté.",
			],
			"personality_delta": {"arrogant": 15, "humble": -5},
			"elo_delta": 5.0,
			"carry_over": {},
		},
	],

	# ── Si le perdant insulte ─────────────────────────────────────
	"insult": [
		{
			"id":    "dismiss",
			"label": "Mépriser avec hauteur",
			"desc":  "Leur insulte ne mérite même pas de réponse.",
			"phrases": [
				"Les vaincus qui parlent encore. Touchant.",
				"Vos mots sont aussi solides que votre défense.",
				"Continuez à parler. Ça ne changera pas l'issue.",
				"L'impuissance fait parler. Je comprends.",
			],
			"personality_delta": {"arrogant": 15},
			"elo_delta": 3.0,
			"carry_over": {},
		},
		{
			"id":    "respond_honor",
			"label": "Répondre avec dignité",
			"desc":  "Vous répondez sans vous abaisser à leur niveau.",
			"phrases": [
				"Gardez votre fierté. Elle est tout ce qu'il vous reste.",
				"Je respecte la résistance, même dans la défaite.",
				"Vos mots ne m'atteignent pas. La bataille est parlée.",
				"Vous avez combattu avec courage. C'est tout ce qui compte.",
			],
			"personality_delta": {"honorable": 15, "humble": 10},
			"elo_delta": 10.0,
			"carry_over": {"morale_bonus_next": 3.0, "desc": "+3 moral (noblesse reconnue)"},
		},
		{
			"id":    "punish",
			"label": "Punir l'insolence",
			"desc":  "L'insulte d'un vaincu ne restera pas sans réponse.",
			"phrases": [
				"L'insolence a un coût. Vous allez l'apprendre.",
				"Vos mots vous ont condamné. Emmenez-les.",
				"Insulter le vainqueur était votre dernière erreur.",
				"La défaite ne vous donne pas le droit de parler ainsi.",
			],
			"personality_delta": {"impitoyable": 20, "honorable": -8},
			"elo_delta": -3.0,
			"carry_over": {},
		},
	],

	# ── Si le perdant fuit ────────────────────────────────────────
	"flee": [
		{
			"id":    "let_go",
			"label": "Les laisser partir",
			"desc":  "Poursuivre des fuyards use les troupes inutilement.",
			"phrases": [
				"Laissez-les partir. La victoire est acquise.",
				"Poursuivre des fuyards ne sert à rien. On s'arrête ici.",
				"Qu'ils fuient. On a gagné ce qu'on était venu prendre.",
				"Inutile de les poursuivre. La bataille est terminée.",
			],
			"personality_delta": {"humble": 15, "honorable": 5},
			"elo_delta": 8.0,
			"carry_over": {"morale_bonus_next": 4.0, "desc": "+4 moral (troupes reposées, pas de poursuite)"},
		},
		{
			"id":    "pursue",
			"label": "Poursuivre",
			"desc":  "Une victoire incomplète revient à une défaite future.",
			"phrases": [
				"Poursuivez-les. Pas de répit pour les fuyards.",
				"On ne les laisse pas s'en sortir. En avant.",
				"Poursuivez jusqu'à ce qu'ils soient hors d'état de nuire.",
				"La fuite n'est pas une fin. Rattrapez-les.",
			],
			"personality_delta": {"arrogant": 15, "impitoyable": 5},
			"elo_delta": 5.0,
			# La poursuite fatigue les troupes → malus au prochain combat
			"carry_over": {
				"morale_penalty_next": -4.0,
				"unit_penalty_next": 1,
				"desc": "-4 moral + 1 unité indisponible (troupes épuisées par la poursuite)",
			},
		},
		{
			"id":    "ambush",
			"label": "Tendre une embuscade",
			"desc":  "Laisser fuir puis couper la retraite.",
			"phrases": [
				"Laissez-les fuir… puis coupez-leur la retraite.",
				"L'embuscade est préparée. Qu'ils croient s'en sortir.",
				"On les laisse partir — et on les attend au tournant.",
				"La fuite est un piège. Le nôtre.",
			],
			"personality_delta": {"impitoyable": 20, "humble": -5},
			"elo_delta": 7.0,
			"carry_over": {"morale_bonus_next": 6.0, "desc": "+6 moral (embuscade réussie, coup psychologique)"},
		},
	],
}

# ── Sélection IA du choix du perdant selon personnalité ───────────
static func ai_loser_choice(dominant_trait: String, morale: float) -> String:
	if morale < 20.0:
		# moral très bas → fuir en priorité
		match dominant_trait:
			"honorable": return "surrender"
			_:            return "flee"
	match dominant_trait:
		"honorable":   return "surrender"
		"humble":      return "surrender"
		"arrogant":    return "insult"
		"impitoyable": return "flee"
	return "flee"
