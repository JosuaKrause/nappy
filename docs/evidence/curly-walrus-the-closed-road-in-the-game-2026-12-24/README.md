# The closed road in the running game

For the queue entry curly-walrus, step 4: a closed street's barriers with the sign behind them, and the road dug up, installed from the models of
`curly-walrus-what-shuts-a-whole-street-2026-12-23`.

**Claim.** On both kinds of street, from both ends, by day and at dusk, the barriers reach from house wall to house wall with the sign behind them on the shut side, and
the road dug up lies between them, clear of what opens on the street. **Limits.** One street of each kind, in seed 4242 on day 1, and one street with an opening, in seed 2 on day 3. The two
streets of the first three pictures are closed by the probe, not by the day; the crowd and the day's events are taken off there, and she is put down where she stands.

| Picture | What it shows |
|---|---|
| `closed-street-across-day.webp` | A street running across, from its right and its left end, on the upper and the lower sidewalk |
| `closed-street-up-day.webp` | A street running up, from below and from above |
| `closed-streets-dusk.webp` | Both kinds at dusk |
| `closed-street-with-an-opening.webp` | The day's own closed street, which a small square opens on; the road is dug up beyond it |
| `pressed-against-the-barriers.webp` | A street running across, she stopped by the barriers from the left end and from the right one: on the upper sidewalk, on the road, on the lower sidewalk |
| `inside-the-closed-street.webp` | The same street between its barriers: stopped at the trench from the left on both sidewalks and the road; at the bag of gravel beside it, once further away than it and once nearer; at the barriers, behind the sign |
| `the-thought-of-turning-back.webp` | Her thought once she is stopped by the barriers: on a street running up from below and from above, on one running across from the right and from the left. The blue arrow points the way she came |

Made at 076659cb1d2f635a32a6716e70fc2e62447ea04e by `tests/probes/curly_walrus_whole_street_in_the_game.gd`: by itself; with `DAYLIGHT=0.05`; with `SEED=2 DAY=3 WALKED=8`.
`closed-street-with-an-opening.webp` is cut out of the frame.

`pressed-against-the-barriers.webp`, `inside-the-closed-street.webp` and `the-thought-of-turning-back.webp` have her at the pace main gave her at e8d361b7d73298ad66073367e106939515aa445c. They were made at
b2f8983768b173d95b3e87822ef8c0fddde0896e with `PRESSED=1`, `THOUGHT=up` and `THOUGHT=across`, each cut out of the frame, the first two doubled. She walks there by herself until a body stops her: 33 or 34 px before
the middle of the barriers and 21 or 22 px before the trench, on all 36 ways, as at her old pace. With `THOUGHT` the probe also says her words: before the barriers, from all four ends, "The way is blocked. I'd better
turn back." with the arrow the way she came; between the barriers of a street an alley opens on, on both kinds of street, "This doesn't look right. I'll try a different way."

**The count.** `the-count.txt.gz` is what `tests/probes/curly_walrus_whole_streets.gd` printed for 30 cities on all 14 days, at 29659f09939d8ce83be226011cbe47543337e14d (cities 0 to 9 at its parent, whose planning is the same) and at main,
5adba71637ac78fd5af885550c14fff47ad2493e.

`the-count-beside-the-water-main.txt.gz` is the same for ten cities on all 14 days, at b043743b6fa17a4e0da3121c5098f3bb23e8f05d and at #2792, c843d7abd9d8ed19d2b6703a0144f9ffd6163056, with a line a day (`CLOSED`) that says how many of its closed streets
are shut to her and what stands in one or reaches over it.
