# A calm courtyard of the escape is not shut

**A bug of the game as it is.** On the last night the streets off the escape's routes are sealed, and a seal can stand over the mouth of a courtyard that is one of the calm places on the route: of 140 cities planned with the game's own random stream on day 14's ground a seal covers such a mouth in 12, and in 9 she cannot get in (seeds 26, 27, 35, 39, 74, 78, 80, 128 and 135). No exit is lost.

**What it is:** `FinalePlanner._archways_walked_through()` gives the seals the archway's tiles to keep clear of only for a court with more than one archway. Asked for every court the chain goes through, the reviewer's trial cleared every seed of 20 to 85 that failed.

**Waits for:** nothing. **city**, **godot**, **verify** and **writing-tests** govern the files. **Checks:** a case on the seeds above that fails today; every exit and every calm place of the route reached on a wide sweep; no street left unsealed that is sealed today but for the one the court opens onto, and what stands there instead.
