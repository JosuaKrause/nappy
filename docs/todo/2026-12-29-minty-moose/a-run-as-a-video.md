# A run as a video

**What the player gets:** one command that takes the words of a run (a seed, a day, a route or a walk) and writes a video of it from the game in Rust: "I want to also be able to see some runs myself" (PLAYTEST-139 11).

**What it takes:**
- The page is stepped picture by picture, so that a slow computer gives the same video as a fast one, and the pictures are deleted once the video is made.
- The game's own resolution, and what a player sees: no debug lines.
- The time at which the recording starts can be set.
- A whole day fits, up to 210 s of play, with the disk's free space checked first, as `tools/record.sh` does.
- The video goes where git does not look.
- The game's sound is recorded where there is any.

**Proposed, not asked for:** the command stays `tools/record.sh` with the words it takes today, and `tools/game.sh burst` stays for short clips.

**Done when** one run is recorded twice and the two videos are the same, and the player has watched one.
