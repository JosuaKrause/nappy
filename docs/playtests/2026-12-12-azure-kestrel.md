# Playtest azure-kestrel — Evidence size: small, a gz allowed, only what is relevant to the item

2026-12-12.

One note, the player's answer on the board to the question golden-owl-evidence-size-cap, which asked how large an evidence file or folder may be (the record freckled-panda left the size cap unbuilt for want of a number).

## #2137

1. **The note.**

   > we overrode the "do all four" later with "only retain evidence that is actually relevant to the item" also, the size should be small. gz could be an option

2. **Context** (the assistant's):

   Board question golden-owl-evidence-size-cap: how large may an evidence file or folder be; my pick was a per-file cap of 2 MB counted as stored.

3. **Read as:** (the assistant's interpretation, not the player's words)

   A per-file cap, small (1 MB), counted as stored so a .gz counts compressed; an oversized file is cut down or dropped, not exempted.

4. **The note, appended** (the player's further words on the same note, about the files already in the repository):

   > let's not change those since they're already in the repository. Even zipping them would just use up more space

5. **Read as:** (the assistant's interpretation, not the player's words)

   Existing evidence stays exactly as it is: a rewritten file is a new blob and history keeps the old one, so shrinking, zipping or dropping adds space instead of saving it. The cap holds evidence added from today on.
