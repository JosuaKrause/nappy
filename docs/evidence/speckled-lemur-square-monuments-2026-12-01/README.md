# speckled-lemur: a quiet square's statue or fountain

**What this shows.** The two drawings a quiet square now has at its centre, one per square, which
of the two rolled from the city's seed (`CityGenerator._raise_the_monument()`), and the footing
each stands on: the 26px circle her body is stopped by (`Prop.MONUMENT_FOOTING_RADIUS`), drawn as
the base's own ground circle, and the two by two tiles the map records as solid
(`CityGenerator.MONUMENT_FOOTING_TILES`, laid by `CityMap.index_posts()`).

- `options.png`: the drawings alone, lettered for the review question: A the statue, B the
  fountain, on the quiet square's own paving at 3x with a park tree (`art/props/tree_a.svg`) for
  scale, and the same at native size below.
- `footing.png`: the same 3x row with the footing traced over it, red the body's circle and
  yellow the four tiles round the square's centre; the centre stands on a tile corner as it does on
  every square.

- `in-game-statue-seed73.png` and `in-game-fountain-seed73.png`: gameplay stills on seed 73,
  day 1, of the city's two quiet squares, one with each, cropped to the square from the 1280x720
  frame (x 380 to 900, y 100 to 660). She was stood just north of each and walked south into the
  base for a second: the pram rests against the base's north side, and the figure and the jet are
  drawn over her, since she stands behind them.

**Limits.** The sheet's two pictures are source renders composed on the paving tile, not gameplay frames: they
show the drawings and where the footing lies on them, not the game's lighting, the crowd, or her
walking round a base. A still shows one frame: it proves where she stood and what was drawn over her then, not how
walking round a base feels. Whether the drawings read right is the player's to judge.

**How they were made.** The stills, at the branch's commit c0342c87d, with no other windowed Godot
running, each then cropped as above:

```sh
tools/shot.sh /tmp/still-statue.png 4 --seed 73 --spawn statue --walk 1s --invincible
tools/shot.sh /tmp/still-fountain.png 4 --seed 73 --spawn fountain --walk 1s --invincible
```

`--invincible` keeps the day running for the capture and puts `INVINCIBLE` on the HUD, outside
the crop. The sheet, at the branch's commit cd969a7bf and after:

```sh
tools/svg-preview.sh --out /tmp/sheet --scale 1 --scale 3 art/props/statue.svg \
    art/props/fountain.svg art/props/tree_a.svg art/tiles/quiet_square.svg
uv run python docs/evidence/speckled-lemur-square-monuments-2026-12-01/make-sheet.py /tmp/sheet \
    docs/evidence/speckled-lemur-square-monuments-2026-12-01
```

`make-sheet.py` is kept beside its output so the pictures can be made again from the SVGs.
