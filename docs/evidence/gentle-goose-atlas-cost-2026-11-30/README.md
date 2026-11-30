# What the baked atlas pages cost (gentle-goose, measure-what-the-baked-pages-cost)

**Claim.** On the source revision below the nine startup pages (ten in the escape) are read in about 20 ms headless
native, 21-28 ms windowed native (startup 21-26, escape 22-28) and 36-48 ms in a desktop Chrome with the debug build on the stock web template; the
events page is the one that costs (11-15 ms native, 19-25 ms web). Page memory is the pages' RGBA size, 6.0 MiB for
startup and 6.6 MiB for the escape (a web boot holds nine pages and 6.0 MiB too: the page of the parent the run rolled, mother or father, is the ninth).

**Limits.**
- The machine was busy for the whole session (1-minute load 3.3-4.7 on 8 cores, 0.4-0.6 per core, against the quiet
  limit 0.25; another agent's Godot was using about 85 % of a core). A busy-machine run is not comparable with a quiet
  one, so the spreads below include load noise; `machine-*.json` and each file's first line hold the load.
- The run log's page time is the CPU read (image decode and texture creation call). GPU completion is not on any line
  and these runs cannot separate it: headless has no GPU, and a covered or fresh window uploads at its first draw,
  after the line is written. The only hint is the windowed-minus-headless difference (about 5 ms on the boot line).
- The web builds are the debug stock template served by tools/export-web.sh debug, not the custom threadless release
  template (not built here: tools/build-web-template.sh needs its own toolchain pass). Chrome ran headless with
  its default backend (ANGLE over Metal on Apple M2) and with SwiftShader (software), 6 boots each.
- `released after` lines are absent from every run: the boot holds each page for the life of the process and a window of
  4 s or 240 frames never reaches a release.
- No claim is made about the older laptop hitch, and no phone timing.
- Web `seed=1` is not honoured by the query (the log shows a random seed); the pages do not depend on it, except the
  parent page (mother or father) which is rolled by the run; the web tables name the parent page as one row.

**Source revision.** feature-gentle-goose-atlas-cost, merge of origin/main d7e04789e. Godot 4.7.2 stable (macOS arm64).

**Commands.**
```
run-native.sh OUT headless startup 8      run-native.sh OUT headless escape 8
run-native.sh OUT windowed startup 5      run-native.sh OUT windowed escape 5   (--after 4 rig: no focus taken)
tools/export-web.sh debug
node web-boot.mjs --export build/web --browser <Chrome> --query '?telemetry=1&seed=1&nosave=1' --count 6 [--software] --output DIR
```
Every game run carried --no-save. The raw per-boot files are kept (small): `native/`, `web-angle-metal/`, `web-swiftshader/`.

## Against the baseline (M171, tools/decisions.sh M171)

| | baseline (runtime packer, headless) | now (headless, 8 boots) |
|---|---|---|
| startup boot line | 8 pages 7-12 ms, later 9 pages 16-25 ms (events included) and 14-18 ms | 9 pages 19-20 ms |
| events page read | 8.7-10.9 ms, 582 x 936 (2.08 MiB) | 11.6-11.9 ms, 810 x 1127 (3.48 MiB) |
| escape | interior page 4 ms (1948 x 260) | interior 1.0-1.3 ms (428 x 326) |

Real: the events page grew 1.68 times in pixels (2.08 to 3.48 MiB). Not established: any growth of its read. Headless it
reads in 11.6-11.9 ms against M171's 8.7-10.9 ms (6-37 % over that range's edges), and this run was made under load
the M171 record does not state for its own; so the read is on the order of the baseline's and no more is claimed. The
interior page shrank from 1948 x 260 to 428 x 326 and reads in about a quarter of the time. The startup boot line
(19-20 ms) sits inside M171's 14-25 ms range. Noise: a page's repeated headless reads vary by under 0.3 ms except the
escape run's events page (11.5-13.6 ms) and every windowed read (up to 1.5 times wider ranges); the windowed startup boot
line (21-26 ms) overlaps headless (19-20 ms) only at its edge, so the windowed-versus-headless gap is a few ms at most and
is not established under this load. Web reads cost 2-4 times native for every page (boot line 36-48 ms) and are the same
under software and hardware GL in these boots; why is not shown by this data.

## Tables

### native headless-escape (8 boots, 10 pages)
boot line: 20-25 (med 21) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 0.9-1.2 (med 1) |
| stroller | 104 x 66 | 0.03 | 0.2-0.4 (med 0.2) |
| buildings | 570 x 394 | 0.86 | 2.2-3.5 (med 2.3) |
| street_kit | 436 x 260 | 0.43 | 1.1-1.8 (med 1.2) |
| ground | 206 x 240 | 0.19 | 1.1-1.3 (med 1.1) |
| decoration | 144 x 196 | 0.11 | 0.5-0.6 (med 0.5) |
| crowd | 194 x 250 | 0.19 | 0.4-0.5 (med 0.5) |
| events | 810 x 1127 | 3.48 | 11.5-13.6 (med 11.7) |
| interior | 428 x 326 | 0.53 | 1-1.3 (med 1.1) |
| mother | 168 x 242 | 0.16 | 0.9-1.4 (med 1) |

