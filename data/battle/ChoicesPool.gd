class_name ChoicesPool
extends RefCounted

# ══════════════════════════════════════════════════════════════════
#  ARCHITECTURE EN 4 COUCHES
#
#  PHRASE FINALE =
#    [contexte_réactif]  ← ce que l'adversaire vient de faire
#  + [terrain_destination] ← où vont aller les unités sur la carte
#  + [noyau_tactique × état_moral] ← le choix dans le contexte moral
#  + [closing_personnalité] ← stocké dans les fichiers Faction*.gd
#
#  Le ChoiceGenerator assemble ces 4 couches à la volée.
# ══════════════════════════════════════════════════════════════════

# ── COUCHE 1 — Contextes réactifs (6 situations × 5 variantes) ────
# Clé : situation + index de variante
# Utilisé par : ChoiceGenerator selon opponent_last_action + board_state

const REACTIVE: Dictionary = {
	"opp_flanking_right": [
		"Ils contournent toujours par la droite —",
		"Leur stratégie de flanc droit est prévisible —",
		"Trois fois par la droite — ils ne changent pas —",
		"Ils reviennent encore sur notre flanc droit —",
	],
	"opp_flanking_left": [
		"Ils reviennent encore par la gauche —",
		"Le flanc gauche est leur obsession —",
		"Trois fois par la gauche — ils s'y accrochent —",
		"Leur manœuvre gauche est devenue prévisible —",
	],
	"opp_always_offensive": [
		"L'ennemi attaque sans relâche —",
		"Ils n'ont que l'assaut en tête —",
		"Leur agressivité constante est une faiblesse —",
		"Ils chargent tour après tour — préparons la riposte —",
	],
	"opp_always_defensive": [
		"Ils se terrent obstinément —",
		"L'ennemi refuse de bouger —",
		"Leur passivité est une invitation à frapper —",
		"Ils se cachent derrière leurs lignes — profitons-en —",
	],
	"opp_offensive": [
		"Leur assaut vient de commencer —",
		"Ils ont chargé ce tour —",
		"L'ennemi attaque en force —",
		"Leur offensive est lancée —",
		"Ils ont décidé d'attaquer —",
	],
	"opp_defensive": [
		"Ils se replient derrière leurs lignes —",
		"L'ennemi consolide sa position —",
		"Ils choisissent la défense —",
		"Leur retrait est visible —",
		"Ils hésitent et se terrent —",
	],
	"opp_gained_ground": [
		"Ils avancent sur notre position —",
		"L'ennemi gagne du terrain —",
		"Ils progressent vers nous —",
		"Leur progression est réelle —",
		"Ils s'approchent dangereusement —",
	],
	"we_lost_units": [
		"Nous venons de perdre des hommes —",
		"Des unités sont tombées —",
		"Nos pertes sont réelles —",
		"Le combat nous a coûté —",
		"Nos rangs se sont amincis —",
	],
	"we_winning": [
		"Nous avons l'avantage —",
		"Le momentum est nôtre —",
		"Ils fléchissent —",
		"La bataille penche en notre faveur —",
		"Nous dominons ce tour —",
	],
	"opening": [
		"La bataille s'ouvre —",
		"Le premier contact approche —",
		"Les lignes se font face —",
		"L'affrontement commence —",
		"Le terrain est encore neutre —",
	],
}

# ── COUCHE 2 — Modificateurs terrain destination (5 terrains × 4) ─
# Inséré entre le contexte réactif et le noyau tactique.
# "" = plaine (pas de modificateur)

const TERRAIN_MOD: Dictionary = {
	"plain":    ["", "", "", ""],
	"forest":   [
		"le couvert de la forêt vous attend.",
		"les arbres offrent un abri.",
		"la forêt dissimule notre mouvement.",
		"l'ombre des bois nous protège.",
	],
	"mountain": [
		"les hauteurs sont à prendre.",
		"la colline nous donnera l'avantage.",
		"le terrain élevé est accessible.",
		"prenez ces positions en hauteur.",
	],
	"river":    [
		"la rivière va ralentir leur réponse.",
		"franchissez l'eau avant qu'ils réagissent.",
		"le cours d'eau est notre ligne de défense.",
		"utilisez la rivière comme obstacle naturel.",
	],
	"enemy_mountain": [
		"ils tiennent les hauteurs — attention.",
		"le terrain les avantage — soyons précis.",
		"ils dominent de là-haut — compensons.",
		"leur position en hauteur est un risque réel.",
	],
}

# ── COUCHE 3 — Noyaux tactiques (11 choix × 4 états moraux × 4 var) ─
# Clé : choice_id → moral_state → [variantes]

