# merry-walrus — What a mark's touch costs once the HUD draws its two lines at the dawn: 7.2 to 7.8 ms of physics_tail to 0.4 to 0.7 · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; the item `place-the-task-in-pieces.md` of the entry, first bullet; the cause is the record `tools/decisions.sh merry-walrus-amber-hawk`; the evidence is `docs/evidence/merry-walrus-touch-text-2026-12-02/`.)* The HUD draws a mark's two lines once at the dawn, so the touch finds the glyphs cached.

**What was built.** `Hud._on_contact_available()` hears a mark with a `brief` on offer and draws, through `GlyphWarmUp` into a `ScratchCanvas` item freed at once (both `src/ui`, view layer), the `brief` with the Teach label's font, size 38 and outline 12 and the next step's task line with the resistance label's font, size 12 and outline 5, each read off the label's theme, at the HUD viewport's `get_oversampling()`. A draw is made once per font, size, outline, oversampling and text. Not in the resistance director: the HUD owns both labels' theme.

**Measured** (windowed `--route` walks, one run each of main and the change, `tools/machine-quiet.py` beside each run, load 0.24 to 0.53 a core, the walks booting at the day so no glyph is cached beforehand):

| day / seed | tail at the touch, main | change | touch frame, main | change |
|---|---:|---:|---:|---:|
| 8 / 4242 | 7.2 ms | 0.7 | 19.4 | 13.7 |
| 10 / 4242 | 7.7 | 0.6 | 50.8 | 41.6 |
| 11 / 4242 | 7.7 | 0.4 | 24.6 | 17.6 |
| 8 / 67 | 7.8 | 0.7 | 17.3 | 10.1 |
| 10 / 67 | 7.8 | 0.5 | 31.4 | 23.6 |
| 11 / 67 | 7.5 | 0.4 | 20.5 | 12.9 |

The dawn pays 6.6 to 7.8 ms once when the mark is offered, in `start_day()` before the clock runs; the perform step's offer after the touch draws nothing. The largest `physics_tail` elsewhere in a run is 0.8 to 1.6 ms on both; it moved by 0.2 ms in two walks (8 / 67 and 11 / 67), run-to-run noise at this load. `probes/director_placement_fingerprint.gd` prints the same 2359 lines on main and on the change.

**The first build missed at 1920x1080.** At a content scale of 1.5 the first build, which drew at `Font.draw_string()`'s default oversampling, left the touch's tail at 10.3 and 12.0 ms against main's 10.8 and 11.0 (day 8 seed 4242, day 10 seed 67). A bare canvas item belongs to no viewport, so it rasterizes at 1.0 while the labels ask for 1.5. Passing the viewport's `get_oversampling()` to both draws gives 0.7 and 0.6 ms there (0.7 and 0.5 in a second pair).

**Not run.** Full screen on a hiDPI display and any size other than 1280x720 and 1920x1080. A window resized after the dawn: the factor is read at the offer, so the glyphs are warmed at the size the window had then and a touch after a resize may pay the tail again. Days 6, 7, 9, 12 and 13 (the same two calls). A played campaign's cache: the touch there costs less by a share not measured.

**The `is_pickup` gate was removed.** The first build returned early unless the step `is_pickup` and had a `brief`; a mutation removing `is_pickup` failed no test, because `Step.brief` is "" for every step that is not a mark, so the gate repeated what `brief == ""` says and nothing could tell them apart. Only `brief == ""` stays.

**The debug prefix is not warmed.** The release HUD (`--player-view`) shows "out there: ...", which is what is drawn ahead. A debug build's line is "resistance ***..   out there: ..."; its extra glyphs (the stars and dots) are not drawn ahead, and are few.

**Rejected or left out.** (0) *A node-backed item drawn through the tree*, which would carry the viewport's own scale: it draws a frame later and needs a parent handed to a RefCounted; the oversampling parameter does the same with one number. (1) *A fixed character set*: see `merry-walrus-amber-hawk`. (2) *A quiet machine*: one run only started under 0.25 a core; a tail of 7 to 8 ms against 0.4 to 0.7 is not moved by that load.
