# cozy-raven robber chase: evidence · 2026-12-02

What the build of the street chase, the robber chased by a policeman (the record
cozy-raven-tawny-beaver, `tools/decisions.sh cozy-raven-tawny-beaver`), was checked with. Branch
`feature-cozy-raven-robber-chase`; measured at e0f2802 (the branch's f288adb8f with main's 5afab8140
merged in) against main at 5afab8140. Everything here is headless but the review sheet, which is a
render of the SVGs, and the two bursts, which are windowed runs.

## The drawings

`robber-chase-review-sheet.png` (914×632): the ten SVGs under `art/events/robber_fleeing*.svg`
rendered at 4× with `tools/svg-preview.sh --scale 4`, the long stride on the top row and its `_b`
passing stride below, each row running side, front, back, front diagonal and back diagonal, with a
crowd walker (`person_side`, `person_front`) at the right for scale. The bottom row is the
policeman's existing running set (`policeman_lunging_*`), which the chase draws behind the robber
and which nothing in this branch changes. Rendered from the SVGs by Godot's own SVG parser, not from
the game. It shows the drawings, not how they read in play; the review item cozy-raven-amber-magpie
asks that of a run.

## The chase coming and passing, in play

`chase-coming-frames-16-21.png` and `chase-passing-frames-24-29.png` are six frames each of one
windowed burst. Each frame is cut to the 320px-wide strip round her (x 480 to 800, the whole
1280×720 height), so the debug readout is left out. `burst.json` is the burst's own timing: the
frames are 1.25s to 1.68s and 1.92s to 2.34s into the 3.0s burst, about 0.08s apart.

Command, on the branch at df38fa78b:

```
tools/shot.sh /tmp/claude-chase-shot/end.png 6 --seed 4242 --day 3 --spawn arterial --walk north \
    --force street_chase 2 --press snapshot_burst 1.4 --invincible
```

`--force` makes the director hand out nothing but the street chase, one every 2s, so the pair is met
within seconds of the start rather than once a day. The end screenshot failed (its folder did not
exist); the burst it pressed for was written whole, 36 frames. What the frames show is one seed:
- **Coming:** she walks north up the arterial's sidewalk with the pram. The robber runs down the same
  sidewalk toward her in the front view, the red handbag under his arm, traced by the halo; the
  policeman comes in at the top edge of her view a frame later, running after him in his own front
  view.
- **Passing:** the robber runs through her and on south, and the policeman after him, over the pram
  and on; the robber runs on onto the crossing at the junction behind her, as a row sent down her
  line runs on along the way it came.

They show how the pair reads at the game's scale. They do not show what the pass costs, which
`docs/COSTS.md` holds, nor a turn, which `tests/test_event_views.gd` holds; the red chevron the
burst's other frames show stands on the road at the crosswalk to her left, outside the strip, and is
not the chase's.

## The pair gone

`chase-gone-frames-4-10.png` is two whole 1280×720 frames of a second windowed burst, and
`burst-gone.json` is its timing: frame 4 is 0.26s into the burst and frame 10 is 0.76s in. Command, on
the branch at d1965af8f:

```
tools/shot.sh /tmp/claude-chase-shot/gone-end2.png 14 --seed 4242 --day 3 --spawn arterial --walk north \
    --force street_chase 8 --press snapshot_burst 10.4 --invincible
```

The forced chases are handed out 8s apart, so one pair is off her screen before the next comes, and
the burst starts at 10.4s, after the first pair has run through her. Frame 4 shows the policeman
running out at the bottom of her view; frame 10 shows neither the robber nor the policeman anywhere
on her screen, with her still on it, near its top edge: in this run the view lags behind her as she
walks north. It shows the pair gone from her screen on one seed; that the row is gone only once the
policeman is out of sight is `tests/test_event_departure.gd`'s.

Two tries before it are not kept: a burst from 3.5s with the same spacing ran before the first
chase was handed out, and the end still of a run at 13s had her off her own screen.

## On how many days 3 she meets it, and when

