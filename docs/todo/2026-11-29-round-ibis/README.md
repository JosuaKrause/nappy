priority: next

# round-ibis — The park cordon's claims hold on every city · filed 2026-11-29

**Found** by the review of the tutorial-ground pull request, which confirmed it on origin/main (a8db2bde0): `tests/test_park_cordon.gd` fails some check on 5 of the 8 seeds 4242 to 4249 (4243, 4245, 4246, 4248 and 4249). The park cordon is the police who tape off day 12's swing park once she reaches the swing, closing the open edge to the one gap nearest her and walking the park's people out through it. The failures: "the gap stays open while they are inside the line, away from it, and it is owed its tape (0 frames, 0 with it taped or closed)" on four seeds; on 4246 "the last gap is taped about 12s after the touch (13.5s)" and both checks that a street musician leaving at or just after the touch leaves through the last gap; on 4248 the musician walked out stays in her view 21.9s against the 10.0s a walk out of it takes. The builder of that pull request measured the same on origin/main (3 of 8 seeds from 4242 to 4250 pass), and the suite's pinned seed was moved to one that holds.

**Proposed, not asked for:** filing it, and the band `next`, are the filer's; the player has said nothing of the cordon's claims. **Read as:** either the cordon's behaviour is wrong on some cities (the gap shutting on people still inside it, a person walked out lingering in her view) or the suite's claims are narrower than the behaviour and each wants restating. Which one is the design's call, so it is asked and not guessed.

**Items.** `which-is-wrong-the-cordon-or-its-claims.md`.
