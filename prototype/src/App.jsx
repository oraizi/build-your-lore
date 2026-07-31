import { useReducer, useEffect } from 'react';
import { createInitialState, TERRAIN } from './gameData';
import { generateChoices, pickOpponentChoice, applyChoice, resolveCombat } from './engine';
import GameBoard from './components/GameBoard';
import MoralBars from './components/MoralBars';
import Timer from './components/Timer';
import ChoicePanel from './components/ChoicePanel';
import RevealScreen from './components/RevealScreen';
import CombatResult from './components/CombatResult';

function reducer(state, action) {
  switch (action.type) {

    case 'SET_CHOICES':
      return { ...state, playerChoices: action.player, opponentChoices: action.opponent };

    case 'HOVER':
      return { ...state, hoveredChoiceId: action.id };

    case 'SELECT': {
      const playerChoiceObj = state.playerChoices.find(c => c.id === action.id);
      const opId = pickOpponentChoice();
      const opponentChoiceObj = state.opponentChoices.find(c => c.id === opId);
      return {
        ...state,
        phase: 'reveal',
        selectedChoice: action.id,
        opponentSelectedId: opId,
        playerChoiceObj,
        opponentChoiceObj,
        hoveredChoiceId: null,
      };
    }

    case 'RESOLVE': {
      const { player, opponent, playerChoiceObj, opponentChoiceObj } = state;

      const newPUnits = applyChoice(player.units, playerChoiceObj, true);
      const newOUnits = applyChoice(opponent.units, opponentChoiceObj, false);

      const result = resolveCombat(newPUnits, newOUnits, player.moral, opponent.moral, playerChoiceObj, TERRAIN);

      const finalPUnits = newPUnits.map(u => ({ ...u, alive: u.alive && !result.pCasualties.includes(u.id) }));
      const finalOUnits = newOUnits.map(u => ({ ...u, alive: u.alive && !result.oCasualties.includes(u.id) }));

      const pLeaderDead = finalPUnits.find(u => u.type === 'leader' && !u.alive);
      const oLeaderDead = finalOUnits.find(u => u.type === 'leader' && !u.alive);

      return {
        ...state,
        phase: 'combat',
        player: {
          ...player,
          units: finalPUnits,
          moral: Math.max(0, Math.min(100, player.moral + result.pDelta)),
        },
        opponent: {
          ...opponent,
          units: finalOUnits,
          moral: Math.max(0, Math.min(100, opponent.moral + result.oDelta)),
        },
        combatResult: result,
        gameOver: !!(pLeaderDead || oLeaderDead),
        winner: pLeaderDead ? 'opponent' : oLeaderDead ? 'player' : null,
      };
    }

    case 'NEXT_TURN':
      return {
        ...state,
        turn: state.turn + 1,
        phase: 'decision',
        timer: 20,
        selectedChoice: null,
        opponentSelectedId: null,
        playerChoiceObj: null,
        opponentChoiceObj: null,
        playerChoices: [],
        opponentChoices: [],
        combatResult: null,
        hoveredChoiceId: null,
      };

    case 'TICK':
      if (state.phase !== 'decision' || state.selectedChoice) return state;
      if (state.timer <= 1 && state.playerChoices.length > 0) {
        const auto = state.playerChoices[Math.floor(Math.random() * state.playerChoices.length)];
        const opId = pickOpponentChoice();
        return {
          ...state,
          phase: 'reveal',
          selectedChoice: auto.id,
          opponentSelectedId: opId,
          playerChoiceObj: auto,
          opponentChoiceObj: state.opponentChoices.find(c => c.id === opId),
          timer: 0,
        };
      }
      return { ...state, timer: state.timer - 1 };

    case 'RESTART':
      return createInitialState();

    default:
      return state;
  }
}

export default function App() {
  const [state, dispatch] = useReducer(reducer, null, createInitialState);

  // Generate choices at start of each decision phase
  useEffect(() => {
    if (state.phase === 'decision' && state.playerChoices.length === 0) {
      dispatch({
        type: 'SET_CHOICES',
        player: generateChoices(state.player, true),
        opponent: generateChoices(state.opponent, false),
      });
    }
  }, [state.phase, state.playerChoices.length]);

  // Countdown timer
  useEffect(() => {
    if (state.phase !== 'decision' || state.selectedChoice) return;
    const id = setInterval(() => dispatch({ type: 'TICK' }), 1000);
    return () => clearInterval(id);
  }, [state.phase, state.selectedChoice]);

  // Auto-resolve after reveal
  useEffect(() => {
    if (state.phase !== 'reveal') return;
    const id = setTimeout(() => dispatch({ type: 'RESOLVE' }), 1800);
    return () => clearTimeout(id);
  }, [state.phase]);

  const hoveredChoice = state.playerChoices.find(c => c.id === state.hoveredChoiceId);

  return (
    <div className="app">
      <header className="game-header">
        <div className="side-info player-side">
          <span className="side-name">{state.player.name}</span>
          <span className="side-faction lizards">{state.player.faction.toUpperCase()}</span>
        </div>
        <div className="turn-badge">TOUR {state.turn}</div>
        <div className="side-info opponent-side">
          <span className="side-faction egypt">{state.opponent.faction.toUpperCase()}</span>
          <span className="side-name">{state.opponent.name}</span>
        </div>
      </header>

      <MoralBars
        playerMoral={state.player.moral}
        opponentMoral={state.opponent.moral}
        playerName={state.player.name}
        opponentName={state.opponent.name}
      />

      {state.phase === 'decision' && (
        <Timer seconds={state.timer} />
      )}

      <div className="game-area">
        <GameBoard
          playerUnits={state.player.units}
          opponentUnits={state.opponent.units}
          terrain={TERRAIN}
          hoveredChoice={hoveredChoice}
          playerFaction={state.player.faction}
          opponentFaction={state.opponent.faction}
        />

        <div className="side-panel">
          {state.phase === 'decision' && state.playerChoices.length > 0 && (
            <ChoicePanel
              choices={state.playerChoices}
              onSelect={(id) => dispatch({ type: 'SELECT', id })}
              onHover={(id) => dispatch({ type: 'HOVER', id })}
            />
          )}

          {state.phase === 'reveal' && (
            <RevealScreen
              playerChoice={state.playerChoiceObj}
              opponentChoice={state.opponentChoiceObj}
              playerName={state.player.name}
              opponentName={state.opponent.name}
            />
          )}

          {state.phase === 'combat' && (
            <CombatResult
              result={state.combatResult}
              playerMoral={state.player.moral}
              opponentMoral={state.opponent.moral}
              gameOver={state.gameOver}
              winner={state.winner}
              playerName={state.player.name}
              onNextTurn={() => dispatch({ type: 'NEXT_TURN' })}
              onRestart={() => dispatch({ type: 'RESTART' })}
            />
          )}
        </div>
      </div>
    </div>
  );
}
