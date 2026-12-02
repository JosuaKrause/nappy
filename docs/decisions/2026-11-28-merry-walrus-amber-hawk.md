# merry-walrus — What the 7 to 10 ms of physics_tail in a mark's touch is: the first draw of two lines of text · 2026-12-01

*(speckled-elk #1811, read as the normal game run natively; the item `place-the-task-in-pieces.md` of the entry, whose evidence was `tools/decisions.sh merry-walrus-velvet-newt`.)* The windowed
frame records of 2026-12-01 carried 6.9 to 10.4 ms of `physics_tail` (the deferred calls the physics callbacks queued and the physics server's step, after the last physics callback) in the
tick of every mark's touch, 24 of 24 touches, and 0.2 to 2.0 ms at the same ticks headless. This record names it.

**What was measured.** A lap on a detached scratch checkout of `origin/main` 9c50c70c0 (never committed; `docs/evidence/merry-walrus-touch-tail-2026-12-01/lap-patch/`): at every touch
(`ResistanceDirector._complete_the_contact()`) and at a control tick 120 ticks later it timestamps every node added or removed, the `draw` signal of every canvas item, and five deferred
probes chained at the end of the last physics callback, against that end, up to the next callback of any kind (where the frame record's `physics_tail` ends). Windowed
`--route mark,task,calm,home` walks of days 8, 10 and 11 on seeds 4242 and 67, six runs, the machine busy (0.39 to 0.67 load a core, other agents' headless engines beside it, no other windowed
Godot, no window raised), then the same six with the cut below as an experiment.

**What it is.** The mark's touch changes two texts: the mark's long message on the `Teach` label (`HelpText`, a `RichTextLabel`, size 38, outline 12, `Hud._on_resistance_step_completed()`) and
the task's line "out there: ..." in the resistance label (`Label`, size 12, outline 5, `Hud._refresh_resistance()`, from the `resistance_contact_available` the touch's `_begin_step()` emits). Their redraws are
queued in the touch's callback and run in the physics step's flush, which is the tail. The `Teach` draw takes 4.6 to 5.8 ms and the resistance label's 2.0 to 2.9 ms, **91 to 97 percent of a tail of 7.5 to 8.8 ms**
in all six touches; the nodes the touch adds (on day 8 the task's event instance, its ground shadow, the new contact point), their draws, the deferred probes and the physics server's step are
the other 0.2 to 0.7 ms. The task's own touch that follows has a tail of 0.2 to 0.7 ms, an ordinary tick's is 0.1 to 0.2 ms, and headless draws the same two lines in 0.7 and 0.15 ms.

**First-time, not every-time.** The same two strings drawn once at the dawn through the fallback font into a throwaway canvas item (`Font.draw_string()` and `draw_string_outline()` on a
`RenderingServer.canvas_item_create()` item, freed at once; 7.8 to 9.3 ms windowed, 1.3 headless, in `start_day()` before the clock runs) take the six touches' tails to 0.4 to 1.0 ms (the `Teach` draw to 0.11
to 0.25 ms, the label's to 0.04 to 0.06) and the frame record's `physics_tail` at the touch down by 6.4 to 8.4 ms. So the cost is the glyphs the font cache has not seen (rasterized, and their page uploaded, in the draw), not the
layout, a node, a resource, a shader or any deferred call of the game. Whether the rasterizing or the upload is most of it is not separated. A walk boots at the day, so no glyph of the day is cached; a played campaign has
some (day 1's lessons, the earlier marks), so the cost in play is lower by a share not measured.

**The cut (no placement change; not built here).** The dawn draws the mark's words and the task's line once, in the HUD, the layer that owns both labels: `Hud._on_contact_available()`, for a pickup with a
`brief`, hands a small ui class (one static function that draws a string once through a font at a size and outline into a throwaway canvas item) the pickup's `brief` with `_teach`'s font, size and outline
read from its theme (`normal_font`, `normal_font_size`, `outline_size`) and the next step's `_task_text()` with `_resistance_label`'s (`font`, `font_size`, `outline_size`). The experiment made the same two draws from the
director's `_start_the_day()` with the constants.

**Not shown.** The cache hit is shown only at a 1280x720 window; a throwaway canvas item may not fill the labels' glyph key at another content scale (resized, full screen, hiDPI), so the built cut is lapped once at another window size before it is trusted.

**Rejected or left out.** (0) *Warming a fixed character set instead of the exact strings*: it would cover every mark's text with one call and no per-step lookup, but it draws far more glyphs (both sizes and outlines, whole alphabet and punctuation) at every dawn, most of which no touch uses, and it needs the set kept in step with the texts; the exact strings cost 7.8 to 9.3 ms and cannot drift. Not measured. (1) *Cutting the touch's deferred calls or nodes*: the nodes' adds and draws are under 0.7 ms with the physics server's step and nothing else deferred is long. (2) *Moving the label's text change out of the touch's tick*:
the player sees the mark's words the instant it is touched (the HUD's `_say()`), and the glyphs are the cost, not the tick, so a later draw pays them just the same. (3) *A headless lap*: the glyph pages are what a window adds (0.7 ms against 4.8 for the same draw).
(4) *Days 6, 7, 9, 12 and 13, seed 1234 and a played campaign's cache* are not lapped; the two calls are the same for every mark. (5) The 12 windowed runs are not interleaved (the six plain, then the six warm, the load rising through them, which works against the warm
runs); each pair differs by 20 to 60 times in the two draws, which a load of this size does not move.
