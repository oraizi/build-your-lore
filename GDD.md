# Build Your Lore — Game Design Document
**Version 1.0 — Document de référence**

---

## 1. Vision & Philosophie

### Résumé en une phrase
Build Your Lore est un jeu mobile de bataille tactique narrative où deux joueurs s'affrontent via des décisions simultanées, tandis que leur dirigeant évolue moralement et visuellement au fil de ses choix.

### La promesse centrale
Le joueur doit dire après une défaite :
> "J'ai perdu parce que j'ai mal anticipé mon adversaire."

Et jamais :
> "J'ai perdu parce qu'il avait de meilleures statistiques."

### Les 3 piliers
1. **Décisions tactiques** — Le joueur choisit des ordres, jamais des déplacements directs
2. **Anticipation** — Lire la situation et anticiper le choix adverse est le cœur du combat
3. **Lore personnel** — Le dirigeant évolue moralement, visuellement et narrativement selon ses choix

---

## 2. Cible Joueur

### Profil principal
- Joueur confirmé, 20-35 ans
- Habitué aux jeux profonds : WoW, League of Legends, jeux de stratégie
- Multi-plateforme : PC, mobile, console
- Besoin : un jeu de qualité dans les creux de journée (transports, lit, inter-sessions)

### Frustrations résolues
| Frustration actuelle | Réponse Build Your Lore |
|---|---|
| Rien ne retient l'attention sur le long terme | Lore personnel qui grandit à chaque partie |
| Trop de friction cognitive sur mobile | Sessions 5-10 min, décisions lisibles |
| Pas d'attachement émotionnel | Dirigeant personnalisé, réputation construite |
| Jeux indés qui semblent cheap | Ambition visuelle et narrative premium |
| Pay-to-win | Progression 100% cosmétique |

---

## 3. Structure d'une Armée

### Composition (20 unités total)

| Type | Quantité | Rôle |
|---|---|---|
| Pions | 10 | Ligne principale, occupation du terrain |
| Tanks | 3 | Protection, encaissement, blocage |
| Archers | 4 | Soutien à distance, pression |
| Soigneurs | 2 | Soutien, récupération, aura morale passive |
| Personnage Principal | 1 | Dirigeant, condition de victoire, soutien moral |
| **Total** | **20** | |

### Disposition initiale (grille 18×36 — zone spawn joueur rows 31-35)

| Rangée | Unités |
|---|---|
| Row 35 | Leader (col 8) |
| Row 34 | Tank (col 3), Soigneur (col 6), Tank (col 8), Soigneur (col 11), Tank (col 13) |
| Row 33 | Archer (col 1), Archer (col 6), Archer (col 11), Archer (col 16) |
| Row 32 | Pion (cols 2, 5, 8, 11, 14) |
| Row 31 | Pion (cols 1, 4, 7, 11, 15) |

L'adversaire est placé en miroir : rows 0-4 (row = 35 − row_joueur).

### Condition de victoire
Élimination du personnage principal adverse = **défaite immédiate**.

---

## 4. Structure d'un Combat

### Durée
- Environ 5 à 10 minutes
- Environ 15 à 20 tours

### Déroulement d'un tour

```
TOUR N

1. LECTURE DE SITUATION
   Le moteur analyse :
   - Positions de toutes les unités sur la carte
   - Unités encore vivantes
   - Moral actuel (0-100)
   - Éléments de terrain pertinents
   - Action adverse du tour précédent
   - Nombre de tours restants estimé

2. GÉNÉRATION DES 3 CHOIX (Système Hybride)
   - Couche règles : identifie les 3 actions tactiquement pertinentes
   - Couche narrative : formule chaque choix selon la faction
     et la personnalité du dirigeant
   - Le joueur voit des ordres concrets, jamais des catégories

3. DÉCISION SIMULTANÉE — 20 secondes partagées
   - Les deux joueurs choisissent en même temps
   - Le joueur ne voit pas les options adverses
   - Une prévisualisation du mouvement s'affiche sur la carte
     avant confirmation

4. RÉVÉLATION
   - Les deux choix sont révélés simultanément
   - L'adversaire voit uniquement le choix effectué :
     ex. "Laurent a décidé d'envoyer ses tanks au centre."

5. CALCUL DE COMBAT
   (voir section 5)

6. OUTPUT
   - Animations des mouvements et combats
   - Évolution du terrain et des unités
   - Mise à jour du moral

7. TOUR SUIVANT
```

