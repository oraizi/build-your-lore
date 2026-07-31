// ─── Choice generation ─────────────────────────────────────────────────────

const LABELS = {
  lizards: {
    arrogant: {
      offensive: 'Écraser leur flanc. Les tanks en tête — montrons notre supériorité.',
      tactical:  'Contourner par la gauche. Notre génie tactique les détruira.',
      defensive: 'On recule pour mieux frapper. Soigneurs à l\'arrière.',
    },
    honorable: {
      offensive: 'Avancer avec honneur. Les tanks couvrent les pions.',
      tactical:  'Les archers flanquent. Tenir la ligne centrale.',
      defensive: 'Protéger les blessés. Ne pas abandonner les soigneurs.',
    },
  },
  egypt: {
    humble: {
      offensive: 'Avancer prudemment. Tester leur ligne de front.',
      tactical:  'Manœuvre latérale. Observer avant d\'agir.',
      defensive: 'Se replier. Préserver nos forces pour la prochaine opportunité.',
    },
    impitoyable: {
      offensive: 'Laisser les pions absorber. Avancer les tanks.',
      tactical:  'Flanquer sans pitié. Ignorer les pertes.',
      defensive: 'Tenir la position. Aucun recul.',
    },
  },
};

const dominant = (personality) =>
  Object.entries(personality).sort((a, b) => b[1] - a[1])[0][0];

const getLabel = (faction, personality, type) => {
  const trait = dominant(personality);
  return LABELS[faction]?.[trait]?.[type] ?? { offensive: 'Attaquer.', tactical: 'Manœuvrer.', defensive: 'Défendre.' }[type];
};

export const generateChoices = ({ units, faction, personality }, isPlayer) => {
  const alive = units.filter(u => u.alive);
  const tanks   = alive.filter(u => u.type === 'tank');
  const pawns   = alive.filter(u => u.type === 'pawn');
  const archers = alive.filter(u => u.type === 'archer');
  const healers = alive.filter(u => u.type === 'healer');
  const frontPawns = pawns.sort((a, b) => isPlayer ? a.y - b.y : b.y - a.y).slice(0, 4);
  const sidePawns  = pawns.filter(u => u.x < 5).slice(0, 3);

  return [
    {
      id: 'A', type: 'offensive',
      label: getLabel(faction, personality, 'offensive'),
      unitsMoved: [...tanks.map(u => u.id), ...frontPawns.map(u => u.id)],
      moveVector: { dx: 0, dy: -1 },
    },
    {
      id: 'B', type: 'tactical',
      label: getLabel(faction, personality, 'tactical'),
      unitsMoved: [...archers.map(u => u.id), ...sidePawns.map(u => u.id)],
      moveVector: { dx: -1, dy: -1 },
    },
    {
      id: 'C', type: 'defensive',
      label: getLabel(faction, personality, 'defensive'),
      unitsMoved: healers.map(u => u.id),
      moveVector: { dx: 0, dy: 1 },
    },
  ];
};

export const pickOpponentChoice = () => ['A', 'B', 'C'][Math.floor(Math.random() * 3)];

// ─── Movement ──────────────────────────────────────────────────────────────

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

// isPlayer=true → army at bottom, advances upward (y decreases)
// isPlayer=false → army at top, advances downward (y increases)
export const applyChoice = (units, choice, isPlayer) => {
  if (!choice) return units;
  const yDir = isPlayer ? 1 : -1;
  return units.map(u => {
    if (!choice.unitsMoved.includes(u.id)) return u;
    return {
      ...u,
      x: clamp(u.x + choice.moveVector.dx, 0, 10),
      y: clamp(u.y + choice.moveVector.dy * yDir, 0, 9),
    };
  });
};

// ─── Combat resolution — 5 factors ─────────────────────────────────────────

const STRENGTH = { tank: 3, archer: 2, pawn: 1, healer: 0, leader: 4 };

