export default function MoralBars({ playerMoral, opponentMoral, playerName, opponentName }) {
  return (
    <div className="moral-bars">
      <div className="moral-side">
        <span className="moral-name">{playerName}</span>
        <div className="moral-track">
          <div className="moral-fill green" style={{ width: `${playerMoral}%` }} />
        </div>
        <span className="moral-value">{playerMoral}</span>
      </div>

      <div className="moral-center-label">MORAL</div>

      <div className="moral-side right">
        <span className="moral-value">{opponentMoral}</span>
        <div className="moral-track">
          <div className="moral-fill amber" style={{ width: `${opponentMoral}%` }} />
        </div>
        <span className="moral-name">{opponentName}</span>
      </div>
    </div>
  );
}
