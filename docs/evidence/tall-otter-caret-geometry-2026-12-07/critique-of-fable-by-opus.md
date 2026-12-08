# Critique of the Fable design by the Opus planner (caret-geometry, tall-otter)

Read whole: `design-fable.md`, `probe-fable/` (README, the tutorial probe's patch, `geometry-retired.txt`,
`geometry-not-retired.txt`, `follow-summary.txt`, `tall_otter_follow.gd.txt`), against main at 15a22b815
and my own decomposition (`probe-opus/`).

## Agreed, and the same conclusion reached two ways

Both plans build **no course model and change nothing under `src/`**, replace the last bullet of the cues
skill's `references/halo-and-projection.md`, close the entry with a record, and send to the board only an
option neither picks (projecting her along her street or route; Fable adds counting what a thing already
lands in its caret, which would overturn lilac-hare's gain above the present: agreed, it goes to the board if
anyone wants it). The two measurements agree where they overlap: the car accident reads 58.3 high when she
turns (Fable) against my 58.9 high as built and 0.0 with her real course; the two flocks with no caret before a
full-red rim are flocks she turned into (Fable: 183 and 191 px off her line, inside the 150 px notice; mine:
0.0 to 4.1 projected as built, 43.9 to 49.1 with her real course).

## Where Fable is right and my plan changes

1. **(a) The rig fault is real, and it is the root of the entry's figures.** The game's tick runs
   `EventManager.step_the_repeats()` first (event_manager.gd, `_tick_the_events()`), which calls
   `EventStreaming.retire_finished()`; `tests/probes/curly_puffin_sight.gd` steps only `step_what_is_ahead()`
   and `step_the_encounters()` (its line 530 and 532), so a finished instance stays in the world, its clock
   (`EventInstance._clock`, frozen once `is_gone()`) stops, and its `landed()` never drains. I met the same
   fault from the other side: my first run read the loose dog 21 low and the flock 36 low against `landed()`,
   and I measured the window by `landed_ever()` differences instead. That worked round it for my columns; Fable
   found the cause. **What it changes:**
   - **My decomposition: nothing that it reports, except the population.** My columns are projections (a
     finished thing projects 0, `_projects()` false) and `landed_ever()` differences (a finished thing lands
     0); neither reads `landed()` or a rim. What retirement does change is the world: `step_the_repeats()`
     also brings back what repeats, so the retired walks meet a different set of things. The agreement above
     (58.3 against 58.9) says the effect is small.
   - **My "heavy landings" count is withdrawn.** I counted things that landed 40 points gross in five seconds
     (23, of them 15 men shouting) and called that the full-red case. A rim is net of its share of the decay,
     so it is not the same count. Fable's retired figure stands for the record: **5 full-red rims, all pigeon
     flocks; 3 had the amber caret first, 2 did not**, both because she turned into them.
   - **The merged records that read rims off this probe**, which the fault biases one way only: a frozen
     ledger raises the total the decay is shared over (`net_landed(landed, total, decay)` gives each live source
     a smaller share), so **a live rim's net reads high, never low**, and an analysis that reads every source's
     `landed()` (lilac-hare's `analyze.js`, unlike the game's halo, which picks only sources with a present
     contribution above `CONTRIBUTION_FLOOR`) also counts finished things as lit.
     - **lilac-hare** (`docs/evidence/lilac-hare-caret-plans-2026-12-07/`): the rim figures move (the
       "5 of 8 full-red rims had no caret", the 470 full-red thing-ticks, every "difference to the rim 5 s on"
       per rule and per kind, the loose dog's 20 low, the "rim follows" counts, the day-1 dog walker's 10.3 and
       3.3); the caret figures do not (the 25 things amber, their seconds and first ticks, the game's net against
       column C), since a finished thing adds nothing to the projected series or the bar. Its README gains the
       limit and the record the pointer, as Fable proposes.
     - **bouncy-walrus** (`docs/evidence/bouncy-walrus-halo-rim-2026-12-07/`): its `RIM3` lines are drawn rims
       only, but their net is the shared one, so its tables may read high wherever a finished thing's ledger sat
       in the total; its claim (the decay the bar took, recorded after the clamp) is about a per-frame number the
       fault does not touch, and its stills are the real game. The README gains the limit.
     - **Not in the coordinator's list, same limit:** the `GLOW` figures of
       `docs/evidence/curly-puffin-sight-and-beat-2026-12-06/`, `sunny-tapir-sight-two-2026-12-07/`,
       `sunny-tapir-glow-plans-2026-12-07/` and the probes of `dotted-hare-glow-cross-plans-2026-12-07/` read the
       same shared net. A claim there that a rim stays low survives (the bias is upward); one that a rim reached a
       strength may not. The record lists them; nobody re-measures them unless a decision rests on one.
