# cozy-raven schoolchildren — evidence · 2026-12-02

What the build of the schoolchildren row (the record cozy-raven-frosty-badger, `tools/decisions.sh
cozy-raven-frosty-badger`) was checked with. Branch `feature-cozy-raven-schoolchildren`; base
`826696fd1` (its merge base with `main`). Everything here is headless but the review sheet,
which is a render of the SVGs.

## The drawings

`schoolchildren-review-sheet.png` (896×368): the twenty SVGs under `art/events/schoolchild_*.svg`
rendered at 4×, child A on the top row and child B below. Each row runs side, front, back, front
diagonal and back diagonal, each view's two running frames side by side, with a crowd walker
(`person_side`, `person_front`) at the right for scale. Rendered from the SVGs by the svg-art
rasterizer, not from the game. It shows the drawings, not how they read in play; the review item
cozy-raven-coral-wombat asks that of a run.

## A pack coming and passing, in play

`pack-coming-frames-18-24.png` and `pack-passing-frames-26-32.png` are four frames each of one
windowed burst. Each frame is cut to the 320px-wide strip round her (x 480 to 800, the whole
1280×720 height), so the debug readout is left out. `burst.json` is the burst's own timing. The
frames are taken 1.45s to 1.93s and 2.10s to 2.60s into the 3.0s burst, about 0.08s apart.

Command, on the branch at 045f73673 with this folder's files uncommitted:

```
tools/shot.sh end.png 6 --seed 4242 --day 3 --spawn arterial --walk north \
    --force schoolchildren 2 --press snapshot_burst 1.4 --invincible
```

`--force` makes the director hand out nothing but the schoolchildren, one every 2s, so the pack is
met within seconds of the start rather than about once a day. What the frames show is one seed:
- **Coming:** she walks north up the arterial's sidewalk with the pram. A pack of five runs down the
  same sidewalk toward her, drawn in the front view, the first child traced by the halo.
- **Passing:** the pack runs through her and on south behind her, still in the front view.

They show how the drawing reads at the game's scale. They do not show what the pass costs, which
`docs/COSTS.md` holds. The first burst of the same command, pressed at 2.2s, caught only the end of a
pass and is not kept.

## The pack round a turn

