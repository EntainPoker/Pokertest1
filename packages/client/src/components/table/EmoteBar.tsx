import type { EmoteId } from '@spin-and-go/shared';
import { EMOTE_IDS, EMOTE_LABELS } from '@spin-and-go/shared';

interface EmoteBarProps {
  onEmote: (emoteId: EmoteId) => void;
  disabled?: boolean;
}

/**
 * Emote buttons for the local player. Disabled during the cooldown so the UI
 * does not fire requests the server will drop.
 */
export function EmoteBar({ onEmote, disabled = false }: EmoteBarProps) {
  return (
    <div className="flex items-center justify-center gap-1.5" role="group" aria-label="Table emotes">
      {EMOTE_IDS.map((id) => (
        <button
          key={id}
          type="button"
          onClick={() => onEmote(id)}
          disabled={disabled}
          aria-label={`Send emote: ${EMOTE_LABELS[id]}`}
          className={`text-[10px] sm:text-xs font-bold px-2 py-1 rounded-full border shadow-sm transition-colors ${
            disabled
              ? 'bg-gray-800/60 border-gray-700 text-gray-500 cursor-not-allowed'
              : 'bg-gray-900/90 border-gray-600 text-gray-100 hover:bg-gray-700 active:scale-95'
          }`}
        >
          {EMOTE_LABELS[id]}
        </button>
      ))}
    </div>
  );
}
