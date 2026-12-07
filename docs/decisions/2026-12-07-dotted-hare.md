# dotted-hare — The glow line's cross half is kept: the cross text has its own once-a-run count · 2026-12-07

## The player's words

- The player must *learn* that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk). The cross half of the glow line, "That's why we cross.", is the build that ties the glow to that reason.
- The words stay, the player is not showered with information, and what matters most is shown (inbox #2040 in dappled-hawk). **Read as:** one line of text at a time, which the rule keeps.

## The gap

The glow line is the sentence on the HUD's teaching line that says what a glow means. It has two texts in `src/ui/texts.gd`: `GLOW_LESSON`, "A glow means its noise is reaching her." (the plain text) and `GLOW_LESSON_CROSS`, the same sentence and "That's why we cross." (the cross text). `HudLines` said one of them once a run, counted in the run's `HintLedger` under `glow_line`, at the first *moment*: a thought about a thing to cross for, to wait out between its beats or to keep away from stands, its fade has not begun, the thing wears a rim, and her words have stood 2 s or the thought is obsolete. The text followed the moment's case, the cross text only for a thing to cross for, so a thing the day's own events placed (a second man shouting near her doorstep, on one seed a leaf blower) could take the run's one line with the plain text before the dog walker's thought came up, and that run could never hear the cross half, on any day.

## What was measured (day 1, 450 game seeds, 1 to 150 and 1000 to 1299)

Two probes, each the earlier `sunny_tapir_sight_two.gd` rebuilt on the game's own seeding (the city of the run seed; the day's closures and events on `hash("<seed>:1:<stream>")` as `RunCalendar.day_rng()` draws them), walking day 1 two ways with the real `HintWatch`, `HudLines` and the halo's own rim selection; both reproduce game seed 4400 as sunny-tapir-downy-magpie describes it, and on each other's seeds give the same line on every walk compared (300 walks one way, 98 the other), so the two samples pool. Stepping the crowd changes nothing.

