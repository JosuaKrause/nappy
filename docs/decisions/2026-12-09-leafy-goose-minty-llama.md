# leafy-goose — The glow line goes: no text on the HUD says what a rim means · 2026-12-10

## The player's words

- Text on screen does not explain things, "a glow means..." being the example named, which the player calls non-diegetic; text is used only as the verbalization of her thoughts, with a dog seen and a man who seems to be muttering and shouting as the examples (inbox #2073 in striped-hare, one statement).
- The tutorial must teach that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk): the aim the glow line was built for, now carried by her thoughts naming the noise (the her-words item of this entry), with the halo read as the noise's mark by the thing beside it, unaided (inbox #2086 in merry-bison: no rim inside the cloud, the player learns the connection by correlating the thought bubble with the halo).
- Not to shower the player with information (inbox #2040 in dappled-hawk): the one line of text at a time, ranked, stays.

## What was removed

- `Texts.GLOW_LESSON` and `Texts.GLOW_LESSON_CROSS`, the two sentences ("A glow means its noise is reaching her." and the same with "That's why we cross.").
- `HudLines`' glow line: its ranking slot, its moment (a thing to cross for, wait out or keep away from, with a rim drawn, once her words had stood two seconds or were obsolete), its three seconds, its two once-a-run counts in the run's `HintLedger` (`glow_line`, `glow_line_cross`), the refund of a line shown under a second, the reports of the rims and of an obsolete thought that it read, and `end_the_day()`. `HudLines` is now the clocks of the teaching line and of her words' fade, and holds no ledger, no bus and no flag: it is built with nothing.
- The bus signals `glow_line_said`, `glow_line_ended`, `rim_drawn` and `thought_obsolete`. The two glow signals only fed the run log. `rim_drawn` and `thought_obsolete` were heard by the HUD alone (a search of `src/`, `tests/`, `tools/` and the docs found no other listener, no probe and no dev rig), and the HUD heard them only for the glow's moment, so they went too: `ExcitementHalo` no longer takes a bus (`use_bus()`, its record of which rims it last said, and `main`'s call), and `HintWatch` no longer says an obsolete thought on the bus (it still writes `thought bubble: <hint> obsolete after N s` in the run log).
- `TelemetryObserver`'s two `cue` lines (`glow line: ... up`, `glow line gone: ...`) and the `docs/TELEMETRY.md` sentences for them.
- The HUD's `day_ended` connection, which only ended a standing glow line, its break of the glow's sentences between lines, and its warm-up of the two texts.
- `SeenCase.kind_of()`, which only the glow's moment called (found by `tools/dead_code.py`).

## What stays

- The rim round a thing that costs her, as the cue it is.
- The pause fix of `curly-trout`: `HUD._process()` hands every line clock none of a paused frame's seconds. It is held by the teaching line's case and now also by her words' fade (a pause of a second leaves them whole; the same seconds of play fade them out).
- The rule that her words and the teaching line never stand together, and the order of the HUD's one line: the run lesson, her words, then the teaching line.
- The lessons the player asked for in their own words (walking, pause, run), the briefs, the chalk marks' words, the task line and the endings (the entry's reading, open to overturn).

## Saved runs

A run saved while the glow line existed holds `glow_line` and `glow_line_cross` in its `HintLedger`'s `shown` and `dawn_shown`. `HintLedger.restore()` reads every key it finds, so the two ids load as counts nobody asks for: no migration, no filter. `tests/test_hint_ledger.gd` loads such a save and holds that its other counts and its dawn photograph load beside them and that a lost attempt still gives the shows back. The two ids are written out again on the next save, which does no harm.

## The two probes, retired

`tests/probes/dotted_hare_glow_cross.gd` and `tests/probes/sunny_tapir_sight_two.gd` measured when the glow line was said: both drive the real `HudLines` over the run's ledger and print the line's moment (`GLOW`, `GLOWEND`, `WANTED`, `HELD`, `SAID`). With the line gone neither has its subject, and a probe kept alive by cutting its subject out is not the probe it was named for, so both are deleted. What they used stays: `tests/tutorial_walk_rig.gd`, the earlier thought bubble probe (`curly_puffin_sight.gd`) and the rig's other users. The item "the probe's camera leads her too far" of the entry feathery-sparrow names `dotted_hare_glow_cross.gd` as a probe that stands the rig's camera; the rig is unchanged, so its fix stands as written, and the sentence naming the deleted probe is the orchestrator's to correct.

## The records this replaces

- `sunny-tapir-downy-magpie`, "One line at a time, and the glow line says a glow is noise": built `HudLines` with the glow line in second place and its counts. The one-line-at-a-time order stays; the glow line is gone.
- `sunny-tapir-feathery-panda`, "The glow line is said at the first drawn rim, on all six seeds": the amendment that set the glow line's trigger at the first drawn rim. Gone with the line.
- `dotted-hare`, "The glow line's cross half is kept": the once-a-run count of the cross text under its own id. Gone with the line.
- `speckled-gecko`, "The run log says when the glow line is said": the two `cue` lines. Gone with the line.
- `curly-trout`, "A paused second is not a second shown": its glow half (the glow line's clock and shown seconds, and `end_the_day()`) goes; its rule for every other line's clock stands and is held by the HUD's tests.

Other records name the glow line as the build of their time (`bouncy-walrus`, `curly-puffin`, `dappled-ferret`, `sandy-sparrow`, `fluffy-wombat`, `striped-newt`, `tall-otter`, `olive-yak-striped-pelican`); they describe a past state and stay as they are.

## The review items that quote it

No item under `docs/review/` quotes the line's sentence or asks the player to judge it (the filing of this entry took the two that asked). Two items name the HUD's line: `2026-12-06-sunny-tapir.md` ("Never two texts at once": the thought's line standing where the teaching line was) and `2026-12-03-amber-yak-silky-trout.md` (her words' line against the teaching line); both ask about lines that still stand, so neither is edited.

## The gap, the orchestrator's pick, open to overturn

Until her words name the noise (the her-words item), the halo is untaught in words and the rim alone draws it. The cues skill's rule that everything told reaches the player through two channels is met for the glow by the rim alone, the pick the entry states. The alternative, keeping the line until the words item merged, kept on screen a text the player called non-diegetic.

## Measured

A windowed burst of day 1 (seed 5152, `--player-view`) at a moment where the removed line was said: the rim is drawn and her thought's words stand alone on the text line (`docs/evidence/leafy-goose-glow-line-gone-2026-12-10/`). Mutations that each make their own suite fail: her words no longer ranking over the teaching line, the run lesson no longer ranking over her words, her words' fade not running, the HUD handing the clocks a paused frame's seconds, and the ledger dropping the dawn's photograph on restore.

## Rejected

(a) Keeping `rim_drawn` and `thought_obsolete` for a later listener: nothing listens, and a signal nothing hears is code nothing reaches. (b) Keeping `HudLines`' ledger, bus and `lessons_learned` arguments as unused parameters: they served only the glow line. (c) Filtering the two ids out of a saved ledger on load: the ledger holds counts by id and does not know which ids are live, so a filter would be a second table of ids. (d) Rewriting the probes to measure the thought bubble alone: the earlier probe of that family exists, and a rewrite would be a new measurement nobody asked for.
