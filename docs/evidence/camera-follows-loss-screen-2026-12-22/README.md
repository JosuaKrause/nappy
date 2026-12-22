# The picture behind a lost day's screen

Where: commit 9cafbd5f42a685cb8184f5495256ea2a40053037.

Why: her camera is handed back after a lost day only when the next walk starts, so that the loss
beat's framing (zoom 2.5) stays behind the summary. This still shows that it does.

How: a windowed debug boot, `--seed 4242 --day 3 --player-view --no-save --no-telemetry`, the
day lost by announcing a car strike, so no cause stands in the picture, and the viewport saved half
a second after the summary came up. The script that drove it was temporary and is not committed.

Limits: one still of one loss on one seed; it shows the framing and nothing about motion.
