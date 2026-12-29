# The start on a slow line, with nothing that says it loads (merry-rabbit, inbox #3107)

**What it shows:** `the-start-at-2-mbit.webp`, six stills of one start on a line of 2 Mbit/s, left to right, in seconds
since the page was opened: 13.2, 16.0 and 20.7 the street behind the title as its pictures come in, with no word about
it; 25.5 the title, all of it together; 34.2 the park as the fade lifts, after a press at 30.9; 37.3 the view resting there.

**What it does not show:** a phone, a graphics card (the processor drew it) or a real line. The seconds are those of one
start on a busy machine.

**Where it comes from:** the page of 9a0aafa6557c5074a8275363957fda574e76fed8 (refs/pull/3120/head), built with
`NAPPY_CHANNEL=rc tools/game.sh page`, in a headless Chrome at 640 by 360, the city 4242. The page was served by
`servePage()` of `game/crates/the-game/page/serve.mjs`, the line held by Chrome's own
`Network.emulateNetworkConditions` (2 Mbit/s down, 60 ms), a still kept about every second and six of them laid side by
side, the rest left out as more of the same.
