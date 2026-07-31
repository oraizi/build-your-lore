const TYPE_COLOR = { offensive: '#ef4444', tactical: '#f59e0b', defensive: '#3b82f6' };
const TYPE_FR    = { offensive: 'OFFENSIF', tactical: 'TACTIQUE', defensive: 'DÉFENSIF' };

export default function ChoicePanel({ choices, onSelect, onHover }) {
  return (
    <div className="choice-panel">
      <p className="choice-hint">Choisissez votre ordre — survol pour prévisualiser</p>
      <div className="choices">
        {choices.map(c => (
          <button
            key={c.id}
            className="choice-card"
            onClick={() => onSelect(c.id)}
            onMouseEnter={() => onHover(c.id)}
            onMouseLeave={() => onHover(null)}
          >
            <span className="choice-letter">{c.id}</span>
            <div className="choice-body">
              <span className="choice-type" style={{ color: TYPE_COLOR[c.type] }}>{TYPE_FR[c.type]}</span>
              <span className="choice-label">{c.label}</span>
            </div>
          </button>
        ))}
      </div>
    </div>
  );
}
