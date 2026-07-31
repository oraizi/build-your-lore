const TYPE_COLOR = { offensive: '#ef4444', tactical: '#f59e0b', defensive: '#3b82f6' };

export default function RevealScreen({ playerChoice, opponentChoice, playerName, opponentName, onContinue }) {
  return (
    <div className="reveal-panel">
      <h2 className="reveal-title">⚔ Révélation des ordres</h2>
      <div className="reveal-cards">
        <div className="reveal-card player-card">
          <div className="reveal-who">{playerName}</div>
          <div className="reveal-id">{playerChoice?.id}</div>
          <div className="reveal-type" style={{ color: TYPE_COLOR[playerChoice?.type] }}>
            {playerChoice?.type?.toUpperCase()}
          </div>
          <div className="reveal-label">{playerChoice?.label}</div>
        </div>
        <div className="reveal-vs">VS</div>
        <div className="reveal-card opponent-card">
          <div className="reveal-who">{opponentName}</div>
          <div className="reveal-id">{opponentChoice?.id}</div>
          <div className="reveal-type" style={{ color: TYPE_COLOR[opponentChoice?.type] }}>
            {opponentChoice?.type?.toUpperCase()}
          </div>
          <div className="reveal-label">{opponentChoice?.label}</div>
        </div>
      </div>
      <button className="btn-action" onClick={onContinue}>Résoudre le combat →</button>
    </div>
  );
}