---

## 5. Système de Combat

### Déclenchement
Quand deux groupes d'unités se retrouvent à portée, le combat s'engage automatiquement pour **1 tour**.

### Résolution — Logique de pondération (5 facteurs)
Aucun facteur ne domine seul. Le résultat émerge de leur combinaison.

| Facteur | Description | Exemple |
|---|---|---|
| **Type d'unité** | Avantages fixes entre types | Archer seul ne peut pas battre un tank en frontal |
| **Terrain** | Avantage positionnel | Hauteur, forêt, obstacle naturel |
| **Position relative** | Flanc, encerclement, ligne droite | Flanquer un groupe = avantage |
| **Moral** | État de momentum de l'armée | En situation égale, le moral tranche |
| **Décision du tour** | Le choix effectué ce tour influence le combat actuel | Ordonner une retraite réduit l'exposition |

### Avantages fixes de type d'unité
- Tanks > Pions en frontal direct
- Archers > Pions à distance
- Archers ≠ Tanks en frontal
- Soigneurs ne combattent pas directement

### Arbitrage en situation égale
Si tous les autres facteurs sont neutres (même type, même terrain, même position) :
> **Le camp avec le moral le plus élevé gagne.**

### Post-combat
Selon le résultat, les décisions suivantes peuvent proposer :
- Maintenir la position
- Avancer sur l'avantage
- Se replier

---

## 6. Système de Moral

### Définition
- Valeur partagée par toute l'armée : **0 à 100**
- Visible en permanence par le joueur
- Représente le momentum de la bataille

### Évolution
| Événement | Impact moral |
|---|---|
| Gagner un engagement | Hausse |
| Perdre un engagement | Baisse |
| Pertes importantes en peu de tours | Baisse accélérée |
| Intervention du personnage principal | Remontée ciblée |
| Soigneur vivant à portée d'alliés | +1.5/tour (aura passive) |

### Effets
- Influence tous les combats via la pondération des 5 facteurs
- En situation parfaitement équilibrée : **le moral tranche**
- Moral bas = armée plus fragile (jamais défaite automatique, jamais fuite automatique)

### Quality deltas — Lecture de la formation adverse
Le système calcule un bonus ou malus de moral selon la qualité tactique de la décision, au-delà du simple résultat du combat :

| Décision | Condition | Delta moral |
|---|---|---|
| Flanc gauche | Flanc gauche adverse peu couvert (≤ 1 unité) | +5 |
| Flanc droit | Flanc droit adverse peu couvert (≤ 1 unité) | +5 |
| Tenaille | Adversaire concentré au centre (≥ 50% des unités) | +6 |
| Assaut total | Adversaire peu de tanks en front (≤ 1) | +4 |
| Tenir la ligne | Adversaire a beaucoup de tanks (≥ 2) | +4 |
| Flanc gauche | Flanc gauche adverse bien couvert (≥ 3 unités) | −5 |
| Flanc droit | Flanc droit adverse bien couvert (≥ 3 unités) | −5 |
| Assaut total | Adversaire a beaucoup de tanks (≥ 3) | −6 |
| Contre-pattern reconnu | Jouer counter sur pattern détecté (flanc, offensif, défensif) | +4 à +6 |
| Contre-flanc spontané | Répondre au flanquement actuel de l'adversaire | +4 |
| Assaut total moral désespéré | `full_assault` quand morale = desperate | pénalité |

### Tracking du pattern adverse
Le système enregistre les **3 derniers choix adverses** (`opp_action_history`) et détecte les patterns répétés :

| Pattern détecté | Condition de déclenchement |
|---|---|
| `flanking_right` | ≥ 2 des 3 derniers choix à droite |
| `flanking_left` | ≥ 2 des 3 derniers choix à gauche |
| `always_offensive` | ≥ 2 des 3 derniers choix de type offensif |
| `always_defensive` | ≥ 2 des 3 derniers choix de type défensif |
| `mixed` | Pas de pattern dominant |

Quand un pattern est détecté :
1. Le contexte réactif narratif change (couche 1 de la phrase)
2. Le choix counter-pattern voit son poids augmenté (+2) dans la sélection pondérée
3. Un bonus de moral (+4 à +6) est appliqué si le joueur exploite correctement ce pattern

