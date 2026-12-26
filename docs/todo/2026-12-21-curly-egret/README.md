priority: next
after: 2026-12-25-sandy-bunny

# curly-egret — Day 13's army trucks can be created on one spot · filed 2026-12-21

**This is a finding of an agent and not the player's words.** The player did not say it; no note of theirs is behind it. The band `next` is the filer's proposal.

**The finding**, read in the code and not run. On day 13 a column of three army trucks comes down the main road, each 128 px behind the one in front (`Tuning.COLUMN_SPACING`). It is first warned of by a badge at the edge of the screen, at a place for the front truck just out of her sight up the road. Where the road ends before that, the place is held at the end of the road, half a tile in from the map's edge, and is taken if it is still out of sight. Nothing asks whether the two behind fit: `_bring_the_column()` in `src/resistance/happenings.gd` holds each of them at the same end. With the front truck less than 128 px from that end, the second and third are created on one spot, and with it at the end all three are; less than 256 px from it, the third is closer behind the second than the column's spacing. They drive the same lane at one speed, so they stay as they were created, and two or three trucks look like one.

`_send_the_column()` picks the end the column comes from by whether there is room for the front truck alone. The other way of bringing it, the one a scene recipe uses, does ask that all three fit (`column_fits_at()`).

**A larger gap widens the stretch.** 160 px is proposed for the longer army truck (pull request #2542, the army truck at the mail truck's scale), and then the same happens within 160 px of the end for two on one spot and within 320 px for the column's spacing.

**It waits for the game in Rust** (sandy-bunny, the whole game moves to Rust): pull request #2899, the army truck at real size, carries its mend and stays open as the source (golden-pelican says why).

**Items.**
1. [the-column-has-room-for-all-its-trucks.md](the-column-has-room-for-all-its-trucks.md)

**Proposed, not asked for:** the whole entry: the player has not been asked and has not said whether they have seen it.