Total 6.55 MiB

### native headless-startup (8 boots, 9 pages)
boot line: 19-20 (med 20) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 0.9-1 (med 1) |
| stroller | 104 x 66 | 0.03 | 0.2-0.2 (med 0.2) |
| buildings | 570 x 394 | 0.86 | 2.2-2.4 (med 2.3) |
| street_kit | 436 x 260 | 0.43 | 1.1-1.2 (med 1.2) |
| ground | 206 x 240 | 0.19 | 1.1-1.2 (med 1.1) |
| decoration | 144 x 196 | 0.11 | 0.5-0.5 (med 0.5) |
| crowd | 194 x 250 | 0.19 | 0.4-0.4 (med 0.4) |
| events | 810 x 1127 | 3.48 | 11.6-11.9 (med 11.7) |
| mother | 168 x 242 | 0.16 | 1-1.1 (med 1) |

Total 6.02 MiB

### native windowed-escape (5 boots, 10 pages)
boot line: 22-28 (med 27) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 1.1-1.4 (med 1.4) |
| stroller | 104 x 66 | 0.03 | 0.3-0.3 (med 0.3) |
| buildings | 570 x 394 | 0.86 | 2.4-3.1 (med 3) |
| street_kit | 436 x 260 | 0.43 | 1.2-1.6 (med 1.6) |
| ground | 206 x 240 | 0.19 | 1.1-1.5 (med 1.4) |
| decoration | 144 x 196 | 0.11 | 0.5-0.7 (med 0.7) |
| crowd | 194 x 250 | 0.19 | 0.5-0.6 (med 0.6) |
| events | 810 x 1127 | 3.48 | 12.2-15.5 (med 15.3) |
| interior | 428 x 326 | 0.53 | 1.2-2.3 (med 1.5) |
| mother | 168 x 242 | 0.16 | 1-1.3 (med 1.3) |

Total 6.55 MiB

### native windowed-startup (5 boots, 9 pages)
boot line: 21-26 (med 25) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 1.1-2.5 (med 1.3) |
| stroller | 104 x 66 | 0.03 | 0.3-0.8 (med 0.3) |
| buildings | 570 x 394 | 0.86 | 2.4-3.4 (med 2.7) |
| street_kit | 436 x 260 | 0.43 | 1.2-1.7 (med 1.3) |
| ground | 206 x 240 | 0.19 | 1.1-1.5 (med 1.2) |
| decoration | 144 x 196 | 0.11 | 0.5-1.1 (med 0.6) |
| crowd | 194 x 250 | 0.19 | 0.5-1 (med 0.5) |
| events | 810 x 1127 | 3.48 | 12.2-15.3 (med 12.9) |
| mother | 168 x 242 | 0.16 | 1-1.8 (med 1.2) |

Total 6.02 MiB

### web-angle-metal (6 boots, 9 pages each; the parent page was the mother in 2 boots and the father in 4)
boot line: 36-47 (med 44) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 4.1-5 (med 4.5) |
| stroller | 104 x 66 | 0.03 | 0.7-1 (med 0.8) |
| buildings | 570 x 394 | 0.86 | 4.4-5.6 (med 5.2) |
| street_kit | 436 x 260 | 0.43 | 2.3-3 (med 2.7) |
| ground | 206 x 240 | 0.19 | 1.9-2.5 (med 2.3) |
| decoration | 144 x 196 | 0.11 | 1.1-1.4 (med 1.3) |
| crowd | 194 x 250 | 0.19 | 0.9-1.2 (med 1.1) |
| events | 810 x 1127 | 3.48 | 19.1-24.9 (med 23.2) |
| parent page (mother or father) | 168 x 242 | 0.16 | 1.7-2.3 (med 2) |

Total 6.02 MiB per boot

### web-swiftshader (6 boots, 9 pages each; the parent page was the mother in 4 boots and the father in 2)
boot line: 37-48 (med 43) ms

| page | size | RGBA MiB | read ms |
|---|---|---|---|
| ui | 392 x 392 | 0.59 | 4-5.3 (med 4.6) |
| stroller | 104 x 66 | 0.03 | 0.7-0.9 (med 0.8) |
| buildings | 570 x 394 | 0.86 | 4.5-5.8 (med 5.3) |
| street_kit | 436 x 260 | 0.43 | 2.4-3.1 (med 2.8) |
| ground | 206 x 240 | 0.19 | 2-2.5 (med 2.3) |
| decoration | 144 x 196 | 0.11 | 1.2-1.5 (med 1.3) |
| crowd | 194 x 250 | 0.19 | 1-1.2 (med 1.1) |
| events | 810 x 1127 | 3.48 | 19.8-25.4 (med 23) |
| parent page (mother or father) | 168 x 242 | 0.16 | 1.9-2.3 (med 2.1) |

Total 6.02 MiB per boot