### Intervention du Personnage Principal
**Déclencheur** — Les 3 conditions combinées ou partielles :
1. Moral sous seuil critique
2. Pertes importantes sur les derniers tours
3. Moment clé de la partie (mi-combat ou situation critique)

**Fonctionnement** :
- Apparaît comme **l'un des 3 choix** proposés au joueur
- Non disponible à volonté — c'est le système qui décide
- Effet immédiat sur le moral
- L'adversaire voit l'action visuellement sur la carte
- Signal fort : l'adversaire sait que ton moral est bas

---

## 7. Système de Génération des Choix — Hybride C

### Architecture

```
COUCHE 1 — Moteur de règles contextuelles
  Inputs : positions, unités vivantes, moral, terrain,
           action adverse précédente, tours restants
  Output : 3 types d'actions tactiquement pertinentes

COUCHE 2 — Bibliothèque narrative
  Inputs : type d'action + faction du joueur + personnalité du dirigeant
  Output : formulation concrète et incarnée de chaque choix

RÉSULTAT AFFICHÉ AU JOUEUR
  "Les tanks couvrent la progression des archers."
  "Les pions contournent la forêt à gauche."
  "Les soigneurs se replient derrière les lignes."
```

### Règles de génération
- Toujours 3 choix, jamais plus, jamais moins (1 offensif, 1 tactique, 1 défensif)
- Les catégories (offensif / défensif / tactique) ne sont **jamais affichées**
- Certains choix peuvent être des pièges — non signalés
- La personnalité du dirigeant influence la **formulation uniquement**, pas les choix disponibles

### Gates de filtrage — position_req (joueur)
Chaque tactique peut être conditionnée par la position réelle des unités joueur relativement à la ligne de front adverse :

| Gate | Description |
|---|---|
| `max_dist` | Au moins une unité du type spécifié à ≤ N rangées de l'ennemi |
| `col_min` / `col_max` | Limite en colonne — vérifie que des unités sont côté gauche ou droit |
| `requires_both` | Tanks ET pions vivants simultanément (requis pour tenaille) |
| `terrain_proximity` | Une case du terrain cible dans N cases de déplacement |

Valeurs actuelles pour la grille 18×36 :

| Tactique | Gate positionnel |
|---|---|
| Assaut total | Au moins une unité (pion, tank, archer, soigneur) à ≤ 10 rows de l'ennemi |
| Flanc gauche | Au moins un pion ou tank à ≤ 12 rows de l'ennemi, colonne ≤ 7 |
| Flanc droit | Au moins un pion ou tank à ≤ 12 rows de l'ennemi, colonne ≥ 10 |
| Tenaille | Tanks ET pions vivants |
| Couverture archers | Au moins un archer à ≤ 8 rows de l'ennemi |
| Embuscade forêt | Une case de forêt dans un rayon de 2 |
| Défense rivière | Une case de rivière dans un rayon de 3 |
| Prise des hauteurs | Une case de montagne dans un rayon de 2 |

### Gates de filtrage — opp_req (formation adverse)
Nouveau système qui gate les choix selon la formation actuelle de l'ennemi :

| Champ | Description |
|---|---|
| `max_front_tanks` | Bloqué si l'adversaire a plus de N tanks dans un rayon de 4 rows du front |
| `left_max_units` | Bloqué si le flanc gauche adverse (cols 0-5) est bien couvert |
| `right_max_units` | Bloqué si le flanc droit adverse (cols 12-17) est bien couvert |
| `center_min_ratio` | Disponible seulement si l'adversaire est concentré au centre (ratio ≥ seuil) |
| `tanks_min_dist` | Bloqué si un tank adverse est à moins de N rangées du front joueur |
| `opp_not_in_terrain` | Bloqué si un ennemi vivant occupe ce type de terrain (utile pour embuscade) |

Seuils de zones colonnes (18 colonnes) :
- Gauche : cols 0-5
- Centre : cols 5-12
- Droite : cols 12-17

### Impact de la personnalité sur la formulation

| Personnalité | Formulation exemple |
|---|---|
| Arrogant | "Écraser leur flanc gauche. Montrons-leur notre supériorité." |
| Humble | "Protégeons nos archers. Restons prudents." |
| Impitoyable | "Laisser les pions absorber. Avancer les tanks." |
| Honorable | "Tenir la ligne. Ne pas abandonner les blessés." |

---

## 8. La Carte

