# The walking decay is recorded as the bar took it

**What to do.** `Baby._record_decay()` records the decay the bar actually took, after the clamp at zero, and no longer the walking decay at its nominal rate while the bar is empty. Then
`ExcitementSource.net_landed()`, which subtracts a source's share of the decay of the last five seconds from what it landed, reads from a calm bar what the halo's own doc says: the nets sum to the
bar's rise. The dog walker on day 1's route line then lifts his rim above its floor: half strength at 7.1 or 7.7 s, 17 px before he is beside her.

**What it keeps.** The two M174 records set how the halo shares the decay and how the caret nets against it: `2026-09-20-M174-the-rows-are-corrected-for-the-decay-and-the-halo-and-the-caret-say-what-the-bar-does` (found with `tools/decisions.sh M174`; it answers PLAYTEST-112 2's "which of the two moves is the player's to say" by correcting the rows and making the halo say what the bar does) and `2026-09-23-M174-the-caret-follows-a-pulse-across-its-horizon-and-shares-the-decay` (every live source joins one shared decay, `ExcitementSource.net_landed()`, and each caret takes its share of the horizon's decay by the same arithmetic). **The fix keeps their arithmetic**: the shares, the floor at zero and the horizon are untouched, and only what the window records changes (the decay the bar took, not the nominal rate). The caret and the halo stay in rough agreement (PLAYTEST-115 7: "the halo will match roughly the caret"): the caret's projection reads the same shared decay, so a probe checks both before and after the fix, and a caret that now reads high against a halo that reads right is a finding of this entry, not of the amendment.

**What it must not change.** Whether a rim is drawn (the rate at her above `ExcitementHalo.CONTRIBUTION_FLOOR`, 1.0 a second), the caret's projection beyond what the check below shows, and the nominal rate where it is used for
anything but the sources' nets.

**Its files:** `src/player/baby.gd` (`_record_decay()` and its doc); `tests/test_meters.gd`, the baby's meters, for the decay recorded as taken and the nets summing to the bar's rise from a calm bar;
`.claude/skills/cues/references/halo-and-projection.md`; `docs/EVENTS.md`, the entity halo's row, if it says how the decay is counted. `src/ui/excitement_halo.gd` and `src/world/excitement_source.gd` are left
alone: their docs already say "the decay the bar took", which the fix makes true. `tests/test_halo.gd` is left alone too: its rig answers `decay_in_window()` with a number of its own (`tests/halo_rig.gd`).

**How it is measured.** The `RIM2` lines of `zz_glow_critique_fable_out.txt` in `docs/evidence/sunny-tapir-glow-plans-2026-12-07/` give, for every tick a rim is drawn on day 1, its strength as built and what it would be with
the net taken as the bar's own rise:

| Thing, on the route's line | Half strength, as built | Half strength, by the bar's rise | Top, by the bar's rise |
|---|---|---|---|
| The dog walker, all six seeds (rim from 6.1 or 6.7 s) | never | 7.1 or 7.7 s, 17 px before he is beside her | 1.0 |
| The man shouting: 4400, 71717, 5165, 71808 | never, 19.8 s, 19.7 s, never | 18.3, 18.6, 18.5, 18.4 s | 0.92, 1.0, 1.0, 0.55 |
| The man shouting: 4431 | 21.1 s | 20.3 s | 1.0 |
| The man shouting: 5152 (she meets him at the trough of his shout; the bar peaks at 2.2) | never | never | 0.37 |

The builder's own measurement is `tests/probes/curly_puffin_sight.gd` before and after, on the six seeds, days 1 and 2, bare and with the crowd (each rim's seconds, top net and first tick at half
strength against the tick the bar has risen 3.75 points), and one busy later day for how fast every rim brightens from a calm bar and how many crowd bodies then wear one. It reads the halo's records first, and
checks the caret's projection in the same pass, since the caret and the halo are meant to agree roughly (PLAYTEST-115 7). It is a fix of a few files with a test, not a design for two planners.

**Build 3 of sunny-tapir does not wait for it.** The glow line's rule, its suites and the probe's held numbers read "drawn", which the fix never changes, and the two share no file under `src/` or `tests/`; the one
file both may edit is `docs/EVENTS.md`, in different rows. **One thing waits:** the by-eye check of the rim under the line. Before the fix that rim is at its floor on all six seeds; after it, it is at half
strength or more for 1.0 of its 1.7 s under the line at the dog walker, and for 1.1 to 2.2 s at the man shouting on five seeds. The fix does not move the line: fixed or not, half strength comes only after about
3.75 points have landed, and never on a pass that costs her nothing.

**To look at by eye:** two stills of the line's first frame, at the dog walker on the route's line and at the man shouting on the crossing walk, taken with the fix, coming back early in the pull request.
