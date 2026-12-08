# olive-yak-striped-pelican — No plain person in a thought bubble: the dog walker's cloud holds the dog · 2026-12-08

## The player's words

- A pedestrian in a thought bubble teaches a wrong lesson, since a pedestrian is not something to actively avoid (inbox #2066 in velvet-kestrel, first statement).
- The tutorial is generalized badly: each possible bubble is to be thought through for what it teaches and how, and one that teaches nothing or something wrong does not appear or is altered (second statement; the audit it opens is the entry olive-yak, and this is its step 1).
- The dog walker's bubble draws the walker, who makes no noise, where the dog does (third statement).

## What was built

- **`ThoughtSpec`** (`src/events/data/parts/thought_spec.gd`), a value a row declares, as `WarningSpec` is: `by_its_case()` (every row's default: a thing seen is sorted into its case as before), `none()` (a row offered in no case) and `raises()`. `EventDraft.thought()` writes it and `copy()` carries it, so every redraft keeps it (the neighbor's day-10 copy included); `EventDef.raises_a_thought()` asks it.
- **`EventInstance.thought_picture()`** and **`has_a_thought()`**. `EventPictures.thought_picture_of(look)` answers `[events/dog]` for `DOG_WALKER` (`EventPictures.DOG`, the 26x20 side view the street draws at the end of his lead: one layer, no walker, no lead, no new art) and `silhouette_of(look)` for every other look. The choice lives in the view because a part under `src/events/data` may not name a view class. `silhouette()` is unchanged and is still what the screen-edge badge draws, so the badge still draws the walker.
- **The seen-thing watcher reads the thought picture**: `SeenThing` takes `event.thought_picture()` (its reader is renamed `picture()`), and `SeenThings._is_a_thing()` also requires `has_a_thought()`. The turn-back and hut watchers keep `silhouette()`.
- **The catalogue**: `row.thought(ThoughtSpec.none())` on `neighbor` (nothing points at him, and a passer-by is neither to avoid nor to point at) and `chatting_mother` (neither harmless line is true of her: her hold reaches 48 px and costs a 5 s stop, and her field is under the walking decay; her own lesson has no words yet).
- **Tests**, each shown failing under its mutation: the dog walker's branch of `thought_picture_of()` deleted (5 checks fail); a second override on the loose dog's look (1); `thought_picture()` returning `silhouette()` (2); `SeenThing` reading `silhouette()` (2); `has_a_thought()` dropped from `_is_a_thing()` (3); the neighbor's declaration removed (2); the chatting mother's removed (1). `tests/fake_event.gd` answers `has_a_thought()`, `silhouette()` and `thought_picture()` and copies them in `answering_as()`.
- **Not built, from the plan**: `EventDef.thought()`, the accessor that returns the `ThoughtSpec` itself, since nothing reads it (`raises_a_thought()` is the question every caller asks); a step that needs the value adds it.

## Numbers

The 450-seed probe `tests/probes/dotted_hare_glow_cross.gd` (seeds 1 to 150 and 1000 to 1299, the line walk and the crossing walk, a PICTURES line per walk added in a scratch copy because the open pull request that edits the probe was merged after this work began), before at a9b5a1e9e and after:

| | before | after |
|---|---|---|
| day 1, walks whose dog walker's cloud holds `events/person` | 900 of 900 | 0 of 900 (`events/dog` on 900) |
| day 1, the chatting mother's `walk_past/fine_room` | 4 walks (seeds 1000 and 1145, both walks) | 0 |
| day 2, the chatting mother's `walk_past/fine_room` | 2 walks (seed 1002, both walks) | 0 |
| every other `SHOWS`, `SAID`, `NOTTHATWAY` and `TEXT` line, days 1 and 2 | | identical (a diff of the two outputs, `NOTTHATWAY` read with the thing's instance id left out), frames holding two texts 0 |

What takes the chatting mother's place on those walks: day 1 seed 1000, the market stall's `fine_far` at 2.1 s, which her cloud had been standing in front of; day 1 seed 1145, `way_to_park` at 23.1 s, which her cloud at 22.3 s had held up; day 2 seed 1002, the food cart's `fine_room` 1.1 s earlier, then `not_that_way/car_accident` said at 6.9 s where `not_that_way/leaf_blower` was before.

The game's own run, the twelve walks of the audit's `game-runs-fable.txt` (`tools/shot.sh`, windowed, `--player-view`, this build): ten walks give the same thoughts as the build before, within 0.1 s. Day 2 seeds 4431 and 5165 lose the `walk_past/fine_quiet` line at 0.0 s (the neighbor), and nothing else changes on seed 5165; on seed 4431 the food cart's `walk_past/fine_room` comes at 4.7 s where it came at 6.0 s, since a harmless thought waits for the quiet after another (`HintWatcher.rests_after_another()`) and the neighbor's had been standing; and on seed 4431 the loud crash's `walk_wide/not_that_way/car_accident` thought, which the build before did not say on that walk, is said at 6.4 s (day 2's lesson, which the other five day-2 walks already say: harmless, and the food cart's thought comes before it).

The 24 seeds of the city suites (`tests/test_blocks.gd`'s `SEEDS`, run seeds 1 to 24), the probe's walk of each played by `tools/shot.sh` windowed for 32 s, before and after: the thought lines are identical. They are weak evidence: on day 1 each walk reaches only `way_to_park` (at 8 s) and meets no dog walker, and on day 2 the probe's walk raises no thought in the game before or after, so neither shows the neighbor or the chatting mother; the twelve walks above are what does.

## Rejected

- **The dog on a taut lead, drawn new**: a new picture for what the existing dog already says; the dog alone from existing art is the pick, open to the player's overturn (the sheet in the review item asks).
- **The badge changed too**: the badge says what the thing is, and a walker with a dog on a lead is the dog walker; it is its own entry (rosy-elk), proposed and not asked for.
- **A guard derived from solid bodies and figures in place of a declaration**: `EventLooks.for_row()` draws a figure for the skip, the food cart, the steam and the mast as well as for people, so a rule over solidity and looks would be the generalizing the player objects to, one level down.
- **A harmless thought of her own for the chatting mother** ("She'll want to chat."): put to the player with the later sheet of every cloud; none for now.

## Reverses

The record sunny-tapir-gray-llama's rejection of each row naming its thought (a planners' pick, not the player's words), for these two rows; step 4 of the audit reverses it for the rest. The player's second statement is what it answers.

## Open to the player's overturn

The dog alone from existing art; the chatting mother raising no thought; that a passer-by is no cloud's subject. Words read: inbox #2066 in velvet-kestrel, all three statements, and the plan's "Forks that do not block".
