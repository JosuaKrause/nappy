# The graffiti's eight regions on the atlas pages

`regions.png` is the eight pictures of the resistance's graffiti (`art/graffiti/*.svg`) as the baked
`buildings` and `events` pages hold them, cut out by their rectangles in `regions.json` and enlarged
six times in hard pixels on a gray ground. The top row is each sign's outline and fill layer alone,
pure white as the pages hold them (the fill opaque, the outline with its mist at 30% alpha); the bottom row lays the two over each other, tinted with one
of the four color pairs (peach in dark teal) as the game tints a layer when it draws it.

Regenerate it from the checkout root after `tools/bake-atlases.sh`:

```sh
uv run python docs/evidence/amber-plover-graffiti-regions-2026-12-14/regions.py
```

The drawings themselves are the approved ones in `docs/evidence/resistance-graffiti-2026-12-14/layers/`,
copied unchanged.

Baked from the tree at commit 1a42354d1931e942585a3f12267331239387a73b (origin/main when the branch was made) plus the eight files and
their membership lines this folder belongs to, in the default PNG mode.
