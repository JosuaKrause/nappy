# amber-yak, the hollow caret: the sheet of its three forms, and the burst

Evidence for the telegraph-phase item of amber-yak (the cues that reach the player through one
channel today get a second): while an event is still in its warning its caret is drawn hollow, and
once the event starts the caret is filled, as it always was. The flash stays.

## The sheet (drawn before anything was wired)

Made by `tests/probes/amber_yak_caret_sheet.gd` at source revision `16949f95a1057b4c2d0805313bb56d400ce8fddf` (`origin/main`
when the branch was cut), with:

    tools/test.sh probes/amber_yak_caret_sheet.gd

It writes into the run's `user://amber-yak-caret-sheet/`; the files here are copies.

**What it shows.** Rows: today's filled caret, then three hollow forms, each built from the same
triangle `Sprites.draw_caret()` draws and the same 2px dark outline, with a band of the mark's
colour inside the outline, a 1px dark line on the band's inner edge, and a middle that is
**(A)** open, so the ground shows through, **(B)** pale (the palette's `BUTTON_SYMBOL` near-white),
or **(C)** the outline's dark. Columns: the asphalt, sidewalk, grass and crosswalk tiles (from
`art/tiles/`), by amber single and red doubled, by the caret's largest size and its smallest
(1.0 and 0.55 of `EventPictures.MARK_WIDTH`). A pixel of the sheet is a pixel of the screen: the
world is drawn at the camera's play zoom, 2.

- `sheet-pass1.png`, `options-pass1.png`, `options-pass1-x3.png`: the design's first numbers,
  the band a third of the caret's half-width and never under 3px, the doubled red's upper chevron
  drawn over the lower as today. At the smallest size the 3px floor leaves almost no middle, so
  every hollow form reads as filled; and the upper chevron's tip lands in the lower one's middle.
- `sheet-pass2.png`, `options-pass2.png`, `options-pass2-x3.png`: the band 0.3 of the
  half-width at every size, with no floor, and a hollow pair's lower chevron drawn over the upper
  one. The `options` pictures are the forms alone at the smallest size on asphalt and sidewalk;
  the `-x3` copies are the same pixels enlarged three times, to see how each form is built.

**The pick, by the design's criterion, on pass 2 at the smallest size:** (a) hollow and filled are
told apart at a glance in every form; (b) amber and red are told apart in every form; (c) a hollow
doubled red on asphalt is as easy to find as a filled amber one only with the pale middle (B): the
open middle (A) and the dark one (C) leave a thin dark red band on dark asphalt, clearly weaker
than the filled amber. So (c) fails for the open middle, and the design's fallback, the pale
middle, is built for both colours. The open middle also turns into noise over the crosswalk's
stripes.

**Limits.** A headless run makes no pixels, so the probe rasterises on the CPU the way the engine
fills an unantialiased polygon (a pixel takes a shape when its centre is inside it, a line's pixels
are those within half its width); its outline corners are rounded where the engine's polyline joins
are not. The sheet is in full daylight: the dusk light and the escape's gloom are not drawn. It is
a still: the flash, which takes the caret off the screen for part of every beat during the warning,
is not in it. How the caret looks in play is the burst below.

## The burst (after wiring)

The day-3 charging dog (`charging_dog`, a thing that ends the day, so its caret is the doubled
red), going from its warning into its charge in play, recorded frame-locked at 60fps through the
game's movie writer at revision `030100860` (the wiring commit, clean tree):

    tools/record.sh --out hollow-caret-dog.mp4 -- --recipe docs/evidence/amber-yak-hollow-caret-2026-12-04/dog-warning.json --invincible

`dog-warning.json` is the scene: seed 11, day 3, the dog of `scene-recipes/trailer-dog.json` at the
same place, with no crowd, her walking east for 1.55s and then standing. `--invincible` keeps the
dog's catch from ending the day, which the burst is not about; it does not touch the caret, which is
the dog's own projection. `dog-warning-manifest.json` and `dog-warning-settings.json` are the
recorder's manifest (its one observation passed: the dog visible at tick 50, already charging) and
its settings.

- `dog-warning.mp4`: the whole 4.5s recording.
- `dog-warning-frames-v2.png`: five frames from it, cropped round the two of them and enlarged
  twice, pixel for pixel: frames 75, 81, 87, 91 and 101 of the 60fps recording (1.25s, 1.35s,
  1.45s, 1.52s and 1.68s), cut with
  `ffmpeg -i dog-warning.mp4 -vf "select='eq(n\,75)+eq(n\,81)+eq(n\,87)+eq(n\,91)+eq(n\,101)',crop=520:200:600:200,scale=1040:-1:flags=neighbor" -vsync vfr`
  and stacked. Top to bottom: the warning with its flash off (no caret over the dog, the amber
  exclamation over her); the warning with the caret on, two small hollow red chevrons with pale
  middles, the exclamation still over her; still hollow six frames later; frame 91, the first
  filled frame, the charge begun and the caret swollen with the field it now emits; still filled as
  he comes. In the recording the caret is first hollow at frame 62, flashed off for frames 71 to
  78, hollow again for 79 to 90 and filled from frame 91, with no blank or stale frame between.

**Limits.** One recording of one row on one ground (sidewalk, asphalt behind), in daylight.
