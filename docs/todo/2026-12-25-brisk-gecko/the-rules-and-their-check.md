# New evidence is small, and the page's pictures stay off main

**What the player gets:** evidence that no longer makes the repository grow as it has. It comes first, so that every brief written after it follows it.

**The player's words:** "let's also make evidence pictures smaller, and in better formats." · "the evidence you create for 2231 could live in that branch so it doesn't go into main" (inbox #2834 in bouncy-bunny).

**What changes:**

- The skills that say how evidence is made and kept (**session-captures**, **verify**, **illustrated-png**, **orchestrating** with its contract, visual attempts, brief and disk references) say that a new still is WebP, cropped to what is to be seen, at the game's size or a whole multiple of it, and that a clip is WebP. PNG stays only where something reads the pixels exactly (a comparison byte for byte, a tool's input). The sentence that the evidence already in the repository is left as it is goes, with [the deletion](the-old-evidence-is-deleted.md) named in its place.
- `tools/check_evidence_folders.py` holds it for folders dated from the day it lands: a PNG, GIF, JPEG still or MP4 fails unless the folder's README names it with its reason, and each kind has its cap.
- `tools/clip.sh` and the shot and sheet tools write WebP for evidence where they write PNG or GIF today.
- The page of pictures (pull request #2231, branch `art-brisk-toad-every-new-model`) holds its own pictures, and links them by that branch's commits. A pull request that lands brings no picture made for the page alone: what stays in it is its README with the recipe and the commit, the model's scripts and inputs, and at most a few small stills its record cites.
- A tool under `tools/` commits a builder's file to that branch without checking it out, under a lock, since several builders write at once. The branch is never merged, deleted or force-pushed while its pictures are linked.

**Proposed, not asked for** (open to the player's overturn): WebP quality about 90; a still at most 300 KB and a clip at most 1 MB.
