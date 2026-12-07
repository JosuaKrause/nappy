# Round 2: the Opus planner answers the joint draft (`plan.md`)

I read the draft and `discussion/r1-fable.md` whole. I checked every figure against `glow-ticks-opus.txt`,
`zz_glow_critique_fable_out.txt` (the `RIM2` lines) and build 2's `probe-output.txt`, and the mechanism
against the code. **I agree to the draft and sign it with the three small amendments below.** None of
them changes the design: each corrects a sentence to what is measured or to what the code already has.

## Checked and agreed

- **The two crossed points.**
  - **The count in `HintLedger`:** agreed. The ledger has `has_shows_left(hint, limit)`,
    `record_show()`, `refund_show()` ("a bubble taken down before she could see it"), `photograph()`
    and `give_back()`, and it is a `RunSubState` saved under its own key.
    - A HUD flag forgets on reload.
    - The HUD's one give-back is tied to `Tuning.RUN_TAUGHT_DAY`: `hud.gd` clears `_taught_run` only
      when `day == Tuning.RUN_TAUGHT_DAY`, and that comment says `_taught_pause` is given back on no day.
    - So the ledger is the right place, and my round-1 concession to the HUD flag is withdrawn.
  - **"A glow means its noise is reaching her."**: agreed. Every `RIM2` line at the dog walker reads
    0.20 at the line's first frame, fixed or not, so "That glow" points at what may not be found yet.
- **Route's-line table:**
  - The line falls at 6.4 or 7.0 s, the dog walker 76 px ahead.
  - He is beside her 0.8 s later (nearest at 7.2 or 7.8 s).
  - 1.7 s of rim under the line (the rim ends at 8.0 or 8.6 s).
- **Crossing-walk table:**
  - **4400, 71717, 5165, 4431:** the line at 18.1, 18.5, 18.5, 19.4 s. The man shouting is 157, 70, 70
    and 180 px away (my tick lines), nearest 1.0, 0.6, 0.6 and 1.9 s later. Under the line: 1.9, 2.2,
    2.2 and 3.0 s of rim (it ends at 19.9, 20.6, 20.6, 22.8 s).
  - **5152 and 71808:** the line at 18.5 and 17.9 s, at 18 px. His words have stood 1.7 and 1.3 s (up at
    16.8 and 16.6 s; obsolete at 18.5 and 17.9 s), with 1.6 s of rim under the line.
- **The facts of section 1:** the leaf blowers (13.2 to 13.7 s at 176 to 182 px on 5152; 11.5 to 13.8 s on
  71717), and the man shouting's half strength as built on 71717, 5165 and 4431 at 19.7 to 21.1 s.
- **Section 4's table, recomputed from the `strength then` column:**
  - **Dog walker:** half strength at 7.1 or 7.7 s, 17 px from him; top 1.0. Half strength or more for 1.0
    of the 1.7 s of rim under the line on all six seeds.
  - **Man shouting:** half strength at 18.3, 18.6, 18.5, 18.4 s (4400, 71717, 5165, 71808) and 20.3 s (4431),
    with tops 0.92, 1.0, 1.0, 0.55 and 1.0. On 5152 never; top 0.37.
  - **Under the line, man shouting:** half strength or more for 1.7, 2.1, 2.2, 2.1 and 1.1 s on the five
    seeds, and 0.23 to 0.50 at the first frame.
  - All as the draft says.
- **Section 5's park-thought claim:** the line ends at 21.1, 21.5, 21.5, 22.4, 21.5 and 20.9 s; the park
  thought goes up at 22.5, 21.7, 23.1, 22.5, 23.1 and 21.1 s. It holds on every seed, with 0.1 to 0.2 s to
  spare on 4431, 5152 and 71808. Build 3's probe should report that gap, since the crossing walk's own
  times may move it.
- **The halo-fix entry:** agreed as written, including its probe, the caret check (PLAYTEST-115 7), its
  size (a fix of a few files with a test, not a design for two planners), and that build 3 does not wait.
  Only the by-eye check of the rim under the line waits for it.

## Amendments

1. **The HUD already holds the run; there is no new hand-over from `main`.**
   - `main.gd` calls `_hud.use_run(_run)` (line 840), and `hud.gd` keeps it as `_run: RunState` and
     already reads `_run.header()`. So the ledger is `_run.hints()`, the same `RunState.hints()` the
     draft names.
   - **Section 3's `HUD` row becomes:** "Hands `HudLines` the run's `HintLedger` (`_run.hints()`, from
     the `RunState` it is already handed by `use_run()`)."
   - **Section 11's file list drops `src/main.gd`.** The builder confirms that `HintWatch` counts in the
     same `RunState.hints()`, which the draft says it does.
2. **The crossing walk's dog walker is a prediction, and two sentences state it as fact.**
   - The `SEEN` lines give his rate on the far sidewalk as 0.0 on all six seeds, so the far sidewalk is
     outside his field. A rim while she is on the junction box's crosswalk is not measured: his rim is
     first drawn 100 px from her on the route's line, she is in the box from 6.5 or 7.1 s, and he is
     then 70 px away.
   - **Section 1's third bullet becomes:** "A walk that crosses as his thought asks is outside his field
     once on the far sidewalk (his rate there is 0.0 on all six seeds); whether his rim is drawn while she
     is on the crosswalk is not measured. Build 3's probe measures it."
   - **The corrected 14.2 sentence** ("a player who crosses as told sees the dog walker's not at all")
     becomes: "a player who crosses as told sees the dog walker's, if at all, only while on the
     crosswalk".
   - This matters to the probe: the held "six of six on each walk" may be met at the dog walker on the
     crossing walk, not at the man shouting. The reported "seconds the dog walker's rim is drawn at all"
     already covers it, so nothing else changes.
3. **Section 1's fourth bullet: "within a second of his thought going up".**
   - On 4431 his thought goes up at 17.4 s and his rim at 18.4 s, exactly 1.0 s, so the sentence holds
     only read inclusively.
   - **It becomes:** "within a second of his thought going up (1.0 s on 4431)", or "by 1.0 s after".
     Wording only.

## Still disagreed

Nothing. I sign the draft with amendments 1 to 3, which the drafting planner can apply without a further
round. None of them reopens a pick.