`tests/probes/cozy_raven_street_chase_met.gd` (`tools/test.sh
probes/cozy_raven_street_chase_met.gd`), 24 cities, days 2, 3 and 4, a whole day of walking down the
arterial's sidewalk each, the director asked every tick and every chase it hands out stood as a real
instance on the day's map. Lines `CM seed handed-at met-at` (walking seconds) for day 3, and `CD
day handed met live-max screen-max mean-screen-seconds` per day:

```
CD 2 0 0 0 0 0.00
CM 772041 84.1 84.7
CM 772072 46.1 46.8
CM 772103 65.5 66.2
CM 772134 31.2 32.0
CM 772165 62.7 63.4
CM 772196 28.9 29.6
CM 772227 24.6 25.2
CM 772258 20.6 21.2
CM 772289 31.6 32.3
CM 772320 28.4 29.2
CM 772351 87.3 87.9
CM 772382 28.8 29.6
CM 772413 87.3 87.9
CM 772444 60.3 61.0
CM 772475 56.1 56.8
CM 772506 23.6 24.2
CM 772537 23.9 24.8
CM 772568 41.7 42.4
CM 772599 43.6 44.3
CM 772630 64.3 65.0
CM 772661 47.9 48.6
CM 772692 68.5 69.3
CM 772723 29.1 29.9
CM 772754 18.6 19.2
CD 3 24 24 1 1 2.24
CD 4 0 0 0 0 0.00
```

- **Met on 24 of 24 days 3**, handed out between 18.6 and 87.3 walking seconds into the day (the
  median 42.7), and met 0.6 to 0.9 seconds after it is handed out. Met is the robber within the row's
  outer radius, 110px, of her.
- **Never more than one live or on screen at once**, each on screen about 2.2 seconds ("on screen" is
  against her view without the camera's look-ahead).
- **Days 2 and 4 hand out none.**

The walk never leaves the sidewalk, so the chase never finds itself without room here. Where she
has none, a park or a square, it would not fall behind another event: the row is not sent ahead of
her, so `EventDirector.due()` keeps its marble at the head of the queue and asks again a second
later, and nothing is handed out until she has room.

## Each new test, failing under a mutation

Each mutation was made in `src/` by replacing one line, the suites named were run with
`tools/test.sh`, and the file was written back after each run. Every check below failed under its
mutation and passes on the branch.

| Mutation | Suite | Check that failed |
|---|---|---|
| No rig (`_rig_the_chase()` not called) | `test_route_bag.gd`, `test_event_director.gd` | the street chase's bag stands behind the lesson on day 3; on both recorded days the chase's bag of 4 waits behind the lesson; the lesson's dog first and the street chase once among the 4 after it (seed 90210: not handed out) |
| The chase rigged after the lesson, not before | `test_route_bag.gd` | the lesson is a bag of one dog in front of the route's bag (the chase's bag in front of it); the chase's bag waits behind it |
| The lesson's bag moves only its own handout to the head of what she is owed (`_bag_the_next(1)`, not `1 + behind`) | `test_event_director.gd` | the lesson's dog first and the 4 after it all drawn from her route's bag (the convoy, owed as itself, handed out fifth) |
| The policeman at half the trail | `test_event_views.gd` | the robber where the instance is, the policeman 64px back along the ground run |
| The policeman straight back of the heading, not along the trail | `test_event_views.gd` | round a quarter turn, a half turn and a turning it leaves by, no figure moves more than three frames' run (88.8px, 125.5px and 91.6px against 7.5px) |
| The row lethal at its core (`LethalSpec.at_its_core()`) | `test_event_carets.gd`, `test_events_catalogue.gd` | nothing about the pair reaches a radius that ends the day; no frame draws a lethal chevron; its caret drawn as projected; it comes down her sidewalk and never ends the day; it never ends the day and chases nobody |
| The departure asks `Tuning.OUT_OF_SIGHT` alone (`out_of_sight_beyond()` returning it) | `test_event_departure.gd` | 'street_chase': its first figure passes the corner of her view and it is still there; gone only once its last figure, 64px behind, is past it too (and the same two for the schoolchildren) |
| The chase not trailing along its heading (`trails_along_its_heading()` the schoolchildren's alone) | `test_event_behaviours.gd`, `test_event_views.gd` | the street chase is composed of the robber's trail, which ticks last; both inside what the look says it puts on the screen; round the three turns no figure moves more than three frames' run |
| `until_day(4)` | `test_events_catalogue.gd`, `test_event_director.gd` | available on day 3 alone ([3, 4]); the chase's bag on day 3 and nowhere else (day 4 holds one) |
| The policeman ahead of the robber (`-_ground_back()`) | `test_event_views.gd` | the robber where the instance is, the policeman 64px back along the ground run |
| The chase's rig of `CHASE_WITHIN` whatever the day owes (`mini()` dropped) | `test_event_director.gd`, `test_tutorial_dog.gd` | a day 3 owing 1, 2 or 3 moments owes that many once started (each owed 5) and hands out that many; the teaching day owes exactly its one guaranteed dog (every seed) |
| The footprint not grown by the chase's trail (`EventFootprints` growing the schoolchildren's alone) | `test_no_pop_in.gd` | nothing an arrival draws is in view on its first frame: open ground, real cities, the turned window ('street_chase') |

Three of the first round's mutations missed their target, not the test, and were run again: the
lethal row's first anchor matched nothing, `until_day(4)` first replaced an earlier day-3 row's
lines in the catalogue, and the first "not trailing" mutation replaced the badge's arm in
`EventPictures` rather than `trails_along_its_heading()`. The lesson's `_bag_the_next(1)` passed
every case the first round had, since on both recorded days the next thing owed after the rigged
marbles is a marble too; the director case that owes the convoy right behind them was written for it.
The footprint mutation is the only one `tests/test_no_pop_in.gd` can see: it checks what the look
says it draws, so a policeman drawn in the wrong place is the views suite's to catch.

## The pass

`docs/COSTS.md`, regenerated with `tools/cost-table.sh`: a pass at `Tuning.WALK_SPEED` nets 8.1
points awake on its line (7.8 at 8px, 6.5 at 16, 1.5 at 32, 0 at 64) and 2.0 asleep. The design asked
for 6 to 10 at its starting intensity of 20, so the intensity did not move. The loose dog's pass is
24.3 awake, the schoolchildren's 14.0.

## Fingerprints, main against branch

`fingerprints.txt` holds the comparison: each probe run with `tools/test.sh probes/<name>.gd` on a
checkout of main and on the branch, one after the other. Raw outputs are not kept (up to several MB
each).

- `row_fingerprint` and `look_fingerprint`: equal but for the new row's own lines and the totals.
- `unit_draw_fingerprint`: every placed row equal on every day; nine owed moments on day 3, with no
  tile and no place, are named differently on four of the probe's cities, one of them now the
  street chase. **The design expected it equal**: the dawn names each owed moment by weight among the
  rows the director sites that day, which on day 3 now include this one.
- `placement_fingerprint`, `placement_cells`, `excitement_fingerprint`: equal (the last but its
  times).
- `director_placement_fingerprint`: equal. It sends fixed rows and draws no marble, so a rig cannot
  move it. **The design expected it to move.**
- `placement_rows`: equal but day 3's count of owed moments over 18 cities, 469 on main and 470 on
  the branch; every placed row equal.
- `olive_badger_route_mix`: every day but 3 equal. On day 3 over 12 seeds she meets the street chase
  12 times, once a day, 1st to 4th after the lesson's dog; the cat gives up the most (177 to 166).
- `olive_badger_day3_dogs`: route events met a day unchanged (11.4); charging dogs met after the
  lesson 1.39 a day on main and 1.18 on the branch. Its "the lesson" column reads 0.00 on both
  because the lesson is handed out as its own row, `charging_dog_tutorial`, which the probe does not
  count; that the lesson comes first is `tests/test_route_bag.gd`'s. A copy of the probe printing
  each city's count, run on both and not committed, gives a paired difference of 0.21 a day with a
  standard error of 0.09 over the same 120 cities, and the chase met on all 120. **The cause is the
  rig's own handout**: one of the about ten route handouts after the lesson is now the chase, which
  alone predicts about 1.26 dogs a day, within one standard error of the 1.18 measured. Day 3's bag
  keeps its two dog marbles, and its marble of the chase changes nothing she meets, since it is
  skipped once the chase is met without spending a handout. **The design expected the dogs as they
  were**, which its own rig rules out; the drop is accepted, open to overturn (the record).

`tests/test_observers.gd`'s recorded run log is unchanged, and so is `tests/fixtures/route_bag_moments.gd`,
whose day-3 moments are a mock of the director's input recorded off the dawn: a moment the dawn now
names `street_chase` would be a marble of the same bag, and the cases that stand on it pass.
