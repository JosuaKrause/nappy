# sandy-bunny — The new game takes the place at /rc/ · 2026-12-28

A part of step 6 of the plan of the move to Rust. The site's `/rc/` is the game in Rust, built from `main` as the release candidate; `/old/` is the game in Godot, from the tag `last-godot`; `/rc/next/`, where the new game stood until then, forwards to `/rc/`; the front address keeps the release v0.29.2. How the site is put together is in `.claude/skills/committing/references/releasing.md`.

**What turned with it:** `THE_NEW_GAME_HAS_TAKEN_OVER`, so that a published page keeps its runs under the released game's names, reads its address as a release build and may count, which the candidate never does. In CI a failing page fails `test` on a push to `main` too, and the job `browser`, which exported and played the old game, went: that game is built from a tag that passed it.

## The choices, each open to the player's overturn

- **The candidate keeps the links "Save the figures" and "Save the log" under the picture, and keeps its run log without being asked**, on the player's own device alone. It is there to be tried, and a log that is asked for only after a fault holds nothing of it. The words "A first look at the new game. No sound yet." are off it. Rejected: the page as bare as the release's, which `?debug=1` opens the links on, since the run that went wrong was then played without a log. It has a second use: the check CI and the deploy play the page with reads that log for faults, and would read an empty one.
- **CI's job `page` builds the page through the deploy's own action and as the candidate.** Rejected: a page with no channel, as before the switch, since a page that breaks only as the candidate passes there and fails the deploy.
- **A page left open counts every other page at its address as a newer one**, the old game's too, so a going back is said to whoever has it open.
- **`/old/` keeps the candidate's save and counts nothing**, so the run of the old `/rc/` is there at `/old/` and goes on at the new `/rc/`, and from then on the two run apart.

## The way back

The change is one commit on `main`, so taking it back is reverting that one, and it lands alone for that reason. Nothing it does writes into the old game's files, and the runs of the new game stay in the browser under names the old game does not read. Once #3074 has rewritten `releasing.md` and the verify skill, the revert keeps that pull request's words in the two. **The constant alone is no way back**: a published page does not compile without it.
