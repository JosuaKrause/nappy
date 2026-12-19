# The arrow in her thoughts and the man who stands: the critique, the probes and what they printed

**Why it is here.** The queue entry feathery-sparrow (his thought gives a player who follows the line time to act) has two
open items: an arrow in every thought of hers that names a way, and how the tutorial's dog walker looks while he stands. A
Fable designer drew one design, an Opus critic read it against the code (18 points, 4 of them blocking), and a second Fable
designer revised it. The revised design is the queue's `docs/todo/2026-12-08-feathery-sparrow/plan.md`; this folder is the
evidence behind it. What was decided and set aside is the record `tools/decisions.sh feathery-sparrow` finds (the one
named for the arrow).

**What it proves, and its limits.** Every number comes from a walk of the real game through
`tests/probes/walk_thoughts_by_seed.gd` on bare streets (no crowd), or from arithmetic over its output. The walks are day 1
(and day 2 for the critic's arrow counts), seeds 1 to 150 and the six that were once sent late, two readers: the line follower
(`WALK_REACT=1.5`) and the standing reader (`WALK_STAND=1 WALK_REACT=2.0`), with touch (`WALK_TOUCH=1`) on seeds 1 to 30. The
other 294 seeds of the gate, the crowd, day 2 for the stand, and the game in a window are not run. No picture of the new
drawings exists: nothing here shows how the man or the dog look.

**Where.** Source revision `d49bd2c72222bd70792fa3182592dcbb3f110244`, the `main` the design was read at (this folder is filed by `refs/pull/2413/head`). The probe
`tests/probes/walk_thoughts_by_seed.gd` and the game's code of that revision are what ran; neither is expected to run on a
later `main` without change. The two Python readers take the output files as arguments and need only Python 3.

## The files

| File | What it is |
|---|---|
| `critique-of-fable-by-opus.md` | The critic's 18 points against the first design, with the walks that back them (`critic/`). The plan's section 8 answers each. |
| `critic/a.txt`, `day1.txt`, `day2.txt`, `noroute.txt` | What the critic's scratch copy of the by-seed probe printed: for every *cross* thought, the arrow the first design would give and what each later look would do to it. `day1.txt` is day 1 seeds 1 to 60, `day2.txt` day 2 seeds 1 to 60, `noroute.txt` day 1 seeds 1 to 20 with the watchers given no route (how every later day sorts); each seed walked two ways (along the line, and crossing at the dog walker). `a.txt` is the first seeds of the stand's walk. The scratch probe itself was removed from the tree and is not kept. |
| `critic/edge.py`, `critic/hybrid.py` | The critic's two replays of the first design's recorded tracks (`probes/head-*.txt.gz`, `probes/today-*.txt.gz`): where the man stands on the screen and what a cheaper rule ("stand when the whole of him is in view, or she is within N px") would do. Run from any folder. |
| `critic/s6-0022.png`, `critic/s1108.png` | Two frames of the game's own burst: the tutorial's corner on seed 6 as the cloud goes up, and seed 1108, where a passer-by covers the dog. |
| `probes/head-*.txt.gz`, `probes/today-*.txt.gz` | The first design's runs: the rule "his head in view" (`head-*`) and main (`today-*`), per-tick lines of the by-seed probe with `WALK_CAMTRACK=1`. `-line-` is the line follower, `-stand-` the standing reader. |
| `probes/head_in_view.patch`, `probes/stand_in_view.py`, `probes/tally.txt` | The local edit those runs were made with (reverted since), the reader of their per-tick lines, and its tally. |
| `probes/whole8-*.txt.gz` | The revision's runs: the rule "the whole of his drawn box in her view, sent at 8 tiles where his way runs up the screen" on seeds 1 to 150 and the late six, both readers. |
| `probes/whole_in_view.patch` | The local edit those runs were made with, switched by `EXP_STAND_WHOLE=1 EXP_SEND_TILES_UP=8` (reverted since). |
| `probes/stand_whole.py` | The reader: `python3 -I stand_whole.py LABEL OUTPUT.txt[.gz] ...` prints, by the way he comes, how much of him is in view while he stands, her nearest to him, his loudest noise on her and the stall's thought's seconds. |
| `probes/tally-whole.txt` | What the reader printed for the rule, for main and for touch. The plan's section 5.2 and 6.2 quote it. |
| `probes/crosswalk_in_view.gd.txt`, `probes/crosswalk-in-view.txt` | The probe of how far the nearest crosswalk's stripes are from her and whether they are on the screen (copy it to `tests/probes/crosswalk_in_view.gd` and run it with `tools/test.sh probes/crosswalk_in_view.gd`), and what it printed on twelve cities: 47,332 road tiles, stripes within ten tiles of every one, 322 px away at most, off the screen from 0.6 percent. |

**Left out.** The designers' briefs, which name folders of the machine they were written for, and the designer's running
notes. Two scripts of the critic carried a path of the machine and read their inputs from `probes/` beside them now; text is
otherwise as written, apart from one sentence of the critique that named the machine's folder for `critic/`.

**Footprint.** 28 files, about 3.3 MB; no file is over 1 MB.
