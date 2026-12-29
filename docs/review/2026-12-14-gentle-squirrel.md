# gentle-squirrel — Does a street with a café and a van still read as a street, and is half an ice cream van a day the right price? · 2026-12-14

**What to do.** Run `tools/run.sh --seed 901 --day 7 --spawn event:moving_van --invincible --no-save`, which starts her beside the day's first moving van, and walk that street and the next few. A soft seal is a pair of moving vans, delivery vans or roadworks standing on both sidewalks of one street off her routes; on days 2 to 8 look for one with a café's tables, a market stall or another van drawn on the same street. Then play any of days 2 to 8 as you would (https://nappy.josuakrause.com/rc/?debug=1&seed=4242&day=5) and watch for the ice cream van, the van parked at the kerb that children cross the road to reach, whose pull is so wide that she walks the far side of its street.

**Where to look.** At the ground between a seal's van and what the day drew beside it. A row the day draws no longer stands within two tiles (64px) of a seal's body, and a walker no longer sets out inside one; the seal stays where it was and the row gives way. `docs/evidence/gentle-squirrel-cafe-ground-2026-12-14/` holds the corner where the trial met it, seed 901 day 7, before and after: before, the café's tables stand on the north moving van; after, the two vans stand alone and the café is drawn four tiles west of the south van.

![The corner before: the café's tables on the moving van](../evidence/gentle-squirrel-cafe-ground-2026-12-14/corner-before.png)

![The corner after: the vans alone, the café four tiles west](../evidence/gentle-squirrel-cafe-ground-2026-12-14/corner-after.png)

**The questions a run answers.** Does a street with a café and a van side by side still read as a street, a café with its tables out and a van parked a little way along, rather than two things crowded into one place or a street that looks emptied?

And is the price of the pick right? The row gives way, never what stands, and so on days 2 to 8 the day places about half an ice cream van fewer a day (2.52 to 2.04 on average over 18 cities); every other row moves by less than 0.07 a day. The ice cream van pays because its pull is wide enough to keep it to the middle of a side street, clear of the junctions her routes run through, which is where a seal stands. The other answer is that the seal gives way to the row instead: the ice cream van comes back, and a seal whose street a row has taken is closed elsewhere or not at all, which changes which ways off her routes the day closes.
