# snowy-koala: men pop out of a vehicle, and look at the one they are after

Evidence for the record snowy-koala. The player found the growing out of a car odd and asked to try popping in and out in
front of it, and said that the man should look at his victim (inbox #2329 in pebbly-otter).

**Claim.** With the modelled van and its sliding door, a man is beside the open door whole from one frame to the next and
gone the same way, a passer-by he brings back with him; and he looks at the one he is after from that first frame, and
runs the way he looked.
**Limits.** The new van, its door and the modelled guard are not in the game at these revisions: they are exchanged for the recording, as in
`brisk-toad-unmarked-van-sequence-2026-12-14`, whose README says what else of a scene is set up. One street, the van
heading east, its door toward the viewer. The far side is not shown. Her walk is a script.

## The clips

Old on the left, new on the right, at the size on screen and at the game's speed, 30 pictures a second, with no loss. Old
is the game at the old revision below with that folder's exchange; new is this change's game with the same exchange and
`pop-in-and-out.patch` over it. Both start from the same recipe. The crowd is the day's own, not doubled.

- `passer-by.webp`, `passer-by-moments.png` (old above, new below): day 8. Old, the policeman grows out of the door, raises his
  hand looking at her and then runs down the screen at a man; new, he is there, looks down the screen at that man, who
  is still below the picture's edge, turns with him as he walks up, and runs at him. Back at the van the two are gone together.
- `her.webp`: day 11, the guard comes for her. He looks at her in both.
- `shaken-off-getting-in.webp`, `shaken-off-getting-in-moments.png`: day 11, she has run, and he gets in alone.
- `raised-hand.png`: the raised hand in the eight ways a man can face, clockwise on the map's compass from south by way of
  east: the modelled policeman, and below him the guardsman as the game has him today.

## Every frame near a door looked at

- The man's first frame in the new runs is 203, the one before has the open door and nobody; his last is 300 in `passer-by`
  and 408 in `shaken-off`, and the frame after has the open door and nobody, no shadow and no rim.
- The glow round him comes up over 0.3 seconds from his first frame, white before it is yellow, as every glow does. The van's own
  has faded just before, so on frames 202 and 203 nothing glows.
- The raised hand shows in all eight ways, for both men.

**What still looks odd.**
- He stands over the door he came out of, so its opening is seen only before he is there and after he is gone.
- He is gone in the middle of a stride, his side to the viewer, as he reaches the place he got out at; he does not turn to the door.
- His hand is up on his first frame: no frame shows him lift it.

The new runs are 0.35 seconds shorter before he runs, and shorter again at the end: the time the growing and the shrinking took.

## Making it again

Source revisions: old `ca531d3d2a9bd24cb2c6321ab5d27688b9044460`, new `1c51a9c390a9b06c3a0b974c72480ace694b1da6`, held by `refs/pull/2341/head`. Blender 5.2.5 LTS with
no window, Godot 4.7.2 with a window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/snowy-koala-men-pop-out-of-vehicles-2026-12-14
VAN=docs/evidence/brisk-toad-unmarked-van-sequence-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $VAN/render_van.py -- \
    --out "$SCRATCH/van" --door right --way east
blender --background --factory-startup --python-exit-code 1 --python $VAN/render_guard.py -- --out "$SCRATCH/guard"
git worktree add --detach "$SCRATCH/old" ca531d3d2a9bd24cb2c6321ab5d27688b9044460
git worktree add --detach "$SCRATCH/new" 1c51a9c390a9b06c3a0b974c72480ace694b1da6
for run in old new; do
    uv run python $VAN/exchange.py --van "$SCRATCH/van" --guard "$SCRATCH/guard" --game "$SCRATCH/$run"
done
git -C "$SCRATCH/new" apply "$PWD/$HERE/pop-in-and-out.patch"
for run in old new; do
    (cd "$SCRATCH/$run" && tools/bake-atlases.sh && tools/check.sh)
    for scene in passer-by her shaken-off; do
        mkdir -p "$SCRATCH/frames/$run/$scene"
        godot --path "$SCRATCH/$run" --resolution 1280x720 --write-movie "$SCRATCH/frames/$run/$scene/f.png" --fixed-fps 60 -- \
            --recipe "$PWD/$HERE/recipes/$scene.json" --recipe-mode scripted --player-view --no-focus-pause --no-save
    done
done
tools/svg-preview.sh --scale 4 --out "$SCRATCH/guards" art/checkpoints/guard_alert_*.svg
uv run python $HERE/clips.py --frames "$SCRATCH/frames" --guards "$SCRATCH/guards" --police art/illustrated/policeman
```

`her` ends with exit code 1, since the lost day stops the script before its last step.

- `pop-in-and-out.patch`: what is taken out of the exchange, the growing and the shrinking; the door still slides open before he is
  there and shut after he is gone.
- `recipes/`: that folder's three scenes with the day's own crowd.
- `clips.py`: the clips, the strips and the sheet of hands.
