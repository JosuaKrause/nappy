# Pictures are loaded only when a day needs them

**Proposed, not asked for** (the orchestrating session's proposal for the load time): the page starts with only what the title and the first day draw, and each further picture sheet is downloaded before the day that needs it. It was made to the player as a way to shorten the start, and they answered "But pictures can be loaded on demand. Godot must be loaded before anything is down." (inbox #2866 in gentle-lynx). **Read as** (the assistant's reading): that it can be done, and that it does not take away the wait for Godot; not an order to build it.

**What it would change:** every sheet travels in the game's one file today, downloaded whole before anything runs, and the sheets are most of that file (16.2 MB of 21.4 MB uncompressed in the build measured in this entry's `README.md`). The entry [spotted-hare](../2026-12-20-spotted-hare/README.md), a day holds only the picture sheets it can use, is about what a day holds in memory and leaves the download as it is; the sheets it splits by day are the pieces this item would download.

**What may not happen:** a picture that pops in during play, or a day that starts before its pictures are there.

**Open:** whether it is built before the decision on the move. The filer's pick is to ask the player with the trial's figures, since the trial loads its own pictures on demand and shows what that is like.

**Built when:** the start downloads no sheet the first day cannot draw, the start is timed before and after under the same limits, and no day draws a picture that is not there.
