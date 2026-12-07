# The two planners' plans for the tutorial's thoughts, with their critiques and discussion

**Claim.** This folder is the working of the joint plan of the tutorial's thoughts (the record `2026-12-06-curly-puffin` says how it was made): two independent plans, one by the Fable planner and one by the Opus planner, each planner's critique of the other's, and three rounds of discussion that ended in one signed plan. It shows what each planner conceded and held, so that a set-aside idea can be found again. The plan the queue builds from is `docs/todo/2026-12-06-sunny-tapir/plan.md`; `joint-plan.md` here is the copy as the planners signed it, which outlives that file when the entry closes.

**Limits.** The three probes are throwaway rigs that walk days 1 and 2 of the tutorial route along its line, with the real baby and no crowd and no cars, on six seeds (4400, 5152, 71717, 4431, 5165, 71808; the hint walk on the first three). They measure first sight, the noise a source charges and when its halo is lit, and the hint watchers' ups and downs as they are today. They say nothing about a player who arrives on the near side of the van's street, about cars and the crowd, about what lowers the man shouting's cost (the measuring build owes these), or about whether any thought reads well; a person judges that. The source revision is `main` at the planners' worktree of 2026-12-06 (the engine in the outputs is Godot 4.7.2); the Fable planner's probes ran in a worktree based on main at `887877e41` (the Opus planner ran none). The sentences in the critiques and discussion that cite `design.md`, `plan-opus.md` and the worktree `design-noise-bubbles` cite files of this folder and a worktree that no longer exists.

**Files.**

- `design.md`: the Fable planner's plan, written alone.
- `plan-opus.md`: the Opus planner's plan, written alone.
- `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md`: each planner's critique of the other's plan.
- `discussion/r1-fable.md`, `discussion/r1-opus.md`: round 1, each answering the other's critique and proposing the joint plan one line per difference.
- `discussion/r2-opus.md`: round 2, the Opus planner reads the Fable planner's draft of the joint plan (written to `plan.md` from both round-1 files) and answers its points.
- `discussion/r3-fable.md`, `discussion/r3-opus.md`: round 3, the Fable planner takes or holds each, and the Opus planner signs.
- `joint-plan.md`: the signed plan.
- `zz_hint_walk.gd.txt`, `zz_noise_walk.gd.txt`, `zz_sight_walk.gd.txt`: the probes, named `.gd.txt` so Godot does not load them. Their outputs, `zz_hint_walk_out.txt`, `zz_noise_walk_out.txt` and `zz_sight_walk_out.txt`, are kept whole because the plan's tables are read from them and the discussion cites them line by line.

**To run a probe again** (one Godot at a time, in a checkout of `main`; the probes read `tests/tutorial_walk_rig.gd`):

```sh
cp docs/evidence/curly-puffin-plans-2026-12-07/zz_sight_walk.gd.txt tests/probes/zz_sight_walk.gd
tools/test.sh probes/zz_sight_walk.gd
```

The same for `zz_noise_walk` and `zz_hint_walk`; delete the copy afterwards, since a probe parked on a branch is invisible from the tree. The seeds, steps and rows are constants at the top of each probe. A rerun on a later `main` differs wherever the game changed since.
