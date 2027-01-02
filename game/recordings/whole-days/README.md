# The whole days of both games

**Each day from the second to the fourteenth walked from her door to the park and home in the old game, played again in the new
one with her place given, and laid beside each other step by step**: rung 6 of the proof
(`docs/todo/2026-12-29-leafy-quail/plan.md`, section 8). `days.tsv` names the days and how each is walked.

**Day 1 is on none.** What shuts the ways off its walk is this game's own (inbox #3053 in mossy-elk, #3111 in breezy-llama), and
what is drawn for the day after that lands elsewhere all over the city, so its streets are not the old game's from its dawn on.
The rules of its way are held by `crates/the-game/tests/real_days/where_arrows_point.rs`.

```sh
game/recordings/whole-days/days.py compare FOLDER    # the new game plays them, and the table says what is the same
```

`compare` ends with 0 only where nothing differs but what `differs.tsv` has with its reason. The walks are too large for the
repository, 5 to 35 MB packed each: `large.sha256` has their sums, and `compare` refuses a walk that has none there.
**Whoever has none of them needs the old game to walk them again**, with the recorder that left with it
([../README.md](../README.md)); `sums` says whether they are the ones that were compared. The sums are those of the builders'
Linux, whose sines the old game used: on another system every sum may differ with nothing wrong.
**Every check plays `small/`**, which `days.py small` cuts out of them: `small.tsv` says after how many steps and what each is
there for, and `runner-and-comparer/tests/small_walks/whole_days.rs` holds them.

**Compared in every step:** she and the camera, the baby, the day, the orders to her, the walkers, the cars, the events, the
warnings, what is told, what is drawn (by `../steps/seen.py`, as somebody who looks sees it), and the run's log. At the day's
end the run it leaves, number by number of the save.

**As the walk begins and as it ends, all that is planned and all that is shut anywhere in the city** (`NAME.plans.gz`, one line
for each event, then the ground tile by tile): the steps say nothing of what stands far from her. The walks recorded before the
recorder wrote it have none.

**The escape is one walk**, through the building and the city to the last screen: the recorder goes past the brief between them,
and with `--past N` past the screen of a section that was lost, whose next try is the same walk's. Nobody is out there, so the
walkers and the cars are empty in both games.

**Not compared:** the ground that is laid shut, the random draws and the answers at the seams, which the new game does not
say; the light over the world, which is no quantity of what is drawn; sound, which the new game does not have; what a
thought over her head shows, and the picture a badge at the screen's edge holds, since the new game has street signs and
pictograms there and says no distance. That a thought is up is compared; of a badge, that it is up, where, and which thing
it says is coming (`../steps/seen.py`).
**That she, the camera and what is given are the same proves nothing**, since she is put where the recording has her.

**`run-…` is one run of one city, day after day to the last evening**, each walk begun on the run the one before leaves, with
every task done. Day 2's, the first here, begins on what the old game's day 1 left, which its walk has in its head. **It ends with `escape-…-on-the-run`**: day 14 leaves a run that stands in the escape, and both ways out are
walked on it to the last screen.

**The days of the two cities are walked with `--invincible`**, so that she comes home: the clock stands, nothing charges
the meter and nothing ends the day. **The walks named `lost-…` are not**: each ends in another loss, and the morning after one
begins on the run it leaves, behind her door, in both games as a page opened again begins. How the next morning comes up in a
page that stays open is on none.
