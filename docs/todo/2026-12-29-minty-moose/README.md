priority: next

# minty-moose — A run and the trailer are recorded from the game in Rust · filed 2026-12-29

**What the player gets:** a video of any walk a script plays, to watch and judge, and the trailer rendered again from the new game, each by one command. Both exist for the old game alone (`tools/record.sh`, `tools/trailer.sh`) and go with it; they stay in the tag `last-godot`.

**It waits for nothing**, and the old game's code does not wait for it (leafy-quail). The plan of the move says that these tools keep their command and get a new inside (`docs/todo/2026-12-29-leafy-quail/plan.md`, section 12); the review of pull request #3077 found that no item held it.

**The player's words**, direct quotes:

- "for this we need to be able to record a video (one image per frame on a scripted godot and ffmpeg afterwards then delete the raw images). we need to be careful not to directly check in either the images or the video so it should be possible to run by me and I can generate the video myself. so the setting scripts need to produce the same output every time." (PLAYTEST-139 1)
- "same resolution as the game. we can record the game audio so if it ever gets made it will just work." (PLAYTEST-139 10)
- "the automated walking rig -- can we add an option to record there, too? so I can create videos of those runs and review them" · "for you a number is enough to judge them but I want to also be able to see some runs myself" · "no videos should be checked in of course" (PLAYTEST-139 11)
- "if you update the trailer rig make it so the recording can start some time after the movement starts" · "everything should already be in movement when the video starts" · "yeah, it should be a time that can be set" (gentle-marten)

**Read as** (the filer's reading, not the player's words): "a scripted godot" says how the old game was recorded; what is wanted is the video, the same at every render, made by the player with one command.

**The band `next`** is the filer's proposal.

**What there is to build on:** `tools/game.sh burst` steps the new page in a browser without a window and keeps a picture at exact steps of a scripted walk, and `tools/clip.sh --mp4` makes a video of such a folder. It records no sound.

**What there is to go by:** in the tag `last-godot`, `tools/record.sh`, `tools/trailer.sh`, `tools/scene-draft.sh`, `tools/lib_movie_evidence.sh` and the walking rig (`src/dev/route_rig.gd`, `src/dev/route_rig_planner.gd`); on `main`, `tools/trailer/` (the shots and the score) and `scene-recipes/` (the staged scenes).

**Beside it:** leafy-toad (a staged scene is played by hand on the new page, and pictured), which pull request #3077 files, puts a staged scene on the page, and the trailer's shots need that too. tiny-walrus (its item the-trailers-shots-fit-their-scenes) and sunny-lark (its item the-city-trailer-scene-fits-its-time-limit) hold faults of the trailer's shots and scenes.

**Items.**
1. [a-run-as-a-video.md](a-run-as-a-video.md)
2. [the-trailer.md](the-trailer.md)
