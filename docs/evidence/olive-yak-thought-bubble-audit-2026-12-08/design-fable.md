# Every thought bubble, audited: the Fable plan

Design only. For inbox #2066 in velvet-kestrel (three statements, read with `gh issue view 2066 --comments`; not yet filed into a playtest, so every citation below reads "inbox #2066 in velvet-kestrel" and becomes `inbox #2066 in velvet-kestrel` once the filing names the playtest). Written against origin/main a9b5a1e9e. The measurements are in `game-runs-fable.txt` and the three stills beside this file.

## 1. The player's words, and what they overturn

- A pedestrian in a thought bubble is wrong: a pedestrian is not a thing to actively avoid, so the tutorial would teach a wrong lesson (inbox #2066 in velvet-kestrel, the note).
- The tutorial is generalized badly. For every possible bubble: what does it teach and how; one that teaches nothing or a wrong lesson does not appear, or is altered to make sense (inbox #2066 in velvet-kestrel, second statement).
- The dog walker's bubble draws the walker; the walker makes no noise, the dog does (inbox #2066 in velvet-kestrel, third statement).

Kept: a thought at first sight, to avoid or harmless (inbox #2045 in teal-gecko); few bubbles, a few times a lesson (curly-moose #819); no flood (inbox #2040 in dappled-hawk); the picture is the thing as the street draws it (speckled-elk #1811); never while she already does it (inbox #2043 in dappled-hawk); the lessons and their order (gentle-owl #1253, minty-dolphin #834).

**Overturned, a planners' rejection and not the player's words:** the record sunny-tapir-gray-llama rejected "naming the thought of each row (a table of lessons)" and built one rule that sorts every row alike (`SeenThings._case_of()`, "nothing is keyed on a row's id or picture"). That rule is the generalizing the player now calls bad. The plan below is the rejected option: each row declares its lesson, and the geometry only chooses among what a row declared.

## 2. The pedestrian: found, measured, pictured

A bubble's picture is never a crowd pedestrian: the only watchers with a subject hand an event's badge silhouette (`EventInstance.silhouette()` = `EventPictures.silhouette_of(look)`), and `HintWatcher.subject_tints()` plus the `crowd` page in `ThoughtBubble.GROUPS` are dead leftovers nothing overrides. Three event rows put a plain person in the cloud:

| Path | What the cloud holds | Words | How often (the game's own run, six seeds, the probe's walk to the park) |
|---|---|---|---|
| **The dog walker** (day 1's lesson (3), sent by the director; `walk_wide/dog_walker`, case cross) | `events/person` alone, an 18x42 figure whose SVG comment reads "A generic passer-by", with the three amber sound lines. `EventPictures.icon_for(DOG_WALKER)` returns `PERSON`; the street draws the walker, the lead and the dog (`FigureLook._draw_dog_walker()`), the cloud only the walker, the silent part. | "That's loud. Let's cross at the crosswalk." | **Day 1, 6 of 6**, at 4.5 to 5.8 s (probe: 6 of 6 at 4.4 to 5.0 s). Still: `pedestrian-dog-walker-day1-seed4400.png`: the figure in the cloud is the grey passer-by standing next to it. This is the bubble that says "avoid this pedestrian". |
| **The neighbor** going to work (the story's figure, out of her door 48 px beside her every morning of days 1 to 9, `ResistanceHappenings._send_the_neighbor_to_work()`; quiet, no body, on her sidewalk, so `fine_quiet`) | `events/neighbor_front` alone, no sign | "That one is quiet. We can walk past it." | **Day 2, 2 of 6** (seeds 4431, 5165), at 0.0 s, the first thing the day says; day 1, 0 of 6 on these seeds (he left the other way). Still: `pedestrian-neighbor-day2-seed4431.png`. It also breaks docs/NARRATIVE.md, "Nothing points at them" (the record M181). The probe never saw him: it runs no happenings. |
| **The other mother with a pram** (`chatting_mother`, from day 1, field 4.5 under the walking decay of 6) | her picture alone | on her own sidewalk "We can squeeze past this one." (`fine_room`); across the street "Loud, but across the street. We're fine." (`fine_far`) | Sighted once on the probe (day 1 seed 5165 at 6.6 s, sorted `fine_far`, not put up: the dog walker's thought stood); never put up on the twelve game walks. The first line is false: her hold reaches 48 px, "no line on her sidewalk walks past her" (the row's own comment), and passing costs a 5 s stop. The second calls 4.5 "loud". |

So the player saw the dog walker's cloud (every day 1), and may have seen the neighbor's too. Both end in step 1.

## 3. The audit

**How to read a verdict.** Lesson: what the player knows or does after the bubble. Keep / alter / never raise.

### 3.1 The seven hints that are not about a thing seen

| Hint (id), days | Picture, sign, words | Lesson, and can it be read wrong | Verdict |
|---|---|---|---|
| Turn back (`turn_back`), every day, at a press into a body or closed tile that shuts its street | the body's badge silhouette (a seal: fallen tree, crash, skip, scaffolding, burst main, moving van, burnt-out car, frontage, fence, barricade, closing roadblock's block) or the closure's three panels and sign; blue U-turn arrow where a way back is true; "The way is blocked. Let's go back." / "The way is blocked." | This street is shut, go back. No row that reaches it is a person (a hut or post never shuts its street). Only after she is stopped, which is its point (speckled-elk #1811). | Keep |
| Wrong way (`back_to_route`), tutorial days before the park, every time | park tree, U-turn arrow; "Wrong way. The way to the park is to the left." | The park is that way. True by construction (arrow from the world). | Keep |
| Use the crosswalk (`use_zebra`), on a carriageway away from stripes, a crossing within ten tiles | the pram on a band of stripes, no sign; "Not on the road. Let's use the crosswalk." | Cars end the day; cross on stripes (minty-dolphin #867). Not while on or headed for stripes (inbox #2042 in dappled-hawk). | Keep |
| Cross the street (`cross_street`), a solid body centred on her sidewalk leaving less than her width, far side open, crossing near | crosswalk stripes with the slim blue arrow; "The sidewalk is blocked. Let's cross the street." | A blocked sidewalk is answered on the other one. Picture is the answer, not the body. **Open measurement, not mine:** after she crosses for the dog walker it goes up on 372 of 450 probe walks (the entry striped-newt, which thing asks); if that thing stands on the sidewalk she just left, the bubble sends her back and is a wrong lesson. | Keep; step 4 takes striped-newt's answer |
| Way to the park (`way_to_park`), tutorial days: after 8 s on the doorstep, and when the park first comes into view | park tree, no sign; "A park will get her to sleep." | The goal is a park, and that is one. The sight show is the one moment the picture matches the screen. | Keep |
| Chalk mark (`chalk_mark`), from day 6, mark first in view | the mark in ink, "?"; "What is that mark?" | Go and look (minty-dolphin #868, inbox #1830 in jolly-llama). The player's own. | Keep |
| Walk through the hut (`walk_through_hut`), from day 7, a door's body first in view | the hut, no sign; **for an alley post the picture is `checkpoints/guard_standing`, a man alone**; "We can walk through the guard hut." | You may pass this door (curly-moose #819). At a post the cloud is a person with no sign and the words name a hut that is not there. | Hut: keep. **Post: alter** (step 4): its own line, "The guard will let us through." Fork F7. |

### 3.2 The seven cases of a thing seen (`SeenCase`), their sign and words

Sound lines beside every to-avoid case, nothing beside a harmless one.

| Case | Words | True when | Verdict |
|---|---|---|---|
| cross | "That's loud. Let's cross at the crosswalk." | its noise stops short of the far sidewalk, which is open, a crosswalk near, **and she has time to get there** | Keep for standing or slow things; **never for a thing that comes at her faster than she walks** (loose dog, schoolchildren, street chase are created just out of view and close at 210 to 240 px a second, about 2 s by their speeds, not measured; the crossing may be ten tiles, 3.5 s, away): those are keep-away |
| between | "Loud in bursts. Let's pass between them." | a pass can be timed | **Only for rows whose design is timing**: the man shouting (lesson (6), gentle-owl #1253), the loudspeaker mast (its lamp), the basement steam. Today any beating field that reaches both sidewalks gets it: the street musician, the ice cream van, the protest (it swells; "not one you can walk past two minutes later") and **the night raid, where passing within 225 px lets its men out**. Whether timing the man shouting pays is unmeasured (the record sunny-tapir-gray-llama, pick 17): step 4 measures it |
| keep away | "That's loud. Let's keep our distance." | loud, reaches her way | Keep |
| not that way | "That's loud. Let's not go that way." | her way leaves that street | **Alter.** On day 1 seeds 5152, 71717 and 5165 it is said at 1.1 to 1.5 s about lesson (2)'s market stall, which stands on her own sidewalk straight on while her route crosses at her feet and goes on **along the same street** (still: `stall-not-that-way-day1-seed5152.png`). The right thought there is cross. And about strangers off the route (leaf blower, cafe tables: 4 on day 1, 3 on day 2 across the six seeds) it asks nothing she was going to do: seed 71717 says it three times in one walk (inbox #2040 in dappled-hawk) |
| fine, far | "Loud, but across the street. We're fine." | it is loud and she is across from it | Keep for a loud row; never for one that is not (food cart, the other mother) |
| fine, with room | "We can squeeze past this one." | a thing on her sidewalk that leaves a lane and costs under the decay | Keep for the food cart (day 2's lesson (7), 5 of 6) and the poster crews; false for the other mother and the burnt scar |
| fine, quiet | "That one is quiet. We can walk past it." | a silent body that leaves room | Keep for the parked vans, the skip, the scaffold where they leave room (rare: the record dappled-ferret); false as a lesson for the neighbor and for a burning building, which the rule also sorts here (no field, no body, on her sidewalk) while its fire engine, 26 a second out to 340 px, is on its way |

### 3.3 Every row that can be a thought's picture: what it declares

Rows the rule already names in no case stay so (they pursue, drive, end the day, inspect her or are a boom): cyclist, reversing lorry, charging dog, police patrol, unmarked van, fire engine, robbers, guards, policeman, checkpoint hut, post and gate, firefight, masked pursuer. Rows with no drawing (`playground`, `curfew_announce`, the explosion) are never seen.

| Row (from day) | Street draws | Cloud today | Lesson | Declares (step 2) | Picture |
|---|---|---|---|---|---|
| dog walker (1) | walker, lead, dog | the walker | the dog barks; cross for it | avoid, crossed for, fine across | **the dog (`events/dog`)** |
| man shouting (1) | him | him: coat, raised arm, beard | loud in bursts; time him or keep away | avoid, crossed for, timed | keep: he is the noise |
| market stall, cafe tables (1) | trestles / tables with people | one trestle / one table | a loud wall: cross, or fine across | avoid, crossed for, fine across | keep |
| leaf blower (1) | groundskeeper and nozzle | the same | loud, keep away | avoid, crossed for, fine across | keep; the sheet judges whether the nozzle reads at 20 px |
| delivery van (1), repair van, construction (2), skip, scaffold, moving van, burnt-out car (seals) | the body | body, wheels over it | quiet: pass where it leaves room | harmless quiet | keep |
| food cart (2 to 7) | cart, vendor, umbrella | side view | a pinch: squeeze past | harmless with room | keep |
| street musician, ice cream van (2) | him / the van | the same | loud, keep away | avoid, crossed for, fine across; **not timed** | keep |
| loose dog (1) | dog, trailing lead | the dog | it comes at her: step aside | avoid, **keep away only** | keep |
| schoolchildren (2 to 7) | five children | **one child**, a small person | a pack comes at her | avoid, keep away only | **three children** (A, B, A, laid like the closure's three panels). Fork F4 |
| street chase (3) | robber, policeman | the robber running with the red bag | the same | avoid, keep away only | keep |
| pigeons (1) | eleven birds | one bird | they go up loud if she walks in | avoid, fine across | keep |
| poster crews (4) | man and poster | the same | harmless | harmless with room | keep |
| loudspeaker mast (5) | pole and horns | the same | loud on a timer; pass between | avoid, timed | keep |
| night raid (10), convoy (13), protest (12), the crash seal | van / truck / placards / two cars | the same | keep away; not that way | avoid, **never timed, never crossed for** | keep |
| basement steam (finale) | vent | the same | wait it out | avoid, timed (whether the watch runs in the building is checked in step 2) | keep |
| **neighbor (1 to 9)** | him | him | none: nothing points at him | **none** | n/a |
| **other mother (1)** | her and her pram | the same | she stops her; today's two lines are false | **none** (fork F2: a thought of her own) | n/a |
| **burning building (3), burnt scar** | flames on the facade / the burnt front | flame / rubble | none: "the challenge is the fire truck not the fire" (PLAYTEST-144 12), and the engine has its badge | **none** | n/a |
| cat, alley mouse, squirrels (1) | the animal | the same | their telegraph is their own crouch; "cross at the crosswalk" for a cat about to dash across the road is wrong | **none** | n/a |
| roadblocks, the wide seals, craters | barrier | n/a (the rule sorts them into none) | turn back answers them at the press | none | n/a |

Layers of a picture as `HintPictures._silhouette()` lays them, back to front: the badge's body (`icon_for()`), then a vehicle's wheels over the same rectangle. Only the dog walker's picture leaves out the part that is the lesson; the schoolchildren's shows one of five.

## 4. The rule, and where it lives

In the **cues** skill, in "The thought bubble is a cloud, a picture and at most one sign" (cues owns the vocabulary; its hook does not cover `src/player/hints/**` today, so step 1b adds that row to `.claude/hooks/project-rules.sh` and CLAUDE.md's table), with a one-line pointer in **events** under what a new row owes:

> **Every thought bubble is a named lesson, judged one at a time** (inbox #2066 in velvet-kestrel). A hint, a case of a thing seen, and each row that can be its picture has a line in docs/EVENTS.md, "What each thought teaches": what the player knows or does after it, and how the picture, the sign and the words each say it. A row declares its own (`ThoughtSpec`), and a row that declares none raises none. A bubble is not raised, or is altered, when it has no lesson; when its lesson is false for that thing; when its picture shows a part that is not the lesson, or a thing the street also draws as harmless (the walker of a dog walker, a passer-by); when she cannot act on it in the time it gives; or when the game then does the opposite. No thought comes from a rule that sorts every row alike: such a rule only chooses among the lessons a row declared.

## 5. The build, in order

**Step 1, ships alone: no plain person in a cloud.** Three rows and the plumbing step 2 grows.
- `src/events/data/parts/thought_spec.gd` (new, a value): `ThoughtSpec.by_its_case()` (this step's default) and `ThoughtSpec.none(why)`. `EventDraft.thought()`, `EventDef.thought()`, `EventInstance.has_a_thought()`.
- `EventPictures.thought_picture_of(look)`: `[DOG]` for the dog walker, `silhouette_of(look)` otherwise; `EventInstance.thought_picture()`. The badge keeps `silhouette_of()` (its one-silhouette-a-look test stands), and turn back and the hut keep `silhouette()`.
- `SeenThings._is_a_thing()` also asks `has_a_thought()`; `SeenThing` takes `thought_picture()`.
- `event_catalogue.gd`: the neighbor and the other mother declare none, each with its reason.
- Tests, each with the mutation that fails it: `test_event_views.gd`: the dog walker's thought picture is the dog and no row's holds `events/person` (mutation: return `silhouette_of()`); `test_seen_things.gd`: a neighbor and another mother on her sidewalk ahead, in view, after her first step, are offered in no case (mutation: drop the declaration; the harmless watcher is offered them), and a dog walker's `SeenThing` carries the dog (mutation: `event.silhouette()`); `test_hint_pictures.gd`: the dog's region is laid with the sound lines' seat beside it.
- Before and after: the twelve walks of `game-runs-fable.txt` (same commands): after, no `walk_past/fine_quiet` at 0.0 s on day 2 seeds 4431 and 5165, the dog walker's line unchanged; then the same on the 24 seeds of the city suites, days 1 and 2. Captures: the dog walker's cloud, day 1 seed 4400 (`tools/shot.sh out.png 8 --seed 4400 --day 1 --walk 1.7e0.2s4.9e1.3n --player-view --press snapshot_burst 3.6`), before and after, and day 2 seed 4431 at 1.2 s with no cloud.
- Docs: the bubble's row and the dog walker's row of docs/EVENTS.md. A record; a review item: does a dog and three sound lines read as "the dog barks, cross"?

**Step 1b, beside it (no shared file):** the rule in cues, the pointer in events, the hook row and CLAUDE.md's table (`tools/test_rules_hooks.sh`, `tools/lint.sh`). A skill change, flagged to the player.

**Step 2: every row declares, and the rule obeys.** `ThoughtSpec.to_avoid()` with `.crossed_for()`, `.timed()`, `.fine_across()`; `ThoughtSpec.harmless_with_room()`; `ThoughtSpec.harmless_quiet()`; `by_its_case()` is deleted. `SeenThings._case_of()` asks the event before each case: cross and between fall back to keep away where not declared, a harmless case or *not that way* not declared is no case. `_is_a_thing()`'s five predicates go; their rows declare none. The schoolchildren's pack picture. Dead code out: `subject_tints()`, the tints of `HintPictures.of()`, the `crowd` page. Files: `thought_spec.gd`, `event_catalogue.gd`, `event_def.gd`, `event_instance.gd`, `event_pictures.gd`, `seen_things.gd`, `hint_pictures.gd`, `hint_watcher.gd`, `hint_watch.gd`, `thought_bubble.gd`. Tests: `test_events_catalogue.gd`: every row that draws in the street declares a thought or none with a reason, and every row that pursues, drives, ends the day, inspects or is a boom declares none (mutation: a row with no declaration); `test_seen_things.gd`, one test a fallback: a night raid in reach is keep away, never between (mutation: `.timed()` on it), a loose dog is keep away, never cross, a burning building is no case, a food cart across the street is no case. docs/EVENTS.md gains "What each thought teaches" (section 3 as a table). **What the player judges: one sheet** in the pull request's description, every cloud the game can raise at its real size (picture, sign), its words under it and its lesson in a line, built by a probe that lays each through the real `ThoughtBubble` (as speckled-egret's look sheet did).

**Step 3: on a tutorial walk the lessons own the thoughts.** (a) A thing that stands across her way's street is never *not that way*: while she is still on its side it is *cross*, once across *fine, far* (`HerPlace` at the sort; lesson (2)'s stall on the three seeds). (b) Before she has stood in the park, a thing the route's layout did not place or name raises no thought that asks no move (*not that way*, the three harmless); one that reaches her way keeps its to-avoid thought. (c) A lesson's own thing is counted under its own id (as the record fluffy-wombat did for *not that way*), so a stranger never spends it: on seed 4400 a man shouting across the first street took the row at 1.5 s for one second, and lesson (6)'s got none. Files: `seen_things.gd`, `seen_thing.gd`, `seen_thing_watcher.gd`, `tutorial_route.gd` (which things are the layout's). The number, before and after, on the 24 seeds in the game's own run (a probe that runs the happenings and the day's own events, or the listed `shot.sh` walks scripted): each lesson that stands gets its designed thought. Before, on six: the stall *fine, far* 2, *not that way* 3, none 1; the man shouting *between* 3, *keep away* 1, none 2; the food cart 5 of 6; the crash 5 of 6; strangers' no-move thoughts 7. Target: every standing lesson told, strangers' no-move thoughts 0.

**Step 4, beside step 3 (no shared file):** the post's own line (`walk_through_hut_watcher.gd`, `hint_words.gd`, `texts.gd`, `test_hint_words.gd`); a probe of the man shouting passed timed against untimed (does "pass between them" pay?); cross the street after a crossing, by striped-newt's count.

Records: one decision record a step, each naming the sunny-tapir-gray-llama rejection it reverses; the evidence folder holds this folder's runs and stills.

## 6. Forks that do not block, with my pick

- **F1, the dog's picture:** the dog alone, existing art (`events/dog`), against a newly drawn dog on a taut lead. Pick: the dog alone; it ships today and is the player's own words. The loose dog shows the same dog with another line; the sheet shows both.
- **F2, the other mother:** no thought, against one of her own ("She'll want to chat. Let's cross."). Pick: none now; hers is a new lesson, put to the player with the sheet.
- **F3, the screen-edge badge** draws the dog walker as the walker alone too. Not a thought bubble: its own entry, not built here.
- **F4, schoolchildren:** three children against one. Pick: three.
- **F5, the things that come at her:** keep away, against no thought. Pick: keep away.
- **F6, strangers on a tutorial walk:** silent where they ask no move. Pick: silent; it narrows what was built for inbox #2045 in teal-gecko by the later instruction, and is stated as that reading.
- **F7, the alley post:** its own line, against no bubble. Pick: its own line.
- **F8, a sign for "harmless"** (the plan's fork 14.3, built as none): the player read a person in a cloud as a thing to avoid. Pick: still none, and the sheet asks; a tick is its own build if they read harmless clouds as warnings.

**To the board, not built on a pick:** if step 4's probe shows a timed pass of the man shouting costs no less than an untimed one, "Loud in bursts. Let's pass between them." teaches a false lesson, and changing it touches lesson (6), the player's (gentle-owl #1253). Nothing else here overturns the player's words.

**Lessons with no bubble, found on the way, not built:** lessons (4) and (8), the vans, never raise cross the street (she stands on the corner square, which counts as crossing); a parked fire engine has no thought; nor has day 2's spoiled park.
