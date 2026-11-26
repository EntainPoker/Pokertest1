# Avatar art drop-in

The client looks for character art here. Until the PNGs exist, every seat shows
the first-letter-on-gradient fallback, which is also what a failed image load
degrades to — so this folder can stay empty without breaking the table.

Expected layout, one folder per character and one PNG per state:

```
avatars/ace/neutral.png        avatars/ace/haha.png        avatars/ace/so-sick.png        avatars/ace/nice-stack.png
avatars/duchess/...            avatars/rookie/...          avatars/shark/...
avatars/granite/...            avatars/nova/...
```

- Character ids and the order they map to colour slots are fixed in
  `AVATAR_CHARACTERS` in `packages/shared/src/index.ts`. A player's character is
  derived from their username, so it never changes between sessions.
- State names are `neutral` plus the three ids in `EMOTE_IDS`.
- 1024x1024 PNG, transparent background, head centred, 7% padding.

Generation prompts and the full style brief: `AVATAR_PROMPTS.md` in the repo root.
