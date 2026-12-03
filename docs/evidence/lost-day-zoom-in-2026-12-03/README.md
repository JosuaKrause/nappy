# A lost day: flash, grey, the cause alone in colour, vignette and zoom (inbox #1947)

Claim: on a lost day the beat now flashes white once, cuts the world to grey with only the cause in
colour (its own picture, over a white rim, every other halo, caret and the exclamation mark gone),
holds a short still beat, then closes in on her and the cause as the screen's corners darken. It
shows four losses, before and after on the same seed and route: `car/` (a car strike), `dog/` (a
hard fail by a charging dog), `crying/` (a crying day's cause, the leaf blower) and `crowd/` (a
crowd loss, no single cause: grey, nothing marked, zoomed in on her).

Per folder: `before-sheet.png` and `after-sheet.png` (the burst's frames 1 and 2, then every third,
three across; the last frames are the summary), `after-1-loss.png` (frame 1, 5 to 15 ms into the
burst, the flash up), `after-2-still.png` (about 0.4 s in, the still beat or the start of the ease),
`after-3-framed.png` (about 1.5 s in, framed), `before-1-loss.png` for the old frame of the
loss, `after-burst.mp4` (the whole burst at 12 fps), and both `burst.json` (frame times).

## What the frames prove, and do not

They show the grey, the white rim, the colour kept on the cause's picture only, the cues gone, the
vignette and the zoom, on four causes. They do not show how the flash feels (a 12 fps burst catches
it on at most two frames), how the beat reads at full speed, or the web build's renderer (not
run). The flash is one white flash by construction, not measured. A burst cannot span the loss
(`Telemetry.end_day()` cancels it), so each is pressed about 0.4 s after the loss and starts on the
frozen frame; the first frame is the loss frame.

## Source and command

Source: this pull request's head, from `d0d10d59c`; "before" is that commit unchanged in a
detached worktree. macOS, Godot 4.7.2, a 1280x720 window, the developer readout on, seed 4242, day 1.
`tools/shot.sh /tmp/x.png <lost + 4 s> <flags> --press snapshot_burst <lost + 0.4 s>` with the flags:

| Folder | Flags | Loss |
|---|---|---|
| `car/` | `--seed 4242 --spawn arterial --walk 0.8e14p` | lost at 5.7 s to a car |
| `dog/` | `--seed 4242 --force charging_dog 2 --spawn arterial --walk south` | lost at 3.7 s to the charging dog |
| `crying/` | `--seed 4242 --spawn event:leaf_blower --meters 0 50` | crying at 6.7 s, to the leaf blower |
| `crowd/` | `--seed 4242 --spawn arterial --meters 0 95` | crying at 3.9 s, to the crowd |

Kept: three frames per run at 960 px wide, the sheet, the clip and the frame times. The rest of each
burst stays in scratch.
