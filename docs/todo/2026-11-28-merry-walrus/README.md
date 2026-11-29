priority: now

# merry-walrus — The game is laggy again · filed 2026-11-28

**The ask** (speckled-elk #1811): "it is now very laggy we need to sort that out".

**Read as:** `main` plays with visible lag that the player did not see before, and the lag is found and fixed, not only measured.

**Then** (speckled-elk #1811): "it's also laggy on the laptop so you can measure yourself actually". Then: "not web export", and "normal game". **Read as:** the lag shows in the desktop build on a laptop (the game run natively, as `tools/run.sh` runs it), so the desktop build is measured here, on this machine, without waiting on a frame record from the player.

**Related entries,** each about a cost measured before: silver-finch (the frames that carry the physics tick take 17 ms, not 10), frosty-raven (the crowd tick costs 29 percent more than before the refactor), plush-puffin (streaming's lookup costs more than before the refactor), polite-plover, misty-raven, downy-hare and tall-raven (the convoy's siting costs several frames each time the director sites it). This entry is the player's report of what they feel; those are measurements of parts.

**Proposed, not asked for:** the band `now` is the default for a note from playing (**playtest-feedback**), not the player's word; how the lag is measured and the bar it is fixed to are in the item, marked there.

**Items.** `find-and-fix.md`.
