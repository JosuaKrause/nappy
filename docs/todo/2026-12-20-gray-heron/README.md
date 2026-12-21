priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# gray-heron — The world stays grey once the lost day's screen shows · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-tall-goose.md`, inbox #2484 in tall-goose). Direct quote: "also, can we keep the game screen black and white after the death screen starts showing."

**Read as** (the assistant's reading, not the player's words):
- The world behind the lost day's screen stays drawn grey (colourless) for as long as the screen shows, as it is during the beat that leads to it, until the next day or the restart. The cause alone in colour, the vignette and the flash belong to the beat; whether the screen keeps the cause in colour is not said and is the builder's to read first and say.
- It starts once the new streets are on (golden-pelican's step G), as the orchestrator's reading of inbox #2475 in lilac-hedgehog, the same as mossy-yak.
- `now` as any note from playing.

**And the screen a little lighter.** Asked whether the death screen should be a little lighter so that the black and white behind it is seen, the player said, direct quote: "yeah lighten it" (inbox #2521 in golden-lemur, `docs/playtests/2026-12-21-golden-lemur.md`). "The death screen" is the player's own name for the screen after a lost day (inbox #2484 in tall-goose, above). Read as (the assistant's reading, not the player's words, open to their overturn): every screen that tells of a loss is meant, and not a won day's; each darkens the world less than the 86 percent of today, and its words stay easy to read. How much is not said beyond the question's "a little"; the builder picks from pictures, open to the player's overturn.

**Context.** The grey is `LossDrain` (`src/day/loss_drain.gd`, `assets/shaders/loss_drain.gdshader`): a full-screen rectangle that draws the pixel under it as its own luma (not `CanvasModulate`, which cannot remove hue), decided in tawny-trout (`tools/decisions.sh tawny-trout`) with the cause alone in colour (`LossCauseCopy`); the beat as a whole is frosty-lark's. `LossHold._finish()` frees the drain, the flash, the copy and the reason, and only then emits `finished`, after which `Main._show_the_day_over()` calls `_summary.show_summary(model, _flow.mode())`: that is where colour comes back, so the screen shows over a coloured world. `main.gd` precompiles the grey's shader at start so the beat does not hitch on first use (`LossDrain.warm_material()`).

**Items.**
1. [the-drain-outlives-the-beat.md](the-drain-outlives-the-beat.md)

**The band `now`** is the filer's proposal; the player named none. There is no `upnext:`.
