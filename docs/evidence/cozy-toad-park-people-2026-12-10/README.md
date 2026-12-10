# cozy-toad, the park's people: the figures

Evidence for the queue entry cozy-toad's last item, the park has people from the opening shot on
(`docs/todo/2026-12-09-cozy-toad/people-in-the-park.md` while it is open; its record once built).

## The first attempt (`figures-first-attempt@2x.png`, `@4x.png`)

**Claim.** The three still figures drawn for a park's people, each as the game draws it (the
near-white coat layer multiplied by one of the crowd's coat colours, `Palette.COATS`, the outline
included, with the untinted trim layer above it), beside the crowd's own walker in its front view, on
the park's grass at their own sizes: a standing person holding a paper cup (twice, once mirrored),
an elder seated on a bench (twice), and three children with their arms up beside the playground's
swing frame on its sand, and a park tree. `@2x` is the game's own zoom; `@4x` is for reading the
joins.

**Limits.** A source preview, not a capture of the game: no shadow (the game casts one under each
figure from the shadow page), no light level, no camera. The coats were picked by hand from the
palette, where the game rolls one from the city's seed. It says nothing about where the figures stand
in a park.

**Source.** `art/props/park_{sitter,stander,child}_{body,trim}.svg` at the commit that adds this
folder (`c4cc7ff69`); the pictures stand under `art/crowd/` now, on the crowd's atlas page, and the
seated person's bench is a picture of its own (`art/crowd/park_bench.svg`) drawn under the coat, so
`compose_sheet.py` composes them from there; the crowd walker `art/crowd/walker_front_{body,trim}.svg`, `art/props/swing_frame.svg` and
`art/props/tree_a.svg` from the same commit.

**Command**, from the repository root, into a fresh scratch directory:

```sh
python3 docs/evidence/cozy-toad-park-people-2026-12-10/compose_sheet.py "$SCRATCH/sheet.svg"
tools/svg-preview.sh --out "$SCRATCH/out" --scale 2 --scale 4 "$SCRATCH/sheet.svg"
```

`compose_sheet.py` says how each layer is tinted and placed. `tools/art-defect-check.py` on each
file's own raw render (`--scale 2`) reports the head touching the canvas top and the feet its bottom,
as the crowd walker's own pictures do (the feet anchor is the canvas's bottom row), a sleeve touching
the standing person's canvas side, as the walker's hands do, and three flat colours from outside the
crowd's and the swing frame's pictures: the bench's wood (the café table's `#9c8a72` family), the
child's hair (the park tree's trunk, `#5b4433`) and the standing person's trousers (the café table's
`#5c5248`).
