import { GRID_COLS, GRID_ROWS, CELL_SIZE, FACTIONS, TERRAIN } from '../gameData';

const TERRAIN_FILL = {
  forest:   '#14532d',
  mountain: '#57534e',
  river:    '#1d4ed8',
};

const TERRAIN_LABEL = { forest: '🌲', mountain: '⛰', river: '〰' };

const UNIT_LABEL = { leader: 'L', tank: 'T', archer: 'A', healer: 'H', pawn: 'P' };
const UNIT_RADIUS = { leader: 20, tank: 18, archer: 14, healer: 14, pawn: 12 };

function UnitCircle({ unit, faction }) {
  const f = FACTIONS[faction];
  const cx = unit.x * CELL_SIZE + CELL_SIZE / 2;
  const cy = unit.y * CELL_SIZE + CELL_SIZE / 2;
  const r = UNIT_RADIUS[unit.type];
  return (
    <g>
      <circle cx={cx} cy={cy} r={r} fill={f.color} stroke={f.dark} strokeWidth={2.5} opacity={0.92} />
      <text x={cx} y={cy + 1} textAnchor="middle" dominantBaseline="middle"
        fontSize={unit.type === 'leader' ? 13 : 10} fontWeight="800" fill="white">
        {UNIT_LABEL[unit.type]}
      </text>
    </g>
  );
}

function Arrow({ from, to }) {
  const fx = from.x * CELL_SIZE + CELL_SIZE / 2;
  const fy = from.y * CELL_SIZE + CELL_SIZE / 2;
  const tx = to.x * CELL_SIZE + CELL_SIZE / 2;
  const ty = to.y * CELL_SIZE + CELL_SIZE / 2;
  const dx = tx - fx, dy = ty - fy;
  const len = Math.sqrt(dx * dx + dy * dy);
  if (len < 4) return null;
  const ux = dx / len, uy = dy / len;
  const shorten = 18;
  return (
    <line
      x1={fx + ux * 16} y1={fy + uy * 16}
      x2={tx - ux * shorten} y2={ty - uy * shorten}
      stroke="#facc15" strokeWidth={2.5} strokeDasharray="5,3"
      markerEnd="url(#arrowhead)" opacity={0.85}
    />
  );
}

export default function GameBoard({ playerUnits, opponentUnits, terrain, hoveredChoice, playerFaction, opponentFaction }) {
  const W = GRID_COLS * CELL_SIZE;
  const H = GRID_ROWS * CELL_SIZE;

  const previews = hoveredChoice
    ? playerUnits.filter(u => u.alive && hoveredChoice.unitsMoved.includes(u.id)).map(u => ({
        from: { x: u.x, y: u.y },
        to: {
          x: Math.max(0, Math.min(GRID_COLS - 1, u.x + hoveredChoice.moveVector.dx)),
          y: Math.max(0, Math.min(GRID_ROWS - 1, u.y + hoveredChoice.moveVector.dy * 1)),
        },
      }))
    : [];

  return (
    <div className="board-wrap">
      <svg width={W} height={H}>
        <defs>
          <marker id="arrowhead" markerWidth="8" markerHeight="6" refX="8" refY="3" orient="auto">
            <polygon points="0 0, 8 3, 0 6" fill="#facc15" />
          </marker>
        </defs>

        {/* Grid base */}
        {Array.from({ length: GRID_ROWS }, (_, row) =>
          Array.from({ length: GRID_COLS }, (_, col) => {
            const t = terrain.find(t => t.x === col && t.y === row);
            return (
              <rect key={`${col}-${row}`}
                x={col * CELL_SIZE} y={row * CELL_SIZE}
                width={CELL_SIZE} height={CELL_SIZE}
                fill={t ? TERRAIN_FILL[t.type] : '#111827'}
                stroke="#1f2937" strokeWidth={0.8}
              />
            );
          })
        )}

        {/* Terrain emoji labels */}
        {terrain.map((t, i) => (
          <text key={i}
            x={t.x * CELL_SIZE + CELL_SIZE / 2}
            y={t.y * CELL_SIZE + CELL_SIZE / 2 + 1}
            textAnchor="middle" dominantBaseline="middle"
            fontSize={14} opacity={0.4}>
            {TERRAIN_LABEL[t.type]}
          </text>
        ))}

        {/* Center dividing line */}
        <line x1={0} y1={H / 2} x2={W} y2={H / 2}
          stroke="#374151" strokeWidth={1.5} strokeDasharray="10,6" />

        {/* Preview movement arrows */}
        {previews.map((p, i) => <Arrow key={i} from={p.from} to={p.to} />)}

        {/* Opponent units */}
        {opponentUnits.filter(u => u.alive).map(u => (
          <UnitCircle key={u.id} unit={u} faction={opponentFaction} />
        ))}

        {/* Player units */}
        {playerUnits.filter(u => u.alive).map(u => (
          <UnitCircle key={u.id} unit={u} faction={playerFaction} />
        ))}
      </svg>

      <div className="board-legend">
        <span>L=Leader</span><span>T=Tank</span>
        <span>A=Archer</span><span>H=Healer</span><span>P=Pion</span>
      </div>
    </div>
  );
}
