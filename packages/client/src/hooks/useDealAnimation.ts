import { useEffect, useRef, useState } from 'react';

/**
 * Phases of the deal choreography.
 *
 * idle   → character sits in its avatar slot
 * reach  → character grows and leans towards the hole cards
 * peel   → cards turn face up while the character looks them over
 * return → character settles back into the slot
 */
export type DealPhase = 'idle' | 'reach' | 'peel' | 'return';

/**
 * Durations must match the keyframe durations in tailwind.config.js, or the
 * character will snap between phases.
 */
export const DEAL_TIMINGS = {
  reach: 500,
  peel: 900,
  return: 450,
} as const;

/** Total run time, useful for tests and for sequencing anything downstream. */
export const DEAL_TOTAL_MS = DEAL_TIMINGS.reach + DEAL_TIMINGS.peel + DEAL_TIMINGS.return;

function prefersReducedMotion(): boolean {
  if (typeof window === 'undefined' || !window.matchMedia) return false;
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

/**
 * Runs the deal choreography when a new hand's hole cards arrive.
 *
 * Deliberately non-blocking: this only drives CSS classes, so the action
 * controls stay live throughout. A player can fold mid-peel and nothing waits
 * on the animation, which matters with a 15-second turn timer.
 *
 * Triggers on the transition from "no cards" to "cards present" for a given
 * hand number, so a re-render or a state resync mid-hand won't replay it.
 *
 * @param handNumber current hand number, from handState
 * @param cardCount  how many hole cards the local player holds
 */
export function useDealAnimation(handNumber: number | null | undefined, cardCount: number): DealPhase {
  const [phase, setPhase] = useState<DealPhase>('idle');
  /** Last hand we animated, so each hand plays exactly once */
  const animatedHand = useRef<number | null>(null);
  const prevCount = useRef(0);

  useEffect(() => {
    const hand = handNumber ?? null;
    const justDealt = cardCount >= 2 && prevCount.current < 2;
    prevCount.current = cardCount;

    if (!justDealt || hand === null) return;
    if (animatedHand.current === hand) return;
    animatedHand.current = hand;

    // Honour the OS setting: no motion, no choreography. Cards are already
    // face up by this point, so skipping loses nothing but the flourish.
    if (prefersReducedMotion()) {
      setPhase('idle');
      return;
    }

    setPhase('reach');
    const toPeel = setTimeout(() => setPhase('peel'), DEAL_TIMINGS.reach);
    const toReturn = setTimeout(() => setPhase('return'), DEAL_TIMINGS.reach + DEAL_TIMINGS.peel);
    const toIdle = setTimeout(() => setPhase('idle'), DEAL_TOTAL_MS);

    return () => {
      clearTimeout(toPeel);
      clearTimeout(toReturn);
      clearTimeout(toIdle);
    };
  }, [handNumber, cardCount]);

  return phase;
}

/** Animation class for the character at each phase. */
export function avatarPhaseClass(phase: DealPhase): string {
  switch (phase) {
    case 'reach':
      return 'animate-avatar-reach z-30';
    case 'peel':
      return 'animate-avatar-peek z-30';
    case 'return':
      return 'animate-avatar-return z-30';
    default:
      return '';
  }
}

/** Animation class for the hole cards during the peel. */
export function cardPhaseClass(phase: DealPhase): string {
  return phase === 'peel' ? 'animate-card-peel' : '';
}