2. **(b) No played walk and no review item for the wreck.** I proposed one. Fable's straight rig settles what
   I said only a walk could: walked into, the wreck's caret is amber 5.2 s before a full-red rim, top net 66.6
   against a top rim of 66.0. What is left, whether a caret over a street she did not mean to take annoys, is
   answered by the player's own words (PLAYTEST-115 7: the caret is what she gets if she keeps going), and an
   open point their words answer is not put back to them. It rides on any playtest. I withdraw section 4's
   review item.
3. **(c) The straight-walk probe goes in the tree.** It is the rig my section 7 asked for to reopen a course
   model, and **verify** parks a probe worth running again under `tests/probes/`. My decomposition stays a patch
   in the evidence: it is an edit to `curly_puffin_sight.gd`, useful only beside a question like this one.
4. **(d) My side finding is not an entry.** It survives the fault (my "both real" against "both real at the
   rate it really had" columns read neither `landed()` nor a rim): the caret's live rate, which undoes a
   telegraph's or a quiet notice's damping for the whole horizon, reads the dog walker about 6 high, the flock
   about 5, the patrol car about 5 on all ticks. Fable's straight rig shows the same thing for the flock (10 to
   18 high, the burst fading inside the horizon) and the patrol car within 1.1 there. Every one is on the careful
   side, and none moves a caret across 40 in either measurement but the flock at 30 px off its middle (net 48.9,
   rim 37.0), which is still a rough agreement. It goes in the record as a known over-read that reopens only if a
   caret over a thing is reported followed by a pale rim.

## Where Fable is wrong or short

1. **(a) The fix belongs in `curly_puffin_sight.gd` in this build, not only in a patch.** Fable's fork 3 leaves
   the rig and the probes alone because "they count what is seen, not ledgers". This probe does not: its own
   `_glows()` sums `item.landed()` over every source into `total_landed` and prints each drawn rim's
   `net_landed()` against it, so its committed `GLOW` output carries the upward bias today, and the record will
   cite it. One line, `_events.step_the_repeats(CurlyPuffinSight.STEP)` before `step_what_is_ahead()` in
   `Walk`'s tick, as the game's tick and `EventManager.step_the_repeats()`'s own doc ("a caller that ticks only
   some of the events by hand ... calls it in the tick's place") say. `tests/tutorial_walk_rig.gd` is different:
   it has no meter (its header: "No crowd and no meter"), and three suites (`test_tutorial_dog_walkers`,
   `test_wrong_way_on_the_walk`, `test_remembered_park`) and four other probes read it for sight and route,
   where a finished thing changes nothing it reports; it stays, and its header gains the sentence that it does
   not retire the finished, so a ledger read on it is wrong. The cues reference carries the rule either way.
2. **The straight rig leaves out the one pursuer whose amber caret matters.** Every lethal pursuer shows the
   doubled red caret once its course reaches her (`caret_strength()` asks `will_be_lethal()` first), so a
   "stays with her" model of the amber caret would mostly move a hidden number; Fable's dog walks show that
   (red 1.75 to 3.75 s before the catch). But **the man the police patrol lets out at heat stops her and never
   ends the day** (`EventCatalogue._out_of()`: `LethalSpec.none()`, `stopping_her_for(OFFICER_STOP_EXCITEMENT)`),
   so he can carry only an amber caret, and his stop lands `OFFICER_STOP_EXCITEMENT` (40) over
   `Tuning.OFFICER_STOP_SECONDS` (1.0 s): a full-red rim by construction, from a spike in `current_intensity()`
   (`has_stopped_her()`) that no projection of his field, straight or followed, contains. The entry names "the
   police patrol"; Fable walked only the car. **The parked probe gains his walk** (the patrol at a heat past
   `EventDef.HEAT_INVESTIGATES_LEVEL`, she walking straight on and beside), and the record states whether his
   stop's full-red rim has an amber caret before it. If it has none, that is its own entry, the stop's lump in the
   projection, not a course model; it does not block closing this one.
3. **The parked probe should read the caret the game's way.** `tall_otter_follow.gd` works out the net itself
   (`ExcitementSource.net_landed(gross, whole, given_back)` from its own stepping) and steps its bar by a copy of
   `Baby`'s rule. A copy is what a single source with no world needs, and its header says so; but the caret's net
   should come from the source: tell it `set_expected_horizon(whole, given_back)` and read
   `expected_impact_at(her)`, so a parked probe goes on measuring what the game draws when the arithmetic moves.
   Its limits (open ground, no walls, no crowd, one thing, a calm bar, walking pace) go in its header and the
   record, as the README has them.
4. **Fable's "no walk reaches a full-red rim without a caret before it"** holds for the rows walked; with the
   stopping policeman unwalked, the record says "for the rows walked" until his walk is in.

## Still disagreed

- **Whether the fix goes in `curly_puffin_sight.gd` itself** (mine: yes, one line, in this build; Fable: a patch
  and a rule in the cues reference).
- **The stopping policeman's walk in the parked probe before the record is written** (mine: yes; Fable's plan
  has no walk of him).
- Everything else above is conceded or agreed.
