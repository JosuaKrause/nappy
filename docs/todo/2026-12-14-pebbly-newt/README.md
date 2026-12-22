priority: now
after: 2026-12-14-sandy-penguin

# pebbly-newt — The intro rests, then moves the camera slower · filed 2026-12-14

**The player's words** (the playtest file is `docs/playtests/2026-12-14-woolly-elk.md`). Direct quote: "one note on the intro. after the fade in take a brief pause before moving the camera. and move the camera a little bit slower so the player has the chance to absorb what they're seeing" (inbox #2355 in woolly-elk). Of when the tutorial's updates come, direct quote: "yes, tutorial updates come after city scale" (inbox #2356 in woolly-elk).

**The player asked again, a week later** (inbox #2493 in mossy-lark), direct quote: "the intro sequence timing is still off. is that work item queued? (rest longer on the park, move the camera more slowly)". The request is this entry's, queued and not yet built; the further word on the same note, that the travel's speed is fixed and not its time, is filed as the entry tall-penguin ("the intro's camera travels back at a fixed speed"), which waits on this one.

**And again after playing the trial of the bigger city** (the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`), direct quote: "the park fade in is still too short -- you are measuring the 2s from after the fade finished?" (inbox #2566 in fluffy-koala). Read as: the rest on the park is too short, and it has to be counted from the moment the picture has faded in all the way, never from the shot's start. The answer to the question is no: on `main` the rest is 1 second counted from the shot's start, and the 2 seconds after the fade are this entry's, still to be built.

**Read as:**
- The intro is the opening shot: the camera rests on the park, then travels back to her. After the picture has faded in, the camera does not move at once but waits a brief moment, and then it moves a little slower than it does.
- The player's reason is that the player can take in what they see.
(The assistant's reading, not the player's words.)

**Context.** Today `REST_SECONDS` is 1.0 and `TRAVEL_SECONDS` is 5.0 in `src/day/opening_shot.gd`: the seconds the camera rests on the park and the seconds the whole way back takes. The rest counts from the shot's start, and the fade in belongs to what wraps the shot (the class's own doc says so). The entry follows the city's scale because the player's "yes, tutorial updates come after city scale" (inbox #2356 in woolly-elk) puts the intro and the tutorial after it.

**Items.**
1. [a-pause-after-the-fade-and-a-slower-camera.md](a-pause-after-the-fade-and-a-slower-camera.md).

**The band `now`**: a note from playing, and the player named no band (olive-koala 11). That the intro waits for the city's scale is the filer's reading of "tutorial updates" as covering the intro, open to the player's overturn.

**Proposed, not asked for:** a rest of 2 seconds after the fade in ends, the orchestrator's pick, open to the player's overturn; the player named no length. The travel is tall-penguin's: the player said "the travel time shouldn't be fixed -- the speed should be" (inbox #2493 in mossy-lark) of the 7 seconds this entry proposed.
