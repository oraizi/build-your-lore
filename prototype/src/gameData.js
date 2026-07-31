export const GRID_COLS = 11;
export const GRID_ROWS = 10;
export const CELL_SIZE = 58;

// Symmetric terrain — center line between row 4 and 5
export const TERRAIN = [
  { type: 'forest', x: 1, y: 2 }, { type: 'forest', x: 2, y: 2 },
  { type: 'forest', x: 8, y: 7 }, { type: 'forest', x: 9, y: 7 },
  { type: 'forest', x: 1, y: 7 }, { type: 'forest', x: 2, y: 7 },
  { type: 'forest', x: 8, y: 2 }, { type: 'forest', x: 9, y: 2 },
  { type: 'mountain', x: 4, y: 3 }, { type: 'mountain', x: 6, y: 3 },
  { type: 'mountain', x: 4, y: 6 }, { type: 'mountain', x: 6, y: 6 },
  { type: 'mountain', x: 5, y: 4 }, { type: 'mountain', x: 5, y: 5 },
  { type: 'river', x: 0, y: 4 }, { type: 'river', x: 1, y: 4 },
  { type: 'river', x: 2, y: 4 }, { type: 'river', x: 3, y: 4 },
  { type: 'river', x: 7, y: 5 }, { type: 'river', x: 8, y: 5 },
  { type: 'river', x: 9, y: 5 }, { type: 'river', x: 10, y: 5 },
];

export const FACTIONS = {
  lizards: { name: 'Lézards', color: '#22c55e', dark: '#14532d', text: '#bbf7d0' },
  egypt:   { name: 'Égypte',   color: '#f59e0b', dark: '#78350f', text: '#fde68a' },
};

// y-mirror helper: player is at bottom (high y), opponent at top (low y)
const py = (y, isPlayer) => isPlayer ? y : 9 - y;

const makeUnit = (faction, type, x, y) => ({
  id: `${faction}-${type}-${x}-${y}`,
  type, faction, x, y, alive: true,
});

export const createInitialUnits = (faction, isPlayer) => [
  makeUnit(faction, 'leader',  5, py(9, isPlayer)),
  makeUnit(faction, 'tank',    3, py(8, isPlayer)),
  makeUnit(faction, 'tank',    7, py(8, isPlayer)),
  makeUnit(faction, 'healer',  4, py(8, isPlayer)),
  makeUnit(faction, 'healer',  6, py(8, isPlayer)),
  makeUnit(faction, 'archer',  1, py(7, isPlayer)),
  makeUnit(faction, 'archer',  9, py(7, isPlayer)),
  makeUnit(faction, 'pawn',    2, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    3, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    4, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    5, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    6, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    7, py(6, isPlayer)),
  makeUnit(faction, 'pawn',    8, py(6, isPlayer)),
];

export const createInitialState = () => ({
  turn: 1,
  phase: 'decision', // decision | reveal | combat
  timer: 20,
  player: {
    name: 'Laurent',
    faction: 'lizards',
    moral: 75,
    units: createInitialUnits('lizards', true),
    personality: { arrogant: 60, honorable: 40 },
  },
  opponent: {
    name: 'Adversaire',
    faction: 'egypt',
    moral: 80,
    units: createInitialUnits('egypt', false),
    personality: { humble: 70, impitoyable: 30 },
  },
  playerChoices: [],
  opponentChoices: [],
  selectedChoice: null,
  opponentSelectedId: null,
  playerChoiceObj: null,
  opponentChoiceObj: null,
  combatResult: null,
  hoveredChoiceId: null,
  gameOver: false,
  winner: null,
});
