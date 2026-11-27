/**
 * Writes placeholder avatar SVGs to public/avatars/<character>/<state>.svg
 *
 * These are stand-ins so the avatar and emote system is visible before the
 * real art exists. They follow the same rules as the brief in AVATAR_PROMPTS.md:
 * one strong silhouette per character, readable at 28px, transparent
 * background, head centred with padding for the CSS status ring.
 *
 * Real PNGs take priority over these — see Avatar.tsx. Delete this folder and
 * nothing breaks; seats fall back to the letter-on-gradient.
 *
 * Run: node scripts/gen-placeholder-avatars.mjs
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const outRoot = join(here, '..', 'public', 'avatars');

/** Character order must match AVATAR_CHARACTERS in packages/shared/src/index.ts */
const characters = [
  { id: 'ace',     skin: '#f1c9a5', hair: '#2f2a28', accent: '#1d4ed8', light: '#3b82f6', hat: 'fedora' },
  { id: 'duchess', skin: '#e8b48c', hair: '#2a1b33', accent: '#7e22ce', light: '#a855f7', hat: 'updo' },
  { id: 'rookie',  skin: '#f6d3b0', hair: '#8a5a2b', accent: '#047857', light: '#10b981', hat: 'cap' },
  { id: 'shark',   skin: '#edbd96', hair: '#1f1b1b', accent: '#be123c', light: '#f43f5e', hat: 'shades' },
  { id: 'granite', skin: '#e9bd9a', hair: '#9aa0a6', accent: '#b45309', light: '#f59e0b', hat: 'flatcap' },
  { id: 'nova',    skin: '#f0c6a8', hair: '#111827', accent: '#0e7490', light: '#06b6d4', hat: 'undercut' },
];

/** Expression per state: eyes and mouth only, so characters stay recognisable. */
const states = {
  neutral: {
    eyes: '<circle cx="86" cy="118" r="7" fill="#1f2937"/><circle cx="142" cy="118" r="7" fill="#1f2937"/>',
    mouth: '<path d="M96 152 Q114 160 132 152" stroke="#1f2937" stroke-width="7" fill="none" stroke-linecap="round"/>',
    brows: '',
  },
  haha: {
    // squeezed-shut eyes, wide open laughing mouth
    eyes: '<path d="M76 118 Q86 108 96 118" stroke="#1f2937" stroke-width="7" fill="none" stroke-linecap="round"/><path d="M132 118 Q142 108 152 118" stroke="#1f2937" stroke-width="7" fill="none" stroke-linecap="round"/>',
    mouth: '<path d="M92 144 Q114 178 136 144 Z" fill="#1f2937"/><path d="M100 150 Q114 166 128 150 Z" fill="#f87171"/>',
    brows: '<path d="M74 100 Q86 92 98 98" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M130 98 Q142 92 154 100" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/>',
  },
  'so-sick': {
    // wide staring eyes, mouth pulled to one side
    eyes: '<circle cx="86" cy="118" r="10" fill="#fff" stroke="#1f2937" stroke-width="4"/><circle cx="86" cy="118" r="5" fill="#1f2937"/><circle cx="142" cy="118" r="10" fill="#fff" stroke="#1f2937" stroke-width="4"/><circle cx="142" cy="118" r="5" fill="#1f2937"/>',
    mouth: '<path d="M94 156 Q110 146 126 158 Q132 160 136 150" stroke="#1f2937" stroke-width="7" fill="none" stroke-linecap="round"/>',
    brows: '<path d="M72 96 Q86 88 100 96" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M130 92 Q144 84 156 94" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/>',
  },
  'nice-stack': {
    // raised brows, small admiring smile
    eyes: '<circle cx="86" cy="120" r="7" fill="#1f2937"/><circle cx="142" cy="120" r="7" fill="#1f2937"/>',
    mouth: '<path d="M94 150 Q114 166 134 150" stroke="#1f2937" stroke-width="7" fill="none" stroke-linecap="round"/>',
    brows: '<path d="M74 94 Q86 84 98 92" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M130 92 Q142 84 154 94" stroke="#1f2937" stroke-width="5" fill="none" stroke-linecap="round"/>',
  },
};

