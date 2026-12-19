# Cars turning on a circle of ground, before and after

**Claim.** With a turn drawn as a circle on the ground, seen flat up the screen, a car still leaves the same lane and
lands in the same lane. The event cars (here the police patrol) take the turn the crowd's cars take, where they cut a
tighter corner before. Over twenty cities the crowd's traffic stops as much as it did.

**Limits.** One junction, one direction of approach (driving down the screen), both ways out of it. The turns out of a
street running across are held by `tests/test_turns.gd` and `tests/test_way_on.gd` and are not shown. The measurements
are of a simulated crowd with no player in it, not of a played day.

**Source.** Before: `d586c93e78726caffbbcc49373672cbf30deb0d9`, the main the branch started from. After:
`3c5054c7cbd77573a187ff4864c37d51b288bcef`, a commit of the branch of pull request #2416,
kept under `refs/pull/2416/head`.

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
version (`tools/test.sh probes/golden_pelican_lane_traffic.gd`). FLOOR is the noise on a main road, a quiet street and a
crossing. CITY is a generated city on an ordinary day, SHUT one with streets closed, LAID a bare lattice; `walked` is a
hash of where every car was. The SHUT lines before are from a second run of the same version.

| | Before | After |
|---|---|---|
| cars inside each other, 20 cities | 0 | 0 |
| share of car frames stopped, 20 cities | 0.2584 | 0.2573 |
| turns begun, 20 cities | 181 | 181 |
| share stopped, 6 cities with streets shut | 0.2349 | 0.2401 |
| turns begun, 6 cities with streets shut | 28 | 28 |
| noise: main road, quiet street, crossing | 8.697, 1.609, 21.82 | 8.697, 1.609, 21.82 |

A single city moves either way by up to 0.031, since a car that turns a few frames later meets another gap. A bare
lattice of the game's streets, where no car turns, gives the same hash before and after.

**Footprint.** 13 files.
