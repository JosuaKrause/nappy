# olive-yak-velvet-beaver — Every row declares its thought · 2026-12-10

## The player's words

- A pedestrian in a thought bubble teaches a wrong lesson, since a pedestrian is not something to actively avoid; the tutorial is generalized badly, and each possible bubble is to be thought through for what it teaches, a bubble that teaches nothing or something wrong not appearing or being altered (inbox #2066 in velvet-kestrel, first and second statements; the entry olive-yak's step 4).

## What was built

- **`ThoughtSpec`** (`src/events/data/parts/thought_spec.gd`) is what a row declares, as a value: `to_avoid()` with the answers true of it (`crossed_for()`, `timed()`, `fine_across()`), `harmless_with_room()`, `harmless_quiet()` or `none()`; `undeclared()` is the draft's start and `by_its_case()` is gone. A refiner on any other kind asserts.
- **`EventDef.validate()` refuses an undeclared row**, so a row added without a thought fails the catalogue's own test (every row and every redraft or heated copy is checked: `EventDraft.copy()` carries the declaration). `EventDef.thought()` hands the value on; `EventInstance.thought()` is its live form and `has_a_thought()` asks whether it raises any.
- **`SeenThings` names a thing only by the cases its row declares.** `_is_a_thing()` is `has_a_thought()` alone (the five predicates, a pursuer, a driver, the lethal, an inspector, a boom, are the rows' own `none()`). Loud and reaching her: *cross* needs `crossed_for()`, *between* needs `timed()`, else *keep away*; not hers: *not that way* for every row that declares a thing to avoid (step 3's rule decides where, unchanged; day 2's crash seal stays *not that way*), *fine, far* needs `fine_across()`; on her own sidewalk: *fine, with room* needs `harmless_with_room()`, *fine, quiet* needs `harmless_quiet()`.
- **The catalogue declares every row**, each with a `# **Thought**:` comment giving its reason (the sheet prints it); the table is in `docs/EVENTS.md`, "What each thought teaches". Declared harmless: the food cart (with room) and seven silent solid bodies (delivery and repair vans, construction, the skip, scaffolding, the moving van, the burnt-out car); none: the neighbor and the chatting mother, every row with a warning or a thought of its own, every seal, roadblock and crater, the burning building, the squirrels and the playground, the poster crews.
- **Dead code removed**: `HintWatcher.subject_tints()`, the tints parameter of `HintPictures.of()`, the `crowd` page in `ThoughtBubble.GROUPS` (no thought picture is on it; the sheet probe holds only the bubble's pages and finds every cloud's picture).
- **The sheet** (`tests/probes/olive_yak_thought_sheet.gd`): every cloud at its real size with today's words, its lesson line and every row declaring none with its reason, laid from existing art; no art was drawn and none was found missing.
- **Tests**: the catalogue declares every row (and every copy), the lesson rows declare what the lessons need, a harmless row has a solid body (exactly eight rows), a row with a warning of its own declares none, the neighbor and the chatting mother declare none; `SeenThings` is checked per declaration with real rows (the loose dog, the schoolchildren and the street chase keep away and never cross; the night raid, the protest, the street musician, the ice cream van, the dog walker and the cafe tables keep away and never between; the food cart across the street is no *fine, far*), and the crash seal stays *not that way*. Each shown failing under its mutation (the evidence folder's table).

## Numbers

Day 2, 450 walks (the #2076 gates' seeds and method): the crash's *not that way* 419 of 450 before and after; 22 walks' thoughts differ, all by declaration (the cafe tables' and the market stall's *fine, with room* gone on 20, the pigeons' *cross* now *keep away* on 2); no other thought line of any walk differs. The windowed burst of day 2 seed 1 says the crash's thought at 6.9 s as before. Evidence: `docs/evidence/olive-yak-every-row-declares-2026-12-10/` and `docs/evidence/olive-yak-thought-sheet-2026-12-10/`. Day 1, the same gates for the line, crossing and his walkers (mid place, instant reader): every counted number is identical before and after, and the 14, 27 and 26 walks that change are the cafe tables' and market stall's *fine, with room* gone and the pigeons' *cross* now *keep away*, with the next thought coming up to 4 s earlier where one was lost.

## Picks, open to the player's overturn

- **A row declares; no rule derives it.** The plan's fork; the row says what its thought is and why in the catalogue. A derived rule over fields and bodies was rejected as the generalizing the player objected to, one level down.
- **A loud row on her own sidewalk is no longer *fine, with room*, and a row that is not timed is no longer *between*.** Before, any loud thing the sorting found harmless-looking could be *fine, with room* (the cafe tables, the market stall), and any beating field that reached both sidewalks was *between* (the dog walker, the cafe tables, the market stall, the leaf blower, the street musician, the ice cream van, the night raid). A row now says only what is true of it: the food cart is the one *fine, with room*, and only the man shouting, the loudspeaker mast and the basement steam are timed. The alternative, keeping both, brings back a thought that tells her a loud thing is fine to pass.
- **The dog walker's cloud holds the dog alone, from existing art**, the chatting mother raises no thought, and a harmless cloud has no sign: the three picks of step 1 carry over unchanged.
- **`none()` takes no reason string**; the reason is a comment in the catalogue that the sheet reads.

## Rejected

- **A `reason` argument on `none()`**: the reasons are prose for a reader, and the comment above the line is read by both the catalogue's reader and the sheet probe; a string no code reads is a second place to keep true.
- **Dropping the declaration for rows that obviously raise none** (the roadblocks, the seals): the validation is the point, since a row added later is then asked, and the redrafts inherit.
- **New words**: none built; every thought keeps today's line until the entry leafy-goose's words item.