const CORES: Dictionary = {

	# ── Achever le leader ──────────────────────────────────────────
	"finish_leader": {
		"confident": [
			"leur commandant est à découvert. Concentrez tout sur lui — finissons-en.",
			"le leader ennemi est exposé. Toutes les unités sur sa position.",
			"c'est le moment. Visez leur commandant — la bataille s'arrête là.",
			"leur chef est seul. L'éliminer met fin à tout résistance.",
		],
		"stable": [
			"leur commandant est vulnérable. Saisissons l'occasion.",
			"frappez leur leader maintenant qu'il est à découvert.",
			"cette ouverture ne se représentera pas. Le commandant en cible.",
			"le moral ennemi s'effondre. Abattre leur chef clôt la bataille.",
		],
		"shaken": [
			"si on abat leur chef, la bataille est finie. On tente.",
			"leur commandant est notre seule sortie. Toutes les forces sur lui.",
			"couper la tête du serpent. C'est notre chance de renverser le cours.",
			"tout sur le leader adverse. C'est l'ouverture qu'il nous fallait.",
		],
		"desperate": [
			"leur leader ou nous. Plus d'autre option.",
			"abattre leur commandant — la seule voie qui reste.",
			"tout sur leur chef. Si on échoue, c'est fini de toute façon.",
			"la tête ou rien. On charge tout sur leur commandant.",
		],
	},

	# ── Assaut total ───────────────────────────────────────────────
	"full_assault": {
		"confident": [
			"toutes les lignes avancent. La victoire ou le chaos — il n'y a pas de milieu.",
			"on charge sur toute la ligne. Leur centre ne tiendra pas.",
			"toutes les unités en avant. C'est maintenant ou jamais.",
			"l'assaut général est lancé. Aucune hésitation.",
		],
		"stable": [
			"on avance en force. Maintenir la cohésion des lignes.",
			"l'offensive totale est la bonne décision ici.",
			"tous les groupes avancent ensemble. Restez groupés.",
			"on pousse sur toute la ligne. Surveillez les flancs.",
		],
		"shaken": [
			"on n'a plus le luxe de la prudence. En avant.",
			"charger maintenant ou subir encore. Le choix est fait.",
			"l'assaut est risqué mais rester passif est pire.",
			"toutes les forces en avant. Rien à perdre à rester.",
		],
		"desperate": [
			"mourir en chargeant vaut mieux que vivre à genoux.",
			"si on tombe, on tombe en attaquant. En avant.",
			"l'assaut final. Tout ou rien.",
			"charger. C'est la seule issue qui reste.",
		],
	},

	# ── Débordement gauche ─────────────────────────────────────────
	"left_flank": {
		"confident": [
			"les fantassins percent le flanc gauche. Les archers couvrent. Les chars suivent.",
			"débordement par la gauche. Le flanc adverse est exposé.",
			"on contourne par la gauche. Surprenons-les hors ligne.",
			"flanc gauche ouvert. On y va maintenant.",
		],
		"stable": [
			"débordement gauche. Fantassins ouvrent, chars consolident.",
			"on presse le flanc gauche. Archers en soutien.",
			"manœuvre sur le flanc gauche. Gardez la cohésion.",
			"la gauche est accessible. On l'utilise.",
		],
		"shaken": [
			"le flanc gauche est notre seule option propre.",
			"on contourne à gauche. Éviter le centre pour l'instant.",
			"débordement gauche — c'est plus sûr que le centre.",
			"gauche. On sort du piège frontal par là.",
		],
		"desperate": [
			"tout par la gauche. On brise leur flanc ou on tombe.",
			"le flanc gauche ou rien. On y va maintenant.",
			"débordement désespéré par la gauche. Dernier recours.",
			"flanc gauche — c'est notre seule chance de sortir de ça.",
		],
	},

	# ── Débordement droit ──────────────────────────────────────────
	"right_flank": {
		"confident": [
			"les chars fracturent le flanc droit. Les fantassins ouvrent la brèche.",
			"débordement par la droite. Leur flanc est vulnérable.",
			"on contourne par la droite. Les chars mènent l'assaut.",
			"flanc droit — c'est là qu'on les prend.",
		],
		"stable": [
			"pression sur le flanc droit. Les chars ouvrent, fantassins suivent.",
			"débordement droit en cours. Archers en couverture.",
			"on exploite le flanc droit. Maintenir la pression.",
			"la droite est ouverte. On y envoie les chars.",
		],
		"shaken": [
			"le flanc droit est notre sortie. On l'utilise.",
			"on contourne à droite — éviter le centre.",
			"débordement droit, plus sûr que l'affrontement direct.",
			"droite. C'est là qu'on se dégage.",
		],
		"desperate": [
			"tout par la droite. Les chars ouvrent, tout le monde suit.",
			"flanc droit — dernier recours. On y va.",
			"débordement désespéré. Le flanc droit ou la défaite.",
			"droite, maintenant. C'est la seule issue.",
		],
	},

	# ── Tenaille ───────────────────────────────────────────────────
	"pincer": {
		"confident": [
			"fantassins à gauche, chars à droite. Les archers font la jonction au centre.",
			"manœuvre en tenaille. On les encercle.",
			"deux branches simultanées. Leur centre se retrouve isolé.",
			"la tenaille se referme. Ils n'ont nulle part où aller.",
		],
		"stable": [
			"tenaille coordonnée. Les deux flancs en même temps.",
			"on les prend en cisaille. Archers au centre.",
			"mouvement de tenaille. Surveiller la synchronisation.",
			"double débordement. Gardez les archers au centre.",
		],
		"shaken": [
			"la tenaille est risquée mais c'est la bonne décision.",
			"on les prend en tenaille — ça divise leur attention.",
			"deux flancs simultanés. Ça leur ôte le choix de la réponse.",
			"tenaille. Si ça tient, on renverse la situation.",
		],
		"desperate": [
			"tout ou rien — la tenaille. On encercle ou on tombe.",
			"manœuvre de tenaille désespérée. C'est notre meilleur coup.",
			"la tenaille finale. Deux fronts pour les paralyser.",
			"encerclement maintenant. C'est notre dernière carte.",
		],
	},

	# ── Tenir la ligne ─────────────────────────────────────────────
	"hold_line": {
		"confident": [
			"fantassins et chars tiennent. Les archers avancent pour presser à distance.",
			"on tient la ligne et on use leur offensive.",
			"défense solide. Archers en pression. Attendons leur erreur.",
			"ligne tenue. Archers au front. Ils finiront par craquer.",
		],
		"stable": [
			"on maintient nos positions. Archers progressent légèrement.",
			"tenir la ligne ici. Archers en soutien rapproché.",
			"défense de ligne. On ne recule pas mais on ne charge pas.",
			"position tenue. Archers en avant. On attend.",
		],
		"shaken": [
			"tenir la ligne coûte que coûte. On ne peut pas se permettre de reculer.",
			"on tient. Les archers couvrent. Pas de mouvement imprudent.",
			"position défensive ferme. On absorbe et on répond.",
			"tenir ici. C'est notre meilleure option dans cet état.",
		],
		"desperate": [
			"tenir la ligne ou tout s'effondre. Pas le choix.",
			"ligne à tout prix. Un recul ici et c'est fini.",
			"on tient coûte que coûte. Les archers couvrent.",
			"dernière ligne de défense. On ne bouge pas.",
		],
	},

	# ── Couverture de tir ──────────────────────────────────────────
	"archers_cover": {
		"confident": [
			"les fantassins avancent sous couverture de tir. Archers et chars en soutien.",
			"progression sous feu de couverture. Les archers dominent le centre.",
			"avancée protégée. Les archers gardent l'ennemi sous pression.",
			"couverture de tir en place. Fantassins avancent en sécurité.",
		],
		"stable": [
			"couverture d'archers. Les fantassins progressent prudemment.",
			"tir de couverture coordonné. Avancée mesurée.",
			"archers en soutien. Les fantassins avancent méthodiquement.",
			"progression sous couverture. Lente mais sûre.",
		],
		"shaken": [
			"les archers couvrent. Les fantassins avancent sous protection.",
			"on ne peut pas charger — couverture de tir d'abord.",
			"archers en avant pour sécuriser le terrain. Fantassins suivent.",
			"couverture avant tout. On ne peut pas se permettre de perdre plus.",
		],
		"desperate": [
			"les archers couvrent la progression. Dernier mouvement coordonné.",
			"couverture de tir — c'est ce qu'il nous reste.",
			"archers en couverture. Fantassins tentent de percer.",
			"feu de couverture. On essaie de créer une brèche.",
		],
	},

	# ── Repli et soins ─────────────────────────────────────────────
	"retreat_heal": {
		"confident": [
			"on peut se permettre de reculer les fantassins. Les guérisseurs avancent.",
			"repli tactique des premières lignes. Soins et regroupement.",
			"les blessés récupèrent. On consolide avant la prochaine vague.",
			"repli maîtrisé. Les guérisseurs stabilisent les rangs.",
		],
		"stable": [
			"repli des fantassins. Les guérisseurs soignent les blessés.",
			"regroupement et soins. On préserve nos forces.",
			"retrait de la première ligne. Guérisseurs en action.",
			"on soigne les blessés pendant qu'on peut encore le faire.",
		],
		"shaken": [
			"repli maintenant. Les guérisseurs doivent agir avant qu'il soit trop tard.",
			"retraite contrôlée. On ne peut pas continuer ainsi.",
			"soins d'urgence. Les blessés risquent de nous coûter la bataille.",
			"repli et soins — c'est la seule façon de continuer.",
		],
		"desperate": [
			"repli d'urgence. Les guérisseurs soignent. On survit d'abord.",
			"retraite immédiate. Soins. On reprend après.",
			"se replier. Guérisseurs au front. C'est critique.",
			"retraite d'urgence. Si on ne soigne pas maintenant, c'est terminé.",
		],
	},

	# ── Consolider les rangs ───────────────────────────────────────
	"consolidate": {
		"confident": [
			"on resserre les rangs. Les guérisseurs bougent. On attend le bon moment.",
			"consolidation. Profiter de la pause pour se renforcer.",
			"regroupement de toutes les unités. Guérisseurs à l'avant.",
			"rangs resserrés. On choisit notre prochain mouvement.",
		],
		"stable": [
			"consolidation des positions. Guérisseurs en avant.",
			"tout le monde se resserre. On attendait le bon moment.",
			"rangs groupés. Guérisseurs actifs. On tient.",
			"consolidation. Ça nous donne du temps et de la cohésion.",
		],
		"shaken": [
			"il faut se regrouper maintenant. Tout le monde ensemble.",
			"consolidation d'urgence. On ne peut plus s'étaler.",
			"rangs serrés. Guérisseurs au travail. On reprend notre souffle.",
			"regroupement. C'est notre seul moyen de rester solides.",
		],
		"desperate": [
			"tout le monde ensemble. Guérisseurs en avant. On survit groupés.",
			"consolidation finale. Si on reste dispersés, on perd.",
			"rangs serrés. Guérisseurs. Ensemble ou rien.",
			"regroupement d'urgence. La dispersion nous a coûté assez.",
		],
	},

	# ── Embuscade en forêt (terrain-gated: forest) ────────────────
	"forest_ambush": {
		"confident": [
			"les fantassins se dissimulent dans le couvert. Laissons-les s'avancer.",
			"embuscade en forêt. On les attire dans notre piège.",
			"le bois nous cache. On attend qu'ils entrent dans la zone.",
			"dissimulation dans les arbres. On frappe quand ils sont à portée.",
		],
		"stable": [
			"couvert de forêt utilisé. Fantassins en embuscade.",
			"on se cache dans les arbres. L'ennemi ne nous voit pas.",
			"embuscade préparée. Ils vont marcher dedans.",
			"la forêt est notre alliée. On attend le bon moment.",
		],
		"shaken": [
			"la forêt nous protège. On se cache et on attend.",
			"embuscade — c'est plus sûr qu'une charge directe.",
			"couvert forestier. On ne peut pas attaquer de face.",
			"se cacher dans les arbres. L'embuscade est notre sortie.",
		],
		"desperate": [
			"la forêt ou rien. On se cache et on frappe au bon moment.",
			"embuscade désespérée. C'est notre dernière option intelligente.",
			"les arbres nous cachent. C'est notre seule chance.",
			"dissimulation en forêt. Dernier recours tactique.",
		],
	},

	# ── Défense de la rivière (terrain-gated: river) ──────────────
	"river_hold": {
		"confident": [
			"les chars occupent la ligne de rivière. Aucun passage. Archers en couverture.",
			"défense de la rivière. Ils ne passent pas.",
			"la rivière est notre mur. Chars dessus, archers derrière.",
			"ligne de rivière tenue. Aucune traversée possible pour eux.",
		],
		"stable": [
			"défense sur la rivière. Chars en position. Archers surveillent.",
			"on tient la rivière. C'est un avantage naturel.",
			"la rivière est notre ligne de défense. On la tient.",
			"chars sur la rivière. Archers en soutien. On défend ici.",
		],
		"shaken": [
			"la rivière nous protège. On défend ici, pas ailleurs.",
			"ligne de rivière — c'est notre meilleure position défensive.",
			"défense fluviale. La rivière compense notre état.",
			"on tient la rivière. C'est le seul endroit où on peut tenir.",
		],
		"desperate": [
			"la rivière ou la défaite. On défend cette ligne à tout prix.",
			"ligne fluviale finale. Si elle tombe, tout tombe.",
			"chars sur la rivière. Dernier rempart.",
			"défense de la rivière — notre ultime position tenable.",
		],
	},

	# ── Prise des hauteurs (terrain-gated: mountain) ───────────────
	"mountain_position": {
		"confident": [
			"occuper les collines en premier. L'avantage du terrain vaut mieux qu'une charge.",
			"prise des hauteurs. Qui domine la colline domine la bataille.",
			"on prend les hauteurs avant eux. Archers en position dominante.",
			"les collines d'abord. Une fois là-haut, la bataille est à nous.",
		],
		"stable": [
			"on prend les hauteurs. Avantage tactique assuré.",
			"prise de position en hauteur. Archers en position.",
			"les collines sont notre objectif prioritaire.",
			"on monte. Les hauteurs changeront l'issue de cette bataille.",
		],
		"shaken": [
			"les hauteurs compensent notre état. On monte.",
			"prise des collines — ça rééquilibre la bataille.",
			"on a besoin des hauteurs. C'est là qu'on se redresse.",
			"les collines ou rien. Le terrain va compenser nos pertes.",
		],
		"desperate": [
			"les hauteurs sont notre seule chance. On y monte maintenant.",
			"prise des collines — dernier avantage exploitable.",
			"on monte. Les hauteurs ou la défaite.",
			"les collines. Dernier espoir tactique.",
		],
	},

	# ── Intervention du leader ─────────────────────────────────────
	"leader_intervention": {
		"confident": [
			"le commandant prend position visible. Son moral galvanise les troupes.",
			"intervention personnelle du chef. Les rangs se resserrent.",
			"le leader entre dans la bataille. Moral en hausse immédiate.",
			"présence du commandant. L'armée reprend confiance.",
		],
		"stable": [
			"le commandant intervient. Moral stabilisé, ligne tenue.",
			"intervention du leader. Les hommes retrouvent leur souffle.",
			"le chef se montre. Ça change l'atmosphère.",
			"présence du commandant au front. Moral en hausse.",
		],
		"shaken": [
			"le commandant intervient personnellement. C'était nécessaire.",
			"le leader se montre — les hommes en avaient besoin.",
			"intervention du chef. Le moral remonte immédiatement.",
			"présence du commandant. Ça stoppe la déroute.",
		],
		"desperate": [
			"le commandant doit intervenir maintenant. C'est la dernière chance.",
			"intervention personnelle du chef. Tout repose sur ce moment.",
			"le leader entre dans la mêlée. Moral critique relevé.",
			"le commandant se montre. Dernier souffle de moral.",
		],
	},

	# ── Percée centrale ────────────────────────────────────────────
	"charge_center": {
		"confident": [
			"tout passe par le centre. L'infanterie perce, les chars déferlent derrière.",
			"on enfonce leur centre de plein fouet. Pas de feinte, pas de flanc.",
			"charge centrale directe. On les fracture en deux.",
			"toutes les forces au centre. Pas de subtilité — on traverse.",
		],
		"stable": [
			"percée centrale. Aucune manœuvre — droit devant.",
			"on perce par le centre. L'infanterie ouvre la voie, les chars consolident.",
			"attaque centrale coordonnée. On ne dévie pas.",
			"on frappe leur milieu. Chars en premier, fantassins derrière.",
		],
		"shaken": [
			"on n'a plus le temps de flanquer. On perce le centre ou on tombe.",
			"le centre ou rien. On concentre tout là-dedans.",
			"chars et fantassins au centre. On brise leur ligne ou on perd.",
			"percée au centre — c'est la seule option qui reste.",
		],
		"desperate": [
			"percée finale par le centre. Tout ou rien.",
			"on perce le centre à tout prix. Dernier assaut.",
			"le milieu ou la défaite. On charge.",
			"frappe centrale finale. C'est notre seule chance.",
		],
	},

	# ── Retraite feinte ────────────────────────────────────────────
	"feigned_retreat": {
		"confident": [
			"les fantassins reculent — appât tendu. Les chars surgissent dans la brèche.",
			"retraite simulée. Laissons-les croire qu'on fuit. Les chars frappent quand ils avancent.",
			"piège tendu : l'infanterie leurre, les chars embusquent.",
			"on se retire en façade. Ils avancent — les chars déchargent.",
		],
		"stable": [
			"retraite feinte. Fantassins reculent, chars en attente. On frappe quand ils mordent.",
			"piège classique : retraite apparente, contre-attaque des chars.",
			"fantassins en retrait calculé. Les chars frappent quand l'ennemi avance.",
			"on simule la retraite. Dès qu'ils suivent, les chars surgissent.",
		],
		"shaken": [
			"on n'a plus d'autres options propres. On les attire et on frappe.",
			"retraite calculée — pas une fuite. Les chars attendent le moment.",
			"piège tendu malgré notre état. Si ça passe, on renverse tout.",
			"feinte de retraite. Risqué, mais c'est notre meilleur coup.",
		],
		"desperate": [
			"dernier piège. On recule pour mieux frapper.",
			"retraite feinte désespérée. Si l'ennemi suit, on contre.",
			"le piège ou rien. Fantassins reculent, chars restent prêts.",
			"dernier leurre. On recule — et on frappe fort si ça marche.",
		],
	},

	# ── Contre-charge ──────────────────────────────────────────────
	"counter_charge": {
		"confident": [
			"on absorbe leur charge et on répond du double. Les chars avancent au bon moment.",
			"les tanks tiennent, les archers couvrent. On laisse venir et on contre.",
			"leur assaut se brise sur notre ligne. Chars en avant pour la réplique.",
			"on attend leur vague. Les chars avancent pour la casser.",
		],
		"stable": [
			"contre-charge mesurée. On absorbe et on réplique.",
			"les chars en avant, les fantassins tiennent. On répond à leur pression.",
			"on laisse venir, on contre. Timing discipliné.",
			"brace — contre-charge coordonnée. Archers en couverture.",
		],
		"shaken": [
			"on ne peut plus attaquer frontalement. On contre leur prochain assaut.",
			"contre-charge — c'est plus sûr que d'attaquer à découvert.",
			"absorber et répondre. C'est notre meilleure option dans cet état.",
			"on attend leur mouvement pour contre-charger. Pas d'autre choix.",
		],
		"desperate": [
			"contre-charge finale. Ils avancent — on frappe.",
			"on attend leur charge et on contrecarre. Dernier recours.",
			"si on frappe quand ils avancent, on a une chance.",
			"absorption et contre. C'est notre dernier espoir.",
		],
	},

	# ── Harcèlement de flanc ───────────────────────────────────────
	"harass_flanks": {
		"confident": [
			"les archers balayent le flanc. Les fantassins pressent le centre.",
			"harcèlement de flanc. Les archers perturbent, les fantassins avancent.",
			"archers en balayage, infanterie au centre. On ne leur laisse pas respirer.",
			"pression multi-axe. Archers sur le flanc, fantassins devant.",
		],
		"stable": [
			"archers en harcèlement de flanc. Fantassins maintiennent le centre.",
			"on déstabilise leur flanc pendant que l'infanterie avance.",
			"harcèlement coordonné. Archers à droite, fantassins devant.",
			"tir de harcèlement. On les occupe sur les flancs.",
		],
		"shaken": [
			"le harcèlement de flanc est notre seul mouvement propre.",
			"archers sur le flanc — on ne peut pas charger de face.",
			"harceler les flancs pour acheter du temps. Fantassins en soutien.",
			"harcèlement — c'est tout ce qu'on peut se permettre.",
		],
		"desperate": [
			"archers au flanc — dernier harcèlement avant la fin.",
			"on harcèle leurs flancs. C'est tout ce qu'il nous reste.",
			"tir de harcèlement désespéré. Fantassins avancent quand même.",
			"harcèlement final de flanc. Achetez-nous du temps.",
		],
	},

	# ── Mur de boucliers ───────────────────────────────────────────
	"shield_wall": {
		"confident": [
			"les chars forment un mur en avant. Les fantassins tiennent derrière.",
			"mur de chars avancé. Personne ne passe.",
			"bouclier de chars. Les fantassins consolidez derrière. Ligne infranchissable.",
			"les chars avancent en mur. La ligne tient.",
		],
		"stable": [
			"mur de chars. On protège l'infanterie et on absorbe.",
			"les chars forment la ligne de défense. Fantassins derrière.",
			"bouclier en avant. On tient et on attend.",
			"chars en avant en protection. Ligne solide.",
		],
		"shaken": [
			"mur de chars maintenant. C'est notre meilleure défense.",
			"bouclier de chars — on ne peut pas se permettre de perdre plus.",
			"les chars tiennent le mur. Fantassins s'abritent derrière.",
			"mur de chars — c'est notre seule ligne tenable.",
		],
		"desperate": [
			"mur de chars ou l'effondrement. On tient.",
			"dernier rempart de chars. La ligne ne bougera pas.",
			"bouclier de chars — dernière défense possible.",
			"chars en mur. On ne recule plus. Ici ou nulle part.",
		],
	},

	# ── Dispersion et réforme ──────────────────────────────────────
	"scatter_reform": {
		"confident": [
			"on disperse les rangs — plus difficile à cibler. Réforme rapide ensuite.",
			"dispersion calculée. Ça rend notre formation moins facile à concentrer.",
			"on s'éparpille puis on se reforme. Tactique de survie proactive.",
			"dispersion et réforme. On évite de rester une cible facile.",
		],
		"stable": [
			"dispersion des rangs, réforme en position. On évite les concentrations.",
			"on se disperse pour ne pas offrir de cible. Réforme ensuite.",
			"scatter et reform. Tactique propre dans ce contexte.",
			"on éclate notre formation — plus difficile à frapper.",
		],
		"shaken": [
			"on doit se disperser — rester groupés c'est mourir groupés.",
			"dispersion d'urgence. On évite de prêter une cible facile.",
			"scatter — c'est plus sûr que de rester en formation.",
			"on se disperse pour survivre. Réforme après.",
		],
		"desperate": [
			"dispersion totale. C'est notre seul moyen de subsister.",
			"on se disperse ou on tombe ensemble. Le choix est fait.",
			"scatter désespéré. Chacun survit comme il peut, puis on reforme.",
			"dispersion finale. Si on reste groupés, ils nous écrasent.",
		],
	},
}

