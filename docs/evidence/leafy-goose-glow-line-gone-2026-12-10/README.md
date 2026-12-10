# The glow line is gone: day 1, a rim with her thought alone (2026-12-10)

**Claim.** On day 1, at the moment a thing to keep away from wears its rim, the HUD's text line holds her thought
and nothing else: the sentence "A glow means its noise is reaching her." that the teaching line said at such a
moment is not drawn. **Limits.** One burst of one windowed run on one seed. The walk is the route's line recorded
by an earlier probe (bearings rounded to whole degrees): the same walk, not the same world tick for tick. In this
run the dog walker's thought (6.5 s) goes up with him out of view, and the moment shown is the leaf blower man's
(thought up at 9.3 s, obsolete 0.07 s later, replaced at 9.8 s). That moment is one the removed line was said at
(a thing to keep away from, its thought obsolete, its rim drawn); that the removed line would have stood here is
read from those `cue` lines and from the rule it was built on, not from a run of the previous build on this walk.
The previous build's own frame, with its line standing under the dog walker's thought, is
`docs/evidence/bouncy-walrus-halo-rim-2026-12-07/dog-walker-rim-after-seed-5152-wait-8.2.png`.

**Source revision.** `c859c92ba`, on the branch `game-leafy-goose-glow-line` (its game code is the pull request's
final game code: the later commits change tests, docs, records and this folder only). After a squash merge the
commit is reachable through the pull request's `refs/pull/<n>/head`.

**Command** (windowed, from the worktree; `--player-view` draws the release HUD; the burst starts 7.5 s in):

```sh
tools/shot.sh /private/tmp/glowline-still2.png 12 --seed 5152 --day 1 --player-view --no-save \
  --walk "2.34@228@1@270@1@270@1@270@1@270@1@270@1@270@1@270@1@180@1@180@1@180@1@180@1@180@1@270@1@270@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@180@1@90@1@90@1@180@1@180@1@180@1@108@" --press snapshot_burst 7.5
```

The burst came from the run `rig-080005-seed5152-v0.30.0-rc.11-232-gc859c92ba` (its `asked/burst-11819042-001`).

## What is kept

| File | What it is |
|---|---|
| `burst.json` | The burst's own timing: 36 frames over 2.99 s of wall time; each frame is at the `elapsed_seconds` it lists. |
| `frame-0020.png` | 8.8 s into the run: no thought stands and no line. |
| `frame-0024.png` | Just before the leaf blower man's thought goes up. |
| `frame-0026.png`, `frame-0028.png`, `frame-0030.png`, `frame-0032.png` | His thought up (the cloud with the sound lines), her words in her voice on the HUD, his rim drawn orange round him, and nothing else on the text line. |
| `frame-0036.png` | The next thought (the way back to the route) and its words: the one line of text is her words, as before. |

The run's `cue` lines for the burst's seconds (the whole log is not kept; it holds nothing else about the claim):

```
  6.5  cue      thought bubble: walk_wide/dog_walker (show 1), case cross
  7.6  cue      thought bubble: walk_wide obsolete after 1.07 s
  9.3  cue      thought bubble: walk_wide/leaf_blower (show 1), case keep_away
  9.4  cue      thought bubble: walk_wide obsolete after 0.07 s
  9.8  cue      thought bubble: walk_wide/leaf_blower replaced after 0.47 s, its show given back
  9.8  cue      thought bubble: back_to_route (show 1)
```

No `glow line` line is written, since the `cue` entry has none any more.
