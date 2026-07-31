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

### Composition (14 unités total)

| Type | Quantité | Rôle |
|---|---|---|
| Pions | 7 | Ligne principale, occupation du terrain |
| Tanks | 2 | Protection, encaissement, blocage |
| Archers | 2 | Soutien à distance, pression |
| Soigneurs | 2 | Soutien, récupération |
| Personnage Principal | 1 | Dirigeant, condition de victoire, soutien moral |
| **Total** | **14** | |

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

### Effets
- Influence tous les combats via la pondération des 5 facteurs
- En situation parfaitement équilibrée : **le moral tranche**
- Moral bas = armée plus fragile (jamais défaite automatique, jamais fuite automatique)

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
- Toujours 3 choix, jamais plus, jamais moins
- Les catégories (offensif / défensif / tactique) ne sont **jamais affichées**
- Certains choix peuvent être des pièges — non signalés
- La personnalité du dirigeant influence la **formulation uniquement**, pas les choix disponibles

### Impact de la personnalité sur la formulation

| Personnalité | Formulation exemple |
|---|---|
| Arrogant | "Écraser leur flanc gauche. Montrons-leur notre supériorité." |
| Humble | "Protégeons nos archers. Restons prudents." |
| Impitoyable | "Laisser les pions absorber. Avancer les tanks." |
| Honorable | "Tenir la ligne. Ne pas abandonner les blessés." |

---

## 8. La Carte

### Principes
- **Symétrique** — aucun camp n'a d'avantage de position au départ
- **Plusieurs cartes disponibles** — toutes symétriques
- L'équilibrage est prioritaire sur l'esthétique

### Éléments de terrain
- Forêts (dissimulation, mouvement ralenti)
- Montagnes / hauteurs (avantage archer, défense)
- Rochers / obstacles (blocage)
- Rivières (ralentissement de traversée)

### Affichage des choix sur la carte
- Les 3 choix apparaissent **superposés visuellement sur la carte**
- Une **prévisualisation du mouvement** (flèche / tracé) montre où les unités vont
- Le joueur confirme après avoir vu le résultat visuel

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
| Formulation des choix | Oui |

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
- Unity

### Plateforme cible
- Mobile (prioritaire)
- PC à terme

### Architecture du moteur de règles
À définir : arbres de décision, système de scoring contextuel, ou machine à états finis selon les contraintes de performance mobile.

---

## 15. Ce que le joueur ne voit jamais

- Les probabilités exactes de chaque choix
- Le risque exact d'une décision
- Les conséquences précises avant de choisir
- Les catégories de choix (offensif / défensif / tactique)
- Les options disponibles chez l'adversaire

---

*Document vivant — à mettre à jour à chaque session de design.*
