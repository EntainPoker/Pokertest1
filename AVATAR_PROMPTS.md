# Avatar art prompt pack — Entain Poker (Spin & Go)

Image-generation prompts for the six table characters and their three emote
expressions. Written for the constraints the client actually imposes, not for
poster art.

## What the build already dictates

| Constraint | Value | Why it matters for the art |
|---|---|---|
| Render size | 28–48 px (`w-7`/`w-9` opponent seats, `w-10`/`w-12` hero, `PlayerSeat` 40–48 px) | Detail below ~3 px of stroke disappears. Silhouette and one strong colour do the work. |
| Shape | Circle (`rounded-full`), cropped by CSS | Keep the head inside a centred safe circle; corners are never seen. |
| Background | Felt themes: classic-green, dark-blue, red-velvet, midnight-purple, pink-felt | Transparent PNG plus a light rim, so no character disappears into its felt. |
| Colour slots | 6 gradients in `avatarColors`: blue, purple, emerald, rose, amber, cyan | One character per slot keeps art and code in agreement. |
| Status ring | Ring drawn by CSS around the avatar (active turn, folded) | Leave 7% padding inside the frame or the ring clips the head. |
| Seats | Spin & Go 3+, Heads-Up 2 | Six characters covers a full table with no repeats. |
| Emotes | `EMOTE_IDS = ['haha', 'so-sick', 'nice-stack']` in `packages/shared/src/index.ts` | Three expressions per character, plus a neutral. |

**Set size: 6 characters × 4 states = 24 images.**

## Output spec

- 1024×1024 PNG, transparent background, no drop shadow baked in
- Head and shoulders, centred, head occupying 70–76% of frame width
- Identical head scale and eye-line height across all six, so seats look even
- No text, no logos, no cards, no chips in frame
- File layout:

```
packages/client/public/avatars/<character-id>/neutral.png
packages/client/public/avatars/<character-id>/haha.png
packages/client/public/avatars/<character-id>/so-sick.png
packages/client/public/avatars/<character-id>/nice-stack.png
```

Character ids: `ace`, `duchess`, `rookie`, `shark`, `granite`, `nova`.

## Shared style brief

Paste this ahead of every character prompt.

```
Flat vector mascot portrait, head and shoulders, front-facing, centred.
Bold clean linework with a 6px dark outline, two-tone cel shading, no gradients
on skin, no texture noise. Chunky stylised proportions: large head, small
shoulders, exaggerated readable features. High contrast, saturated single
accent colour. Transparent background. Thin 2px light-cream rim light around
the whole silhouette so the figure separates from any background colour.
Designed to stay legible when scaled down to 28 pixels: no fine detail, no
thin strokes, no small props, no patterns. Square 1:1 composition, head
occupies about 72% of the frame width, 7% empty padding on all sides.
Modern mobile game UI avatar style, friendly and premium, not cartoonish
slapstick, not photorealistic, not anime.
```

## Negative prompt

```
text, letters, numbers, watermark, signature, logo, playing cards, poker chips,
hands, fingers, full body, busy background, background colour, drop shadow,
gradient mesh, photorealism, 3D render, realistic skin pores, thin delicate
lines, tiny details, cluttered accessories, multiple characters, cropped head,
off-centre composition, anime style, horror, gore
```

## The six characters

Each is built around a silhouette that is distinguishable as a 28 px blob:
hat, hair mass, glasses, beard, hood, headphones. That is the real identity
cue at table size, not the face.

