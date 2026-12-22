# The column has room for all its trucks

**What the player gets:** day 13's column is always three trucks, one behind the other, wherever on the main road she is when it comes.

**What it takes.** `_send_the_column()` and `_bring_the_column()` (`src/resistance/happenings.gd`) ask for room for the whole column, the front truck's place and the two spacings behind it, and take the other end of the road, or a place further down the lane, where there is none. A truck is still created out of sight, as it is today. A case with her near each end of the main road fails without the fix. The change that sets the spacing (160 px is proposed, in the entry brisk-toad) asks the same at the new spacing.

**What is judged:** by the reader of the change: that no two trucks are ever created closer than the spacing.
