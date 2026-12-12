# gentle-badger — The ground where she meets the dog walker holds nothing loud, drawn after the lessons · 2026-12-11

Entry: "The leaf blower beside the first junction lands unannounced under the dog walker's thought" (`docs/todo/2026-12-11-gentle-badger/`, filed from curly-llama's design). Evidence: `docs/evidence/gentle-badger-quiet-ground-2026-12-11/` (its README says how each number was made). The words it serves: inbox #2045 in teal-gecko (a thought that comes once the noise is on her is too late), inbox #2066 in velvet-kestrel (a bubble teaches one true lesson), inbox #2040 in dappled-hawk (no flood of bubbles). The words it narrows: gentle-owl #1253 (placement off the route happens normally).

## What was built

`QuietGroundRule`, a `StreetRule` of the model layer. Once a tutorial dawn has stood its lessons, `DawnTutorial` tells the day's rules (`StreetInvalidation.keep_quiet()`, said once, only ever adding a refusal) the route's quiet ground (`TutorialRoute.quiet_ground()`): lesson (3)'s street, sidewalks and carriageway, and the junction box at each end. A candidate that counts against her line (`EventPlan.counts_against_the_line()`) and is over the walking decay at the top of its pulse anywhere on that ground (`EventPlan.is_loud_on()`, over `EventDef.loud_within()`, which `line_reach()` now states its reach over) is refused on that tile, and its location offers it the next. The lessons are judged before the telling (one may be loud there and must stand); seals, the pigeons (scenery) and what phases before the tutorial stand are not judged. Day 2's table has no lesson (3), so the route answers no quiet ground and day 2 is main's walk for walk. No thought, sorter, row or number changes.

## Picks open to the player's overturn

- **The ground is the narrow one: his street and his two boxes.** Proposed, not asked for. The player's words (gentle-owl #1253) say placement off the route happens normally and do not settle how far a loud thing beside the route may be kept off it; both candidate grounds narrow them, and this narrows them least while mending the entry. The whole route past the first block is one method's body away (`TutorialRoute.quiet_ground()` returning `units_past_the_first_block()`); the design measured it: gate 0 on all three walkers and no leaf blower landing with no thought on either day, at the price of every leaf blower thought on days 1 and 2 and 156 leaf blowers and 59 men shouting over 450 day-1 dawns. It is **the player's question on the board (gentle-badger-whole-route)** and is not built.
- **Loud is over the walking decay at the top of the pulse**, the reading `line_reach()` already uses.
- **The pigeons stay exempt**: scenery; they land with no thought on 4 of 450 line walks.
- **The record's name** is the one `tools/new-name.sh decision --entry gentle-badger` draws, `gentle-badger`, not `gentle-badger-<adjective>-<animal>`, which the tool draws only when the entry's own record exists.

## Measured (day 1, 450 seeds, 1 to 150 and 1000 to 1299)

- **The gate.** Leaf blower noise over the decay from his thought going up to 3 s after, with no leaf blower thought before: his-side walker **0** (main 47), crossing walker 0 (78), line walker 0 (1). The branch's 1350 walks agree with the design's scratch runs of this ground on every line.
- **Late sends.** Six walks have the dog walker sent 3.0 s late (1108, 1142, 1179, 1197, 1210, 1252); main has ten.
- **Teaching.** 403 of 450 line walks say main's thoughts at main's seconds (368 for his-side walker, 403 for the crossing walker). 25 line walks say a leaf blower thought (main 61). The dog walker's *cross* is said on 450 of 450 line walks.
- **Still lands with no thought** (line walker): leaf blowers on 33 walks (11 over 10 points, 28 of the landings past his far box), men shouting 157, cafe tables 17, a market stall 6, pigeons 4. This entry claims nothing about them.
- **Day 2**, line walker: all 450 walks have main's lines.
- **Her walk home.** No probe walker walks home; the dawn read (`tests/probes/gentle_badger_quiet_ground.gd`) finds no plan that counts against her line and is loud on the street or either box on 450 seeds, and 139 beside the ground on 25 seeds with a 200 px margin, so it is not blind. It is a proxy: it plans with the test dawn builder, not the walk probe's.
- **Twelve windowed runs** (six seeds, days 1 and 2): the dog walker's lines are main's on 11 of 12 (329 px against 326 px on one); no leaf blower thought at his junction in any run; thought lists differ by tenths of a second between runs of the same code, day 2 included.
- **Density.** Plans the dawn places a day: 363.92 on main, 363.60 here. Over 450 dawns: leaf blowers 3304 to 3162 (**142 fewer, 4.3 percent**), men shouting 2720 to 2699, cafe tables +9, market stalls +7, chatting mothers +1; the rows drawn during the walk are the same. No number of any row or of `Tuning` moves; `docs/COSTS.md` is not regenerated.

## Rejected

- **A second thought at his junction announcing the noise**: flashes 1.1 s on 10 of 15 flagged walks and cannot reach leaf blowers beside or behind a seal; adds a bubble (inbox #2040 in dappled-hawk).
- **Refusing *cross* where the landing is loud**: costs the lesson on every day for a fault of day 1's placement.
- **Only the box she comes onto his street by going to the park**: leaves the box where the second dog walker is sent on her walk home.
- **Sealing each mouth on its first tile; drawing the mouth's locations empty; a far-sidewalk end in the line rule**: do not reach what is heard over a seal, take quiet rows too, or guarantee a way and not the way the thought points.

## The review item

`docs/review/2026-12-06-sunny-tapir.md` asked the player to meet the leaf blower where the route turns off its street. It now says what she meets there: nothing loud within about five tiles of his street or either box, and a leaf blower on a later street where one stands.

## Not measured

Candidate 2 of feathery-sparrow (his dog stops) was not run with the rule; the design expects 0 there too. The leaf blower beside the box on main (seed 121) was not photographed: the walk script the probe printed did not move her in the window.
