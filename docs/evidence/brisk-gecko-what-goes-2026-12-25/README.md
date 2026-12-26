# What old evidence can be made again

**Why it is here:** the player asked for old evidence that can easily be made again to be deleted
(inbox #2834 in bouncy-bunny), and the table is read and reviewed before anything goes.

**Claim and limits.** `table.md` says for every folder under `docs/evidence/`, as it is at commit
02d90371bce41c56ea43ebe34ccff8183009b40c, what would go, what stays and why. Nothing is deleted by
it. What names a folder is found by searching text, in that commit and in the heads of the open pull
requests the table lists. Whether a folder says how it was made is judged by whether a script, a
command or a flag is written, not by running it; ten folders were tried (below). MB counts the files
as they are, not git's history, which stays as large.

**How.** `uv run python tools/evidence_deletion.py --ref 02d90371bce41c56ea43ebe34ccff8183009b40c
--out <file>`; `--list <file>` writes a line for every file with its verdict. The open pull requests
and their heads move, so a later run differs where they do.

**The rules the tool applies** are picks, open to the player's overturn (which old evidence stays,
which goes and how it is left findable is the orchestrating session's proposal; how a pick is found
in the tree is the builder's). The ones that decide the most:

- A folder that a document names stays whole, also where only one of its files is named.
- Records and playtests keep nothing; their links are rewritten to a commit.
- A folder with no script, no command in its README and no command in a record that names it stays as
  a doubt, a capture of the game among them.
- A folder of an image model's output stays as a doubt, whole.

## Ten folders drawn by lot

Drawn with Python's `random.Random("7d9a421b9").sample` from the folders with files that go, as an
earlier state of the tool listed them at commit 7d9a421b923a4aaecca0ffff32380e433c2a46b4. All ten
still have files that go in `table.md`. Three were run; for the others, what the folder names was
looked up in the commits.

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
their scripts, the small tables those name, installed art and their own scratch renders.
