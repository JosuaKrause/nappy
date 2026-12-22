# mossy-dolphin — The city's sizes are given when the game starts · 2026-12-21

mossy-dolphin's one item, pull request #2539, on the new streets (#2511).

**The player's words**, direct quotes: "the main thing is that you structure your code in a way that we can easily change those things to play around. tile size width/height. speed vertical/horizontal. distances vertical/horizontal. block size. etc." and "if the code is flexible enough then I can actually try it out by playing instead of guessing from mock ups" (inbox #2514 in olive-hawk). The speeds and the distances are the entry snowy-ferret's.

**Built.** Seven words in the command that starts the game, or in the page's address behind `?debug=1`: `--block 10x12` (10 to 14 tiles each way), `--tile 32x40` (even, 28 to 48 px), `--streets-up 80,128` and `--streets-across 72,96` (sidewalk and road), `--house-rows 4` (the fewest rows a building is deep), `--archways 2` (the ways into a courtyard) and `--roof-reach 24` (how far a roof is drawn over the sidewalk behind its building, 0 to 32 px, 16 in the game). `CitySizes` holds them, `main` makes the city's one lattice from them, and everything else asks the lattice; `tools/check_lattice_readers.py` fails a reader that takes the numbers from `Tuning` itself. They are one list with `--up-the-screen`, the entry snowy-ferret's speeds and reaches up the screen: read, refused, shown and kept from the save in one way. One refused setting, whichever it is, leaves every one of them the game's own; it is refused in one line. A run on other settings says so on the readout and in its log, and leaves the player's save alone. Scene recipes are refused on them.

**Measured.** At the game's own sizes 300 cities come out the same line for line. At eight sizes, one of them 10 by 12 with four house rows and most of the others at the ends of the ranges, twenty seeds each all made a city, most at the first attempt, and the 480 days planned on them (days 1, 9 and 14) keep the calm areas a day owes (`docs/evidence/curly-marmot-sizes-are-settings-2026-12-21/attempts.txt`). Eleven days walked by the rig, invincible, all ended at home with the baby asleep: a day can be walked there, which says nothing of whether it is fair.

**Not covered.** The balance on other sizes; the escape, started there and not walked; the speed of the largest city.

**Picks, open to the player's overturn.**
- A sidewalk is at most 96 px: from 100 a parked van leaves her room to pass, and its row says it shuts the sidewalk.
- An archway is two tiles wide where a tile is under 32 px, since she is 28 px across.
- With 4 or 6 house rows a low building stands on each piece beside her doorstep, too shallow for a house.
- A picture keeps its size whatever the tile's.
- The ranges, and that a page with refused sizes says so and plays the game's own.