| id | Colour slot | Silhouette hook | Prompt body |
|---|---|---|---|
| `ace` | blue | Wide fedora brim | `A confident man in his 40s wearing a wide-brimmed navy fedora tilted low, square jaw, short dark stubble, one eyebrow raised, crisp navy blue collar. Accent colour deep blue.` |
| `duchess` | purple | Tall coiled updo | `An elegant woman in her 30s with a tall coiled purple-black updo, long neck, sharp cheekbones, single large hoop earring, violet high-collared jacket. Accent colour royal purple.` |
| `rookie` | emerald | Backwards cap + headphones | `A cheerful young man in his early 20s wearing a backwards emerald green cap with large over-ear headphones around his neck, round freckled face, wide optimistic grin, green hoodie. Accent colour emerald green.` |
| `shark` | rose | Slicked hair + mirrored shades | `A sleek woman in her late 20s with slicked-back dark hair and mirrored rose-tinted aviator sunglasses, thin confident smirk, rose pink blazer with sharp lapels. Accent colour rose pink.` |
| `granite` | amber | Heavy beard + flat cap | `A broad older man in his 60s with a thick full grey beard and a flat amber tweed cap, heavy brow, deep-set calm eyes, weathered face, mustard collar. Accent colour warm amber.` |
| `nova` | cyan | Asymmetric undercut | `A striking androgynous person in their 20s with a cyan-streaked asymmetric undercut, one side shaved, angular features, small nose stud, teal bomber jacket collar. Accent colour bright cyan.` |

## The four states

The emote ids map to phrases the character "says" — the speech bubble is drawn
by the client, so **no text in the image**. Only the expression changes.
Keep pose, framing, lighting and colours identical between a character's four
images so they can be swapped without the avatar appearing to jump.

| State | File | Expression direction |
|---|---|---|
| neutral | `neutral.png` | `Calm neutral expression, relaxed mouth, eyes forward and alert, slight friendly warmth.` |
| haha | `haha.png` | `Head tipped back slightly, eyes squeezed shut in genuine laughter, wide open smiling mouth, cheeks raised. Joyful, laughing with the table and not mocking anyone.` |
| so-sick | `so-sick.png` | `Pained disbelief at bad luck: eyes wide and staring, mouth pulled to one side in a grimace, one eyebrow high, head tilted back a fraction. Exasperated, not angry or aggressive.` |
| nice-stack | `nice-stack.png` | `Impressed approval: eyebrows raised, small admiring smile, chin dipped in a respectful nod, eyes glancing slightly sideways. Generous and complimentary.` |

## Assembling one prompt

Shared style brief, then the character prompt body, then the expression
direction. Fully expanded example for `rookie` / `haha`:

```
Flat vector mascot portrait, head and shoulders, front-facing, centred.
Bold clean linework with a 6px dark outline, two-tone cel shading, no gradients
on skin, no texture noise. Chunky stylised proportions: large head, small
shoulders, exaggerated readable features. High contrast, saturated single
accent colour. Transparent background. Thin 2px light-cream rim light around
the whole silhouette so the figure separates from any background colour.
Designed to stay legible when scaled down to 28 pixels: no fine detail, no
thin strokes, no small props, no patterns. Square 1:1 composition, head
occupies about 72% of the frame width, 7% empty padding on all sides.
Modern mobile game UI avatar style, friendly and premium, not cartoonish
slapstick, not photorealistic, not anime.

A cheerful young man in his early 20s wearing a backwards emerald green cap
with large over-ear headphones around his neck, round freckled face, wide
optimistic grin, green hoodie. Accent colour emerald green.

Head tipped back slightly, eyes squeezed shut in genuine laughter, wide open
smiling mouth, cheeks raised. Joyful, laughing with the table and not mocking
anyone.
```

## Keeping the set consistent

1. Generate all six `neutral.png` first and judge them as a row at 32 px before
   touching the emotes. If two characters blur together at that size, change a
   silhouette, not a face.
2. Lock the seed per character and vary only the expression sentence. Where the
   tool supports an image reference, chain each emote off that character's own
   neutral.
3. Check every character against all five felt colours, pink-felt and
   red-velvet being the awkward pair for `rose`. If one vanishes, thicken the
   rim light rather than recolouring the character.
4. Export at 1024, then downscale to 96 px and 48 px with a sharpening pass.
   Ship both: `@2x` for hero, small for opponent seats.

## Wiring it up afterwards

Not built yet. When the art exists:

- `PlayerSeat.tsx` and `PokerTable.tsx` currently derive a gradient and a
  letter from `player.username.charCodeAt(0) % 6`. The same index picks the
  character, so avatars stay stable per player with no schema change.
- Keep the letter-on-gradient as the fallback for a missing image, so a failed
  load degrades instead of leaving a hole.
- The emote image swaps in for the duration of the bubble, then reverts to
  `neutral.png`.
- Server relay for `game:emote` is still unimplemented; only the shared types
  exist.
