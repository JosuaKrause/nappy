# golden-bunny — A chase never stands running against something shut · 2026-12-22

"I saw a dog stuck behind a barrier trying to run to me" (inbox #2666 in fluffy-panda). It also builds misty-koala's
open-way half for the charging dog, after "when placing something ahead of the player it should take possible paths into
account" (inbox #2481 in cozy-puffin), and its place kept from the badge on for that dog, after "the placement shouldn't
jump around because she chose a different direction" (inbox #2483 in cozy-puffin).

**The player on the way round, asked whether it is fair:** "fair enough for this case but this is a spawning issue not a
dog pathing issue" (inbox #2709 in spry-marten). So the fault to mend is where the dog starts, and the way round stays for the rare
barrier she puts between them herself.

## Which dog it was

**The one sent at her from off screen.** Its place was asked only for being open and out of sight, so four in ten stood
behind something shut. The dog that waits on the map notices her only along a clear line and was never held in 247 chases.
The loose dog runs a route cut where it is shut, so it turns away there and does not run against it.

## What was built

- **The place** (`PendingWarning.kept_down_her_heading()`): the first place it may stand on counts only where its way straight
  to her is open (`SpawnSiting.comes_to_her()`, the cyclist's question of the same navigator). With none it is owed and
  asked again as she walks on.
- **The line is kept from the badge on** (`PendingWarning.kept_down_her_heading()`). When the half second ends only how far
  along that sidewalk the dog starts is found, out of sight from where she then stands. So that there is always such a
  place, the badge goes up only where the line runs on open past the dog's place for as far as her view can come
  meanwhile (her running for the half second and her camera's swing, and a tile).
- **The chase** (`EventPursuit`), for everyone who chases: no ground made for half a second and it looks for a way round
  (`ChaseWay`, swept a slice a frame). It takes one that is short (at most twice the straight way and at most six tiles
  longer) and that she sees the whole of from where she stands. With no such way, after about a second it stops, faces her
  for 1.2 s and turns away; it emits nothing and carries no caret from then on. She has not outrun it, so the count is
  `-outlasted`.
- **Two keep their own rule** and come however far it is: the roadblock's posted guard, who follows her round the corner
  (inbox #1534 in velvet-alpaca), and day 13's task guard once set on her, who may start a city away (curly-gecko).
- **A held lunge** (within its stand-off, a wall between them) waits on while such a way is open, and ends where none is.

## Measured

Main (af67463d0) and this change, `tests/probes/misty_koala_chases_held.gd`. Held is a chaser that keeps less than a quarter
of its step.

| Dog sent at 400 places on sidewalks, 20 cities, 10 s each | main | now |
|---|---|---|
| has a place | 397 | 195 |
| of those, its way to her shut | 175 | 0 |
| held longer than 1.2 s | 118 | 0 |

| Whole days, nothing forced, 40 city-days | main | now |
|---|---|---|
| chases by a dog | 24 | 22 |
| held longer than 1.2 s before it had caught the walker | 0 | 0 |
| held longer than 1.2 s after it had | 9 | 0 |
| longest held after it had | 27.3 s | 0.7 s |
| a way round taken, before and after | - | 0 and 18 |
| given up, before and after | - | 0 and 0 |

**A day played from home does show the player's dog on main.** With nothing forced on day 3, a walker who sets off from
home and turns corners is sent the lesson's dog from behind something shut in 4 of 30 cities; it is held 13 to 30 s and
catches her in none of the four (measured by the pull request's review, with a walker of its own). The second table's
walker keeps one line of the main road and walks on past a catch, where a played day is over, and every long hold it saw
on main came after one. The ways taken are 4 to 6 tiles where the straight way is 2 to 4, all in her view.

**A single ask is refused far more often, and no fewer dogs come**: it is asked again each second as she walks on. With
the dog sent down her heading every 8 s on fifteen walks of 110 s (days 6, 9 and 12, the probe's `badges` mode), 197
dogs come.

**No badge comes down with no dog.** With only the way to her asked at the place, and the place found again from scratch
when the badge ended, 4 of 202 badges on those walks and 4 of 67 on day 3's walks from home (the `corners` mode, 30
cities) went down with nothing, the lesson's dog among them. With the line kept and asked past the place it is 0 of 197
and 0 of 66. The lesson's dog comes in all 30 cities both ways; in two it comes up to 2 s later and in two 0.5 s
earlier. The tick on whole days: median 1.3 to 1.6 ms on main and
1.6 to 1.7 ms now, p95 2.5 to 3.0 and 3.2 to 3.8, run one after the other on a machine whose load moved, so a small cost
cannot be ruled out. No cap on asks in one tick was needed: a sent dog asks one way, and a sweep is 500 tiles a frame.

## Decided without the player

- **A way round only where it is short and in her view.** Why: a dog that leaves the picture and comes back from another side
  comes with no warning, which the fairness contract does not allow. The cost: a walker can lose a dog at a long wall, against
  the letter of "No pursuer gives up on a walker"; that rule was made so that walking away is not the answer, and a sent dog's
  way is open when it is sent.
- **Once on its way it keeps going while the way is still short, though she has walked its tiles out of her view.** Letting go
  at the first tile out of view was tried: a dog four tiles behind her stopped for one tile below the picture's edge, where a
  dog with nothing in its way comes on.
- **The line is asked past the place only as far as her view can come down it**: her running that way for the half second,
  the camera's lead swinging from where it is, and a tile. The dog is created on the one line its badge chose, a lane of
  her sidewalk, rather than on any lane of it, since it comes straight at her from there.
- **The stare** is the dog's alert pose, the one a waiting dog has before it charges; no sound and no bark drawn. What says it
  is over is the double red caret and the rim gone, and that it stands still. The pose alone says "about to charge"; of the
  clips of the dogs in the running game, this one among them, the player said "love it" (inbox #2800 in brisk-alpaca),
  and nothing of theirs names the stance.

## Rejected

- **Asking the line open for the widest her view could come in any direction** (176px and a tile): 155 places of 400.
- **Asking at every spot she could reach under the badge**, as the cyclist's badge does: for a held line it is the same
  question at far greater cost.
- **Creating the dog at the badge's own place where the line has none**: she may have walked it into sight.
- **A way round however long**, the first build: the dog came back from another side unannounced.
- **Giving up at every barrier**: a walker would lose a dog at each corner.
- **`Navigator.path()` for the way**: one search of up to 4096 tiles in a single tick, where `ChaseWay` spreads it.

## Left

Half (b) of misty-koala (the place kept from the badge on) and its list of rows still to read, the fire engine among them.
