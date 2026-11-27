import { useState } from 'react';
import type { EmoteId } from '@spin-and-go/shared';
import { EMOTE_PHRASES, getAvatarCharacter } from '@spin-and-go/shared';

/** Six gradients, one per character slot. Index must match AVATAR_CHARACTERS. */
const AVATAR_GRADIENTS = [
  'from-blue-500 to-blue-700',
  'from-purple-500 to-purple-700',
  'from-emerald-500 to-emerald-700',
  'from-rose-500 to-rose-700',
  'from-amber-500 to-amber-700',
  'from-cyan-500 to-cyan-700',
];

export function getAvatarGradient(username: string): string {
  if (!username) return AVATAR_GRADIENTS[0];
  return AVATAR_GRADIENTS[username.charCodeAt(0) % AVATAR_GRADIENTS.length];
}

interface AvatarProps {
  username: string;
  /** Tailwind size classes, e.g. "w-9 h-9 sm:w-11 sm:h-11" */
  sizeClass: string;
  /** Tailwind text size for the fallback letter */
  textClass?: string;
  /** Ring / status classes applied to the circle */
  ringClass?: string;
  /** Active emote for this player, if any — swaps the expression and shows a bubble */
  emote?: EmoteId | null;
  /** Dim and grey out, used for folded players */
  dimmed?: boolean;
  /** Where the speech bubble sits relative to the avatar */
  bubbleSide?: 'top' | 'bottom';
}

/**
 * Player avatar: character art when it exists, first letter on a gradient when
 * it does not. The art is dropped into public/avatars/<character>/<state>.png
 * (see AVATAR_PROMPTS.md); until then every player sees the letter fallback,
 * which is also what a failed image load degrades to.
 *
 * The emote phrase is drawn here rather than baked into the art, so one set of
 * images serves every language.
 */
/**
 * Art files that 404'd. Remembered for the session so a missing set costs one
 * request per character rather than one per seat per re-render.
 */
const missingArt = new Set<string>();

/**
 * Final PNG art wins; the generated placeholder SVG is the stand-in until it
 * lands. Dropping a PNG into public/avatars overrides the placeholder with no
 * code change.
 */
const ART_EXTENSIONS = ['png', 'svg'] as const;

export function Avatar({
  username,
  sizeClass,
  textClass = 'text-sm',
  ringClass = 'ring-2 ring-gray-600/50',
  emote = null,
  dimmed = false,
  bubbleSide = 'top',
}: AvatarProps) {
  const character = getAvatarCharacter(username);
  const state = emote ?? 'neutral';
  const letter = username?.charAt(0).toUpperCase() ?? '?';

  // Walk the extension list, skipping anything already known to be missing.
  // Reset per state change so a new emote re-tests its own files.
  const [extIndex, setExtIndex] = useState(0);
  const candidates = ART_EXTENSIONS.map((ext) => `/avatars/${character}/${state}.${ext}`);
  const firstUntried = candidates.findIndex((c, i) => i >= extIndex && !missingArt.has(c));
  const src = firstUntried >= 0 ? candidates[firstUntried] : null;

  return (
    <div className="relative shrink-0">
      {emote && (
        <div
          className={`absolute left-1/2 -translate-x-1/2 z-30 whitespace-nowrap pointer-events-none ${
            bubbleSide === 'top' ? '-top-7' : '-bottom-7'
          }`}
        >
          <span className="block bg-white text-gray-900 text-[9px] sm:text-[11px] font-bold px-2 py-0.5 rounded-full shadow-lg animate-slide-in">
            {EMOTE_PHRASES[emote]}
          </span>
        </div>
      )}

      <div
        className={`relative ${sizeClass} rounded-full overflow-hidden flex items-center justify-center text-white font-bold ${textClass} shadow-lg bg-gradient-to-br ${getAvatarGradient(
          username,
        )} ${ringClass} ${dimmed ? 'opacity-40 grayscale' : ''}`}
      >
        {src ? (
          <img
            key={src}
            src={src}
            alt={`${username} avatar`}
            className="w-full h-full object-cover"
            onError={() => {
              missingArt.add(src);
              setExtIndex(firstUntried + 1);
            }}
            draggable={false}
          />
        ) : (
          <span>{letter}</span>
        )}
      </div>
    </div>
  );
}
