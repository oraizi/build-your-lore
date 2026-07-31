export default function Timer({ seconds }) {
  const pct = (seconds / 20) * 100;
  const urgent = seconds <= 5;
  return (
    <div className={`timer-bar${urgent ? ' urgent' : ''}`}>
      <div className="timer-track">
        <div className="timer-fill" style={{ width: `${pct}%` }} />
      </div>
      <span className="timer-seconds">{seconds}s</span>
    </div>
  );
}
