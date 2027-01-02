# woolly-pelican — The robber at a chalk mark stands near enough to come · 2027-01-02

The robber is the man who waits in the alley of a day's chalk mark, from day 6 on.

**The player's words:** "The new city layout puts the robber too far from the chalk mark. So the robber doesn't actually get
triggered." (inbox #3127 in coral-gecko). From before: "the robber should be 2/3rds through the alley not pressed against the edge
of it" and "yes touching the mark shouldn't wake him from the correct side and if the alley is long enough -- the main reason for
this is so the robber is not at the edge of the alley which makes him easier visible and easier to avoid" (inbox #432 in
minty-hedgehog); told that she nearly always wakes him at a walk, "It's fine. If there is enough heads-up the player can still
properly get the chalk mark" and "The reason for putting the robber far away was because it was impossible" (inbox #761 in
minty-lemur); "robber at inner end of the courtyard is fine. I encountered it in game and it worked well for me. you just have to
lure the robber out first." (crisp-moose 3).

**What gives way:** "touching the mark shouldn't wake him … if the alley is long enough". Every alley is long enough since the blocks
are ten by twelve tiles (downy-bunny), so it had become the rule and not the exception. That he stands inside the alley, and that the
mark can be got, stay.

## Counted

40 cities (90210 and on in steps of 31), each of days 6 to 13, the mark the day dawns with: she is put on the sidewalk before the
mouth and walks by the keys, with the game's own camera, to the mark and back out. The smaller blocks are 8 by 8 tiles with streets
of 192 px, laid by this game with its pace and his notice of today. Of the 319 or so marks some 55 are left out, as she stood
against something at the place she was put.

| | the smaller blocks | before | now |
|---|---|---|---|
| alleys that run up the screen: how far he stands from the mark | 155 px | 240 px | 155 px |
| she walks on to the mark and back: he notices her | 100% of 127 | **0% of 138** | 100% of 139 |
| she turns as soon as it is read (36 px short) | 60% | 0% | 50% |
| alleys across the screen: how far | 155 px | 197 px | 155 px |
| on to the mark and back | 100% of 119 | 100% of 114 | 100% of 117 |
| she turns as soon as it is read | 100% | 6% | 100% |
| courtyards: how far | 115 to 528 px | 202 to 756 px | 155 px |
| on to the mark and back | 5 of 8 | **0 of 8** | 8 of 8 |

Who goes straight back is charged after his 1.75 s of warning about as often as on the smaller blocks: in alleys up the screen 23%
(18% there), across it 56% (60%), and runs from him. Who stands on the mark for a second is always charged. In one of the 264 marks he
caught her, where the walk of the count ran her against something on the sidewalk.

**Why never at 240 px:** he notices within 225 px, and only where his warning is in her picture, which reaches less far up and down the
screen than across it. **Why never in a courtyard:** he stood in the tile farthest from the mark, a corner. The passage is one tile
wide, so past a passage of more than one tile there is no clear line from the mark to who stands out of its line.

## What he does now

- **No further than 155 px from the mark** (`MARK_GUARD_WITHIN`, `game/crates/resistance/src/tasks/guard.rs`), two thirds along where that is
  nearer. In an alley of ten tiles that is 63% of the way, in one of twelve 53%, with 117 px or more of alley behind him.
- **In a courtyard he stands in the line of the passage**, no further off than that either, and no longer in the corner.
- Never within 62 px of the mark, in no wall, out of her view and of his notice as he is put down: as before. Where his ground is
  refused he is tried on as far as 155 px, then back toward the mark, and only then past it.
- His place in a courtyard drew up to 24 numbers from the day's stream where the courtyard was deep; it draws none now. On such a day
  what the task draws after him comes out otherwise than it did on that seed.

**The 155 px are our pick, open to the player.** Counted over 12 cities: one tile nearer (123 px) he notices her before she has read
the mark in every alley, and charges nearly everybody who goes on to the mark in an alley across the screen (100%, 36% up it). One tile
farther (187 px) nobody who turns as she reads wakes him in an alley up the screen, and who goes on to the mark has him notice her
and hardly ever charge (none up the screen, 15% across it).

**Rejected:** a share of the alley smaller than two thirds: alleys of ten and of twelve tiles would have him at two distances, and it is
the distance that decides. A wider notice for him: it is every alley robber's, and up the screen his warning would still be out of her
picture.

## The same look at the other distances

| What | Its number | On the larger blocks |
|---|---|---|
| The mark moves to an alley within so much of her, while she has not noticed it | 400 px | No longer on as much of the city: 36% of the sidewalk tiles lie that near a mark's place, 51% on the smaller blocks. 60 walks of 90 s found the mark in 73%, 82% there. **550 px, which has the 51% again, found it in 72%**, so the number is not what is short, and it stays: it is the screen's, just past what she sees |
| She has noticed the mark | 150 px, 1 s | the same: it is one tile in from the street |
| A task's place near the mark, and how far a roadblock is looked for | of the block and street as laid | grows with them |
| Day 13's guard round his roadblock | 62 to 261 px, by his notice | the same: no alley or block in it |
| How far day 13's guard chases | 3,900 px | a little over six blocks with their streets, over eight on the smaller ones. He still reaches her from anywhere she sees him |
| Day 10's neighbor | starts 400 px or more from her and walks 55 s | measured anew with the blocks (downy-bunny) |
| Day 10's raid: the vans and the patrol car's beat | 3 to 7 tiles along her street from her door | the same: they are at her door |
| **Day 13's column of army trucks** | comes once she is within 480 px of the main road's middle, or 100 s into the day | **short of the next street**, whose middle is 608 px off (448 on the smaller blocks), so from there it no longer comes: only as she turns toward the main road |
| The power goes out on the last night | 512 px from the station | the same: it is what her picture reaches |
| An event for her way is laid once she is away from home | 400 px | less than a block and its street, so sooner in blocks; never out of reach |

Nothing else of the tasks is a number of that kind. The column is no task and is left as it is, for an item of its own.

## Recordings

**Every recording of the old game is held to the bit as before, and none leaves.** What he does to her moves everything after it
(who bumps into her, the meter, what the day draws next), so a comparison without him alone lost eight of the twelve small walks:
the sixth and the tenth day, the evening lost to the clock and the morning after it, the days lost to a cry and to a roadblock, and
those cut to what is laid on her way and to day 13's guard. So how far from a mark he stands at the most is handed in
(`ResistanceTasks::with_mark_guards_within()`, `Made::with_the_old_games_mark_guards()`), and the comparer and the recorded dawns and
walks of `resistance` play with no bound, which is the old game's two thirds. Two things of the old rule are gone all the same, the
courtyard's corner and its draws: a recorded walk of a mark in a courtyard would differ. None of those that are checked in is one;
the large set of whole days lies outside the repository and was not played.

**Held by:** `tasks/guard/tests.rs` and `tasks/alley/tests.rs` (where he may stand, in a long alley, a short one and a courtyard, and
that whoever reads the mark is within his notice), and `the-game/src/play/tests/tasks.rs`, in which she walks in to the mark of day 6,
wakes him and gets away: at a walk where she goes back at once, at a run where she stood about.
