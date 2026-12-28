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
**Every check plays `small/`**, which `days.py small` cuts out of them: `small.tsv` says after how many steps and what each is
there for, and `runner-and-comparer/tests/small_walks/whole_days.rs` holds them.

**Compared in every step:** she and the camera, the baby, the day, the orders to her, the walkers, the cars, the events, the
warnings, what is told, what is drawn (by `../steps/seen.py`, as somebody who looks sees it), and the run's log. At the day's
end the run it leaves, number by number of the save.

**Not compared:** the ground that is laid shut, the random draws and the answers at the seams, which the new game does not
say; the light over the world, which is no quantity of what is drawn; sound, which the new game does not have.
**That she, the camera and what is given are the same proves nothing**, since she is put where the recording has her.

**The fourteen days of the two cities are walked with `--invincible`**, so that she comes home: the clock stands, nothing charges
the meter and nothing ends the day. **The walks named `lost-…` are not**: each ends in another loss, and the morning after one
begins on the run it leaves, behind her door, in both games as a page opened again begins. How the next morning comes up in a
page that stays open is on none.
