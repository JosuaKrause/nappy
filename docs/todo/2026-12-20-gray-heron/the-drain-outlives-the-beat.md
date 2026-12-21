# The grey outlives the beat and is gone when the screen goes

**What it is:** the grey the lost day's beat draws stays on while the day-over screen shows, and goes when that screen is dismissed (the next day, the restart or the reload), so the screen never shows over colour. The death screen darkens the world behind it a little less, so that the grey is seen, with its words still easy to read ("yeah lighten it", inbox #2521 in golden-lemur); that the other screens telling of a loss do the same is the assistant's reading.

**Where:**
- `src/day/loss_hold.gd`: `_finish()` frees `_drain` (a `LossDrain`) before `finished.emit()`; `begin()`/`hold_on_her()` create it. Who owns it afterwards, so that it is freed with the screen and not leaked, is the builder's to settle (**designing-classes**, **godot** on node leaks).
- `src/main.gd`: `_show_the_day_over()` (frees the hold after `finished`, then `show_summary()`) and where the summary is dismissed.
- `src/day/loss_drain.gd` and `assets/shaders/loss_drain.gdshader`; `LossDrain.warm_material()` is the precompile.
- Open for the builder to read and say: what is drawn over the grey (the screen's own panel, the reason echoed from the beat, the cause's colour copy) and which stay in colour; layering is the screen's.
- The records: tawny-trout, frosty-lark, grassy-beaver-gentle-ferret and the playtest cozy-otter (the grey was decided for the beat only, so this extends it; it overturns nothing the records state).
