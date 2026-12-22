# grassy-kestrel — The tutorial's thoughts come only for what she sees ahead on her own side · 2026-12-22

**The player's words.** After playing day 1 on `main` (inbox #2578 in plush-magpie): "the obstacle should come on her side so she actually has to take an action", "the thought should only come if she has to take an action", "the warning should appear when the player can actually see the dog walker *and* it is in the direction the player wants to take". After that (inbox #2587 in tiny-pelican): "we don't need thoughts that tell you something is harmless. that's the opposite what we want to teach" and "I got the dog thought again without having the walker visible". And, told that the dog walker's thought leaves little time (inbox #2593 in tiny-pelican): "a late warning is better than a confusing or incorrect warning". On the four clips of day 1 (commit d40552278), asked whether the thoughts look right now: "yes it's better" (inbox #2601).

## What was wrong, on `main`

Day 1 on the 24 city seeds, three walks each (the route's line, her door's side kept, the opposite sidewalk; `tests/probes/walk_thoughts_by_seed.gd`):

- The market stall was placed across the street from the line on every seed. Whoever kept her door's side had it across the street on 13 of 24, and its thought asked nothing of her.
- The dog walker's thought came on 24 of 24 while she was on the stall's street and he round the corner, partly in the picture, and never after she had turned.
- "The sidewalk is blocked" came 11 px from the van, past the crosswalk, on 24 of 24; "I'm not going that way" went up about a stall straight ahead of her on 9 of 24.
- A thing was named once any part of it had been in the picture for half a second, and stayed named once it had been seen, so a sliver at the edge, or a man seen before and gone, could bring the thought. That is taken to be how the player got the dog's thought with no walker in the picture; their own walk was not reproduced.

## What is built

- **Each lesson's obstacle stands on the sidewalk she comes by, and the route's line crosses there** (`TutorialLessons.TAKES_THE_SIDEWALK_SHE_COMES_BY`): the stall on her door's side, the dog walker down the side the stall sends her to, the van on the side he sends her to, the man who shouts on the side the van sends her to. The lessons and their order are unchanged (gentle-owl #1253).
- **A thought names only a thing on her own sidewalk ahead, on the street she walks** (`SeenThings.her_way()`), as far as the tutorial route runs on a day that has one. On every day, which is the assistant's pick.
- **A thing is on her side by what of it is there, not by its middle alone.** Its middle on her sidewalk counts, and so does a solid body that reaches over it from the road: day 2's crash lies across its whole street, its middle on the road, and by its middle alone it was never named. A thing on open ground right beside her sidewalk, with no road and no wall between, counts too: the street musician stands only on squares and in parks, and was never named without it. That last one is a pick.
- **She sees it on the tick the thought goes up** (`EventManager.sees_plainly()`): drawn, not leaving, the whole of its drawn box in the picture, ahead in her facing. The body that shuts her sidewalk needs half its box in the picture.
- **A thought never stands for what she cannot see**: once nothing of its thing is in the picture it is obsolete and fades within its second; one that became obsolete under the exclamation mark does not come back, nor one whose thing is by then across the street from her. This holds for the thoughts about a thing or a door alone; the turn-back thought and the others about where she is come back as before.
- **A thing she is already walking away from brings no thought** (`SeenThings.is_left_behind()`): a player who steps off the curb at a slant still has the stall ahead of her, and "I'd better keep away" told her to do what she was doing. Where her heading, followed to abreast of the thing, takes her off its sidewalk, the thing is left out; slanting into the houses, which hold her, does not. All thoughts about a thing ask it, the blocked sidewalk's and the hut's too. That a lean of about 9 degrees is the least that counts is a pick.
- **A look is made afresh when she turns to another street line**, more than 60 degrees off the one she last looked along, since what was found was sorted against the way she faced. A diagonal is no turn: what was found stays.
- **The thoughts at the guards' doors keep to the same rule** (`SeenThings.is_a_door_on_her_way()`): the whole door in the picture, ahead, a hut on her sidewalk, an alley's guard with her in the alley's line. Before, only the hut's foot point had to be in the picture.
- **The military convoy has no thought.** It keeps to the road and is on her within about a second of being seen, so there is nothing left to do about it; it has a warning of its own.
- **No thought calls a thing harmless**: *fine, far*, *fine, with room* and *fine, quiet* are gone, and so is *not that way*. What stands there now: the food cart, the vans, the skip, the scaffolding and the works bring no thought unless they leave her no room, which "The sidewalk is blocked" answers. "I can walk through the guard hut." and "The guard will let me through." stay: they are read as saying what to do at a door and not that a thing is harmless. The first the player asked for (inbox #819 in curly-moose); the second is an open pick, asked in the review item grassy-kestrel.
- **The van's thought stays about the street it went up on.** Crossing from the corner square turned her along the side street, which the watcher then read as hers, so the cloud stood on as if she were not obeying.
- **The dog walker is created half a picture's height up his street from its near end once she is 3.5 s of walking short of where she first faces it**, and stands to look at the pram from when the whole of him is in the picture, for 3.5 s.
- **"The sidewalk is blocked" is asked on the junction's corner square too**, along the sidewalk past the box, so it comes while the crosswalk is beside her.
- **The man who shouts paces across a junction's box, and there he counts as on her way.** Before, he stood on no sidewalk tile there and was named only 25 to 32 px off.

## What was measured

Golden-pelican's streets, 24 seeds a walk. *Keeps on* holds her sidewalk and obeys nothing; *obeys* crosses the given time after each thought that says so.

| | before | now |
|---|---|---|
| the stall's thought, keeps on | across the street on 13, "not that way" on 2, on her side on 9 | on her side on 24, 328 to 332 px ahead |
| the dog walker's thought, keeps on | 24 from the stall's street, partly in the picture | 24 on his street, on her sidewalk, whole in the picture |
| seconds until his noise if she walks on | 1.9 to 2.4 | 0.4 to 1.0 (0.2 to 0.7 at 1.35 times her speed) |
| the van's thought, obeys | 2 of 24 | 24 of 24, from the junction's corner square with the crosswalk beside her: the van about 210 px ahead on the 11 streets that run down the screen, 82 px on the 13 that run up, where the near corner cannot see it yet |
| the man who shouts, obeys | 22 of 24, from 25 px | 22 of 24, from 148 px |

**The dog walker's thought is late, and that is accepted** (inbox #2593 in tiny-pelican). His street always runs up or down the screen, so the picture ends about 150 px (up) or 180 px (down) ahead, and his noise begins at about 100. What an obeying player's meter takes, of 100:

| she crosses after | the dog walker | the man who shouts (22 seeds) |
|---|---|---|
| 0.5 s | in his noise on 13 of 24 (his street runs up the screen), 2.3 to 2.9 points; clean on 11 | calmer than she began on 22 |
| 0.8 s | on 24, 6.2 to 14.7 points | up to 12.4 points on 5, calmer on 17 |
| 1.2 s | on 24, 16.4 to 18.9 points | up to 18.7 points on 19, calmer on 3 |

**A thought whose thing is not in the picture**: none. `tests/probes/grassy_kestrel_thoughts_on_every_day.gd` starts every day of a run as the game does and walks each for three minutes turning round, turning off, crossing at a slant, standing, running and walking back at random, with the exclamation mark up now and then; at every thought it measures for itself how much of the thing is in the picture and where it stands. Run seeds 1 to 8, all 14 days: 1260 thoughts, the guards' doors among them, every one with the whole of its thing in the picture (half of it or more for a body that shuts the sidewalk) and ahead of her, and all but one on her side. The one is the man who shouts on seed 5, day 10: she runs over the street at the end of a T-junction, at the sidewalk he stands on, and he is 56 px to her side. In a junction he counts up to half a lane past the line of her curb, since he paces across it and back. On the road a thing counts as on her side up to 60 px beside her as she goes straight along, and never on the side her heading leads away from. A thought stood with its thing out of the picture for 1.1 s at the longest, its second of fading after she turned away.

**Nobody is told to leave what she is leaving.** `tests/probes/grassy_kestrel_walks_at_an_angle.gd` starts her out of sight of the loud things of day 1 on a street and walks her at them seven ways. Run seed 61, before the rule and now:

| she walks | walks | told before | told now |
|---|---|---|---|
| straight on | 56 | 56 | 56 |
| slanting into the houses at 31 degrees | 56 | 56 | 56 |
| slanting into the houses at 45 degrees | 56 | 41 | 41 |
| over the street, straight | 54 | 0 | 0 |
| over the street at 45 degrees | 53 | 12 | 0 |
| over the street at 20 degrees | 51 | 51 | 0 |
| from the road back at 45 degrees | 51 | 51 | 51 |

On run seeds 1 and 62 nobody who left was told either.

**A thing that has a thought gets it.** `tests/probes/grassy_kestrel_walks_at_every_kind.gd` walks her straight at every kind of thing that has one, on all 14 days of run seeds 1 to 8, up to 40 walks a kind and seed:

| kind | walks | its thought |
|---|---|---|
| hut | 320 | 320 |
| cafe tables | 320 | 311 |
| man who shouts | 320 | 308 |
| market stall | 320 | 307 |
| dog walker | 320 | 304 |
| loudspeaker | 320 | 295 |
| loose dog | 320 | 292 |
| schoolchildren | 320 | 286 |
| ice cream van | 320 | 246 |
| leaf blower | 320 | 236 |
| day 2's crash | 320 | 235 (it was 0) |
| pigeons | 320 | 218 |
| street musician | 320 | 156 (it was 0) |
| protest | 240 | 119 |
| street chase | 60 | 47 |
| alley's guard | 32 | 20 |
| night raid | 16 | 15 |

Where it does not come, another thought is nearly always standing (a nearer noise on the same street, the blocked sidewalk, the crosswalk), or the thing was never whole in the picture or too quiet where she walked. Two kinds have a reason of their own. A protest in the middle of a junction, 86 of its walks, stands on the road and not on her side. A musician about 150 px into his square is too quiet on her sidewalk to need one.

**What the every-day probe found, mended here:** a thought that had waited under the exclamation mark came back though she had turned her back on its thing meanwhile (now `HintWatcher.comes_back()`), and "The sidewalk is blocked" could go up for a body standing beside her and not ahead. A walk that began while a thought waited under the mark was a script error on the tick the mark went.

## Replaced

- **sunny-tapir**, "The day-1 dog walker comes into view from the junction, where the crosswalk is": he is seen once she has turned.
- **feathery-sparrow**: the send seven tiles short of the stall's street's end, the rule that counts a thing on the route's next leg as ahead before she has turned, the *not that way* rest (its parts (f) and (g)), and its gate that a reader who follows the line for 1.5 s enters his noise on at most 5 of 450 seeds, which cannot hold: on 24 of 24 a player who walks on is in it.
- **olive-yak-tawny-walrus** and **fluffy-wombat**, which shaped and counted *not that way*; **dappled-ferret**, which closed the wish for a quiet thing on day 2 with the harmless lessons that go.
- The half of inbox #2045 in teal-gecko that asks the tutorial to teach which obstacles are harmless, by the player's own later words.
- **grassy-beaver-golden-puffin**'s stall across the street as "noise passed wide": she passes it wide by crossing.

## Tried and rejected

- **Creating him right at the edge of the picture she has at the corner**: he stands there sooner, her thought comes 0.6 s sooner and nearer his noise, and an obeying player takes up to 6.3 points in place of 2.9; with the send 2.5 s before in place of 3.5 it is 5.0.
- **Placing him by the picture with the camera's look-ahead**: whole in view half a second later at the same distance.
- **A longer look at him.** It is not to be had from where he stands or when he is sent. It would take the crosswalk nearer the corner she turns at, which is not built.
- **A thought at a third or a half of him in view**: sooner, and the fault the player met.
- **A thing left out by how far her heading leans alone** (0.6 across the street, the reviewer's trial): it leaves the walk at 20 degrees, which was told on all 51.

## Left open

- **The man who shouts stands on 132 of 144 day-1 cities, where he stood on 138 before** (`tests/probes/grassy_beaver_lessons.gd`: the 24 seeds and run seeds 1 to 120); the stall and the van stand on all 144 either way. On all 12 one rule alone refuses him, `UnusedCalmRule`: no noise onto a park she has not used. In the 24 walks he brings no thought on 2, seeds 4493 and 72081.
- Crossing the moment the dog's thought comes lands her just past the stripes on 11 of 24 seeds at half a second and 23 at 0.8, so "I'll use the crosswalk" follows "I'll cross the street".
- Her cloud stands over her head and can cover a thing straight above her, the dog walker as she nears him. It has no rule that keeps it clear of what it names.
- A player who ignores the dog walker has the van across the street and gets no lesson from it.
- A roof reaches 16 px over the sidewalk behind its building and hides the feet of a thing at that edge, which `sees_plainly()` does not ask: every row stays recognizable there (the record fluffy-otter).
- The basement steam declares a thought and stands only in the escape's building, where no thought goes up.
- Whether the thoughts read right in play is asked in the review items sunny-tapir, feathery-sparrow, olive-yak and grassy-beaver-calm-newt, and the two picks above in grassy-kestrel.

**Pictures:** `docs/evidence/grassy-kestrel-the-thoughts-of-day-1-2026-12-22/`.
