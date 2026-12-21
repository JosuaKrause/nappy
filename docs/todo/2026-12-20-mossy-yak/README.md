priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# mossy-yak — Esc does nothing on a lost day's screen · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-tall-goose.md`, inbox #2484 in tall-goose). Direct quotes: "on the death screen when I press esc I toggle to _a different_ death screen?"; "how is pause screen related to getting out of the game? you can restart from the death screen. also it has a black background which is certainly not right. anyway a pause screen at the death screen doesn't make sense to me."; "esc shouldn't do anything on the death screen".

**Read as** (the assistant's reading, not the player's words):
- Esc opens no pause screen over a lost day's screen, and the same over a lost escape section's outcome screen, which is the same screen (the code's own rule, the rule that the escape is the ordinary game's, "there really should be no separate code for escape", minty-lemur #785). Restart stays on the screen.
- What Esc does there is nothing: it is taken, as it is during the lost day's beat. The player's "esc shouldn't do anything on the death screen" settles it.
- The black background the player saw is the pause screen's own; it goes with the pause.
- Not a `bug`: the code does what `main.gd`'s `_unhandled_input()` doc says (Esc opens over the summary too), so nothing in a doc is contradicted; the band is `now`, as for any note from playing.
- It starts once the new streets are on, golden-pelican's step G being merged: the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog). The `after:` lines name curly-marmot, whose steps come before G, and golden-pelican, whose step G it truly waits on; golden-pelican's entry holds more than G, so the line holds the print longer than the wait. If the player wants it started now, the lines go.

**What it overturns.** `_unhandled_input()`'s doc says "It opens **over** the summary too" and "Somebody who has just lost a day and wants out of the game should not have to find the one screen where the key works", and "A lost section's outcome screen ... Esc opens over it as it does over a lost day's (minty-lemur #785, nothing should be different)". That reasoning is the code's own; no record under `docs/decisions/` decides it (searched: "opens over the summary", "#785", "lost day"; minty-lemur #785 is the player's rule that the escape runs as the ordinary game, which only makes a lost section's screen behave as a lost day's). The player's words above replace it.

**Items.**
1. [esc-is-taken-over-a-lost-days-screen.md](esc-is-taken-over-a-lost-days-screen.md)

**The band `now`** is the filer's proposal as for any note from playing; the player named none. There is no `upnext:`.
