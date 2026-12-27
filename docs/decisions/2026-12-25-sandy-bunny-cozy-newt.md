# sandy-bunny — She walks a city the new game makes, and gate 1 is passed · 2026-12-26

Step 1 of the plan of the move to Rust (`docs/todo/2026-12-25-sandy-bunny/plan.md`). At `/rc/next/` the new game makes a city itself and she walks it with the stroller, with no people, cars or events in it. The page shows the seconds of its start and saves its figures as a file (#2970).

**The player's words**, after the page went live and they were asked whether walking feels like in the old game, whether it runs smoothly and whether anything looks different: "looks good" (inbox #2978 in lilac-penguin). **Read as** (the assistant's reading, not the player's words): gate 1 is passed, and the next parts may be written.

## On the player's phone

Both pages on the same phone on the same day, from the files the pages saved there; the figures are no words of the player's. The new page is build v0.29.3-725-g66f4880 with nothing from the cache; the old one is build v0.29.3-724-g73e2808, opened twice, both times from the browser's cache.

| Page | City stands | She can walk |
|---|---|---|
| old | 11.5 and 9.3 s | 18.2 and 16.0 s |
| new | 2.98 s | 2.98 s |

The gate asks for at most a quarter of the old wait, which is 4 to 4.5 s. By her walking, 3.8 MB were loaded. In about 342 s of walking the new page drew 69 pictures a second, 2 of them took over 50 ms, the longest 775 ms, and a picture's work was 0.89 ms.

## Under gate 1's limits by machine

Measured by the builder of the page (the description of #2970): headless Chrome, 10 Mbit/s, the processor four times slower, nothing cached, both pages by the same script and the same line of seconds. It is no phone's figure. The old page is the one `/rc/` served of `main` at 73e2808cf.

| Page | Runs | City stands | She can walk | Downloaded by then |
|---|---|---|---|---|
| old | 2 | 59.1 and 62.6 s | 84.7 and 93.4 s | 29.6 MB |
| new | 4 | 4.2 to 7.9 s | 4.2 to 7.9 s | 3.8 MB |

**The new page plans no day yet.** In the old page's two runs the old game's own log says `day 1 started in 23207 ms` and `day 1 started in 27389 ms`. That planning is not saved but still to come, in whatever it costs in the new game.

**One start of about twenty, with no limit set, took 24.5 s**, with nothing of the page seen for its first 20.9 s. It did not come again in eighteen more, and what held it was not found.

## What the gate names and no figure shows

- The phone comparison was not made in private tabs. The old page came from the cache and the new one did not, which counts against the new page.
- No figure for the memory in use is written down.
- That the page was opened in Safari on the Mac is not recorded.

The start is measured again at steps 3 and 4, with people and events in it. What reviews found left open on the page is the entry plaid-magpie.
