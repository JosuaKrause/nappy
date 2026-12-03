# A lost day: flash, grey, the cause alone in colour, vignette and zoom (inbox #1947)

Claim: on a lost day the beat now flashes white once, cuts the world to grey with only the cause in
colour (its own picture, over a white rim, every other halo, caret and the exclamation mark gone),
holds a short still beat, then closes in on her and the cause as the screen's corners darken. It
shows four losses, before and after on the same seed and route: `car/` (a car strike), `dog/` (a
hard fail by a charging dog), `crying/` (a crying day's cause, the leaf blower) and `crowd/` (a
crowd loss, no single cause: grey, nothing marked, zoomed in on her).

Per folder: `before-sheet.png` and `after-sheet.png` (the burst's frames 1 and 2, then every third,
three across; the last frames are the summary), `after-1-flash.png` (**the flash**: the burst's first
frame for `car/`, `dog/` and `crowd/`, its second for `crying/`; `after-burst.json` gives the time
into the burst), `after-2-still.png` (0.5 s in, the still beat over or the ease started),
`after-3-framed.png` (about 1.6 s in, framed), `before-1-loss.png` for the old frame of the
loss, `after-burst.mp4` (the whole burst at 12 fps), and both `burst.json` (frame times).

## What the frames prove, and do not

They show the grey, the white rim, the colour kept on the cause's picture only, the cues gone, the
vignette and the zoom, on four causes. They do not show how the flash feels (a 12 fps burst catches
it on at most two frames), how the beat reads at full speed, or the web build's renderer (not
run). The flash is one white flash by construction, not measured. Each `after` burst is pressed within
the flash's 0.15 s (found by sweeping the press time of the same seed and route: a screenshot at
the right instant is brighter, mean luma about 140 to 170 against 110 to 120 for the grey frames
around it) and the flash is in `after-1-flash.png`, at most one frame per burst: the frames are
about 0.1 s apart, so no second frame has it. The run's timing is not exactly repeatable, so the
press time that catches it changes with the machine's load; the `before` frames are from the first
capture and are not retaken.

## Source and command

Source: this pull request's head after its review, from `d0d10d59c`; "before" is that commit unchanged
in a detached worktree. macOS, Godot 4.7.2, a 1280x720 window, the developer readout on, seed 4242, day 1.
`tools/shot.sh /tmp/x.png <press + 4 s> <flags> --press snapshot_burst <press>` with the flags and the press times that caught the flash in these runs:

| Folder | Flags | Loss | Press |
|---|---|---|---|
| `car/` | `--seed 4242 --spawn arterial --walk 0.8e14p` | lost at about 5.9 s to a car | 5.95 s |
| `dog/` | `--seed 4242 --force charging_dog 2 --spawn arterial --walk south` | lost at about 3.9 s to the charging dog | 3.90 s |
| `crying/` | `--seed 4242 --spawn event:leaf_blower --meters 0 50` | crying at about 6.9 s, to the leaf blower | 6.90 s |
| `crowd/` | `--seed 4242 --spawn arterial --meters 0 95` | crying at about 4.2 s, to the crowd | 4.18 s |

Kept: three frames per run at 960 px wide, the sheet, the clip and the frame times. The rest of each
burst stays in scratch.
