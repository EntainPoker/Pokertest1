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

/**
 * Avatar sizes, in one place so the table can be retuned without hunting
 * through JSX. These must stay literal Tailwind strings — the compiler scans
 * source text, so a computed class name would be stripped from the build.
 *
 * Sized up from 28–44px to carry detailed or animated character art; below
 * roughly 80px, rendered 3D detail collapses into a smudge.
 */
export const AVATAR_SIZES = {
  /** Opponent seats around the top of the table */
  opponent: { size: 'w-14 h-14 sm:w-20 sm:h-20', text: 'text-lg sm:text-2xl' },
  /** The local player, bottom centre */
  hero: { size: 'w-16 h-16 sm:w-24 sm:h-24', text: 'text-xl sm:text-3xl' },
  /** Standalone seat component */
  seat: { size: 'w-16 h-16 sm:w-20 sm:h-20', text: 'text-xl sm:text-2xl' },
} as const;

interface AvatarProps {
  username: string;
  /** Tailwind size classes — use AVATAR_SIZES rather than inlining */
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
  /**
   * Animation class driving the deal choreography (see useDealAnimation).
   * Applied to the outer wrapper so the whole character moves, and so the
   * transform does not fight the circular crop on the inner element.
   */
  animationClass?: string;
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
  animationClass = '',
}: AvatarProps) {
  const character = getAvatarCharacter(username);
  const state = emote ?? 'neutral';
  const letter = username?.charAt(0).toUpperCase() ?? '?';

  // First candidate not already known to be missing. missingArt is keyed by
  // URL, so this stays correct when the emote (and therefore the file) changes.
  // failTick exists only to force a re-render after an onError.
  const [, setFailTick] = useState(0);
  const src =
    ART_EXTENSIONS.map((ext) => `/avatars/${character}/${state}.${ext}`).find(
      (candidate) => !missingArt.has(candidate),
    ) ?? null;

  return (
    // origin-bottom keeps the character's feet planted while it leans and grows,
    // so it reaches up towards the cards rather than scaling from its middle.
    <div className={`relative shrink-0 origin-bottom will-change-transform ${animationClass}`}>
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
              setFailTick((n) => n + 1);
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
