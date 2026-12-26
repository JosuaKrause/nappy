# snowy-koala: the men out of the van in the game of 2026-12-26

Evidence for the record snowy-koala, filmed in the running game with nothing exchanged.

**Claim.** The man an unmarked van lets out on the side toward the viewer is there whole from one picture to the next and
gone the same way, with the passer-by he takes; and from his first picture he looks at the one he is after, a passer-by
or her, and then runs the way he looked.
**Limits.** The van is the old drawing, smaller than the models beside it, because the modelled one is not in the game;
its door is drawn open all the time. The policeman, the guard, the walkers, she and the street are the game's models.
The held passer-by is still hand-drawn. One street running across for each clip, the man on the near side. Her walk is a
script.

- `passer-by.clip.webp`: day 8, the policeman takes a passer-by; before on the left, after on the right. Before, he raises
  his hand with his back to the viewer, toward her, and then runs the other way at the walker coming up on the left.
  After, he looks at that walker from his first picture. She stands on the right and he is not after her. The two walk back and
  are gone in one picture, and the van drives on.
- `her.clip.webp`: day 11, the guard comes for her, after only, since he looks at her before the change too. It ends as he
  reaches her.

Looked at picture by picture round the van: in the first scene he is there whole at picture 167 and both are there last at
324; at 166 and 325 there is the van alone, with no rim and no shadow of theirs. A third run, not kept, had her run off
(`"walk": "1w8.2p0.6W10p"` in `her.json`): he gives up, walks back and is gone at the van alone.

## Making it again

After is `ae728ab6fd342296f9478acfc8eeed4a6ecc78bf`, held by `refs/pull/2341/head`; before is main at
`33a9ebefa9d8564d0fb72ad1f43db90610ed9c7f`. Godot 4.7.2 with a window, in a checkout of each:

```sh
godot --path . --resolution 1280x720 --write-movie FRAMES/f.png --fixed-fps 60 --disable-vsync -- \
    --recipe passer-by.json --recipe-mode scripted --player-view --no-focus-pause --no-save
uv run python beside.py --left BEFORE --right AFTER --out BOTH --from 120 --to 360 --box 60 170 790 582
uv run python cut.py --frames BOTH --out passer-by.clip.webp --from 120 --to 360 --box 0 0 1466 412 --quality 75
uv run python cut.py --frames HER --out her.clip.webp --from 420 --to 594 --box 280 0 1280 460
```

`cut.py` is the one in `docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/`. The clips run at the game's own
pace: every third of 60 pictures a second, 50 ms each. In `passer-by.json` the game itself sends the van down her lane
(`route_bag`); in `her.json` the recipe places it, in the shape four done tasks give it. The run of `her.json` ends with exit
code 1, since the lost day stops the script.
