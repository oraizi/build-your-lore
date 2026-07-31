export default function CombatResult({ result, playerMoral, opponentMoral, gameOver, winner, playerName, onNextTurn, onRestart }) {
  return (
    <div className="combat-panel">
      {gameOver ? (
        <h2 className={`result-title ${winner === 'player' ? 'victory' : 'defeat'}`}>
          {winner === 'player' ? '🏆 Victoire !' : '💀 Défaite'}
        </h2>
      ) : (
        <h2 className="result-title neutral">Résultat du tour</h2>
      )}

      <div className="moral-deltas">
        <div className={`delta ${result.pDelta >= 0 ? 'pos' : 'neg'}`}>
          {playerName} moral : {result.pDelta >= 0 ? '+' : ''}{result.pDelta} → <strong>{playerMoral}</strong>
        </div>
        <div className={`delta ${result.oDelta >= 0 ? 'pos' : 'neg'}`}>
          Adversaire moral : {result.oDelta >= 0 ? '+' : ''}{result.oDelta} → <strong>{opponentMoral}</strong>
        </div>
      </div>

      <div className="combat-log">
        {result.log.map((line, i) => (
          <div key={i} className="log-line">› {line}</div>
        ))}
      </div>

      {gameOver ? (
        <button className="btn-action" onClick={onRestart}>Rejouer</button>
      ) : (
        <button className="btn-action" onClick={onNextTurn}>Tour suivant →</button>
      )}
    </div>
  );
}
