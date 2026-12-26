# The old page's line of start seconds

**What it shows:** the line a page opened with `?starttimes=1` puts up, and its figures in headless
Chrome on the exported release candidate build, with and without the limits of the move's gate 1.

**The pictures** are of commit `efcba9668059e7e6f1102966c985aaaf4443b550` (same export command, served
uncompressed, no limits; the phone shapes with touch and two device pixels to one):
`667x375-title.webp`, `375x667-title.webp`, `844x390-title.webp` and `1280x720-title.webp` show the
line on the title, and `667x375-play.webp` the walk after the title's middle button, the line gone.
At each of the four shapes a point on the line's words met the game's canvas and a point on "Save
figures" the button. The line ended 31 px from the top of the page at 667x375, 844x390 and 1280x720,
and 73 px at 375x667; the title's buttons begin below that.

**Source:** commit `8c2f02df6f03b3f38eb99103ab248e0fec68724f` (`refs/pull/2920/head` holds it and the pictures' commit), exported with `CHANNEL=rc
tools/export-web.sh`, served from the same computer with the engine's and the game's files gzipped.
Chrome 159 headless with its graphics drawn by the processor, the cache off, the counter's script
blocked. The limits where named: 10 Mbit/s each way with no added latency, and the processor slowed
four times (Chrome's own emulation).

**The computer was busy:** a load average of about 20 to 30 on 24 cores, from other builds running
beside it, so every figure here is higher than a quiet computer's would be.

| Run | Window | City stands | She could walk | Loading screen gone |
|---|---|---|---|---|
| limits, run 1 | 1280x720 | 63.2 s | 96.0 s | 65.5 s |
| limits, run 2 | 1280x720 | 64.9 s | 97.8 s | 66.4 s |
| limits, without the word | 1280x720 | not shown | not shown | 69.3 s |
| no limits | 1280x720 | 9.9 s | 17.6 s | 10.8 s |
| no limits, phone on its side | 852x393, 3x | 13.9 s | 24.0 s | 15.0 s |
| no limits, phone upright | 393x852, 3x | 12.9 s | 22.2 s | 14.0 s |

"Loading screen gone" is read by the measuring script, not by the page's line.

**What it says beside the 53.7 s measured before** (the build v0.29.3-700 of `/rc/`, one run, "until
the loading screen is gone"): the loading screen goes shortly after the city stands and before the day
is planned, so that figure does not hold the day's planning. Under the limits she could walk about
30 s after the loading screen had gone. The two measurements are of different builds, servers and
loads, so their difference is no statement about the game.

**The table's runs** are of the commit under **Source**, whose line was larger and stayed up in play;
the two moments are read by the same code in both.

**Limits:** no phone's figures, one or two runs each, and the latency of the earlier measurement is not
known. No iPhone or Safari was tried.

**The saved file** of run 1, as the button saved it:

```json
{
  "browser": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/159.0.0.0 Safari/537.36",
  "build": "v0.30.0-rc.11-694-g8c2f02df6 (8c2f02df6)",
  "city_stands_seconds": 63.161,
  "download_bytes": 28806069.0,
  "download_seconds": 25.055299999997,
  "from_cache": false,
  "schema": "nappy-start-times",
  "schema_version": 1,
  "screen": {
    "height": 600.0,
    "pixel_ratio": 1.0,
    "width": 800.0,
    "window_height": 720.0,
    "window_width": 1280.0
  },
  "she_can_walk_seconds": 95.996
}
```