`pack-turn-tracks.png` plots, tick by tick, where a real pack's children are drawn round a quarter
turn and a half turn: the fix on the left, the children laid in the frame of the heading (the first
head's layout, with the same slots) on the right. The grey line is the leader's path; the dots are
the children's drawn feet, darker earlier; a red line joins a child that moved more than three
frames' run (6px) in one tick, paired as `tests/test_event_views.gd` pairs them. The numbers in each
panel's title are what the plot measured: 2.9px and 2.8px at most on the fix, 42.7px and 44.3px on the
first head's layout.

It is drawn from `tests/probes/cozy_raven_pack_turn_tracks.gd` (`tools/test.sh
probes/cozy_raven_pack_turn_tracks.gd`), which walks the routes the test walks and prints every
child's drawn place, run once as it stands and once with `FigureLook._ground_back()` answering
straight back behind the heading. It shows where the recording drawer was told to stand each child,
not a rendered frame. **No windowed burst of a turn is kept**: a scene recipe cannot take a burst
(`--press` is refused beside `--recipe`), and six forced runs of seed 4242's day 3 (`--force
schoolchildren 2`), stood beside the day's first skip and beside a market stall on the arterial,
gave packs that ran straight on or were not sent at all. Their frames are not kept.

## Each new test, failing under a mutation

Each mutation was made in `src/`, the suites named were run with `tools/test.sh`, and the tree was
restored with `git checkout -- src` after each round. Every check below failed under its mutation and
passes on the branch.

| Mutation | Suite | Check that failed |
|---|---|---|
| `EventDeparture.leave()` asks `Tuning.OUT_OF_SIGHT` instead of `out_of_sight_beyond()` | `test_event_departure.gd` | the pack is still there past the view's corner, and gone only once its last child is past it |
| The pack's footprint not grown by its trail (`EventFootprints`) | `test_no_pop_in.gd` | nothing an arrival draws is in view on its first frame: open ground, real cities, the turned window |
| `until_day(8)` | `test_event_director.gd` | her route's bag holds the row on days 2 to 7 and no other (wrong on day 8) |
| The weave reads the frame count as well as the ground covered | `test_event_views.gd` | with no ground covered, the same pictures at the same places |
| Every child drawn in the side view | `test_event_views.gd` | each child in the view of the pack's heading |
| One child dropped from `PACK_SLOTS` | `test_event_views.gd` | five children on every heading |
| `drawn_rect_now()` not grown by the trail | `test_event_views.gd` | every child inside what the look says it puts on the screen |
| The last child 70px back | `test_event_views.gd` | never past the 56px the row trails |
| The warning announced (no `unannounced()`) | `test_events_catalogue.gd` | does not telegraph: no warning first, no badge |
| Peak 100 | `test_event_carets.gd`, `test_events_costs.gd` | the far sidewalk carries no caret; running past costs more than walking past |
| Peak 2 | `test_events_costs.gd` | walking through costs more than walking around |
| Children laid straight back behind the current heading (`FigureLook._ground_back()` ignoring the trail) | `test_event_views.gd` | round a quarter turn and a half turn no child moves more than three frames' run (42.7px and 44.3px) |
| `EventTrail.save()` carries nothing | `test_event_behaviours.gd` | the pack's trail: there is state to carry |
| The trail not composed | `test_event_behaviours.gd` | the schoolchildren are composed of their leader's trail, which ticks last; there is state to carry |
| The trail composed first | `test_event_behaviours.gd` | the schoolchildren are composed of their leader's trail, which ticks last |
| `place_back()` straight back behind the heading | `test_event_trail.gd` | 30, 60 and 90px back it stood down the second leg, at the corner and on the first leg |
| A fresh trail read ahead of the heading | `test_event_trail.gd` | before its first tick, 40px back is straight behind its heading |
| The ground covered not counted | `test_event_trail.gd` | the ground covered is the ground walked |
| A stopped trail counting ground | `test_event_trail.gd` | half a second standing covers nothing and moves nothing back along it |
| No restart on a move to other ground | `test_event_trail.gd` | moved 1000px off, 30px back is straight behind its heading |
| `EventTrail.step_leaving()` keeps nothing | `test_event_trail.gd`, `test_event_views.gd` | leaving round a turning, 30, 60 and 90px back it stood down the leg it leaves by, at the corner and on its route; the ground covered leaving counts with the route's (60 against 120); round a turning it leaves by, none is further from the leader than the 56px the row trails (176.8px) |

`tests/test_loose_dog_arrives.gd` now checks a retired dog against `out_of_sight_beyond()` (446px)
rather than `Tuning.OUT_OF_SIGHT`. Handing the retirement the old 420px does not fail it: the far
dog she runs from is past both by the time it gives up, so this check states the rule and cannot tell
the two apart.

## The caret's projection

A throwaway probe, not kept, stood a pack as the game creates one sent down her line (its telegraph
spent) and asked its source (`ExcitementSource.expected_impact_at()`) with her standing.
- **On her line, 180px ahead or more**: 38.8 points, under the 40 that earns the amber caret.
- **16px off her line**: 38.1.
- **32px off**: 35.9.
- **64px off**: 27.2.
- **96px off** (the far sidewalk's nearer lane): 11.5.
- **128px off**: 0.

The caret strength was 0 at every point.

## The four density measurements

`tests/probes/cozy_raven_schoolchildren_density.gd`, 8 cities, days 1 to 8, a whole day of
walking each. Columns: day, packs handed out, packs met, most live inside 900px at once, most on
screen at once, mean seconds one pack is on screen.

```
SC 1 0 0 0 0 0.00
SC 2 9 9 1 1 2.37
SC 3 9 9 1 1 2.37
SC 4 8 8 1 1 2.43
SC 5 9 9 1 1 2.37
SC 6 7 7 1 1 2.37
SC 7 9 9 1 1 2.37
SC 8 0 0 0 0 0.00
```

"On screen" is against her view without the camera's look-ahead. "Met" is the leader within the
row's outer radius, 120px, of her.

## Fingerprints, base against branch

Each probe was run with `tools/test.sh probes/<name>.gd` on the base checkout and on the branch, one
after the other, with `tools/machine-quiet.py --record` before each run (the machine was in use;
nothing compared is a time). Raw outputs are not kept (up to 18MB each); `fingerprints.txt` holds
the comparison.

- `row_fingerprint`: the only differences are these.
  - Every row's look answers `trails_behind()` and `trailing` where it answered `drags_a_lead()`
    and `trailing_a_lead`: the same number of lines, a different name.
  - Every row answers `out_of_sight_beyond()`: 420, and 446 for the loose dog.
  - So every `RFV` digest moves with exactly one line more, and every `RFP` line keeps its seed,
    day and row while its hash moves.
  - The schoolchildren add 1213 lines of their own and 28 `RFV` keys.
- `look_fingerprint`: equal but for the schoolchildren's lines and the loose dog's departure. The
  dog's lines are equal in every case up to the last frame main draws it (tick 78 of the moving
  cases). Main deletes it 420px from her, where the branch draws it on, outside her view, until
  446px. The rest are the totals and the list of look classes.
- `unit_draw_fingerprint` and `placement_fingerprint`: every placed row is equal on every day.
  What moves is which row some of the moments are, the director rows a day owes her with no tile
  and no place. That is 175 `UF` lines, the same number of `UW` lines, and 13 `FP` lines, all on
  days 2 to 7.
  - Over the probe's 6 cities on days 2 to 7, the schoolchildren are 88 of the 1084 moments, about
    8%. Net, the other rows gave up: the dog walker 36, the cat 18, the patrol 15, the loose dog
    10, the cyclist 9. The poster crews, the burning building and the charging dog are unchanged.
  - The design expected these equal. They are not, because the dawn names each owed moment by
    weight among the rows the director sites that day, which now include the schoolchildren.
- `director_placement_fingerprint`: equal. The probe sends fixed rows (the cyclist and the loose dog
  down her line) and draws no marble from her bag, so a new marble cannot move it. The design
  expected it to move.
- `excitement_fingerprint`: equal.
- `placement_rows`: equal on every day.
- `placement_cells`: equal on every line.
- `olive_badger_route_mix`: the days outside 2 to 7 (1, 8, 10, 12, 14) and the return patrols are equal line for line. Over 12
  seeds and the probe's days, she meets the schoolchildren 54 times against 50.3 intended by
  weight, about one a day on their days; met a day overall is 9.8 on main and 9.7 on the branch.
  The rows that gave up their share, met on main and on the branch: the cat 205 and 177, the dog
  walker 369 and 356, the cyclist 88 and 77, the loose dog 226 and 218. The charging dog went from 30
  to 34; the patrol and the convoy are unchanged.
