priority: next
after: 2026-12-25-sandy-bunny

# leafy-osprey — Cars stand inside each other in a crossing's box · filed 2026-12-19

**This is a finding of a review and not the player's words.** The player did not say it; no note of theirs is behind it. The band `next` is the orchestrating session's pick.

**The finding.** On `main` today, cars overlap in a crossing's box (the square where two streets cross). The second review of pull request #2416 counted them on 24 city-minutes of lattices with a fifth of the streets shut: 20 meetings of two overlapping cars on `main`, in 1,195 frames, which is every frame in which two cars overlap at all, whatever the depth. 778 of those frames come from one spot on one lattice, where cars turn round again and again, so that is where a tracer looks first. The deep ones, 30 to 40 px inside each other, are on `main` as well; the review did not count them apart. In the one meeting it traced frame by frame, a shallow one, two cars coming from crossing arms shared the box because the second could no longer stop when the first began its turn. The deep ones are not traced.

**Items.**
1. [trace-the-cars-inside-each-other-in-a-box.md](trace-the-cars-inside-each-other-in-a-box.md).

**Proposed, not asked for:** the whole entry: the player has not been asked and has not said whether they see it.