/** The silhouette hook: what makes each character readable as a 28px blob. */
function headgear(c) {
  switch (c.hat) {
    case 'fedora':
      return `<ellipse cx="114" cy="84" rx="78" ry="14" fill="${c.accent}"/>
      <path d="M72 84 Q74 46 114 44 Q154 46 156 84 Z" fill="${c.accent}"/>
      <rect x="74" y="76" width="80" height="10" rx="5" fill="#00000033"/>`;
    case 'updo':
      return `<circle cx="114" cy="42" r="26" fill="${c.hair}"/>
      <circle cx="96" cy="58" r="18" fill="${c.hair}"/>
      <circle cx="132" cy="58" r="18" fill="${c.hair}"/>
      <path d="M68 96 Q70 62 114 60 Q158 62 160 96 Z" fill="${c.hair}"/>`;
    case 'cap':
      return `<path d="M68 90 Q70 50 114 48 Q158 50 160 90 Z" fill="${c.accent}"/>
      <rect x="60" y="86" width="40" height="12" rx="6" fill="${c.accent}"/>
      <circle cx="114" cy="52" r="7" fill="${c.light}"/>
      <rect x="52" y="120" width="18" height="34" rx="9" fill="#374151"/>
      <rect x="158" y="120" width="18" height="34" rx="9" fill="#374151"/>
      <path d="M61 124 Q114 86 167 124" stroke="#374151" stroke-width="9" fill="none"/>`;
    case 'shades':
      return `<path d="M68 96 Q70 56 114 54 Q158 56 160 96 Z" fill="${c.hair}"/>
      <rect x="66" y="104" width="96" height="26" rx="12" fill="#111827"/>
      <rect x="72" y="110" width="34" height="14" rx="7" fill="${c.light}" opacity="0.65"/>
      <rect x="122" y="110" width="34" height="14" rx="7" fill="${c.light}" opacity="0.65"/>`;
    case 'flatcap':
      return `<path d="M70 88 Q72 54 114 52 Q156 54 158 88 Z" fill="${c.accent}"/>
      <rect x="62" y="84" width="104" height="12" rx="6" fill="${c.accent}"/>
      <path d="M78 150 Q114 210 150 150 Q152 186 114 196 Q76 186 78 150 Z" fill="${c.hair}"/>`;
    case 'undercut':
      return `<path d="M70 94 Q72 52 118 50 Q160 52 160 78 L132 78 Q118 78 112 94 Z" fill="${c.hair}"/>
      <path d="M126 52 Q152 58 158 80 L140 80 Q134 62 126 52 Z" fill="${c.light}"/>`;
    default:
      return '';
  }
}

/** Beard sits over the mouth, so granite needs its mouth drawn on top. */
const beardLast = new Set(['granite']);

function svgFor(c, stateName) {
  const s = states[stateName];
  const face = `
    <ellipse cx="114" cy="128" rx="52" ry="58" fill="${c.skin}"/>
    <path d="M62 196 Q114 170 166 196 L166 214 L62 214 Z" fill="${c.accent}"/>`;
  const features = `${s.brows}${s.eyes}${s.mouth}`;
  const gear = headgear(c);

  // Rim light keeps every character separated from any felt colour.
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 228 228" width="228" height="228" role="img" aria-label="${c.id} ${stateName}">
  <g stroke="#fdf6e3" stroke-width="6" stroke-linejoin="round" fill="none">
    <ellipse cx="114" cy="128" rx="52" ry="58"/>
    <path d="M62 196 Q114 170 166 196 L166 214 L62 214 Z"/>
  </g>
  ${face}
  ${beardLast.has(c.id) ? gear + features : gear + features}
</svg>
`;
}

let written = 0;
for (const c of characters) {
  const dir = join(outRoot, c.id);
  mkdirSync(dir, { recursive: true });
  for (const stateName of Object.keys(states)) {
    writeFileSync(join(dir, `${stateName}.svg`), svgFor(c, stateName), 'utf8');
    written++;
  }
}
console.log(`wrote ${written} placeholder avatars to public/avatars`);
