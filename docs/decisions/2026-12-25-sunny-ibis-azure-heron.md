# sunny-ibis — The page's own engine keeps which function a method's name means · 2026-12-25

**The player said yes to this one patch**, on 2026-12-26, asked whether it goes into the web version at `/rc/`: "Out it in the web version and I can
measure" (read: put it in). Before, of another patch, for the renderer, they had said: "I wouldn't go to hack the engine just yet." (#700 in
velvet-marten). That is lifted for this change alone. We carry it until Godot has its own; why at all is the lag on their phone (inbox #2808
in grassy-pelican); what it brings there they measured, below.

**Built.** The release page's Godot has one patch (`tools/web-template/patches/`). Stock Godot searches a script, and every script above it, for a
method's name at each call. The patch keeps the function by script and name in one table. `tools/web-template/README.md` says what it
rests on, what to do at a Godot update and how to leave it out. The editor, the debug page and every suite run the stock engine.

**Measured** ([the evidence](../evidence/sunny-ibis-the-pages-engine-keeps-methods-2026-12-25/README.md)), on one desktop's page in headless Chrome, none of it on a phone:

- With the cars in a tick is about 10 in 100 cheaper (16.63 to 15.01 ms, eight pairs in both orders), 8 without one disturbed pair; a picture 5
  (6.67 to 6.37 ms), 2 without that pair. Without the cars a tick is 10 cheaper (11.51 to 10.31) and a picture 6 longer (6.38 to 6.77), all of it wait.
- The download stays as large.
- Five replays, of days 1, 3, 9 and 13, are the same on every tick with and without it.

**When it forgets.** The search reads a script's functions, its base and whether it is valid. The whole table is emptied wherever one of
them is written and wherever a function or a script is freed. The form the investigation measured emptied it at a clear, a free and a
compile only, and it had three faults, which `tools/web-template/patches/cases/` shows: a script that no longer
compiles went on answering, and an object whose script has a `free()` of its own, once used as a setter, was not freed by `free()`; and a class that
answers its own calls (a script, a native class as a value, an object of the page) was passed over for the script on it. The third stood in this
patch too until the review found it: an instance now knows whether its owner is such a class, and the build refuses a source with another one.
A function also takes itself out of its script's list as it is freed; that empties the table too now, so where it happens no longer matters.

**What CI sees.** The browser check starts days, wins one and saves, but would miss a wrong function that ends no day. So the same job
also runs the cases on the engine it built (`tools/check-web-engine.sh`).

**Not taken**

- **Godot's own draft** (pull request 122088): another design, which keeps an answer at each calling place, gives a place up once a second
  script comes to it, and leaves open when to forget.
- **The interpreter's file built for speed** (`-O3`): 2 to 3 in 100 more off the tick for 7 KB, measured. It is a second change to the
  engine's source and is left for a pull request of its own.
- **The whole engine built for speed**: 1.93 MB more to download, by [the investigation](../evidence/sunny-ibis-the-same-code-faster-2026-12-25/README.md).

## Measured on the player's phone · 2026-12-26

[The records](../evidence/sunny-ibis-the-phone-after-the-engine-change-2026-12-26/README.md): day 1, one seed, three records of `/rc/`
before this change (v0.29.3-704) and three after it (v0.29.3-711). The second build also has what she means to a car worked out once
(the record sunny-ibis-amber-hare), the car crash and the large heaps, so **these figures are of all of them together**. With the 34
cars:

- Pictures a second went from 14.7 and 14.8 to 30.3, 32.7 and 22.1, and the game's speed from 86 to 97, 97 and 96 in 100.
- The crowd's step went from 18.0 and 18.6 ms to 12.6, 11.0 and 14.4; other work a step from 8.5 and 8.2 to 6.7, 6.7 and 7.2; a picture
  from 19.7 and 19.1 ms to 12.9, 12.9 and 15.5.
- Part of the gain is the phone running faster: the renderer, which neither change touches, took 6.1 and 6.0 ms before and 4.9, 5.1
  and 5.4 after. The crowd set against the renderer is about 18 in 100 cheaper.

The same folder holds the four runs of the walking people's trial on that phone.