### Grille de combat
- **Dimensions** : 18 colonnes × 36 rangées (`CELL_SIZE = 2.0` unités Godot)
- **Zone de combat** : rows 5-30 (26 rangées)
- **Zone spawn joueur** : rows 31-35 (en bas)
- **Zone spawn adversaire** : rows 0-4 (en haut)
- Les armées avancent l'une vers l'autre en direction des rows opposées

### Caméra
- Vue quasi top-down portrait pour mobile 720×1280
- FOV : 65°
- Rotation : −68° sur l'axe X (inclinaison vers le bas)
- Position : (17, 45, 52) — centrée horizontalement sur la grille 18 cols, légèrement décalée en profondeur
- Aucun contrôle de caméra joueur — vue fixe

### Principes cartographiques
- **Symétrique** — aucun camp n'a d'avantage de position au départ
- **5 cartes disponibles** — toutes symétriques autour de la ligne centrale (row ≈ 17.5)
- L'équilibrage est prioritaire sur l'esthétique

### Les 5 cartes (redessinées pour 18×36)

| Carte | Description tactique |
|---|---|
| **Plaine Ouverte** | Forêts de coins, clusters de couvert, rivière brisée (brèche cols 7-10) |
| **Les Gorges** | Couloir étroit cols 4-13, murs de montagne sur flancs (cols 0-3 et 14-17), rivière en travers |
| **La Forêt Profonde** | Patches de forêt denses (haut/bas des flancs + centre dense rows 13-20), flancs ouverts |
| **Le Delta Fluvial** | Deux bras de rivière (cols 1-3 et 14-16, rows 9-26), îlot central avec hauteurs et forêts |
| **Les Hauteurs Brisées** | Montagnes dispersées en damier symétrique, rivière centrale (cols 6-11, rows 17-18) |

### Éléments de terrain
- Forêts (couvert, dissimulation — bonus défensif +0.2)
- Montagnes / hauteurs (avantage archer, défense — bonus +0.3)
- Rivières (ralentissement de traversée — malus −0.1)
- Plaine (neutre — pas de modificateur)

### Affichage des choix sur la carte
- Les 3 choix apparaissent **superposés visuellement sur la carte**
- Une **prévisualisation du mouvement** (cases surbrillance translucide jaune) montre les destinations
- Le joueur confirme après avoir vu le résultat visuel
- L'affichage est entièrement 3D (Godot 4 — Node3D, MeshInstance3D, BoxMesh/CapsuleMesh)

---

## 9. Système Narratif

### Choix narratifs
- Apparaissent **à la fin de chaque partie**, avant le retour au hub
- Exemple : "L'adversaire est vaincu — L'exécuter / L'épargner / Le soumettre"

### Conséquences
| Choix narratif | Impact |
|---|---|
| Réputation | Évolue au sein de la faction |
| Apparence du dirigeant | Changements visuels progressifs |
| Futurs événements | Débloquent ou ferment des événements narratifs |
| Personnalité | Renforce ou nuance les traits existants |

### Évolution de la personnalité
- Jamais limitée à un seul trait
- Représentée en pourcentages : ex. 60% arrogant + 40% honorable
- Le joueur peut voir cette évolution

---

## 10. Les Factions

### Factions disponibles
- Armée des Lézards
- Armée de l'Égypte
- Armée des Anges
- Armée des Robots / Samouraïs

### Principe d'équilibre
> Un joueur ne devrait jamais gagner parce qu'il joue une faction plutôt qu'une autre.

### Différences entre factions
| Élément | Différencié par faction |
|---|---|
| Gameplay | Non — équilibré |
| Lore | Oui |
| Visuels / Cosmétiques | Oui |
| Réputation | Oui — système propre à chaque faction |
| Événements narratifs | Oui |
| Formulation des choix | Oui — via `reactive_contexts` et `personality_closings` |

### Contextes réactifs narratifs (reactive_contexts)
Chaque fichier faction définit des formulations propres à son ton pour chacune des 10 situations tactiques. Les 4 patterns adverses ont maintenant des versions faction-flavored :

| Clé de contexte | Ton Lézards (brutal) |
|---|---|
| `opp_flanking_right` | "Encore ce flanc droit. Nous connaissons leur chemin." |
| `opp_flanking_left` | "Ce flanc gauche les obsède. Tenons-le et ils s'épuisent." |
| `opp_always_offensive` | "Ils n'ont qu'un seul mode : charger. Laissons-les se briser." |
| `opp_always_defensive` | "Défense totale. C'est l'aveu de leur faiblesse." |

