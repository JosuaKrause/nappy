# brisk-toad: the unmarked van's whole scene, with a passer-by and with her

**The scene is set up, and then it is played by the game.** A scene recipe puts the van and her on the street, so the badge
that in play warns of the van at the screen's edge, for a second before it comes, is missing here. The recipe also doubles the
crowd, 84 walkers where the day has 42, and spreads it evenly along the sidewalks, and it has none of the day's other
events. A street in the game is emptier than these, and the van does not come unannounced.

Evidence for the vehicles of the events in the queue entry brisk-toad. The player said yes to the modelled unmarked van and
asked for "a full sequence with random person and with the player" (inbox #2313 in bouncy-beaver). Nothing here is in the
game, in `art/` or on an atlas page.

**Claim.** The modelled van carries its whole scene, its door shut while it drives and sliding while it stands, its wheels
turning, with the modelled policeman or guard as the man it lets out. Each clip is one run of the game's own code from
such a start, at a fixed seed and day, recorded frame by frame: what the van, the man and the people do from then on, the
traffic light, the glow round a danger, the arrow and the lost day's screen are the game's. The pictures of the van and the
guard, the door's moments and the man's way through the door are exchanged for the recording and are not.
**Limits.** One street, the van heading east with its door toward the viewer; no other heading's open door was recorded. The
camera stands still, where in play it follows her, and both meters are cut off. She walks by a script, not by a player. The
sound and the blackout were not tried.

## The clips

At the size on screen and at the game's speed, 20 pictures a second (the gray picture at the end of `her.webp` 5 a second),
the colors cut to fewer than 200; the strips have them all. Sizes and distances in this file are in the game's own pixels,
of which each is two by two on the screen.

- `passer-by.webp`, `passer-by-moments.png`: **day 8, with a passer-by.** The van drives up, stops and slides its door open; the
  policeman gets out, raises his hand for a second, runs at a man coming over the crosswalk, takes hold of him and walks him
  to the van; he is gone at the door first and the policeman after him; the door slides shut and the van drives off, waiting
  for a red light on its way.
- `her.webp`, `her-moments.png`: **day 11, with her.** The same until the hand is up, with the guard, who is the man from day 9
  on. He comes for her, she walks away from him, he has her, and the game ends the day: the gray picture and "The van door
  opened. Nobody saw where I went."
- `shaken-off.webp`, `shaken-off-moments.png`: **day 11, she runs.** He gives up, walks back and gets in, the door slides shut
  and the van drives on.
- `far-side-moments.png`: day 11 with her on the other sidewalk, for what the far side looks like: the van hides its
  open door, and not the man.

## What is the game's and what is added

| The game's | Added for the clips, a proposal for the build unless it says otherwise |
|---|---|
| The van is sent ahead of her, its badge at the screen's edge for a second first | The recipe puts it on the street, with no badge. For the recording alone |
| 42 walkers, spread as the day spreads them, and the day's other events | 84, spread evenly, and no other event. For the recording alone |
| The van stops dead where it sees her (and, below the hunting rung, a passer-by near its door) | **The door slides open once the van stands**, 0.6 seconds in four pictures and the open one |
| The man stands beside the door on her side, his hand up for a second, then he runs | **He is put down once the door is open**, not as the van stops, and takes 0.35 seconds from the sill to the ground. His second with the hand up starts after that |
| He walks back with the passer-by, or alone once she has shaken him off, and is gone at the door | **They go in at it**: the passer-by first, 0.35 seconds each. Neither is seen passing through the door (below) |
| The van drives on once he is back | **The door slides shut first**, 0.6 seconds |
| The policeman on day 8, the guard from day 9 | The guard is the modelled one the player said yes to (quiet-puffin), in the form the modelled policeman has in the game |
| The held passer-by is today's drawing | At the door he is pressed shorter and darkened, as the man is |

From the van's stop to the man's first running step it is 1 second in the game and 1.95 in the clips, so she has 0.95 seconds
more to get away. **At the door the man is his standing picture, and the passer-by his held one**, pressed shorter and
darkened, since no picture of either bent in a doorway exists: the doorway is 11 by 10 pixels and the man is 43 high.

`exchange.patch` also lets the recording go on for 4 seconds over the lost day's screen, where a scene recipe otherwise ends
as the game pauses.

## Every frame looked at

- **Two things jump, both the recording's and not the game's.** In `her.webp` at 5.3 seconds the whole street jumps 200 screen
  pixels to the left and 40 up as the gray picture comes up: the recording's camera stands beside her, and the lost day's goes
  to her at once. In play it is on her already. In `passer-by.webp` from 10.2 seconds two darker lines come up on the van's
  roof from one picture to the next: its ribs, there all the time, which the cut in colors hides until then.
- **Nobody is seen passing through the door.** From 5.15 to 5.4 seconds of `passer-by.webp` the passer-by shrinks to under half
  his size beside the policeman's neck, his face to the viewer, at the roof's lower edge over the doorway, and the last of him
  vanishes there. The man's smallest picture is 18 high before a doorway of 10, so a dark figure stands over the roof's edge and
  is gone, or there, from one picture to the next.
- Nothing else pops, floats or jumps in the three clips. The wheels turn while the van drives and stand while it stands, and
  the body rises and falls over them by a pixel.
- **The shadow is the shut van's** with the door open too. It falls to the west and the open door slides along the body, so
  no difference is seen.
- **The man covers the door and most of the van** from the moment he is out. The door is seen open before he comes and after
  he has gone.
- **On the far side the man is not hidden and looks wrong.** He stands 23 pixels from the van's middle, which is the roof's far
  edge on the screen, so he seems to stand on the roof, and he grows there out of nothing. He has to come out from behind the van.
- **The glow round a danger is off for about 3 frames** between the van's, which fades while the door slides, and the man's.
- **The van stops and starts without slowing**, from 130 pixels a second to none in one frame. That is the game's.
- **The policeman and the guard are lit and lined like the crowd's walkers, the held passer-by is not**: he is still hand-drawn.

## Making it again

Source revision: the game is the one at `b4aaa8aa8a8357c52dcc8e099d8907c35a8657cb`. The van's model is `unmarked_van.py` in
`brisk-toad-blender-unmarked-van-2026-12-14`, at `674337a640395eedeb3c230715d68521f4519da4`. Blender 5.2.5 LTS,
with no window; Godot 4.7.2. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-unmarked-van-sequence-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $HERE/render_van.py -- \
    --out "$SCRATCH/van" --door right --way east
blender --background --factory-startup --python-exit-code 1 --python $HERE/render_guard.py -- --out "$SCRATCH/guard"
git worktree add --detach "$SCRATCH/game" b4aaa8aa8a8357c52dcc8e099d8907c35a8657cb
uv run python $HERE/exchange.py --van "$SCRATCH/van" --guard "$SCRATCH/guard" --game "$SCRATCH/game"
(cd "$SCRATCH/game" && tools/bake-atlases.sh && tools/check.sh)
for scene in passer-by her shaken-off far-side; do
    mkdir -p "$SCRATCH/frames/$scene"
    godot --path "$SCRATCH/game" --resolution 1280x720 --write-movie "$SCRATCH/frames/$scene/f.png" --fixed-fps 60 -- \
        --recipe "$PWD/$HERE/recipes/$scene.json" --recipe-mode scripted --player-view --no-focus-pause --no-save
done
uv run python $HERE/clips.py --frames "$SCRATCH/frames"
```

The game needs a window, a virtual one included. `her` and `far-side` end with exit code 1, since the lost day stops the script
before its last step. Without `--door` and `--way` the first command renders both doors sliding in every direction that shows
them, which the patch draws too and no clip here needs.

- `render_van.py`: the van's pictures from its model, the door sliding and the wheels in three steps.
- `render_guard.py`: the guard's and his long shadows, from his model.
- `exchange.py`, `exchange.patch`: the pictures and the code put into a checkout that is thrown away.
- `recipes/`: the four scenes, each with its day, seed, street and her steps.
- `clips.py`: the clips and the strips from the frames.

Footprint: 17 files, 3.9 MB.
