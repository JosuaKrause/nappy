---
name: session-captures
description: Where gameplay stills, bursts and run folders are kept as evidence, the format and size of a new picture or clip, where the page of pictures' own pictures live, and what a frame may be said to prove. Load BEFORE writing a picture or a clip that is kept, or copying anything into docs/evidence/.
---

# Session captures

**The rules not to miss:**

- **New evidence goes in a folder of its own directly under `docs/evidence/`**, named
  `<words>-<slug>-<date>` (polite-sparrow). This skill owns that name, and every other skill
  follows it.
- **`docs/evidence/archive/session-captures/` holds earlier captures only** (polite-sparrow).
- **A capture is dated runtime evidence, never an approved visual reference**: it records one
  build, seed, route and presentation state.
- **A new evidence picture is small**: a still is WebP of at most 300 KB, a clip an animated WebP
  named `.clip.webp` of at most 1 MB, and neither carries camera data, a place or a comment ("What a
  new picture or clip is").
- **A picture made for the page of pictures alone goes on the page's branch, not into `main`** ("The
  page of pictures' branch").
- **Retain what the run was meant to show**, with contradictory results and failed trials, and
  leave the rest in scratch space.
- **Evidence is kept small**: only what is relevant to the item, and a `.gz` is an option for text
  (inbox #2137 in azure-kestrel). No file is over 1 MB as stored (a `.gz` at its compressed size), a
  folder has no cap of its own and no list exempts a file; those are the orchestrating session's
  choices, open to the player's overturn (golden-owl-olive-bison). `tools/lint.sh` fails a file over
  the cap in a folder dated 2026-12-12 or later, or that a pull request adds or changes
  (`tools/check_evidence_folders.py`).
- **A new evidence folder carries a README or manifest** that explains where, why and how the evidence
  came to be (inbox #2138 in amber-lynx): the claim and its limits (why), the command and settings
  (how), and the source revision (where). The filing reads "where" as naming the
  commit its pictures and numbers came from in full, 40 hex digits (inbox #2138 in amber-lynx), and the
  orchestrating session chose to ask for `refs/pull/N/head` beside it for a pull request's head, since a
  squash-merged branch is gone (golden-owl-mossy-walrus); both are open to the player's overturn.
  `tools/lint.sh` fails a folder dated 2026-12-12 or later whose README, GENERATION.md or manifest names
  no commit in full, a folder with no README or manifest, and a README footprint line whose file count
  is not the folder's (`tools/check_evidence_folders.py`). It reads no more of the explanation than a
  40-hex run, and does not check that the commit is reachable (the same check must pass in CI and
  locally), so the why and the how are what a review reads. Folders from before 2026-12-12 are not
  held to it.
- **A capture that aborts, or a headless display, is reported**, never replaced by a made-up frame.
- **A short clip is committed only when a pull request needs it to show motion; a recording of a
  whole run never is** (PLAYTEST-139 11; woolly-finch 30).
- **An agent's sparse worktree leaves `docs/evidence/` out**: a new file there is committed with
  `git add --sparse <path>`.

## Where new evidence goes, and what its folder is called

Everything a run or a rig leaves as evidence, the folders under
`docs/evidence/archive/session-captures/` included, is dated runtime evidence. It records a
particular build, seed, route and presentation state; it is not an approved visual reference.

For a new capture, use a display-capable session and a bounded command such as:

```sh
tools/shot.sh /private/tmp/nappy-shot.webp 4 --seed 4242 --spawn arterial --walk 2s3e
```

A still of the new game in Rust is `tools/game.sh shot /private/tmp/nappy-shot.webp 4 --seed 4242 --walk 2s3e`,
from a headless Chrome, so it opens no window and writes the same format. `tools/game.sh burst` takes a burst of it.

New evidence goes in `docs/evidence/<words>-<slug>-<date>/`, a folder named for the queue entry or
the playtest it belongs to (polite-sparrow). `<words>` are the two words of the queue entry
(`busy-otter-roof-cases-2026-09-27/`), and an entry from before names gives its number instead
(`m203-roof-cases-2026-09-26/`): the evidence folder takes its entry's name, in the naming table
the player accepted (PLAYTEST-144 8). Evidence that belongs to a playtest takes the playtest's name
the same way (`playtest-144-phone-v0.18.0-2026-09-26/`). The slug says what it shows, so two
folders for one entry differ by their slugs. When selected artifacts come from a telemetry run,
keep them under that run folder's original name (polite-sparrow).
`docs/evidence/archive/session-captures/<date>/` holds earlier captures only, so nothing new goes
there (polite-sparrow). Update every in-repo link when moving one. If capture aborts or the display
is headless, report it instead of fabricating a frame.

**Retain what the run or rig was meant to show, not everything it happened to write.** Keep the
stills, burst frames, timing sidecars, maps or log excerpts that support the intended claim and its
limits. Keep relevant primary player evidence, contradictory results and failed trials; selection
must not turn mixed evidence into a clean success. What is kept is also small: a log is gzipped where
a `.gz` serves and only what is relevant is kept (inbox #2137 in azure-kestrel). Leave unrelated
automatic screenshots, generic boot output, irrelevant logs and redundant copies in scratch space. A
complete `run.log` belongs only when its ordered behavior, non-replayable player input, diagnostics
or otherwise unrecorded provenance supports the claim.

A new evidence folder carries a README or manifest that names the claim and its limits and records
the source revision (the commit in full, 40 hex digits), command and settings, plus the seed and timing when they matter. It also says
which run artifacts were retained and why, so a selected still has enough ancestry to interpret
without requiring unrelated neighbors from the same run. Many older folders have neither; what
was written about one is in the decision records — under the entry, milestone or playtest its
name starts with (`tools/decisions.sh M180`), found by searching `docs/decisions/` for its name, or
through the commit that added it (`git log --diff-filter=A -- docs/evidence/<folder>/` names the
pull request) when no record names the folder at all.

## What a new picture or clip is

**New evidence pictures are small and in better formats** (inbox #2834 in bouncy-bunny). This is the
one statement of how.

- **A still is WebP** of quality 90, cropped to what is to be seen, at the game's size or a whole
  multiple of it, and at most 300 KB.
- **A clip is an animated WebP named `<name>.clip.webp`**, at most 1 MB. The name is how the check
  tells a clip from a still, since it never reads a picture.
- **A clip runs at the game's own pace**, since a motion's speed is judged by it. Each kept picture is shown
  as long as the pictures it stands for: from Godot's movie (`--write-movie`, 60 pictures a second) every
  third for 50 ms is the usual choice, and a burst keeps its own frame times. A clip over 1 MB is made
  shorter, cut smaller or thinned (every sixth picture for 100 ms), never sped up. `cut.py` in
  `docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/` does the cutting; a sparse worktree
  reads it with `git show origin/main:<its path>`. The README says the pace, and a new way of cutting is
  checked once: she walks as many pixels a second in the clip as in the game.
- **PNG stays only where something reads the pixels exactly**, a comparison byte for byte or a tool's
  input, and then within the still's cap. A picture or clip in another format than WebP (PNG, GIF,
  APNG, JPEG, AVIF, BMP, TIFF, MP4, MOV, WEBM) in an evidence folder is named in the folder's README
  with its reason, in one paragraph, list item or table row that says `because`; a name with a space
  stands in backticks, and a pattern in backticks, such as `` `frames/*.png` ``, names a set.
- **It carries only what shows it**: its pixels, its times and a color profile its colors need, never
  camera data, a place, XMP, a comment or a thumbnail, since the repository is public.
- **The tools write this.** `tools/shot.sh`, `tools/game.sh shot`, `tools/scene-recipes.sh` and `tools/svg-preview.sh`'s
  ruled sheets write WebP, with `--png` where pixels are compared (`svg-preview.sh`'s raw renders are
  a tool's input and stay PNG). `tools/clip.sh` writes the `.clip.webp` of a burst, and `--mp4` a
  video to watch. `tools/evidence_picture.py` converts and crops any other picture, writes a moving
  one as a clip with all its frames and their times or refuses it, and names what it leaves out of the
  source. A script that composes a sheet saves it through that module's `save_still`.
- **`tools/lint.sh` holds the formats and the caps** for folders dated 2026-12-27 or later
  (`tools/check_evidence_folders.py`); a folder dated earlier is not held to them. It reads names and
  sizes, so the crop, the scale, the quality and what a picture carries are a review's to judge.
- **Old evidence is neither converted nor deleted**: it stays where it is, since a rewritten file is a
  new blob beside the old one in history, and whether it moves to a place outside `main` is thought
  about later (inbox #2911 in calm-ibis).

## The page of pictures' branch

**What is made for the page of pictures (pull request #2231) goes on that pull request's branch,
`art-brisk-toad-every-new-model`, so that it does not go into `main`** (inbox #2834 in
bouncy-bunny).

- **`uv run python tools/page-branch.py --role <role> --folder <folder> <files>`** puts files into
  `docs/evidence/<folder>/` there, as in `main`, without a checkout of the branch, and prints each
  file's link by the new commit. Several builders may run it at once. The folder's README goes there
  with its pictures, since the check holds the branch's folders as it holds `main`'s; `--replace`
  lets a README, `GENERATION.md` or manifest that grew take the place of the one there, and no other
  file.
- **It refuses a file that carries more than shows it** ("What a new picture or clip is"), and one it
  cannot read through: a picture or clip goes as WebP, PNG, JPEG or GIF, any other file as text. A
  picture it refuses, a Blender render with its resolution and offset among them, is written clean by
  `tools/evidence_picture.py`.
- **The page links its pictures by that branch's commits.**
- **A pull request that lands brings no picture made for the page alone.** What it keeps is the
  folder's README with the recipe and the commit, the model's scripts and inputs, and at most a few
  small stills its record cites. A picture its own review needs is that pull request's evidence and
  stays in it.
- **The branch is never merged, deleted or force-pushed while its pictures are linked.**

## Animation sequences

Motion is a burst: `--press snapshot_burst` of the old game, `tools/game.sh burst` of the new one, whose pictures are of
exact steps. What it writes and how `tools/clip.sh` converts it to a clip is in
`docs/TELEMETRY.md`, "Animation bursts". Judge speed from `burst.json`'s frame times, never the
12fps target; capture and encode overhead is not an animation defect.

**A short clip is committed only when a pull request needs it to show motion; a recording of a whole
run never is** (PLAYTEST-139 11; woolly-finch 30). A burst's clip belongs in an evidence folder when
a still cannot show what the PR changed — a turn, a gait, a pursuer arriving. A review video of a
rig run and the trailer are made and watched locally and stay out of the repository.

## Proposed, not asked for

- **That "where" is the full commit, and `refs/pull/N/head` beside it for a pull request's head** is the
  filing's reading of the player's words and the orchestrating session's choice: the player said only that
  a README explains where, why and how the evidence came to be (inbox #2138 in amber-lynx; golden-owl-mossy-walrus).

- **The date in a folder's name is the day the evidence is made** is the filer's reading: the
  player's wording gives the name a date and does not say which day (polite-sparrow).

- **That a clip runs at the game's own pace, and how** (the movie's every third picture, what gives way at
  1 MB, the pace in the README, the check of her walk) is the orchestrating session's, open to the player's
  overturn.

- **The format and the size of a new picture** ("What a new picture or clip is": WebP of quality 90,
  the crop and the whole multiple, 300 KB a still and 1 MB a clip, PNG only where pixels are read)
  are the orchestrating session's picks, open to the player's overturn. The player asked for smaller
  pictures in better formats (inbox #2834 in bouncy-bunny).
- **The date the check holds it from** (the folders from 2026-12-27, two days after the rules landed,
  so that the pull requests open then land under the old rules), **and that no picture carries more
  than shows it**, are the orchestrating session's picks, open to the player's overturn.
- **How the check holds it** (the `.clip.webp` name; a reason being the word `because` beside the
  file's name; which other formats ask for one) is the builder's, and so is how what a picture carries
  is kept off (`tools/page-branch.py` refuses rather than rewrites, and takes text as it is), open to
  the player's overturn.
- **That the page's pictures go on its branch and nowhere in `main`, what a landing pull request keeps,
  and that the branch is never merged, deleted or force-pushed** ("The page of pictures' branch") are
  the orchestrating session's picks, open to the player's overturn. The player said the pictures
  could live there (inbox #2834 in bouncy-bunny).
