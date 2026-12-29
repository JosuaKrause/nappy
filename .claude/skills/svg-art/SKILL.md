---
name: svg-art
description: Create, revise and visually review the repository's SVG game graphics, including directional variants, grounding and asset integration. Load before editing SVG assets; raster illustration work uses illustrated-png instead.
---

# SVG artwork

**The rules not to miss:**

- **An SVG is the finished asset, and no PNG step follows it**: a conversion waits until the player
  finds a use for one (inbox #927 in tiny-lark). Since then they have asked for the crowd's car, which
  is in the game (inbox #2195 in sandy-yak), and for the crowd's pedestrian (inbox #2197 in
  bouncy-hedgehog), the policeman on foot (inbox #2239 in velvet-ferret) and the parents pushing the
  stroller (inbox #2201 in bouncy-hedgehog), and said yes to the modelled police car (inbox #2242 in
  dappled-kestrel), the modelled robber (inbox #2249 in busy-magpie) and the modelled guard (inbox #2239 in
  velvet-ferret); the pictures of those are rendered and have no SVG.
- **An SVG with a registered PNG is not what the game draws**: the default bake takes the PNG under
  `art/illustrated/svg-transfer/` in its place, so an edit to
  `art/props/tree_a.svg` shows in no build but an `--svg` one until the PNG is made
  again (**illustrated-png**).
- **Look before designing**: the existing SVG, a rendered image of it, and its binding in
  `docs/GRAPHICS.md`.
- **A drawing that is changed is shown beside its earlier version, and an approved one is not redrawn unasked**
  (inbox #3062 in amber-hedgehog; **playtest-feedback**, "A change shows both versions, and what is approved stays").
- **World position, visible bounds and collision are three things.** Art never repairs physics.
- **Whoever lives moves, and some things that do not** (**illustrated-png**, "Whoever lives moves").
- **A side view and an end view are separate drawings**; rotating one does not make the other.
- **Open and inspect every rendered image.** A command that succeeded only wrote a file.
- **A small picture is judged small and blurred** (**cues**, "A small picture is judged small and blurred"; `tools/glance_sheet.py`).
- **A new picture needs its line in `assets/atlases/membership.json`**, or nothing can draw it.
- **A new file under `docs/evidence/` is committed with `git add --sparse <path>`** in an agent's
  worktree, which leaves that folder out.

SVG is the editable source for game graphics: of subject, geometry, pose and placement, for new
directional and state variants, UI and identity assets as well as standing game entities. Where a
registered PNG derivative of an SVG exists, the SVG is preserved alongside it; the PNGs that exist,
and the one family with no base SVGs, are the **illustrated-png** skill's. Author vectors directly
with patches; use the existing family as the style reference. Read `docs/GRAPHICS.md` for the
asset's actual binding and the owning queue entry under `docs/todo/` before designing. Follow
`playtest-feedback` for player requests and `verify` for runtime checks; this skill adds the visual
work those checks cannot judge.

`references/drawing-and-rendering.md` is read before drawing or revising an SVG and before
rendering one for review: silhouette first, the projections of a vehicle, fixed points across
modular states, one character across every facing, contact shadows, partial motion, rendering with
the baker's painter (`tools/svg-preview.sh`), and validating the XML apart from rendering: an XML
comment cannot contain a double hyphen.

## Establish the picture's contract

- Inspect the existing SVG **and a rendered image**, alongside nearby actors, props and ground.
  Read the caller: a single sprite, repeated segment, whole-street scene and ground tile have
  different registration and scale contracts. Trace indirect references too
  (`assets/ground_tileset.tres` names a ground tile's picture).
- Record the native canvas, intended world footprint, ground anchor, facing convention and
  state variants. Tiles are sized from `tuning::TILE_SIZE`; a multi-tile decal uses the requested
  footprint rather than scaling a small actor arbitrarily.
- Keep world position, visible bounds and collision distinct. A circular collision diameter
  does not justify stretching an end-view car to fill a square. If the art reveals a collision
  mismatch, document the gameplay question instead of changing physics as an art repair.

## Integrate and leave the inventory accurate

SVGs under `docs/evidence/` are evidence, not assets: none of this section applies to them;
rejected-graphics governs the archive.

**If GitHub's image-diff viewer fails**, check both revisions: malformed XML in the old side can
break the comparison while the new file is valid. Link a current rendered preview rather than
repeatedly altering valid artwork.

Update `docs/GRAPHICS.md` with file paths, registration and actual current use. A prepared asset
stays unbound in the catalogue until code uses it. In graphics-dependent milestones,
name the files and intended states to reuse without closing outstanding gameplay decisions. The
rejected-graphics skill governs what a draft's disposition keeps or discards, and a human's review
outcome goes in a decision record under `docs/decisions/`; preserve the player's words in the playtest record. PR image
links use a commit containing the image, as `committing` requires.

Run `tools/game.sh check` and `./tools/lint.sh`. Add focused tests only for behavior a picture cannot verify,
such as axis selection or grounding. Test the drawing path the runtime actually takes; do not
re-derive repetition arithmetic for a whole-scene renderer that never repeats a texture.

A new picture also needs a line in `assets/atlases/membership.json` naming its group — `members`
if both bakes draw it, `members_png`/`members_svg` if only one does — or nothing can draw it: a name
the pages do not hold draws nothing. For most things the run log says so (`no sheet has the picture ...`);
**for an event's picture it does not**: `every_picture_the_tables_name_is_on_a_sheet()`
(`game/crates/picture-tables/tests/pictures_of_the_catalogue.rs`) fails for a name the rows or the tables hold,
and a name written into a look of `event-looks` has no such check.

Commit each finished image promptly after visual review and validation. Do not wait for the whole
family. Keep inseparable body/trim layers together so a
commit still contains a reviewable image.
