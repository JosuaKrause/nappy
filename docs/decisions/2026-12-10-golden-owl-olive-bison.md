# golden-owl — Lint: no file under docs/evidence over 1 MB as stored · 2026-12-12

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the evidence folders". The player's words: inbox #2137 in azure-kestrel (the evidence is small, a `.gz` is an option, only what is relevant to the item is kept); the size cap is the one the record freckled-panda left unbuilt for want of a number.

## What is built

`tools/check_evidence_folders.py` fails every file under `docs/evidence/` that is over 1,000,000 bytes as stored. The cap is per file, a `.gz` counts at its compressed size, a folder has no cap of its own, and nothing is exempt: `archive/` (the rejected-graphics archive and the earlier session captures) and the loose files at the top of `docs/evidence/` are judged like a folder's files. The failure line names the file, its size, and the three ways out: gzip text, crop or shrink a picture, or drop a file the README does not rely on.

- **The size is read where it is cheap.** A file on the disk is sized by `stat`. A file a sparse checkout lacks is sized from its object in the index, with `GIT_NO_LAZY_FETCH` set so that a blobless clone never downloads it. CI's `gates` job is such a clone and must not download the evidence (M201: 1.5 GB over about 12,000 files), so on a push to `main` it sizes nothing it does not hold, and on a pull request `tools/lint.sh` passes `--base origin/$GITHUB_BASE_REF`: the files the branch added or changed since it left `main` are sized as well, their blobs fetched. A new oversized file is therefore caught on the pull request that adds it, in CI and in every local checkout, which holds every blob. A `--base` that does not resolve is a failure, never a pass.
- **`tools/lint.sh`** passes a loose file at the top of `docs/evidence/` to the check too (the old pattern needed a folder).
- `tools/test_check_evidence_folders.py` holds the cases: the cap's edge, a `.gz` at its compressed size, no cap on a folder, no exemption by place, a file the checkout lacks, the named folders only, and a blobless clone (a real `--filter=blob:none` clone of a throwaway repository) that fetches only what `--base` names.
- `session-captures`, `verify` (and its `references/evidence.md`) and `using-tools` state the cap.

## What was measured, and what was chosen

- **182 files were over the cap**: 339 MB, in 44 evidence folders, 23 files in `archive/`, 2 loose at the top. They are 145 PNGs, 11 JPEGs, 7 GIFs, 14 `.gz` profiler and run streams, 2 plain JSON phone frame records and 3 plain logs.
- **1 MB is a million bytes**, not 1,048,576: the smaller reading, since a file at 1.04 MB reads as "about 1 MB" to a person and as over to the check. Shrunk files are aimed at 950,000 bytes.
- **129 of the 182 were brought under the cap in this change**:
  - 114 pictures recompressed, 218.6 MB down by 153.0 MB: 3 PNGs re-encoded losslessly, 104 PNGs quantized to a palette of at most 256 colors at their own size (256 colors for 72 of them, 128 for 22, 64 for 10), and 7 GIFs through `gifsicle` lossy compression with every frame kept, 3 of them also scaled (to 85%, 85% and 60%). The pixel-art stills were looked at after (the title-to-park fade sheet, the opening-pan contact sheet, a units over-time sheet): the shapes and the text stay readable.
  - 5 text files gzipped, 4.5 MB down: the two phone frame records of velvet-marten (their SHA-256 is of the unzipped bytes, which `gzip -dc` returns, so the README's table still holds) and three raw timing logs.
  - 10 pictures dropped because the same bytes are in `docs/style-references/`, the approved copy: `graphics-reference-urban-01.jpeg` (five copies, one of them the loose `reference-isometric-street-2026-09-06.jpeg`), `graphics-reference-urban-02.jpeg` (one) and `graphics-reference-cardinal.jpeg` (four). The manifests that hash them still name the same digest, and the file is at the approved path.
  - Four READMEs say the new true thing: velvet-marten (`.gz`, how to unzip it for `analyse.py`), the two that gave a footprint in MB (amber-puffin, about 2.7 MB now about 1.9; feathery-sparrow, about 10 MB now about 14, which it already was) and the tile-generation recipe that called its sheets unmodified.

## Open for the player

**53 files, 82 MB, are still over the cap, and the lint fails on them** until a choice is made. None is exempted. Each could only shrink by changing what it is the evidence of:

- **39 pictures are hash-pinned.** A manifest, registration or recipe of the art pipeline records each one's SHA-256 (`registration.json`, `input-manifest.json`, `generation.json`, `source-manifest.json`, GENERATION.md): raw generator outputs, the sheets cut from them, and the `reference-male-scene.jpeg` input. Recompressing one makes the recorded digest not verify. They are in the folders comic-carrying-hip-motion, comic-carrying-redraw, comic-carrying-strides, comic-pushing-strides, comic-rig, male-player, obstruction-pngs, plaza-paving, quiet-square, roof-obstruction-pngs and sidewalk-continuity (September 12 to 30). The plaza and quiet-square sheets and three of the pushing-strides sheets each sit twice with identical bytes, so dropping one copy still leaves the other over the cap. A recompressed set of all 39 can be made the same way as the 114 above (every one comes under 950,000 bytes at a palette of at most 256 colors, some scaled), so the option that costs least is to shrink them and say in each folder's README that the recorded digest is of the original bytes; that gives up the digests' verifiability, which the player's "relevant to the item" may or may not weigh.
- **14 `.gz` streams are the data of a measurement** and are already at gzip's `-9` size: the six function-profiler streams of the entity-performance windows and the six of the scenery-animation before and after runs (1.3 to 3.0 MB each), and the two crowd-tick run lists of m159-crowd-tick (1.2 and 1.3 MB). Their READMEs say that the compressed streams retain the accepted runs, and the entity-performance manifest records their hashes. `xz -9e` brings 7 of the 14 under 1 MB and none of the others, and `zstd -19` none; a stream is not split. What shrinks the rest is the player's call: drop the profiler stream of a rejected window and keep its summary and log, or keep only the summaries of a measurement whose conclusion rests on them (`references/evidence.md`: "Full profiler streams ... stay in scratch space unless the conclusion needs their original detail").

## Rejected

- **An exemption list, or a baseline of the 53**: the entry forbids hiding one behind an allowance, and the player's note names none.
- **A cap on a folder**: the note asks for small files, and a folder of forty small stills is the evidence the rules want.
- **A cap of 2 MB**, the board question's first pick: the note says small, and 1 MB is what the earlier brief for PR 2063 used.
- **`git ls-tree -r -l` for the sizes**: it fetches every blob of a blobless clone, which M201 forbids.
- **Dropping the unreferenced pictures**: a name grep over the READMEs finds no mention of many of the 182, but a README that says "the raw outputs are kept" relies on them without naming one, so every picture that is not an identical copy of an approved one is shrunk rather than guessed at.
