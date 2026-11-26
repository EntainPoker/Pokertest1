import { useCallback, useEffect, useRef, useState } from 'react';
import type { EmoteId, GameEmotePayload } from '@spin-and-go/shared';
import { EMOTE_COOLDOWN_MS, EMOTE_DISPLAY_MS } from '@spin-and-go/shared';
import { getSocket } from '../services/socket';

interface UseEmotesResult {
  /** playerId → the emote currently showing above that seat */
  activeEmotes: Record<string, EmoteId>;
  /** Send an emote for the local player. No-op while cooling down. */
  sendEmote: (emoteId: EmoteId) => void;
  /** True while the local player is inside the cooldown window */
  onCooldown: boolean;
}

/**
 * Table emotes. Subscribes to game:emote, holds each player's current emote for
 * EMOTE_DISPLAY_MS, then clears it so the avatar returns to neutral.
 *
 * The server is the authority on the cooldown; the local timer only stops the
 * UI from firing requests it knows will be dropped.
 */
export function useEmotes(gameId: string | undefined, currentPlayerId: string): UseEmotesResult {
  const [activeEmotes, setActiveEmotes] = useState<Record<string, EmoteId>>({});
  const [onCooldown, setOnCooldown] = useState(false);
  /** Per-player expiry timers, cleared on unmount so we never set state after teardown */
  const timersRef = useRef<Record<string, ReturnType<typeof setTimeout>>>({});
  const cooldownRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    const socket = getSocket();

    const handleEmote = (payload: GameEmotePayload) => {
      if (!payload?.playerId || !payload?.emoteId) return;
      // Ignore traffic for other tables if a stale room subscription lingers.
      if (gameId && payload.gameId && payload.gameId !== gameId) return;

      setActiveEmotes((prev) => ({ ...prev, [payload.playerId]: payload.emoteId }));

      // Restart the expiry window: a repeated emote should stay up for its full
      // duration rather than inheriting the remainder of the previous one.
      const existing = timersRef.current[payload.playerId];
      if (existing) clearTimeout(existing);
      timersRef.current[payload.playerId] = setTimeout(() => {
        setActiveEmotes((prev) => {
          const next = { ...prev };
          delete next[payload.playerId];
          return next;
        });
        delete timersRef.current[payload.playerId];
      }, EMOTE_DISPLAY_MS);
    };

    socket.on('game:emote', handleEmote);

    return () => {
      socket.off('game:emote', handleEmote);
      for (const t of Object.values(timersRef.current)) clearTimeout(t);
      timersRef.current = {};
      if (cooldownRef.current) clearTimeout(cooldownRef.current);
    };
  }, [gameId]);

  const sendEmote = useCallback(
    (emoteId: EmoteId) => {
      if (!gameId || !currentPlayerId || onCooldown) return;
      getSocket().emit('game:emote', { gameId, playerId: currentPlayerId, emoteId });
      setOnCooldown(true);
      if (cooldownRef.current) clearTimeout(cooldownRef.current);
      cooldownRef.current = setTimeout(() => setOnCooldown(false), EMOTE_COOLDOWN_MS);
    },
    [gameId, currentPlayerId, onCooldown],
  );

  return { activeEmotes, sendEmote, onCooldown };
}