| Walk | The cross text | The plain text | Nothing counted |
|---|---|---|---|
| The route's line (she walks at the dog walker) | 441 | 9 (2.0 %) | 0 |
| The crossing walk (she crosses at the crosswalk when the dog walker's thought goes up) | 6 (1.3 %) | 399 (89 %) | 45 (10 %): 42 with no moment, 3 whose line stood 0.1 s and was refunded |

- **The gap was 9 of 450 on the route's line** (seeds 44, 1023, 1120, 1173, 1242, 1264, 1266, 1279, 1280; game seed 4400 is a tenth, outside the sample). On three more seeds (16, 1176, 1273) the plain line stood 0.1 s before the dog walker's thought took the line; it was refunded and the cross text followed.
- **On all ten the dog walker's cross moment still comes** (6.3 or 6.9 s on eight, 11.0 s on 1266 and 1279) and nothing was said at it.
- **Who heard the cross half was decided by how she walks.** A player who crosses as the dog walker's thought says almost never has a cross moment (his rim is first drawn after his thought is down), so her run's one line was the plain text on 399 walks of 450, mostly at about 22 s about the lesson's man shouting, and that run could never say "That's why we cross." again.
- **The reason to cross is read at sight on every walk**: the dog walker's own words go up on every seed of both walks.

## The rule

**Each text is said once a run, and the plain text only before the cross text.**

| The moment's case | The line goes up when | Text | Counted under |
|---|---|---|---|
| cross | `glow_line_cross` has its show left | `Texts.GLOW_LESSON_CROSS`, both sentences | `glow_line_cross`, and `glow_line` if it has its show left |
| between, keep away | `glow_line` has its show left (the cross text spends it) | `Texts.GLOW_LESSON` | `glow_line` |

- A run hears one line when a cross moment comes first, and at most two when a plain one does: the plain text, then the cross text at the run's first cross moment, the same day or any later day. A cross moment after the cross text, and any plain moment after either text, says nothing. A cross text said first spends `glow_line` too, since it holds the plain sentence.
- Only at a moment. The cross text is said only while a cross thought stands (its obsolete second included) and its thing wears a rim; never once the thought is down, so never as a comment after she has crossed.
- The refund is of the ids the showing counted: a line that stood under 1.0 s (`GLOW_COUNTED_AFTER_SECONDS`) gives each of them back and no other (a first cross text gives both back, a cross text that follows the plain text gives back `glow_line_cross` alone). A lost attempt gives both back and a saved run keeps both, through `HintLedger` as it is.
- A run saved before the build holds `glow_line` spent and no `glow_line_cross`: it says no plain text again and says the cross text once at its next cross moment, also if its line was already the cross text. No migration.
- Unchanged: which cases raise the line, her words first (2.0 s, or an obsolete thought), 3.0 s, a newly put up thought that asks a move takes the line, never under the run lesson, none where the lessons are learned, one line of text at a time.

**The cost** (inbox #2040 in dappled-hawk): on day 1, one more 3 s line where a plain line came first and a cross moment follows, about 2 % of walks at the dog walker (9 of 450) and 2 of 450 crossing walks (seeds 1266 and 1279, where his thought comes late), never beside another text. On a later day this is where the rule mostly acts: the 89 % of crossing runs whose line was the plain text are owed the cross text once, at the first thing she was told to cross for whose noise reaches her while its thought stands. At most one more 3 s line in a run. How often it comes is not measured: the probe walks day 1.

## What was built

`HudLines` (the view's `src/ui/hud_lines.gd`; no new class and no new dependency) holds a second count beside the first: `GLOW_CROSS_HINT` (`glow_line_cross`), the ids the standing line counted in `_glow_ids`, `_look_for_the_glow()` deciding by the table above and `_end_the_glow()` refunding each id in `_glow_ids`. `HintLedger` and the HUD are untouched. The comment over the two texts in `src/ui/texts.gd` and `docs/EVENTS.md`'s thought-bubble row say each text is said once a run, the plain one only before the cross one.

**The tests** (`tests/test_hud_lines.gd`, over a real `HintLedger`): the seed-4400 shape (a keep-away thought's plain text cut at 1.9 s by a cross thought about another thing, whose cross text then goes up with her words empty under it, and a further cross thing and a further keep-away thing say nothing, with the teaching line and her words never both set at any frame); a cross moment first; the plain text once; a lost attempt gives both back; the refund is of what the showing counted (a first cross text cut under 1.0 s, a plain text cut under 1.0 s by a cross thought, a follow-up cross text cut under 1.0 s); a save from before the build; a saved run. A "says nothing" after a text was said is checked on the line itself, never with `_silent()`, which also requires `glow_line` unspent and so is red on correct code once either text has been said. Every existing check holds as written. With the change undone (the cross text needing `glow_line` and counting only it) eight of the new checks fail: the follow-up cross text never goes up in any of its shapes.

## What the build measures

`tests/probes/dotted_hare_glow_cross.gd`, on its 161 default seeds (run seeds 1 to 150, 4400, and 1023, 1120, 1173, 1176, 1242, 1264, 1266, 1273, 1279, 1280), bare, counted from the lines said and not refunded (`docs/evidence/dotted-hare-glow-cross-plans-2026-12-07/probe-after-build/default-seeds-bare.txt`). Every cell of the plan's expected table is as expected:

| | The route's line, 161 walks | The crossing walk, 161 walks |
|---|---|---|
| Said the cross text | 161 | 4 (27, 119, 1266, 1279) |
| Said both texts, the plain one first | 10 | 2 (1266, 1279) |
| Said the plain text | 10 (the same ten) | 141 |
| Nothing counted | 0 | 18: 15 with no moment, 3 with a refunded 0.1 s line (16, 1176, 1273) |
| A refunded plain line, then the cross text | 3 (16, 1176, 1273: 4.9 s, then 6.9 s) | 0 |
| Frames holding two texts | 0 | 0 |

The ten on the route's line, plain then cross: 44 (1.7, 6.3 s), 4400 (2.5, 6.3), 1023 (2.6, 6.3), 1120 (1.7, 6.3), 1173 (1.7, 6.3), 1242 (3.3, 6.9), 1264 (3.7, 6.9), 1266 (2.6, 11.0), 1279 (2.6 at a leaf blower, 11.0), 1280 (3.3, 6.9). On the crossing walk 1266 and 1279 say the cross text at 11.1 s, 27 at 11.1 s and 119 at 22.0 s (about the man shouting). No walk says the plain text after the cross text and none says three lines. The later days' rate is not measured.

## The picks, built and open to the player's overturn

1. **The second count.** Overturning it returns to the rule before the build, one line a run, and **closes the entry with the number alone**: 9 of 450 at the dog walker, and 89 % of crossing runs never able to hear the cross half. It is the pick because that ending leaves the half built for inbox #2041 in dappled-hawk out of most runs of a player who does what she is told.
2. **The follow-up is the whole cross text**, instead of a third, shorter string: no new draft, and days apart the first sentence is a reminder. Both texts stay drafts.
3. **Any later day**, instead of day 1 only: a later cross moment is a player walking into the noise she was told to cross away from, which is when the reason applies.
4. **No migration of a save from before the build.**

## Rejected

- **Holding the plain text back while a cross case can still come that day**: nothing knows what is still ahead (the dog walker is sent at her, not planned), and it would delay the line for the crossing runs that get no cross moment.
- **Saying the cross text after the thought is down**, to the player who crossed: the cloud, the rim and the line name one thing, and on 127 of 150 crossing walks a thought that asks a move ("The sidewalk is blocked. Let's cross the street.") holds the line in those seconds.
- **The plain text only, in every case**: it would drop the reason to cross from the glow line and so narrow what was built for inbox #2041 in dappled-hawk; it would need the player first.
- **One id per text** (the Opus planner's form): what the player hears is the same in every case; the form built keeps every existing check of `GLOW_HINT` true and `tests/test_hud.gd` untouched, and costs the standing line remembering up to two ids.

## What this does not fix

On 42 of 450 crossing walks no moment for the glow line comes on day 1, from two causes upstream of `HudLines`: no man shouting stands on the lesson's street at all (11 of the 15 such seeds in 1 to 150), or his once-a-run thought is already spent on a far first sight sorted *not that way* or on a stray man near the doorstep (4 of 15). It is filed as the entry fluffy-wombat, the glow line has no moment on a crossing walk, proposed by the planners and not asked for.