# ── Données tactiques des choix ────────────────────────────────────
# Séparé des phrases pour pouvoir être mis à jour indépendamment.

const TACTICS: Dictionary = {
	"full_assault": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 8.0,
		"morale_penalty_if_wrong": -6.0,
		"groups": [
			{"types": [4],    "dx": 0, "dy": -2},
			{"types": [1, 2], "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy":  0},
		],
		"weights": {"impitoyable": 3, "arrogant": 2, "honorable": 1, "humble": 0},
		"blocked_if": ["desperate"],
		"position_req": {"max_dist": 10, "types": [4, 1, 2, 3]},
	},
	"left_flank": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 6.0,
		"morale_penalty_if_wrong": -4.0,
		"groups": [
			{"types": [4], "dx": -3, "dy": -2},
			{"types": [1], "dx": -2, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"arrogant": 3, "impitoyable": 2, "honorable": 1, "humble": 1},
		"blocked_if": [],
		"position_req": {"max_dist": 12, "types": [4, 1], "col_max": 7},
	},
	"right_flank": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 6.0,
		"morale_penalty_if_wrong": -4.0,
		"groups": [
			{"types": [4], "dx": 3, "dy": -2},
			{"types": [1], "dx": 2, "dy": -1},
			{"types": [2], "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"arrogant": 3, "impitoyable": 2, "honorable": 1, "humble": 1},
		"blocked_if": [],
		"position_req": {"max_dist": 12, "types": [4, 1], "col_min": 10},
	},
	"pincer": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 7.0,
		"morale_penalty_if_wrong": -3.0,
		"groups": [
			{"types": [4], "dx": -3, "dy": -1},
			{"types": [1], "dx":  3, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"humble": 3, "honorable": 2, "arrogant": 2, "impitoyable": 1},
		"blocked_if": [],
		"position_req": {"requires_both": true},
		"opp_req": {"center_min_ratio": 0.4},
	},
	"hold_line": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 3.0,
		"morale_penalty_if_wrong": -2.0,
		"groups": [
			{"types": [4, 1], "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy": -1},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"weights": {"honorable": 3, "humble": 2, "arrogant": 1, "impitoyable": 0},
		"blocked_if": [],
	},
	"archers_cover": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 5.0,
		"morale_penalty_if_wrong": -3.0,
		"groups": [
			{"types": [4], "dx":  0, "dy": -2},
			{"types": [2], "dx":  1, "dy": -1},
			{"types": [1], "dx": -1, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"humble": 3, "honorable": 2, "arrogant": 1, "impitoyable": 1},
		"blocked_if": [],
		"position_req": {"max_dist": 8, "types": [2]},
	},
	"retreat_heal": {
		"type": "defensive", "terrain_req": -1, "morale_mod": -2.0,
		"morale_penalty_if_wrong": -1.0,
		"groups": [
			{"types": [4], "dx": 0, "dy":  1},
			{"types": [1], "dx": 0, "dy":  0},
			{"types": [2], "dx": 0, "dy":  0},
			{"types": [3], "dx": 0, "dy": -1},
			{"types": [0], "dx": 0, "dy":  0},
		],
		"weights": {"humble": 3, "honorable": 1, "arrogant": 0, "impitoyable": 0},
		"blocked_if": [],
		"opp_req": {"tanks_min_dist": 6},
	},
	"consolidate": {
		"type": "defensive", "terrain_req": -1, "morale_mod": 2.0,
		"morale_penalty_if_wrong": -1.5,
		"groups": [
			{"types": [4, 1], "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy":  0},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"weights": {"humble": 3, "honorable": 2, "arrogant": 0, "impitoyable": 0},
		"blocked_if": [],
	},
	"forest_ambush": {
		"type": "tactical", "terrain_req": 1, "morale_mod": 12.0,
		"morale_penalty_if_wrong": -5.0,
		"groups": [
			{"types": [4], "dx": -2, "dy": -2},
			{"types": [2], "dx": -1, "dy": -1},
			{"types": [1, 3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"humble": 3, "honorable": 2, "impitoyable": 1, "arrogant": 0},
		"blocked_if": [],
		"position_req": {"terrain_proximity": 2, "terrain": 1},
		"opp_req": {"opp_not_in_terrain": 1},
	},
	"river_hold": {
		"type": "defensive", "terrain_req": 3, "morale_mod": 9.0,
		"morale_penalty_if_wrong": -4.0,
		"groups": [
			{"types": [1], "dx": 0, "dy": -2},
			{"types": [2], "dx": 0, "dy": -1},
			{"types": [4, 3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"honorable": 3, "humble": 2, "impitoyable": 1, "arrogant": 0},
		"blocked_if": [],
		"position_req": {"terrain_proximity": 3, "terrain": 3},
	},
	"mountain_position": {
		"type": "offensive", "terrain_req": 2, "morale_mod": 10.0,
		"morale_penalty_if_wrong": -3.0,
		"groups": [
			{"types": [4], "dx":  2, "dy": -1},
			{"types": [1], "dx": -2, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"weights": {"humble": 3, "honorable": 2, "arrogant": 1, "impitoyable": 0},
		"blocked_if": [],
		"position_req": {"terrain_proximity": 2, "terrain": 2},
	},
	"leader_intervention": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 10.0,
		"morale_penalty_if_wrong": 0.0,
		"groups": [
			{"types": [0], "dx": 0, "dy": -1},
		],
		"weights": {"honorable": 3, "humble": 2, "impitoyable": 1, "arrogant": 1},
		"blocked_if": [],
		"is_leader_intervention": true,
	},
	"finish_leader": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 15.0,
		"morale_penalty_if_wrong": -8.0,
		"groups": [
			{"types": [4, 1], "dx": 0, "dy": -3},
			{"types": [2],    "dx": 0, "dy": -2},
			{"types": [3, 0], "dx": 0, "dy":  0},
		],
		"weights": {"impitoyable": 4, "arrogant": 3, "honorable": 1, "humble": 0},
		"blocked_if": [],
		"opp_req": {"opp_few_alive": 3},
	},
	"charge_center": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 9.0,
		"morale_penalty_if_wrong": -7.0,
		"groups": [
			{"types": [4],    "dx": 0, "dy": -3},
			{"types": [1],    "dx": 0, "dy": -2},
			{"types": [2],    "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy":  0},
		],
		"weights": {"impitoyable": 3, "arrogant": 2, "honorable": 0, "humble": 0},
		"blocked_if": ["shaken", "desperate"],
		"opp_req": {"max_front_tanks": 2},
	},
	"feigned_retreat": {
		"type": "offensive", "terrain_req": -1, "morale_mod": 9.0,
		"morale_penalty_if_wrong": -6.0,
		"groups": [
			{"types": [4],    "dx": 0, "dy":  1},
			{"types": [1],    "dx": 0, "dy": -2},
			{"types": [2],    "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy":  0},
		],
		"weights": {"humble": 3, "arrogant": 2, "honorable": 1, "impitoyable": 0},
		"blocked_if": ["desperate"],
		"position_req": {"requires_both": true},
		"opp_req": {"max_front_tanks": 2},
	},
	"counter_charge": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 5.0,
		"morale_penalty_if_wrong": -2.0,
		"groups": [
			{"types": [1],    "dx": 0, "dy": -1},
			{"types": [4],    "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy":  0},
		],
		"weights": {"honorable": 3, "impitoyable": 2, "humble": 2, "arrogant": 1},
		"blocked_if": [],
	},
	"harass_flanks": {
		"type": "tactical", "terrain_req": -1, "morale_mod": 5.0,
		"morale_penalty_if_wrong": -3.0,
		"groups": [
			{"types": [2],    "dx":  3, "dy": -2},
			{"types": [4],    "dx":  0, "dy": -1},
			{"types": [1],    "dx":  0, "dy":  0},
			{"types": [3, 0], "dx":  0, "dy":  0},
		],
		"weights": {"humble": 3, "honorable": 2, "arrogant": 2, "impitoyable": 1},
		"blocked_if": [],
		"position_req": {"max_dist": 10, "types": [2]},
	},
	"shield_wall": {
		"type": "defensive", "terrain_req": -1, "morale_mod": 3.0,
		"morale_penalty_if_wrong": -1.5,
		"groups": [
			{"types": [1],    "dx": 0, "dy": -1},
			{"types": [4],    "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy":  0},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"weights": {"honorable": 3, "humble": 2, "impitoyable": 1, "arrogant": 0},
		"blocked_if": [],
	},
	"scatter_reform": {
		"type": "defensive", "terrain_req": -1, "morale_mod": 1.0,
		"morale_penalty_if_wrong": -1.0,
		"groups": [
			{"types": [4],    "dx": 0, "dy":  1},
			{"types": [1],    "dx": 0, "dy":  0},
			{"types": [2],    "dx": 3, "dy":  0},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"weights": {"humble": 3, "honorable": 1, "impitoyable": 0, "arrogant": 0},
		"blocked_if": [],
	},
}
