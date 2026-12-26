# What old evidence can be made again

**Why it is here:** the player asked for old evidence that can easily be made again to be deleted
(inbox #2834 in bouncy-bunny), and the table is read and reviewed before anything goes.

**Claim and limits.** `table.md` says for every folder under `docs/evidence/`, as it is at commit
33a9ebefa9d8564d0fb72ad1f43db90610ed9c7f of `main`, what would go, what stays and why. Nothing is deleted by
it, and it is not the table of the deletion: that one is made anew on its day (the queue item
`docs/todo/2026-12-25-brisk-gecko/the-old-evidence-is-deleted.md`). Every file that goes was asked for at
the commit on its folder's line and is there with the same bytes. Whether a folder says how it was made is
judged by its words, not by running it; ten folders were tried (below). MB counts the files as they are,
not git's history, which stays as large.

**How.** `uv run python tools/evidence_deletion.py --ref 33a9ebefa9d8564d0fb72ad1f43db90610ed9c7f
--day 2026-12-26 --out <file>`; `--list <file>` writes a line for every file with its verdict, and
`--passages <file>` the sentences nobody has read yet. The open pull requests and their heads move, so a
later run differs where they do.

**The rules the tool applies** are picks, open to the player's overturn (which old evidence stays,
which goes and how it is left findable is the orchestrating session's proposal; how a pick is found
in the tree is the builder's). The ones that decide the most:

- A folder that a document, a playtest or an open pull request names stays whole, also where only one of
  its files is named.
- A folder goes only once its newest file is older than seven days.
- A file that is no picture and at most 64 KB stays: a scene recipe, a command, a small log. The whole
  class weighs next to nothing, and the kept READMEs need it.
- Records keep nothing; their links are rewritten to a commit.
- A folder with no script, no command in its README and no command in a record that names it stays as
  a doubt, and so does a capture of a changed checkout (`-dirty` in its name, or in the version a log
  beside it gives) and a folder of an image model's output.
- A folder whose README or record has a word such as "throwaway", "not committed", "the player's phone",
  "turned down", "candidate", "draft", "review sheet" or "for the player" stays until those sentences are
  read. What was read, and what it came to, is `tools/evidence-deletion-read.tsv`, which also says of each
  folder that goes where its commit is named, or that none is. What was made for the player to judge, or
  put before them, stays.

## Thirty files looked at

One file each from thirty folders with files that go, drawn with Python's
`random.Random("brisk-gecko-30")` from an earlier state of the list (467.8 MB; what
goes now is a part of it) and opened. 18 are stills, frames or clips of the game, six are
strips or sheets of its frames, five are sheets of installed or modeled art, one is a measurement's output
of over 64 KB. None is a photo, a drawing or a screen of the player's. Two sent the rules back:
`teal-trout-views-2026-10-17/guard-views-v1.png` lies in a folder whose README has two versions of the
robber's side put before the player, so that folder stays; and
`crisp-beaver-precinct-seals-2026-11-26` was made "from this branch's working tree", which the words
looked for did not hold, so they do now.

## Ten folders drawn by lot

Drawn with Python's `random.Random("7d9a421b9").sample` from the folders with files that go, as an
earlier state of the tool listed them at commit 7d9a421b923a4aaecca0ffff32380e433c2a46b4. Five of them
have files that go in `table.md`; the others stay, named, young or in doubt. Three were run; for the
others, what the folder names was looked up in the commits.

| folder | tried | what was found |
|---|---|---|
| `sandy-penguin-no-ladder-to-the-roof-2026-12-23` | looked up | Holds: the probe and the sheet script are in the folder and the commit before is on `main`. |
| `olive-yak-every-row-declares-2026-12-10` | looked up | Holds, at a cost: the walk probe is at the folder's commit; the side before needs the probe copied in, as the README says; two counting scripts stand in `olive-yak-not-that-way-open-2026-12-09/`, which stays; the logs are hours of runs. |
| `minty-quail-crowd-tick-2026-10-31` | looked up | Holds in part: the probes are on `main` at 0484e4b4362d0b157922d8f9f02defa9a5c1ed84; the commit the cost runs name, 86f98a06, is not in the repository (the README says the later commits do not differ in what was measured); the side before needs two probes copied in; a Mac's timings do not come back as the same numbers. |
| `turn-here-sandy-quail-2026-12-22` | looked up | Holds: the command and the commit are written; the commit is reachable through `refs/pull/2701/head`. |
| `coral-newt-sound-pictures-2026-11-30` | run | Holds: `tools/synthesize-sfx.py` at 32529c33b3aea7effef6c0bf91899116d0f64a8e makes the two layered-take pictures pixel for pixel. The three others, from `tools/sound-lab.sh`, were not run. |
| `m102-section-briefs-2026-09-20` | looked up | Holds: the README names a branch and no commit; `tools/shot.sh` and its flag are at the folder's commit on `main`, 7dcc501b910cab55b4d567bfc76ddc3d1a9e0939. |
| `amber-plover-tags-on-walls-2026-12-14` | looked up | Holds in part: the two source commits the README names do not hold the probes that draw the map and the crew picture (the folder's commit on `main`, ecec67ce8ed5f5ee55596d53359465b8d0cc290e, does), and the walk of the stills is not written as a command. |
| `curly-trout-glow-line-pause-2026-12-08` | looked up | Holds: the commands are in the README and in `probe-fable/commands.txt`, which stays; the side before is on `main`. |
| `stroller-wheel-mirror-2026-09-12` | run | Holds from `main`: `mirror.py` with the frozen inputs makes the three review sheets pixel for pixel, and its picture equals the one the next stage froze. |
| `curly-marmot-sizes-are-settings-2026-12-21` | run | Holds: from the merged branch the `block-10x13.png` command is accepted and draws a city of that block with its readout. The scene is another than the kept one, since the game has changed; the same picture is the commit's, on `refs/pull/2539/head`, not run here. |

**What it shows.** "Made again" from `main` gives a new picture of the same thing, not the same
picture, wherever the game draws it; the same picture needs the commit, and for a squash-merged
branch that is a commit under `refs/pull/N/head`, not on `main`.

**Not checked:** `tools/render-models.sh --all --check` was not run to its end (it takes hours), so
that no render family reads a picture that goes rests on reading the families' scripts: they read
their scripts, the small tables those name, installed art and their own scratch renders. That the
sentences read were read rightly rests on one reader.
