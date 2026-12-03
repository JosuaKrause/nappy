# tawny-trout — A lost day zooms in on what caused it · 2026-12-02 · not from an entry

Inbox #1947 (the player, chat 2026-12-03). The beat a lost day holds before its summary
(grassy-beaver-gentle-ferret) now has three beats, and the framing of the cause is stronger. It
supersedes that record's picks 1 and 2 (nothing is drawn for the cause; the no-single-cause beat is
unzoomed) and its remark that the framing never zooms in.

## What was built

- **The flash** (`LossFlash`): the frame freezes and one white full-screen rectangle at 0.6 opacity
  fades out over 0.15 s, over the HUD. A plain `ColorRect`, no shader, so every renderer draws it
  alike. White, not red: red already means danger in the cue vocabulary (the doubled red caret, the
  red halo), so a red flash would read as one more cue. One flash per loss, never repeated: within
  the single-flash allowance of WCAG 2.3.1 and the Harding test by construction (one flash, a
  loss at most once a day), not measured. `LossHold._flash_opacity_at()` is the one place a
  reduced-motion switch (lilac-heron) would silence it; no option is built.
- **The grey** (`LossDrain`, `assets/shaders/loss_drain.gdshader`): a full-screen rectangle over the
  world and under the HUD whose shader reads the screen (`hint_screen_texture`) and mixes it to its
  own luma. Not `CanvasModulate`, which multiplies by one colour and cannot remove hue. The
  Compatibility renderer, desktop and Web alike, supports the screen texture; the cost is one
  back-buffer copy while the layer is shown, and one shader compile on the first loss of a run (the
  frame is frozen, so a hitch is not seen). The cut is instant, under the flash, with no fade.
- **The cause alone in colour** (`LossCauseCopy`): the cause's own picture, redrawn through its
  halo's body drawing (`EntityHalo.draw_owner_on()`) on a layer that follows the camera, over the
  grey. A first version kept the colour inside a soft disc round the cause; the player's words
  (the highlight is a halo, never a circle, and the entity is the only coloured thing) replaced it,
  so no ring, disc or tint is drawn anywhere.
- **The cues taken down** (`LossFocus`): every halo is dimmed to nothing (`EntityHalo.dim_to()`),
  every caret (the cause's included, so its picture is the only mark) is muted
  (`ExcitementSource.mute_caret()`) and her exclamation mark is muted (`Stroller.mute_alert()`).
  The cause's halo is pinned at full strength in neutral white (`EntityHalo.pin_full()`), lit for
  the occasion when it had none. All of it is put back when the beat ends, under the summary (the
  day ends there too: the next day is built anew). The cue vocabulary's halo stays the one rim
  traced from a thing's own silhouette; this adds a state to it, not a picture. With no single
  cause every cue comes down and nothing is marked.
- **The framing**: `LossHold.ZOOM_IN` (1.25) times her zoom at most. The zoom is the closest at which
  her and the cause both stand inside the vignette's clear middle (`CLEAR_SHARE`, 0.35 of each half
  of the screen, about the middle third), and the framing is never wider than her own view (below). With no single cause the same beats run on her, zoomed the same.
- **The vignette**: the screen's corners darken in with the zoom, over the same 0.7 s and ease,
  to 0.85 black (`VIGNETTE_STRENGTH`), clear in the middle third, in the same shader pass as the
  grey. The player's first reading ("the dark tint can be stronger") is read as this vignette; the
  grey and the flash after-image are the other dark things in the beat.
- **Timing**: flash 0.15 s inside a still beat of 0.35 s, then the ease (0.7 s) and the hold (1.5 s).

## Where a cause can be off her screen

The player asked in what case the framing would zoom out, since no cause can be farther than a
screen (inbox #1947). A car and a hard fail's striker stand on her screen, but a crying day's cause is the event
that charged the baby most, and fields reach past her screen at her zoom of 2 (180 px half-height,
320 px half-width): `fire_truck` 340 px (548 px along its route), `firefight` 374, `night_raid`
330, `military_convoy` 300, `finale_explosion` 520, `protest` 269, `burning_building` 260. The
builder first kept a zoom-out for those, to half of her zoom, which built a snap rather than a fit:
every off-screen cause landed exactly on half her zoom (from her own zoom at 269 px below her to
half of it at 271), because the fit to the clear middle is always under the floor. The reviewer
raised it, and the orchestrator picked **option (b), never zoom out**, which keeps the player's
words: the view is at her zoom or closer, and for a cause off her screen the picture leans toward
it as far as she stays inside the screen's margin, so a cause farther than that is not in the
picture. Open to the player's overturn: (a) keep a zoom-out for an off-screen cause only, or (c)
treat an off-screen cause as no single cause and zoom in on her. Measured with a throwaway probe
of `heard_within()` over the shipped catalogue (63 rows, 10 over 230 px).

## Also fixed

`LossHold._zoom_for()` and `_centre_for()` mixed world px and screen px (the margin, in screen
px, was added to a distance in world px). They are in screen px now, which the old tests passed by
accident at her zoom of 2.

## Picks, each open to the player's overturn

The factor 1.25; the flash's white, 0.6 and 0.15 s; the still beat 0.35 s; the vignette's 0.85 and
its clear middle third; the cause's rim white at full strength; the exclamation mark taken down with
the carets; the cause's caret taken down too; the HUD (the red excitement bar among it) keeping its
colour, since the player's words are that the entity is the only coloured thing and the meters are
the screen's, not the world's; the screen-edge badge taken down with the cues; the HUD, the thought
bubble over her and the baby's sign over the pram left up, in grey; no zoom-out for an off-screen
cause (above).

## Evidence

`docs/evidence/lost-day-zoom-in-2026-12-03/`: a car strike, a hard fail by a charging dog, a crying
day's cause (the leaf blower) and a crowd loss with no single cause, each before and after.
