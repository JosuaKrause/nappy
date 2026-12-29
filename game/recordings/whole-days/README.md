# The whole days of both games

**Each of the fourteen days walked from her door to the park and home in the old game, played again in the new one with her
place given, and laid beside each other step by step**: rung 6 of the proof (`docs/todo/2026-12-25-sandy-bunny/plan.md`,
section 8). `days.tsv` names the days and how each is walked.

```sh
game/recordings/whole-days/days.py record FOLDER     # the old game walks them; one that is there is left alone
game/recordings/whole-days/days.py again FOLDER      # once more: both walks have to be the same, then their sums are kept
game/recordings/whole-days/days.py compare FOLDER    # the new game plays them, and the table says what is the same
```

`compare` ends with 0 only where nothing differs but what `differs.tsv` has with its reason. The walks are too large for the
repository, 5 to 35 MB packed each: `again` writes their sums into `large.sha256`, and `compare` refuses a walk that has none there.
**Whoever has none of them has the old game walk them again**: `record`, then `sums`, which says whether they are the ones that
were compared. A walk takes one to four minutes. The sums are those of the builders' Linux, whose sines the old game used: on
another system every sum may differ with nothing wrong, and `again` in a folder of its own is what holds there.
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
say; the light over the world, which is no quantity of what is drawn; sound, which the new game does not have.
**That she, the camera and what is given are the same proves nothing**, since she is put where the recording has her.

**`run-…` is one run of one city, day after day to the last evening**, each walk begun on the run the one before leaves, with
every task done. **It ends with `escape-…-on-the-run`**: day 14 leaves a run that stands in the escape, and both ways out are
walked on it to the last screen.

**The fourteen days of the two cities are walked with `--invincible`**, so that she comes home: the clock stands, nothing charges
the meter and nothing ends the day. **The walks named `lost-…` are not**: each ends in another loss, and the morning after one
begins on the run it leaves, behind her door, in both games as a page opened again begins. How the next morning comes up in a
page that stays open is on none.

**The walks from `lost-to-a-cyclist` on in `days.tsv` are there for a moment no other comes to**: each way to lose a day that a
few steps can hold, day 3's fire with its engine, the laid way of day 2. What they walk is written in the words of the recorder
(`../steps/record.sh --help`), and [`../moments/met.tsv`](../moments/met.tsv) says which moments they are the first to meet.
