# Cars turning on a circle of ground, before and after

**Claim.** With a turn drawn as a circle on the ground, seen flat up the screen, a car still leaves the same lane and
lands in the same lane. The event cars (here the police patrol) take the turn the crowd's cars take, where they cut a
tighter corner before. Over twenty cities the crowd's traffic stops as much as it did.

**Limits.** One junction, one direction of approach (driving down the screen), both ways out of it. The turns out of a
street running across are held by `tests/test_turns.gd` and `tests/test_way_on.gd` and are not shown. The measurements
are of a simulated crowd with no player in it, not of a played day.

**Source.** Before: `dd6fd7e2e67f80d94262a1d4ec363d4a04306c13`, the main the branch last merged. After: the head of the
branch of pull request #2416, kept under `refs/pull/2416/head`. The clips are older takes of the same two versions
of the turn code (main of `d586c93e7` and a branch commit before the review).

## The clips

Each is the same scene before (left) and after (right), frame for frame, at 30 a second.

| File | What it shows | Scene |
|---|---|---|
| `car-left.webp` | an ordinary car turning left, over the far lane | `scenes/car-left.json` |
| `car-right.webp` | an ordinary car turning right | `scenes/car-right.json` |
| `patrol-left.webp` | the police patrol turning left | `scenes/patrol-left.json` |
| `patrol-right.webp` | the police patrol turning right | `scenes/patrol-right.json` |

A scene was played with the game's movie writer, `godot --path . --resolution 1280x720 --write-movie <folder>/f.png
--fixed-fps 30 -- --recipe <scene> --recipe-mode scripted --invincible --after 6 --no-telemetry`, and the two takes were
put side by side with `side_by_side.py`, which crops the junction. The street beyond it is closed in the ordinary car's
scenes, so that it has to turn.

**The patrol's turn is staged.** In play the director gives a patrol its legs as it goes, and a scene recipe's patrol has
no director behind it. `staged-patrol.patch`, applied to both versions for the take and never committed, gives it the leg
out of the box that the version's own `WayOn.leg_out_by()` lays. The line driven is the game's; that it turns at this
box is the scene's choice.

## The traffic

`traffic-before.txt` and `traffic-after.txt` are what `tests/probes/golden_pelican_lane_traffic.gd` printed on each
version (`tools/test.sh probes/golden_pelican_lane_traffic.gd`, the same file copied into main's checkout for the
take). FLOOR is the noise on a main road, a quiet street and a crossing. CITY is a generated city on an ordinary day,
SHUT one with streets closed, LAID a bare lattice; `walked` is a hash of where every car was. `inside` counts a pair
of cars from two crossing arms that point along an axis each, and so never a car in a turn; `bodies` counts the pairs
in one junction box whose 52 by 28 px bodies, turned to where each is seen pointing, overlap on a frame, and `of them
turning` those with a car in its arc.

| | Before | After |
|---|---|---|
| cars inside each other (crossing arms), 20 cities | 0 | 0 |
| frames a pair of bodies overlapped, 20 cities | 12 (of them with a car in its arc, 12) | 18 (14); 62 (58) before the half turn kept its room |
| the same, 6 cities with streets shut | 0 | 0 |
| share of car frames stopped, 20 cities | 0.2584 | 0.2573 |
| turns begun, 20 cities | 181 | 180 |
| share stopped, 6 cities with streets shut | 0.2349 | 0.2401 |
| turns begun, 6 cities with streets shut | 28 | 28 |
| noise: main road, quiet street, crossing | 8.697, 1.609, 21.82 | 8.697, 1.609, 21.82 |

A single city moves either way by up to 0.031, since a car that turns a few frames later meets another gap. A bare
lattice of the game's streets, where no car turns, gives the same hash before and after.

**The overlaps of cars in a turn.** Over 20 cities, 12 frames on main, 62 on the head before the repair and 18 now. In
cities 4251 and 4261 the car is B, a **half turn in the street** on a street running across (it points east, then up the
screen, then west, from the lane at y = 1904 to the one at y = 1872), and the car it clips is A, the one waiting behind
the place where it lands (`overlap/`). The lane holds A `Tuning.CAR_GAP_MIN` (66 px) behind the landing, which leaves its
nose 40 px from it. A half turn's circle on a street running across is 24.9 px of ground, where it was 16, and the body
sweeps further back past the landing than that gap leaves (46.8 px by the reviewer's count, 49.3 by the strike box of
`CarTurn.about_face_reach()`; 39.7 before). Nobody had told the lane to keep more room, so A was clipped for 29 frames at
60 a second, 5.9 px deep at most, where main has 6 frames and 0.9 px. `CarTurn.room_behind_landing()` is the difference
and the lane keeps it free, for the follower's headway and for the landing a car books: now 7 frames in each city
(1.0 px by the reviewer's measure; the booking asks for room at the landing as well as behind it, so a car 57 to 66 px ahead of it also holds the turn back). A driver sees a car brush the front corner of one waiting for a tenth of a second
at most.
City 4247 has 4 frames after, of two cars that touch going straight, and it is a half turn after all: the eastbound car
ended a half turn in the street inside the box (3, 6) five frames before they touch. While it pointed up the screen it
held the box for north-south traffic only (`LaneMover.box_held()` gives a turn at a junction both axes, and a half turn
in the street names no box), so the northbound car, which had been braking for it, sped up and drove in, 2.8 px deep. With
both axes held the meeting is gone. Main has the same rule and the same half turn in that box, with no car coming, so it
is not this pull request's; it is written into the entry leafy-osprey, with the half turn that stops in mid-arc when a car
waits in the box just ahead. Nothing is changed for it here.
`overlap/` holds the lines before the repair.

## The cost of a tick

`tests/probes/m159_crowd_tick_cost.gd` on both versions, twice each, one after the other: the mean over a run's ticks
of the best of three repetitions of each tick, in ms, for days 1, 9 and 14 (`cost/summary.txt`). Before 5.05, 1.48,
2.27 and 4.61, 1.36, 2.17; after 4.75, 1.36, 2.20 and 4.63, 1.38, 2.20. Two runs of one version differ from each other
by more than the versions do, so no cost is seen.

**Footprint.** 17 files.
