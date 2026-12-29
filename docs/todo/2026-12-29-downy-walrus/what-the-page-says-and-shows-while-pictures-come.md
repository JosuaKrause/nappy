# What the page says and shows while pictures come

Three small things from the review of pull request #3079, a day's pictures before they are seen.

- **A strip of something can be missing as day 1 opens on the park.** The opening shot waits for the pictures of what is placed inside its view. A thing placed just outside, whose edge reaches in, is not waited for: in 6 of 28 cities, a strip of a dumpster 5 px high or a van's long shadow. It comes while the view rests. Done: the view asked about is larger by the size of an event (`sheets_at_the_park()`, `game/crates/the-game/src/play/days_sheets.rs`).
- **"A picture did not load" goes away for up to 20 s** once the wait has run out, when another picture comes in while one is still missing. Done: it stands until all are there.
- **`docs/TELEMETRY.md` says the start's second figure is taken with all that can show up on the day being there.** Where the wait ran out, a picture is still missing. Done: the sentence says so.
