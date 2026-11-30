# gentle-goose — What the baked atlas pages cost, measured · 2026-11-30


**Built.** A measurement and no code change: two collectors kept beside their results
(`docs/evidence/gentle-goose-atlas-cost-2026-11-30/`: `run-native.sh` boots the game headless or as a
windowed rig, `web-boot.mjs` boots a debug web export in Chrome and reads the run log out of the page's IndexedDB),
and the raw run-log lines of 8 headless and 5 windowed native boots per scenario (startup, escape) and 6 desktop
Chrome boots on each of ANGLE over Metal and SwiftShader.

**Measured, against M171's runtime-packer baseline.** The nine startup pages are read in 19-20 ms headless native
(M171: 16-25 ms with the events page, 14-18 ms), 21-26 ms windowed, 36-48 ms in Chrome. The events page is the one
cost: 11.6-11.9 ms native (M171: 8.7-10.9 ms) and 19-25 ms on the web, now 810 x 1127 (3.48 MiB, was 582 x 936,
2.08 MiB). The pages total 6.0 MiB RGBA at startup and 6.6 MiB in the escape, whose interior page is now 428 x 326
and reads in about 1 ms (M171: 4 ms at 1948 x 260). A web page read costs 2-4 times the native one, the same under
software and hardware GL. No `released after` line appears in any run, since the boot holds every page for the life of
the process.

**What is noise.** The machine was busy throughout (load 0.4-0.6 per core against the 0.25 limit), so the growth of
the events page's read (11.6-11.9 ms against M171's 8.7-10.9 ms, 6-37 % over that range's edges) and the windowed-minus-headless gap (a few ms) are not established; the
growth of its size is real. **GPU completion is not separable**: the line times the CPU read, headless has no GPU
and a fresh window uploads at its first draw, after the line. The custom threadless release template was not built
here, so the web numbers are the stock debug template's. No claim is made about the older laptop hitch, and no phone
timing was taken.

**Still open, in the queue.** The entry gentle-goose is closed with this record, and its leftovers are filed as the fresh entry calm-penguin, "What the baked atlas pages still cost": the threadless release template's web reading, the CPU read against GPU completion, and whether to reduce the events page (the deliverable is an optimization, PLAYTEST-86). The phone timing and the older laptop hitch stay dropped.

**Picks, open to overturn.** The windowed native runs are rigs (`--after 4`, no focus taken) of 240 frames, with
vsync off. The web boots read the debug build, since only a debug build writes the run log. Six web boots and five
windowed native ones are enough for a spread, no more.
