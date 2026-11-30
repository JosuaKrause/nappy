# What the baked atlas pages still cost (calm-penguin: the release template, the events page)

**Claim.** (1) On the custom threadless release template the startup's ten atlas pages are held in 38-54 ms (median 50.5)
in desktop Chrome, against 52-59 ms (median 58) on the stock debug template in boots interleaved with them, under a
load of 11-26 on 8 cores. (2) The CPU read against GPU completion is **not measured** (below). (3) The events page
(810 x 1127, 3.48 MiB) is not reduced: trimming its members' transparent margins and storing identical members once cut
its pixels by 12-18 % and its measured decode by 2-5 %, a small gain that is consistent (the 40 interleaved decodes separate the same way in both runs) and sits below the boot-to-boot spread (38-54 ms).

**Limits.**
- **The machine was busy for the whole session**: the 1-minute load before each web boot was 10.5-26.3 on 8 cores
  (1.4-3.0 per core against the quiet limit 0.25; two other agents' Godot test runs were using a core each). `web-*-template/machine-round-N.json`
  and the first line of each boot file hold the load. Release and debug boots were interleaved (release, debug, release, ...,
  two boots each, three rounds) so the drift hits both alike; the two sets still overlap (38-54 against 52-59), so the
  7 ms gap between their means (48.8 and 56.3 ms) is a direction, not a figure.
- **The release build writes no run log**, so its reading is the console's `[Main] N atlas pages held from startup in N ms`
  line alone and has no per-page lines; the debug boots, taken in the same rounds, carry both.
- **These boots are not comparable with the earlier baseline** (`tools/decisions.sh gentle-goose`, 36-48 ms with nine pages
  at a load of 0.4-0.6 per core): the tree has moved since (ten pages now: a `shadows` page of 100 x 100 and a
  626 x 370 `buildings` page), and the load is 3 to 8 times higher. The debug events page read 26.7-30.4 ms here against 19-25 ms there, the same
  810 x 1127 page under a heavier load, not a regression this work can attribute.
- **The page probes decode a lossless WebP buffer of the page and create a texture in a headless engine** (no GPU). That is
  the CPU read the run log times, not the game's own load path (the importer's lossless `.ctex`): the same decoder
  family and the same pixels, but it reads 13-14 ms where the run log reads 11.6-11.9 ms headless under a quieter load.
  Its two runs agree on the ratios, not on the milliseconds.
- **The CPU read separated from GPU completion is not measured here.** It needs a window in view for the whole interval
  (a frame trace), and an agent raises no window on the player's screen (the brief and the agent contract). It stays open
  for the orchestrator to arrange.
- No claim about the older laptop hitch, no phone timing.

**Source revision.** feature-calm-penguin-atlas-still-costs from origin/main a8550281d (clean tree); Godot 4.7.2 stable
(macOS arm64, Apple M2); the installed Google Chrome, headless, ANGLE over Metal; the custom template pinned by
`tools/web-template` (receipt key 3ea03ee7c647...), copied from the main checkout's `build/web-template` and verified in
this worktree with `tools/build-web-template.sh --verify`.

**Commands.**
```
tools/build-web-template.sh --verify
tools/export-web.sh release && mv build/web build/web-release && tools/export-web.sh debug
docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/run-web-boots.sh CHROME_BINARY NEW_DIR
    # 3 rounds x (release 2 boots, debug 2 boots) through ../gentle-goose-atlas-cost-2026-11-30/web-boot.mjs,
    # --query '?telemetry=1&seed=1&nosave=1' (the query's seed is not honoured, as before)
ATLAS_PROBE_OUT=NEW_DIR godot --headless --path . --script docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/probe/trim_probe.gd
ATLAS_PROBE_OUT=NEW_DIR godot --headless --path . --script docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/probe/split_probe.gd
uv run python docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/probe/margins_and_duplicates.py   # from the root, after tools/bake-atlases.sh
uv run python docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/probe/unnamed_members.py   # the members no src/**/*.gd names: 20 of 476, all _b frames
godot --headless --path . --script docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/probe/margin_check.gd
```
(`split_probe.gd` reads the pages `trim_probe.gd` wrote, so it runs second, with the same `ATLAS_PROBE_OUT`.)

## The desktop web reading, release against debug template

| round | release boot lines (ms) | debug boot lines (ms) | 1-minute load before (8 cores) |
|---|---|---|---|
| 1 | 50, 47 | 52, 58 | 11-15 |
| 2 | 38, 51 | 59, 59 | 11-12 |
| 3 | 53, 54 | 58, 52 | 22-26 |

Release: 38-54 ms, median 50.5, mean 48.8 (6 boots). Debug: 52-59 ms, median 58, mean 56.3 (6 boots). Ten pages in each
(the parent page of the run, mother or father, is one of them). The day starts 1.7-2.2 s after launch on the release build
(`day 1 started in` 1737-2215 ms) and 2.3-3.0 s on the debug one, so the pages are about 2.5 % of the release boot. On
the debug boots the events page reads 26.7-30.4 ms (median 29.9) of the 52-59 ms line, about half.

## The events page

The page holds 476 members at 84.9 % fill (the packer, MaxRects over every candidate width, is already tight). What is
left is inside the members: 22.8 % of the members' area is transparent margin, and 24 members repeat another member's
pixels exactly. Repacked with the game's own packer, 40 interleaved decodes each, two runs:

| variant | members | page | RGBA MiB | decode median, run 1 | run 2 |
|---|---|---|---|---|---|
| now | 476 | 810 x 1127 | 3.48 | 14.1 ms | 13.0 ms |
| each member trimmed to its opaque box | 476 | 800 x 999 | 3.05 | 13.8 ms | 12.8 ms |
| identical members stored once | 452 | 902 x 988 | 3.40 | 13.7 ms | 12.9 ms |
| both | 447 | 1134 x 661 | 2.86 | 13.6 ms | 12.4 ms |

The decode is the whole of the cost (texture creation from the decoded image is 0.00 ms in a headless engine). Its time
does not follow the pixel count: 18 % fewer pixels read 3.5-4.6 % faster, because a lossless decoder spends its time on the
coded content and a transparent margin codes to almost nothing. A trim also needs `AtlasTexture.margin` in
`AtlasLibrary.region()` and in every reader of a region's rectangle, and `AtlasTexture.get_image()` ignores a margin
(`margin_check` in `probe/probe-output.txt`: size 16 x 16, image 10 x 10), so a reader of it would change what it reads
without a test noticing. Not built.

**Retained.** The raw boots of both templates with each round's machine reading, the probe scripts and their output
(28 files, about 100 KB). `probe/probe-output.txt` is condensed: the scripts' result lines copied from their output, without the engine banner, plus `margin_check.gd`'s one line (the script is retained beside it). The raw boots were arranged from `run-web-boots.sh`'s output, which writes `<template>-<round>/boot-<n>.txt` and `machine-<template>-<round>.json`, into `web-<template>-template/round-<round>-boot-<n>.txt` and `machine-round-<round>.json`. Not retained: the exports and the repacked probe pages, which the scripts regenerate.