// Fixed type advantages (GDD: archer ≠ tank in frontal, tank > pawn frontally)
const TYPE_ADV = {
  tank:   { pawn: 2.0, archer: 0.5, leader: 0.7 },
  archer: { pawn: 1.5, tank: 0.3 },
  pawn:   {},
  leader: { pawn: 1.8 },
  healer: {},
};

const terrainBonus = (unit, terrain) => {
  const cell = terrain.find(t => t.x === unit.x && t.y === unit.y);
  if (!cell) return 1;
  if (cell.type === 'mountain' && unit.type === 'archer') return 1.5;
  if (cell.type === 'forest') return 1.2;
  if (cell.type === 'river') return 0.8;
  return 1;
};

export const resolveCombat = (pUnits, oUnits, pMoral, oMoral, pChoice, terrain) => {
  const pCas = new Set();
  const oCas = new Set();
  const log = [];
  let pDelta = 0, oDelta = 0;

  for (const pu of pUnits.filter(u => u.alive)) {
    for (const ou of oUnits.filter(u => u.alive)) {
      const dist = Math.abs(pu.x - ou.x) + Math.abs(pu.y - ou.y);
      if (dist > 1) continue;
      if (pu.type === 'healer' || ou.type === 'healer') continue;

      // Factor 1 — unit type
      const pTypeAdv = TYPE_ADV[pu.type]?.[ou.type] ?? 1;
      const oTypeAdv = TYPE_ADV[ou.type]?.[pu.type] ?? 1;

      // Factor 2 — terrain
      const pTerrain = terrainBonus(pu, terrain);
      const oTerrain = terrainBonus(ou, terrain);

      // Factor 3 — relative position (flanking: wider spread = +0.15)
      const pSpread = Math.max(...pUnits.filter(u => u.alive).map(u => u.x)) - Math.min(...pUnits.filter(u => u.alive).map(u => u.x));
      const oSpread = Math.max(...oUnits.filter(u => u.alive).map(u => u.x)) - Math.min(...oUnits.filter(u => u.alive).map(u => u.x));
      const pPos = pSpread > oSpread ? 1.15 : 1;
      const oPos = oSpread > pSpread ? 1.15 : 1;

      // Factor 4 — moral (0.7 to 1.3 range)
      const pMoralF = 0.7 + (pMoral / 100) * 0.6;
      const oMoralF = 0.7 + (oMoral / 100) * 0.6;

      // Factor 5 — current turn decision
      const pDecision = pChoice?.type === 'offensive' ? 1.1 : pChoice?.type === 'defensive' ? 0.9 : 1;

      const pScore = STRENGTH[pu.type] * pTypeAdv * pTerrain * pPos * pMoralF * pDecision;
      const oScore = STRENGTH[ou.type] * oTypeAdv * oTerrain * oPos * oMoralF;

      const THRESHOLD = 1.2;

      if (pScore > oScore * THRESHOLD) {
        oCas.add(ou.id);
        pDelta += 6; oDelta -= 8;
        log.push(`Notre ${pu.type} élimine un ${ou.type} adverse.`);
      } else if (oScore > pScore * THRESHOLD) {
        pCas.add(pu.id);
        pDelta -= 8; oDelta += 6;
        log.push(`Un ${ou.type} adverse élimine notre ${pu.type}.`);
      } else {
        // Moral tiebreaker (GDD §5)
        if (pMoral >= oMoral) {
          oCas.add(ou.id);
          pDelta += 3;
          log.push(`Situation égale — moral supérieur. Notre ${pu.type} prend l'avantage.`);
        } else {
          pCas.add(pu.id);
          oDelta += 3;
          log.push(`Situation égale — moral adverse. Leur ${ou.type} résiste.`);
        }
      }
    }
  }

  if (log.length === 0) log.push('Aucun engagement direct ce tour.');

  return {
    pCasualties: [...pCas],
    oCasualties: [...oCas],
    pDelta: Math.max(-40, Math.min(20, pDelta)),
    oDelta: Math.max(-40, Math.min(20, oDelta)),
    log,
  };
};
