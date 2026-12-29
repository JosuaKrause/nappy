---
name: illustrated-png
description: Generate, register and install illustrated PNGs under art/illustrated/, including SVG transfers and explicitly authorized direct-PNG families. Load BEFORE adding or changing a PNG there.
---

# Illustrated PNG workflow

**The rules not to miss:**

- **Claude Code has no image generator, and stops where a PNG needs one**: it says so rather than
  improvise. **A picture rendered from a Blender model needs none and is made here** ("Rendered from
  a model").
- **A conversion waits until the player finds a use for one** (inbox #927 in tiny-lark). Since
  then they have asked for the crowd's car, which is in the game (inbox #2195 in sandy-yak), for the
  crowd's pedestrian (inbox #2197 in bouncy-hedgehog), for the policeman on foot (inbox #2239 in
  velvet-ferret), and for the player and the stroller (inbox #2201 in bouncy-hedgehog), and said yes to
  the modelled police car (inbox #2242 in dappled-kestrel), to the modelled robber (inbox #2249 in
  busy-magpie), to the modelled guard (inbox #2239 in velvet-ferret) and to the taxi in the traffic
  (inbox #2334 in pebbly-otter).
- **Before a thing is modelled, its parts are listed with what each does in the real thing**, and
  their shapes follow from that ("Rendered from a model").
- **Whoever lives and is drawn moves, and some things that do not live** ("Whoever lives moves").
- **The pelican cyclist is never converted** (minty-hedgehog #437).
- **The SVG comes first**: a PNG's SVG is authored and reviewed before it, never made afterwards.
- **PNG-first is a bounded exception the player authorizes family by family**: three hold it, and
  the crowd's pedestrians, the policeman on foot, the robber, the guard, the parents, pushing the stroller and carrying the baby, the police
  car, the taxi among the crowd's cars (`art/illustrated/crowd-taxi/`), the burning building's fire and the long
  shadows cast by the crowd's people and cars, the policeman, the robber, the guard and the police car (the parents cast
  ovals)
  have no SVG either.
- **The presentation is chosen by the bake, not by the running game.**
- **A runtime PNG is committed on its own, with no `.import` sidecar** (the **godot** skill,
  "Structure").
- **A new picture needs its line in `assets/atlases/membership.json`**, or no bake draws it.
- **A transfer PNG whose size disagrees with its SVG fails the bake by name.**

What a Claude Code session does here is what needs no generator: rendering from a model, registering,
installing and checking PNGs that exist, their atlas membership, and their review. The generation procedure
(which references have authority, how a family's directions, frames and variants are kept one
family, raw outputs, extraction and alpha) is `references/generation.md`, read by a host that can
generate before it does. Revising a walking frame of a family that exists is
`references/leg-contact-corrections.md`.

**An agent's sparse worktree leaves out `docs/evidence/` and `docs/style-references/`**, the two
folders this work reads and writes: a new file there is committed with `git add --sparse <path>`,
and a task that reads what is already there asks for a worktree made with
`tools/agent-setup.sh ... --include <path>`.

## What a PNG is here

**Every PNG asset normally has a corresponding SVG asset, and the SVG comes first.** Author
and review the SVG before generating its PNG; do not create an SVG after the fact to legitimize
a PNG-only asset. Keep the SVG as the editable source of subject and functional placement. Record
the source/derivative pair in the family's evidence manifest, including UI and identity assets.
A conversion waits until the player finds a use for one; the ones they have asked for stand in "The rules
not to miss" above.
Raw generator outputs belong with generation evidence, not in the runtime asset catalogue.

**The pelican cyclist is never converted.** `art/events/pelican_cyclist*.svg` stays SVG by the
player's word (minty-hedgehog #437): the bake rasterizes it like any SVG, and no illustrated PNG of
it is generated or placed under `art/illustrated/`. `tests/test_atlas_events.gd` holds it: it fails
when a picture of the pelican has a file at its transfer path, or when any PNG under
`art/illustrated/` has "pelican" in its name.

The player may authorize a bounded PNG-first family when photographs or a reviewed generated
concept define the subject more faithfully than an existing SVG. The player permits three: the M109
rooftop equipment, the fallen tree and the burst water main (tawny-yak). The rooftop equipment
exists as PNGs (`art/illustrated/roof-equipment/`), and so does the burst water main, rendered from
its model (`art/illustrated/burst-water-main/`, held by its scripts as below); the fallen tree holds
the same permission and renders its SVG, with no accepted PNG (`docs/GRAPHICS.md`). Preserve
a direct family's exact raw generated source, prompt, hashes, deterministic registration, native
anchors and human review verdict in family evidence; list each direct PNG in atlas membership. This
authorization does not make PNG-first the default for another family. What a script makes from a model
or a simulation is a direct family too, held by its scripts in the place of a prompt:
`art/illustrated/crowd-walkers/`, `art/illustrated/park-people/`, `art/illustrated/park-swings/`, `art/illustrated/park-benches/`, `art/illustrated/policeman/`, `art/illustrated/shouter/`, `art/illustrated/sweeper/`, `art/illustrated/garbage/`, `art/illustrated/{dog-walker,walked-dog,loose-dog,charging-dog}/`, `art/illustrated/{mother,father,mother-carrying,father-carrying,stroller}/`,
the police car and the event vehicles at real size, `art/illustrated/event-vehicles/`, the taxi among the crowd's cars `art/illustrated/crowd-taxi/`
(inbox #2334 in pebbly-otter), `art/illustrated/long-shadows/`, the smoke over a burning building,
`art/illustrated/burning-building/`, and the street's lamps, traffic lights, lights for people on foot, hydrant, mailboxes, newspaper boxes, bicycle stands
and bins, `art/illustrated/street-fixtures/` (their long shadows are in `long-shadows/`), the ground of the streets, alleys,
squares, courtyards and parks' paths, `art/illustrated/ground/`, the two ways out of the city with the mountainside, the sea wall and the fence, `art/illustrated/city-edge/`, and the houses' fronts,
`art/illustrated/house-fronts/`, part by part (inbox #2439 in bouncy-llama), with the fire in their openings,
`art/illustrated/front-fire/`.

Read `docs/VISUALS.md` and
[the integration procedure](references/texture-integration.md) before working on this presentation.
**The presentation is chosen by the bake, not by the running game.** The default
`tools/bake-atlases.sh` takes the registered PNG wherever one exists beside its SVG, and the
SVG's own raster everywhere else; `tools/bake-atlases.sh --svg` uses the SVG sources for those
pairs and is a custom local build, never the release. Approved direct-PNG members remain in both
modes because they have no SVG counterpart. There is no runtime flag for either — a build is
whichever bake wrote its pages. Both use the same drawing and animation code.

The fallen house fronts, `art/illustrated/house-falls/`, are one of them too, each cut into its bricks and the rest so that one pair serves
every color of brick.

## Asset contract

- SVG transfers use `art/illustrated/svg-transfer/<family>/<name>.png`, corresponding to
  `art/<family>/<name>.svg`; an expressly authorized PNG-first family uses its own named folder
  below `art/illustrated/` and direct atlas membership. Match native canvas dimensions, ground anchors and functional
  placement. Preserve the generated artwork's true alpha and expressive silhouette; do not
  reapply the SVG's primitive alpha mask to a redrawn figure or prop. Opaque ground stays fully
  opaque and functional markings retain their joins. Verify outlines, transparent gaps and
  internal placement visually as well as checking canvas registration.
- **Commit a runtime PNG on its own, with no `.import` sidecar.** `art/` is behind a `.gdignore`,
  and the **godot** skill, "Structure", owns that rule and says what the bake does instead.
- **A new or changed picture is not in the game until the pages are rebaked**, and every tool
  that starts the engine does that for you: `tools/bake-atlases.sh` compares a hash per source
  and bakes when one moved or when a PNG has newly appeared beside an SVG it baked from, which
  is what installing a transfer for an existing picture is. A new picture also needs a line in
  `assets/atlases/membership.json` naming the group it belongs on, in `members` if both bakes draw
  it or `members_png`/`members_svg` if only one does — a bake reads and hashes its own mode's
  lists alone, so it is baked nowhere and `AtlasTable` answers `has_region()` false for it until
  that line exists.
- **A picture that repeats or is drawn by coordinates on its page goes under the group's `whole` too**
  (the burning building's smoke), or the bake cuts it to the part of its canvas that is not empty
  (`docs/VISUALS.md`, "Baked atlases"). Every other sprite is cut and drawn as its whole canvas.
- **A transfer PNG whose size disagrees with its SVG fails the bake by name.** There is no fallback: the
  game holds no second copy of the picture to fall back to, so a mismatch is a committed mistake
  rather than an unfinished art drop to work around.
- **Two rules of the generation procedure also bind a session that registers or checks a PNG that
  exists** (`references/generation.md`, "Asset contract: generation and extraction", holds them
  for the host that generates). The SVG and the raw generated output of a retained derivative are
  preserved, the **rejected-graphics** skill saying what a draft's disposition keeps or discards,
  with its extraction commands, tool versions, source dimensions and registration measurements
  recorded. And alpha is checked as real alpha, wheel and handle gaps included: a checkerboard
  painted into an RGBA image is not transparency.

## Whoever lives moves

This is the one statement of it, for a model and for any other drawing; **events**, **pr-review**,
**svg-art** and **orchestrating**'s `references/writing-a-brief.md` point here.

- **Whoever lives has some movement or animation, and so do some things that do not live** (inbox #2880 in plush-hedgehog),
  standing or sitting in one place too: a figure with no motion at all looks wrong, and even a blink counts
  (inbox #2418 in speckled-marmot).
- **A figure ships with a motion of its own in every pose it can stand, sit or wait in, and no two of a
  kind move in step.** A thing gets one where it has one in life: water, smoke, a flag, a loose tarp.
- **An idle motion is never taken for a danger mark or for somebody about to act**: it lifts no arm or
  hand, turns no head after her and never flashes (**cues**). A guard and a policeman breathe, shift their weight and
  now and then turn the head alone a little aside, by a clock that never hears where she is, never while they warn
  her or have noticed her; the robber who waits breathes and shifts his weight; the charging dog and the cat only
  breathe.
- **The brief for a figure names its motion, and a figure made new or modelled again without one is *not
  ready* at review.**
- **An idle motion is that of somebody who only waits.** Whoever is doing something that takes their hands,
  a guest who eats or the seller at a stall, moves them as that takes.

## Rendered from a model

A script, run by Blender with no window
(`blender --background --factory-startup --python <script> -- <args>`), builds the model and renders
it. The script, the settings and the commands are kept in the family's evidence folder, and the
crowd car's is the example: `docs/evidence/tiny-badger-blender-car-parts-2026-12-13/`, and for
somebody who walks `docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13/`. For two pictures that
meet, the parents' hands on the stroller's bar, it is
`docs/evidence/golden-magpie-parents-in-game-2026-12-14/`: one camera renders both, and the game places one
by the offset of the view it draws.

**A family the game holds is rendered, installed and baked by name with `tools/render-models.sh`**
(`--check` says whether the installed pictures are what the scripts make, a renderer's noise apart, `--help` the rest). Its table
(`tools/render_models.py`) says which script makes which family and which files are the game's, and runs
the scripts where their records keep them. A family whose model moves to a new script, or that is new to
the game, gets its row there in the same change.

- **The SVG still says the canvas, the ground row and the split into parts**; the render fits them,
  and no offset in the code moves for it. **Where the model does not fit that canvas**, as a striding
  pedestrian does not fit a standing one's, the family is a direct PNG one: a folder of its own below
  `art/illustrated/`, one canvas for all its pictures, the smallest that holds every pose, its
  ground point and its offset stated once in the code that draws it, and the drawing it takes the place
  of deleted with its membership lines (`art/illustrated/crowd-walkers/`). Whatever read the old
  picture's size to decide something gets that number as a constant of its own first, so the canvas
  decides nothing.
- **A model is a mix of its reference, the game's picture or a photo, and what makes sense as a
  model** (inbox #2209 in woolly-raven). Where the two pull apart, the reference says who or what it
  is, and the way a real body stands or a real thing is built decides a shape that the picture shows
  flat or that could not exist.
- **Before a thing is modelled, its parts are listed with what each does in the real thing** (inbox #2816
  in grassy-egret): what it holds, moves, closes or balances, and who uses it from which side. Shape,
  size, place and direction follow from that. A boom's lower beam hangs close over the road and is
  shorter than the upper one, since it closes the gap and must hit nothing; a sign faces who has to
  read it. The list stands in the model's record, the sheet that shows the model beside the photo is
  checked against it, and the finished model is asked whether it would work.
- **Where there is a large drawing of the thing, the model is made from that**, not from the game's
  small picture pixel by pixel (inbox #2262 in sandy-heron).
- **What is there is modelled with its real shape and depth, never laid on as a flat** (inbox #2277 in
  sandy-heron). The player asked for the inside of an open van's back to be modelled properly, said not
  to skimp on models, and said that the model's complexity is no worry since it is rendered anyway.
  That this holds for every model, with insides, openings, ladders and gear included, and that what
  counts instead is how many pictures there are and their size, is the filer's reading, open to the
  player's correction. A model is built in full first, and what a rendered picture then shows to be
  noisy at the game's size, still or moving, is toned down in the model after it shows, never left out
  beforehand for fear that it might be.
- **A view is mirrored only where the mirrored picture is the true one**, since mirroring might not
  work for a modelled picture (inbox #2222 in sandy-ibis). The true one means that nothing on the
  model is on one side only, no hair, bag, badge or light, and that the mirrored view, laid beside
  the view rendered for real at the game's size, shows no difference to the eye; the count of pixels
  that differ goes into the evidence. A family's script renders that comparison, as `walkers.py
  --check-mirror` does in the pedestrians' folder. Every other model is rendered in all eight
  directions, and so is every shadow that falls one way.
- **A family rendered in all eight directions is a direct PNG one**: a transfer needs an SVG for each
  picture and keeps the SVG's mirror, so it has no place for a western picture of its own.
- **A sheet or a clip shown to the player is in the game's own pixels, enlarged in hard ones.** A
  finer render may stand under it only with a label saying that the game never draws it: at the
  game's size most of a fine face is gone, so a yes to the render is no yes to the picture.
- **Further conversions are shown together on one pull request, where the player decides one by
  one** (inbox #2209 in woolly-raven); the pull requests that build them can be several. Each graphic
  stands there beside other new ones and never beside an old version, but for one changed after the player has
  been shown it, which stands beside the version it changes (inbox #3062 in amber-hedgehog); how it is shown there, and
  whether it waits for the player's answer before it goes into the game, is
  `../orchestrating/references/visual-attempts.md`'s to say.
- **The picture is judged beside its drawn neighbors at the game's size**: their line, their number
  of color steps and their colors, with no soft light. The art style stays as it is, and the model under
  it is what gets better (inbox #2201 in bouncy-hedgehog). Detail that the picture shows to be noisy
  there is toned down in the model, and none is left out of the model before a picture shows it
  (inbox #2277 in sandy-heron).
- **Parts the game draws over each other are cut from one whole picture**: each point belongs to one
  part, and where a pixel holds two, the lower part's alpha is what gives the whole picture's pixel
  back. A part that moves over another has something behind it at the far end of its move.
- **The same script run twice gives the same PNGs**, and neither they nor a `.blend` name a folder of
  the machine.

## Runtime and review

Keep every script used to create retained graphics, comparison sheets, walking rollouts and clips
beside its output in the family's evidence folder, named as the **session-captures** skill says a
new evidence folder is named; that skill also says the format and size of its pictures and clips,
and which of them go on the page of pictures' branch in place of `main`. Include source paths and
hashes, extraction bounds, frame order, mirroring, scale, clip timing, tool/font requirements and
exact regeneration commands. Preserve immutable inputs or fail loudly when their hashes change. The folder's own
`GENERATION.md` or `README.md` is the recipe, and no index lists them: link it from the family's
graphics documentation (`docs/GRAPHICS.md`) so it can be found again.
Distinguish nondeterministic image generation from reproducible extraction and assembly of its
saved output. A temporary script or chat-only command is insufficient provenance.

For ground, the modelled family's floors and what lies on them, and the extraction and grass composition of the tiles that have
no model, are in [the ground-tile reference](references/ground-tiles.md).

For a transfer without an approved placement change, resolve textures only. Keep original scale,
offsets, animation, mirroring, sorting, shadows, camera and gameplay behavior. A missing transfer
PNG bakes from its SVG; a mis-sized transfer fails the bake by name. A direct PNG has no SVG
fallback. Do not hide an unfinished family with unrelated generated art.

Run the import/boot check in the exact checkout the player will use, then focused suites
(`tools/test.sh` always bakes PNG). Read the first resource error; passing assertions
do not excuse script or import errors. Read `verify` before tests or captures and use at most one
or two purposeful gameplay captures. Report source registration, appearance and player acceptance
separately. SVG-first style transfer remains the default outside the authorized exceptions. Review each family's visual result without treating workflow approval as proof
that every generated image is correct.

## Proposed, not asked for

- **How far "Whoever lives moves" reaches** past the player's words is the orchestrator's, open to the
  player's correction: every pose, no two of a kind in step, that "lives" means people and animals, the
  examples of things, what an idle motion may not do and which of them a guard, a policeman, the robber, the dog and the cat have, and that a brief names the motion and a review
  refuses a figure made new or modelled again without one. The player's are that living things move in
  some way, some things that do not live too (inbox #2880 in plush-hedgehog), and that a figure with no motion looks wrong
  (inbox #2418 in speckled-marmot).
- **That an idle motion is that of somebody who only waits, and that somebody at work moves their hands as the
  work takes** ("Whoever lives moves") is the orchestrator's, open to the player's correction.
- **That the parts and what each does are written as a list in the model's record, that the sheet
  beside the photo is checked against that list, and that the finished model is asked whether it would
  work** ("Rendered from a model") are the orchestrator's way of doing it, open to the player's
  correction. The player asked that the purposes of the different parts be thought about when
  modeling (inbox #2816 in grassy-egret).
- **Which of the two decides where a reference and good sense pull apart** ("Rendered from a model")
  is the filer's reading, open to the player's correction (plush-owl). The player's word is a mix of
  both (inbox #2209 in woolly-raven).
- **What counts as the true picture, how a mirrored view is checked, that a model the same on both
  sides stays mirrored, and that a family in eight directions is a direct PNG one** ("Rendered from a
  model") are the filer's, open to the player's correction (plush-owl). The player's word is that
  mirroring might not work for a modelled picture (inbox #2222 in sandy-ibis).
- **That a sheet shows the game's own pixels and labels a finer render** ("Rendered from a model") is
  the orchestrator's, open to the player's correction (plush-owl).
- **That a new picture never stands beside an old version** ("Rendered from a model") is the
  orchestrator's reading, open to the player's correction. Their words are that old versions should not
  keep turning up in mockups (inbox #2706 in spry-marten), and a question why small things, the old
  sizes, were still being added (inbox #2752 in calm-gecko). The exception for a changed one is their word
  (inbox #3062 in amber-hedgehog; **playtest-feedback**, "A change shows both versions, and what is approved stays").
- **That noise is judged at the game's size, still and moving, and fixed in the model** ("Rendered
  from a model") is the filer's reading, open to the player's correction. The player's word
  is that too much detail might make things noisy and that this is fixed after it became too noisy
  (inbox #2277 in sandy-heron).
- **How a picture is rendered from a model** ("Rendered from a model": a script with no window, kept
  in the evidence folder, the parts cut from one whole picture) is the builder's, open to the
  player's correction. The player asked for the car itself (inbox #2195 in sandy-yak).
- **A model that does not fit its SVG's canvas becomes a direct PNG family and its SVG is deleted**
  ("Rendered from a model") is the builder's, open to the player's correction. The player asked for the
  pedestrian itself (inbox #2197 in bouncy-hedgehog).
