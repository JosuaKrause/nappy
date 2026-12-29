priority: now
after: 2026-12-25-sandy-bunny

# sunny-ibis — The crowd's places are worked out once, and whoever walks or drives keeps to a plan · filed 2026-12-25

**It was said of the old game, and is asked of the game in Rust now.** What the crowd's placing and its step cost there is measured first, on the player's phone among others. The two signed plans rest on the old game's figures and are built only where the new ones show the same need. The change to Godot's build (#2862) goes with the old game.

**The player's words** (the playtest file is `docs/playtests/2026-12-25-spotted-otter.md`), of the lag, direct quotes, in the order said:

- "about hangs? would caching placement results help? why do we need to guess for placement anyway? can't we precompute this?" · "at least partially?" (inbox #2819 in spotted-otter), after they were told that the title's shot lags because the crowd tries place after place for a car it is missing, on every tick.
- "well I was hoping for a more general solution but if it improves the intro that's at least something" (inbox #2819 in spotted-otter).
- "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter).

**Read as** (the assistant's reading, not the player's words):

- Where somebody of the crowd may be put is worked out ahead and looked up, and not found by trying places until one passes; and this for the whole crowd, not for the title's shot alone.
- A walker's or a car's path is worked out once and kept, and worked out again only when something unexpected happens.

**The change to the engine** (pull request #2862: the release page's build of Godot keeps which function a method's name means, instead of searching for it at every call). The player's words, direct quote, asked whether it goes into the web version at `/rc/`: "Out it in the web version and I can measure" (inbox #2864 in gentle-lynx). **Read as** (the orchestrating session's reading): "Out" is "Put"; it goes into the web version once its review finds nothing more, and with #2862 merged it is in the build of `/rc/`. Their "I wouldn't go to hack the engine just yet." (inbox #700 in velvet-marten) is lifted for this change alone. **Measured on their phone** (the record sunny-ibis-azure-heron): with the 34 cars, the build with this change, what she means to a car worked out once (#2868), the car crash and the large heaps went from about 15 pictures a second to 22, 30 and 33 in three runs. The gain is the engine's change and #2868, and partly the phone's own difference between runs; no record tells them apart, and none of it is the engine's change alone. **Open:** whether the change stays for a release, which the measurement is to decide and they have not said.

**Beside it.** olive-wombat (on the phone the game lags and she jumps) holds the lag they met, the intro's stutter among it; this entry is the general way they ask for. merry-walrus (the game is laggy again) is the lag on a laptop.

**The band `now`** is the note's.

**Items.**
1. [the-crowds-places-are-worked-out-once.md](the-crowds-places-are-worked-out-once.md)
2. [the-crowd-walks-on-a-plan.md](the-crowd-walks-on-a-plan.md), whose signed design is [plan.md](plan.md)
3. [what-she-means-to-a-car.md](what-she-means-to-a-car.md), whose signed design is [what-she-means-to-a-car-plan.md](what-she-means-to-a-car-plan.md)
