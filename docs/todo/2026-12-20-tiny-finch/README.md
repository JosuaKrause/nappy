priority: now
after: 2026-12-19-curly-marmot

# tiny-finch — No calm zone is one block, and the city is as large as that takes · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-lilac-hedgehog.md`). Direct quotes: "the whole point of a bigger city was to allow for bigger parks by default"; "there should not be 1x1 parks anymore. only 2x2 (and 1x2, 2x1 potentially -- we need to look at a model of one to see whether they feel right). we need to expand the city to accommodate the same number of parks. if 13x13 is enough that is good but we might go even bigger"; "courtyards also follow the same rule -- no 1x1 calm zones!" (inbox #2473 in lilac-hedgehog). They asked for it first as "if we get more larger parks maybe we need to increase the overall size of the city / number of blocks." (inbox #2442 in plush-yak). Later, of pictures of small parks, first "small parks look good, too, honestly all variations can go in" and then, narrowing it, "well the small parks only if there is still a reason in the game for them to show up" (inbox #2735 in pebbly-hawk).

**Read as** (the assistant's reading, not the player's words):
- No calm zone of any kind is one block: parks, courtyards, woods and quiet squares alike, the park of day 1 and the one with the swing included. The ordinary one is two blocks by two.
- A park of one block is the one thing the later word leaves room for: it exists after this change only where the
  game still has a reason for one (inbox #2735 in pebbly-hawk). Whether there is such a reason, day 1's park and
  the swing's included, is open, and the plan settles it.
- One by two and two by one are both parks of the city, the narrow one too: shown a model of each, the
  player said "long parks look good, too" (inbox #2672 in round-heron).
- A city has as many parks as today, and as many blocks as that takes: 13 by 13, or more.
- The market squares with the stalls are no calm zone and keep their size.

**It starts once the new streets are on** (step G, which is golden-pelican's, so this line holds also where curly-marmot closes before and its `after:` lifts), and everything is measured on them: "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" and "without that we won't get useful numbers from any park decisions" (inbox #2475 in lilac-hedgehog).

**An aim for the new city, not an item of this entry:** the player expects its design to do without the
yellow lines, "the plan is that the new city design makes the yellow lines completely obsolete" (inbox
#2690 in azure-sparrow).

**Context.**
- A city has 11 by 11 blocks (`Tuning.CITY_BLOCKS`), odd on both axes so that her home is the middle one. Its calm places are 8.7 on average, 3.2 of them parks; most are one block. One area of four blocks always stands and at most one more large one (`Tuning.MAX_CALM_ZONES`).
- **Frame rate is no argument against a larger city**: people, cars, live events and scenery are kept only near her (inbox #2473 in lilac-hedgehog). What grows is the time a city and a day take to make (at 13 by 13 blocks 2.3 and 1.8 s against 1.7 and 1.2, section 5.4 of feathery-hawk's plan).
- That section's table is of a larger city with today's small calm places and their number unchanged, so it says what goes wrong if the blocks alone grow: 2.8 calm places near her door against 4.0, longer walks.
- The baby falls asleep more slowly on a larger lot (`Tuning.sleepiness_calm_multiplier()`), a rule made when a lot of four blocks was the exception.
- **It replaces** in feathery-hawk's plan: section 5 (one long park, the city stays 11 by 11), its step L, and which kind of hedge a park gets by its size.

**Items.**
1. [a-model-of-the-larger-parks-and-a-courtyard.md](a-model-of-the-larger-parks-and-a-courtyard.md)
2. [the-sizes-of-the-calm-zones-and-of-the-city.md](the-sizes-of-the-calm-zones-and-of-the-city.md)

**The band `now`** is the filer's proposal: the player takes it up right behind the new streets.
