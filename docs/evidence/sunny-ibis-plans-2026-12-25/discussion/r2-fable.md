# Round 2, the Fable planner: the draft read against the code, and the four new things worked out

Against main at 3a72a0cf1, `plan.md` whole. No run was made: paper settles all four. **Not signed**: three sentences have to
change. None is a disagreement about the plan, and with them in I sign.

## The four

**1. The guard at `INF`: holds.** For the crowd's brakes the test can never pass with `own` at `INF`
(`comes_down_to()` is finite), so the guard changes nothing there. For `StandsAtOnce` it would pass wherever `there` is over
`NOTICES_WITHIN` (`stands_in()` is `INF`, `comes_down_to(INF, road)` is `INF`), so without the guard the long path is the short
one. With `own` told, an event's car passes exactly where today's sums answer `INF` for that stretch: every place counts from
`there` on, so `stands_in()` is `INF` at each, `comes_down_to()` takes its other branch only for a speed of nought, and
`_before_she_is_in_front()` returns at its first test. The same to the bit, not only as the car takes it.

**2. `gains_within()`: holds, at any speed.** `stands_within(road)` is `sqrt(n² + crawl² + 2 * hard * road) - n` with
`n = hard * NOTICES_WITHIN`, so it rises by `hard / (v + n)` a px where it answers `v`. That is the formula, and it falls as `v`
grows. A halving ends with a place that holds and one a 64th further that does not. At the second, `stands_within()` is over
`stands_in()` there (the test failed, strictly), so over `own + spare`. Were it under `own` at the first, it would pass `own`
between the two and rise from there by more than `spare` in less than a 64th, at no more than `hard / (own + n)` a px: it
cannot. The step of `stands_within()` at nought px (from nothing to 15.5 px/s) is under every car's own speed, so it is not
between the two. Where the halving does not run (`far == near`) the one place failed and is over `own + spare` itself. `_tightest()`
is the same case with `level` as its far end, which the draft's "last place" says.

**3. The band test in step 1: holds on today's city, by a factor of two, and the draft does not say what it rests on.**
- That she is clear leaves `_meets_her()` nothing to find: `straight_on_until()` passes over a circle further beside the
  piece's line than half its width, the circle and `TOUCHES_WITHIN`; `side_touched()` needs her within `TOUCHES_WITHIN` of its
  ground; `_pushed_off()` moves her only from inside it. On one side at both ends and walking straight, she is never nearer
  between them than at the nearer end.
- **What the hair has to cover.** Her walk is ten sums in 32-bit places, and the stroller's place takes each of hers and adds
  its own: up to one step of the float at her place for each of the ten. The band test's "after" is one sum. So up to 10.5
  steps of the float between the two. Under 8192 px a step is 0.00049 px, so **0.0051 px against the 0.01**. From 8192 px on a
  step is 0.00098, so **0.0103: over it.** The city is 6976 by 7524 px (her home, the middle block, is at 3488, 3762). A city
  a tenth taller is past the hair.
- **Sentence to change** (section 2, the band): "...their radius, `TOUCHES_WITHIN` and **0.05 px**. ... The 0.05 is for the
  steps of her walk: ten sums in 32-bit places, the stroller's twice over, up to ten steps of the float where she is, which is
  0.005 px in today's city and 0.02 in one four times as large." It clears next to no ask fewer.
- **And one clause more in the same sentence:** "For each piece within the road asked about (`begins_after() <= road`, the
  ones `DrivenWay.touches()` asks, the one that begins at its very end included)". `touches()` stops at the first piece with
  `road - begins_after()` under nought, so a piece that begins exactly there is asked with nought px left, and a builder who
  writes "under" drops it.

**4. A piece's `VehicleThere` made at the first ask and kept: holds.** A `Piece`'s place and heading never change once it is
laid, the way's vehicle never changes, and the plan lets no way or piece be filled anew. So it is the same object whenever
it is made, and it holds nothing of her. `RoadShare` keeping a way keeps only geometry.
- **Sentence to add** (section 2, `DrivenWay`): "A `Piece` holds the vehicle, never its way, and a `VehicleThere` holds neither
  its piece nor its way: a ring of `RefCounted` is never freed (**godot**), and five ways a tick would stay." No answer
  changes by it; a builder who reaches the vehicle through the way leaks one way an ask.

## One sentence that was not new, and reads two ways, one of them unsafe

**Section 3.1, `road`.** The draft: "`road`: the px before its ground is first over the crosswalk." `_ask()` already has a number
of exactly that description: `comes_over_it`, the first place of the **whole way** over her **ground** (`ground_with()`). The
test needs another: how far along the way **this stretch** is first over the crosswalk **as far as she leans**
(`begins_after() + over.x`, with `over` taken of `leans_over`), as `probes-opus/shaped.gd` has it.
- **`comes_over_it` is the larger of the two.** `leans_over` is her ground grown by her reach and `STANDS_SHORT`, about 36 px,
  so a car on one straight piece is over it 36 px sooner. Told 36 px of road too many, `comes_down_to()` and `stands_within()`
  answer more than they may, and a car is told nothing where today's pace is under its own. That is the unsafe direction.
- The suite's two paths would very likely show it. The plan should not leave it to the suite.
- **Sentence to change:** "`road`: the px along its way before **this stretch's** ground is first over the crosswalk as far as
  she leans (`begins_after() + over.x`, `over` of `leans_over`). Not `comes_over_it`, which is of the whole way over her
  ground alone and comes later."

## Everything else

Read whole against the code, I found nothing else to change. My twenty rows are in it as written; `_is_too_far_off()` stays
after the new test; the lazy least time and `leans_over()` once a tick are in step 1; `of()` asks `ground_with()` itself.
That an arc's place passed over sets no `goes_on_at` is said with what it rests on. The new form can only tell a car a lower
pace than today's there, never a higher one, since a stretch is passed over only where its pace is proven no lower than the
car's own.

**With the three sentences changed (0.05 px and its reason with the clause on which pieces; `road`; the ring) I sign.**
