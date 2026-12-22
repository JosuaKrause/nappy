# The thoughts of day 1, before and now

**What it shows** (the entry grassy-kestrel, inbox #2578 in plush-magpie): day 1 on game seed 5230, recorded from the running game, cut to the thoughts.

- `before-the-stall-across-and-the-unseen-dog.webp`: commit 59f6cda188d48a53ba2999d7f4599065cdf6e795, golden-pelican's streets with the thoughts as they were on `main`. The market stall's thought goes up with the stall across the street, and the dog walker's while she still walks along the stall's street and he is not in the picture.
- `now-1-the-stall-on-her-side.webp`, `now-2-the-dog-walker-seen-first.webp`, `now-3-the-van-before-the-crosswalk.webp`: commit 7dc51fcb8ea788b2386ac83ecde7b4041f12d40a. One walk that does what each thought says, in three cuts: the stall stands on her sidewalk and she crosses; she turns up the dog walker's street, sees him whole and only then has the thought; the sidewalk past the junction is blocked and she is told while the crosswalk is beside her.

**How it was made:** `tools/record.sh` with `--seed 5230 --day 1 --smooth-walk --invincible` and a `--walk` script read off the walk probe (`tests/probes/walk_thoughts_by_seed.gd`, `WALK_MODES=OBEY WALK_REACT=0.8`), then every fifth frame at the game's own 640 by 360.

**What it does not show:** that every city goes this way; the record `docs/decisions/2026-12-22-grassy-kestrel.md` has the counts. In the second cut she steps onto the road just above the stripes, so the crosswalk's own thought follows. The scripted walk crosses 0.8 s after the thought, as a player who reads it would.
