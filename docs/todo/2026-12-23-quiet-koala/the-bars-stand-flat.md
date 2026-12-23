# The bars of a ground floor are flat, their shadow straight

**The player's words:** "hmm, the shadow on the regular non-ac bars buldge out?" (inbox #2702 in
spry-marten).

**What the player gets:** the bars before a ground floor's windows throw a straight shadow on the
wall.

**What it waits on:** pull request #2629, the rooms behind the windows (the item of silky-badger on
the rooms), which renders every barred window anew, and pull request #2675, the cages (the entry
bouncy-rabbit). It goes in after both.

**Where it stands:** built on the branch `art-the-bars-of-a-ground-floor-are-flat`, with the record
`docs/decisions/2026-12-23-quiet-koala.md`. That record's heading says "not from an entry", which
`tools/lint.sh` refuses beside an entry of the same name: the pull request takes those words off the
heading and deletes this folder.
