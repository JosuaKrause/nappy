# The picture behind a lost day's screen, before and after her camera is handed back

Where: commit a6299605658aa25c63d19c129227814bfc583465 (`loss-after.png`), and the same tree with
the one `make_current()` call of `CameraHandover.retire()` taken out (`loss-before.png`).

Why: the change is visible behind the lost day's summary. Before, the picture keeps the loss beat's
framing (zoom 2.5) until the next day; after, it shows her own view (zoom 2), which is what
`docs/MECHANICS.md` says goes back under the summary.

How: a windowed debug boot, `--seed 4242 --day 3 --player-view --no-save --no-telemetry`, the
day lost by announcing a car strike, so no cause stands in the picture, and the viewport saved half
a second after the summary came up. The script that drove it was temporary and is not committed.

Limits: two stills of one loss on one seed; they show the framing and nothing about motion.
