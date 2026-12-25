# sunny-ibis — The page's own engine keeps which function a method's name means · 2026-12-25

**It waits for the player's word.** Of an engine patch they said: "I wouldn't go to hack the engine just yet." (#700 in velvet-marten), of
another patch, for the renderer. Nothing they have said since was found that lifts it. That we carry this one until Godot has its own is the orchestrating session's
pick, for the lag on their phone (inbox #2808 in grassy-pelican).

**Built.** The release page's Godot has one patch (`tools/web-template/patches/`). Stock Godot searches a script, and every script above it, for a
method's name at each call. The patch keeps the function by script and name in one table. `tools/web-template/README.md` says what it
rests on, what to do at a Godot update and how to leave it out. The editor, the debug page and every suite run the stock engine.

**Measured** ([the evidence](../evidence/sunny-ibis-the-pages-engine-keeps-methods-2026-12-25/README.md)), on one desktop's page in headless Chrome, none of it on a phone:

- With the cars in a tick is about 11 in 100 cheaper (8 to 15, eight pairs in both orders), a picture 8. Without them a tick is about 9.
- The download grows by 866 bytes.
- Five replays, of days 1, 3, 9 and 13, are the same on every tick with and without it.

**When it forgets.** The search reads a script's functions, its base and whether it is valid. The whole table is emptied wherever one of
them is written and wherever a function or a script is freed. The form the investigation measured emptied it at a clear, a free and a
compile only, and read against the source it had two faults, which `tools/web-template/patches/cases/` shows: a script that no longer
compiles went on answering, and an object whose script has a `free()` of its own, once used as a setter, was not freed by `free()`.
A function also takes itself out of its script's list as it is freed; that empties the table too now, so where it happens no longer matters.

**What CI sees.** The browser check starts days, wins one and saves, but would miss a wrong function that ends no day. So the same job
also runs the cases on the engine it built (`tools/check-web-engine.sh`).

**Not taken**

- **Godot's own draft** (pull request 122088): another design, which keeps an answer at each calling place, gives a place up once a second
  script comes to it, and leaves open when to forget.
- **The interpreter's file built for speed** (`-O3`): 2 to 3 in 100 more off the tick for 7 KB, measured. It is a second change to the
  engine's source and is left for a pull request of its own.
- **The whole engine built for speed**: 1.93 MB more to download, by [the investigation](../evidence/sunny-ibis-the-same-code-faster-2026-12-25/README.md).
