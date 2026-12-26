# The drawn pictures baked without Godot, beside Godot's bake

**Claim.** The baker in `tools/bake-without-godot/` writes the same `regions.json` as Godot, to the
letter, every picture that is a PNG comes out pixel for pixel, and a picture drawn from an SVG
differs only along its smoothed edges, by amounts that do not show at the game's size.

**Where it came from.** Revision `7212605302c2ae1ee0563674b587c22afd46eaf3`, reachable through
`refs/pull/2925/head`. Godot's side is
`assets/atlases/baked/` as `tools/bake-atlases.sh` wrote it from inputs whose every SHA-256 is that
revision's. The other side and this folder:

```sh
tools/bake-atlases.sh --without-godot
uv run python tools/compare-bakes.py --godot assets/atlases/baked \
    --ours build/bake-without-godot --out <a fresh folder>
```

**Kept.** `summary.txt` (every picture, by kind of source), `table.tsv` (each picture drawn from an
SVG, worst first) and the twenty worst beside Godot's in `worst-01-10.webp` and `worst-11-20.webp`:
Godot's, ours and the difference at the game's size (a sheet pixel twice as large), then the part
that differs most at four times that.

## What differs, and what causes it

A pixel's difference is the largest channel difference of the two over black or over white, of 255.

| Kind | Where | How much | Seen at the game's size |
|---|---|---|---|
| Smoothed edges: two rasterizers measure the share of a pixel a shape covers | nearly every picture drawn from an SVG, strokes most | a line's width along the edge, mostly under 40 | no |
| Two parts of one stroke meeting in a pixel: a bicycle wheel's hub, the tip of a flame or a tail (the cause is our reading) | 10 pictures: the cyclists, the pelican cyclists, the flame, a squirrel | 14 pixels over 64, at most 72, one or two a picture | no |
| The one gradient, the street lamp's light, which `resvg`'s own painter draws | `props/street_lamp_light` | most of its pixels, by at most 2 | no |
| Clip paths and group opacity | no difference of their own found | | no |
| Filters | no drawing has one; the program stops on one | | |

"Seen" is the builder's look at the sheets, not the player's.

## What it took, since `resvg` as it is shows

The first version painted with `resvg`'s own painter (only `crispEdges` read as smooth, as Godot
reads it): 759 pixels over 64 in 175 pictures, and 19 pictures cut to another size. It was visible
in the crosswalk hints, the pause button and the neighbor's yellow band, whose drawings have
rectangles that end between two pixels (`y="17.5"`): Godot snaps an upright rectangle to whole
pixels, `resvg` leaves it soft. The program changed, no drawing did: it paints shape by shape on
`tiny-skia`'s masks, snaps such rectangles, keeps points in 64ths of a pixel, and cuts dashes before
it outlines a stroke (the power station yard's dashes came out as one line until it did).

The constants in `tools/bake-without-godot/src/svg.rs` (how fine the mask, the least coverage that
paints, how closely a stroke follows a curve) were chosen against this bake. The region table is
equal for the drawings there are; a new drawing may be cut a pixel wider or narrower than Godot
would have cut it, which moves places on its page and shows nowhere.

**A fault of the drawings the comparison turned up, carried over as it is:** the fence rail's light
and shade strips (`art/closures/park_rail_along.svg`, 0.7 and 0.6 wide) are in neither bake, so the
game does not show them today.

**Not compared:** the `--svg` bake, of which no Godot result was at hand, and the drawings no page
lists. The program paints every one of those but `art/logo.svg` and `art/icon_stroller.svg`, which
hold text and which it refuses; no bake reads either. Its tests hold both.
