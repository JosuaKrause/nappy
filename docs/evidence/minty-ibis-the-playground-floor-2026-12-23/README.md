# The playground's soft floor, in two ways

Pictures for the item `docs/todo/2026-12-22-minty-ibis/what-a-park-is-given.md`, on the player's words that the playground's floor
"should be crashpad flooring mats or whatever is used for playground floors", now that the sand has a box of its own (inbox #2736).

**Claim.** The floor of an American city's playground, modelled in two ways and laid under the four modelled pieces: square rubber
tiles, and rubber poured in one piece, first in two colors and now in one. Both lie level inside a band of concrete.
**Limits.** The pictures are put together and not captured from a run. Where each piece, she and a lighter tile stand is picked by
hand, her shadow is two plain ovals, and dusk is the game's tint laid over the whole picture.

| Picture | What to compare |
|---|---|
| `large-park-whole.webp` | **A large park as one is laid out, at the game's size**: whether the playground has its place beside the path, and whether the park reads as one |
| `playground-large.webp` | **Its playground, 8 by 6 tiles, on rubber tiles**: whether there is room to walk between swings, slide, seesaw and the large sandbox, and whether the children fit in the sand |
| `small-park.webp` | **A small park with the swings alone, on poured rubber in one color** |
| `mats-or-none.webp` | The poured floor with nothing under the swings and at the slide's end but its light island (A), and with light mats there (B): which of the two looks like a floor made for them |
| `large-park-three-floors-2.webp` | The second attempt, on a large park's playground: whether each piece has its place on the poured floor's islands, and whether the swings' chains show |
| `close-2.webp`, `dusk-2.webp` | The same close and at dusk |
| `large-park-three-floors.webp` | A large park's playground, 7 by 4 tiles, on today's sand and on both floors, twice the game's size: which floor says playground, and whether she stands out from it |
| `small-park-three-floors.webp` | The same for a small park's, 3 by 3 tiles with the swings alone |
| `close.webp` | The swings' corner five times the game's size: seams, grains, mats and the concrete's edge |
| `dusk.webp` | The large one at dusk: whether she and the pieces still stand out |

In the first three every thing that stands is a model of the parks' kit; `layout.py` says where each stands. Of the others, the four
without a number are the first attempt, whose round shape ended under the slide's ladder by chance.

**What real ones have**, from photographs of New York City playgrounds (Hunters Point South, Loreto, Real Good and the one at 174
Street, on Wikimedia Commons; none is kept here): gray or slate tiles two feet square with dark seams, no two quite the same shade,
now and then one of another color, and a flush band of concrete at the edge.

## How it was made

At the commit this folder came after, a320a2a293bd5c65115185eeb01672963c6ae4d1, with Blender on the graphics card:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_play.py -- --out DIR --card
    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_swing.py -- --out DIR2 --card
    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_sandbox.py -- --out DIR2 --card
    uv run python sheet.py --play DIR --out .
    uv run python layout.py --play DIR --out .

`make_play.py` is the model and stands on the ground's (`docs/evidence/sandy-penguin-the-ground-2026-12-19/`); `sheet.py` lays the
pictures with the game's own art, among it the swings of `make_swing.py`. The game's pictures are installed with
`tools/render-models.sh ground park-things`. A park in the game has one floor or the
other by the city's seed (`GroundTiles.play_floor_of()`).

`make_sandbox.py` is the sandbox of 80 by 64 px, two and a half tiles by two, since the player found the first one, 54 by 31, "too small to
have kids playing in them"; three children kneel in it with sand round each. `layout.py` lays its front plank over them, and no
`play_shape_*`: poured rubber has one color, as the player asked. DIR holds what all three make, the shadows under `DIR/shadows/`.

## Tried and left

- **7 by 4 tiles** for the large playground: with the larger sandbox there is no way for the stroller between it and the swings. 8 by 6
  has 50 px between what stands at the top and what stands at the bottom, and the way in from the path leads there.

- **Tiles and mats in slate blue.** The stroller is dark blue, and at dusk, when everything goes bluer, it stood out less. They are a
  neutral gray.
- **Dark mats** under the swings and at the slide's end, the thicker mats many real playgrounds have there. The player found that they
  "look odd. maybe it's because of their color": at the game's size they read as holes. Light ones (B) are quieter, and none at all (A)
  is quieter still, since the light island already marks where feet land. A is what the
  floor has under the swings; at the slide's end the player wants the light mat.
- **Poured rubber with two islands that touch**: between them a dark sliver stayed, which looked like a leaf.
