# The old page's line of start seconds

**What it shows:** the line a page opened with `?starttimes=1` puts up, and its figures in headless
Chrome on the exported release candidate build, with and without the limits of the move's gate 1.

**Source:** commit `8c2f02df6f03b3f38eb99103ab248e0fec68724f` (`refs/pull/2920/head` holds it), exported with `CHANNEL=rc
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
| no limits, phone on its side (`landscape.webp`) | 852x393, 3x | 13.9 s | 24.0 s | 15.0 s |
| no limits, phone upright (`portrait-top.webp`) | 393x852, 3x | 12.9 s | 22.2 s | 14.0 s |

"Loading screen gone" is read by the measuring script, not by the page's line.

**What it says beside the 53.7 s measured before** (the build v0.29.3-700 of `/rc/`, one run, "until
the loading screen is gone"): the loading screen goes shortly after the city stands and before the day
is planned, so that figure does not hold the day's planning. Under the limits she could walk about
30 s after the loading screen had gone. The two measurements are of different builds, servers and
loads, so their difference is no statement about the game.

**Limits:** no phone's figures, one or two runs each, and the latency of the earlier measurement is not
known. The page's line covers part of the title's name in the phone-on-its-side picture.

**The saved file** of run 1, as the button saved it:

```json
{
 "browser": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/159.0.0.0 Safari/537.36",
 "build": "v0.30.0-rc.11-694-g8c2f02df6 (8c2f02df6)",
 "city_stands_seconds": 63.161,
 "download_bytes": 28806069,
 "download_seconds": 25.055299999997,
 "from_cache": false,
 "schema": "nappy-start-times",
 "schema_version": 1,
 "screen": {"height": 600, "pixel_ratio": 1, "width": 800, "window_height": 720, "window_width": 1280},
 "she_can_walk_seconds": 95.996
}
```