Chaque faction (Lézards, Égypte, Anges, Robots) adapte ces 4 contextes à son ton propre. Si la faction ne définit pas un contexte, le pool générique de `ChoicesPool.REACTIVE` est utilisé en fallback.

### Réputation
- Système propre à chaque faction
- Réputation positive : débloque cosmétiques, événements narratifs, variantes d'apparence
- Réputation négative : joueur mal vu dans sa faction, jamais expulsé

---

## 11. Le Personnage Principal

### Rôle en combat
- Reste généralement en retrait
- N'intervient pas directement sauf intervention morale (voir section 6)
- Sa mort = défaite immédiate

### Évolution
- Apparence change selon réputation, choix, parcours narratif
- Personnalité évolue via les choix narratifs post-bataille
- Visible dans le hub / camp

---

## 12. Le Hub — Camp

### Description
Espace persistant entre les parties. Le dirigeant et toutes les unités sont présents physiquement dans le camp.

### Fonctions
| Fonction | Description |
|---|---|
| Customisation | Cliquer sur une unité pour changer son skin |
| Visualisation | Voir l'évolution du dirigeant |
| Navigation | Lancer une partie PVP |
| Identité | Refléter la progression narrative du joueur |

---

## 13. Progression & Monétisation

### Modèle
- **Gratuit** à l'installation
- Monétisation : **Battle Pass + Cosmétiques**

### Ce qui différencie deux joueurs après 100h
| Élément | Différent après 100h |
|---|---|
| Statistiques d'armée | Non |
| Réputation | Oui |
| Apparence du dirigeant | Oui |
| Personnalité | Oui |
| Histoire / lore personnel | Oui |
| Variantes d'unités obtenues | Oui |

### Variantes d'unités
Principalement visuelles — le gameplay reste équilibré.
Exemple : Tank standard → Tank impérial → Tank sacré → Tank royal

---

## 14. Notes Techniques

### Moteur
- **Godot 4.7** — GDScript, rendu 3D

### Plateforme cible
- Mobile portrait 720×1280 (prioritaire)
- PC à terme

### Architecture implémentée

#### Systèmes statiques (singletons fonctionnels — `class_name extends RefCounted`)
| Classe | Rôle |
|---|---|
| `GameConstants` | Grille, stats, maps, enums, utilitaires |
| `ChoicesPool` | Bibliothèque narrative : REACTIVE, TERRAIN_MOD, CORES, TACTICS |
| `ChoiceGenerator` | Filtrage + sélection pondérée + assemblage des 4 couches |
| `MoralSystem` | Lecture de situation, quality deltas, détection de pattern |
| `CombatResolver` | Résolution des combats, calcul des pertes |
| `PersonalitySystem` | Personnalité dominante, condition d'intervention leader |
| `ReputationSystem` | Réputation par faction post-bataille |

#### Scènes de combat
| Scène / Nœud | Rôle |
|---|---|
| `GameManager` (Node) | Orchestrateur — phases, tours, timer, historique actions |
| `GameBoard` (Node3D) | Rendu 3D grille + unités + prévisualisation |
| `BattleUI` (Control) | Interface joueur — affichage des 3 choix, moral, timer |

#### Autoloads
| Autoload | Rôle |
|---|---|
| `GameData` | Données persistantes de session (faction, résultat, carry-over) |
| `EventBus` | Bus de signaux global (moral_changed, casualties_occurred, etc.) |

### Représentation 3D
- Grille : `BoxMesh` par case, coloré selon terrain
- Unités : `CapsuleMesh`, scale selon type (Leader ×1.4, Tank ×1.2, Healer ×0.85)
- Prévisualisation : `BoxMesh` translucide jaune (alpha 0.55) sur les cases de destination
- Éclairage : `DirectionalLight3D` + `WorldEnvironment` (fond sombre bleuté)

---

## 15. Ce que le joueur ne voit jamais

- Les probabilités exactes de chaque choix
- Le risque exact d'une décision
- Les conséquences précises avant de choisir
- Les catégories de choix (offensif / défensif / tactique)
- Les options disponibles chez l'adversaire

---

*Document vivant — à mettre à jour à chaque session de design.*
