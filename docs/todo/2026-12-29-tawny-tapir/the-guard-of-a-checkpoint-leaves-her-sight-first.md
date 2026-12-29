# The guard of a checkpoint leaves her sight first

**What a player sees:** she goes under a checkpoint's raised boom, the guard comes out at his hut and runs after her, she shakes him off, and he is gone where he stands, at times in the middle of the street and in full view.

**Seen** in city 1009822690, day 13, after 50.4 s: he stands 188 px from her at (3754, 4500), and in the next step nobody is there. 50 times in 50 cities; in 13 of them a hut took her in, which ends his chase, and in the other 37 she had as a rule run long enough. In 15 of those 37 he was 97 to 199 px from her. In the other 22 he was at her heels, where only the test's `invincible` lets the day go on. The old game does the same in all 16 played in both.

**The player's words** on the end of his chase, not on how he goes: "if she voluntarily goes to a hut the whole pursuit has been accomplished" (PLAYTEST-129 1).

**The cause:** his row, `door_guard`, has no pace to leave at, and an event without one is over in the step it ends (`be_over()`, `game/crates/an-event/src/the_event/turn.rs`). That was made for a café that closes.

**Smallest mend** (the assistant's proposal): his row gets a pace to leave at, and his leaving is held to her sight as a barrier guard's is. **The pace alone is not enough**: he would then be taken away after six seconds, watched or not, as the dog is (the item [a-dog-that-gave-up-leaves-her-sight-first.md](a-dog-that-gave-up-leaves-her-sight-first.md)).

**Open:** whether he walks back to his hut and goes in, which a player would understand best, or only walks off.

**Done when** he is gone only where she cannot see it, or goes in at a door.
