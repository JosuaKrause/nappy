# striped-newt — After the dog walker crossing, the market stall asks for the sidewalk-is-blocked thought and sends her back · 2026-12-08

## The player's words

- Inbox #2040 in dappled-hawk asks that the player not be given too much information at once. Read as: only that what a walk says to her is counted and looked at; this record is that look.
- A hint to cross the street when her sidewalk is shut and the far one is open (curly-moose #819). The thought is "The sidewalk is blocked. Let's cross the street.", with an arrow on the crosswalk (`CrossStreetWatcher`).
- The review item grassy-beaver (calm-newt) asks of a run whether each lesson reads as one thing after another. That question is the item's, not the player's words.

Nothing under `src/` is built. The entry asked for a measurement and a conclusion per row, and proposed only that the thing is looked at (the planners' proposal; the player did not ask for it).

## What was measured

The probe `tests/probes/dotted_hare_glow_cross.gd`, bare, day 1, the crossing walk (she crosses at the crosswalk when the dog walker's thought goes up, walks the far sidewalk of his street and rejoins the line), over 450 game seeds (1 to 150 and 1000 to 1299). The probe has two additions: `BLOCKED`, which prints per walk the second the thought goes up, the way across it points (`BACK` when that is the opposite of the way she crossed at the dog walker, `ONWARD` when not) and each solid body that asks, found by the watcher's own test (`CrossStreetWatcher._is_shut_by_a_body()`, redone in the probe because the thought carries no thing); and `FIRSTASK`, the first tick after her crossing that the watcher asks, what holds the line at that tick, and what asks. Evidence: `docs/evidence/striped-newt-sidewalk-blocked-2026-12-08/`.

| | Walks of 450 |
|---|---|
| The thought goes up | 377: 372 after the crossing at the dog walker (all `BACK`), 5 with no crossing (seeds 27, 1129, 1163, 1266, 1279: no crossing was made, so no way is `BACK`) |
| The watcher asks after the crossing | 440 (10 never: those 5 and seeds 7, 94, 1110, 1114, 1118, which crossed and were never asked) |
| First asker: the market stall | 432, 110 to 142 px ahead of her (median 110), asking from 7.2 to 8.6 s (median 7.6 s; over all 440 first asks, 7.2 to 9.7 s, median 7.8 s), a few seconds after she steps off the crosswalk |
| First asker: scaffolding | 5 (seeds 1043, 1061, 1195, 1269, 1298), a thing ten tiles ahead (319 px) |
| First asker: a moving van | 3 (seeds 46, 117, 1287), ten tiles ahead (319 px) |
| First asker: cafe tables, leaf blower, delivery van | 0 |
| The line is held at the first ask by the dog walker's thought | 432 (the 8 non-stall walks: by the thought itself, which goes up at the first ask) |
| The first asker is the thing the thought is up for | 226 (218 stall, 8 not); on 146 the thought is up for a thing farther along; on 68 no thought followed |
| Seconds from the first ask to the thought, where one followed | 0.0 to 2.5, median 1.3 |

What the thought is up for, by the probe's own rows (the first thought of each of the 377 walks): market stall 218; moving van 91; scaffolding 56; moving van and leaf blower 4; scaffolding and cafe tables 2; moving van and cafe tables 2; moving van and market stall 2; scaffolding and leaf blower 1; delivery van 1.

**The two counts differ because the probe's walker has no physics and goes through bodies.** The market stall asks as she steps off the crosswalk, 110 px ahead on her sidewalk; the dog walker's thought still stands for about two more seconds, so the stall's ask is held; by the time that thought is down the walker has gone through the stall and the stall no longer stands ahead, and a thing ten tiles farther along asks. A played walk cannot go through the stall, and the stall asks. So the count that says which thing asks is `FIRSTASK`'s; `BLOCKED`'s rows are the thing the probe's walker is ahead of when the line is free, and are kept to show the gap. This is why the two single observations in the evidence of fluffy-wombat (`docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/`) disagreed: one was a played walk (the stall), the other the probe's walk (a thing ten tiles ahead).

**The stall is the day's tutorial slot.** The run log's `plan` line says `day 1's tutorial: market_stall at (x,y)` on seeds 1, 6, 20, 23 and 150, and `market_stall has no tile of its slot the day's rules allow` on seeds 46 and 1195, which are two of the eight walks the stall does not ask on. On the route's own sidewalk the stall never asks: it is `walk_past/fine_far/market_stall` on seeds 1 and 150 (up at 2.1 and 1.1 s), and the route's-line walk gets the thought on 5 of 450 walks.

## Played walks (a burst of the thought going up, `--player-view`, seven seeds)

Seeds 1, 6, 20, 23 and 150 (the market stall); 46 and 1195 (a thing ten tiles ahead, the day's stall unplaced). Seeds 20, 23 and 150 are the probe's rows cafe tables, leaf blower and delivery van (as farther things beside a van or scaffolding): in play the stall asks on each, 62 px away in the run log's `near` line, and none of those three rows is ever the first asker. In every walk the order is the dog walker's thought ("That's loud. Let's cross at the crosswalk."), her crossing, and 4.1 s (seeds 1, 6, 20, 23, 150) or 5.0 s (46, 1195) after the dog walker's thought, the sidewalk thought. The sheets: `bursts/<run folder>/sheet-every-third-frame.png`.

What the player sees, on the stall's walks (1, 6, 20, 23, 150): she is on the far sidewalk with the stall a step beside her, and the HUD line, which read the dog walker's cross line a moment before, changes to "The sidewalk is blocked. Let's cross the street." with the crosswalk cloud, 0.3 s into the burst (1.9 s on seed 23); the arrow points back over the street she crossed. On seeds 46 and 1195 she has no stall beside her: the cloud and the same line come up with nothing in the way of her next three tiles, and the dog walker (rim lit) walks up to the crosswalk ahead (the burst's last frames).

## Per row

- **Market stall (432 of 450 first asks).** The thought is true: the stall leaves her no room on the far sidewalk, and the sidewalk the thought sends her to is open at the moment (the watcher asks only then). It is the lesson's move for a shut sidewalk. It sends her **back over the street she crossed** (4.1 s earlier on the played walks 1, 6, 20, 23 and 150), on every one of the 372 walks that crossed (`BACK` 372, `ONWARD` 0), after "That's loud. Let's cross at the crosswalk." sent her across: the second cross line undoes the first. In the three bursts where the dog walker is in view (1, 46, 1195) he is at or on the way to the sidewalk it sends her back to. **Concluded a defect of the sequence: the lesson undone**, though neither thought is false. The stall is placed on the sidewalk opposite the route's line, where only a player who crossed for the dog walker meets it shut.
- **Scaffolding (5) and moving van (3).** The same: a thing ten tiles ahead on the far sidewalk, `BACK` on all eight. On the two of them played (46 and 1195) the stall is unplaced and nothing stands beside her at the moment. A defect for the same reason, and rare (8 of 450).
- **Cafe tables, leaf blower, delivery van.** Never the first asker (0 of 440). They appear in the probe's thought-up rows only as a farther thing the probe's walker had reached after going through the stall, and in play the stall asks. Not a row of their own.

## What it leaves open

- **Whether it is the player's to call a defect.** Each thought is true; the contradiction is in the two together. The player's words on the lessons' order are not recorded on this point. Not built; the entry filed with this record names it and proposes no fix.
- **How many players meet it.** 432 of 450 seeds is a count of the probe's seeds for a player who crosses at the dog walker's thought and then walks the far sidewalk's line; a played day 2 has day 1's thoughts spent, and the dog walker's thought is only the first of the day's.
- **Whether the dog walker is on the way back in every walk.** Seen in three bursts, not counted.

## Limits

The probe is bare, with no physics, crowd or fixed seeds' timing; the played walks are open-loop scripts of the probe's trail (`bursts/walk-scripts.txt`), and the thought went up at another second than the probe's (8.5 to 9.5 s against 8.8 to 10.3 s). `BACK` is the opposite unit step of the way across, not a check that it is the same street; it is the same street in all seven bursts.
