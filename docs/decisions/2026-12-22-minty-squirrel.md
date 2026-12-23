# minty-squirrel — Two who get out of a vehicle are there at once, and its door shuts before they run · 2026-12-22

Of the clip of the riot van's door, in which the first policeman stood there, walked aside, and the second followed while the door
was still open. It changes the order the record brisk-toad-leafy-hedgehog set; the rest of that record holds.

**The player's words** (inbox #2659 in silky-bison), direct quotes: "the first policeman appearing then slowly moving over doesn't
look right. can they both appear at the same time?" and "also the door should close before they start running". Later, of the
riot van's clip with the two there at once: "both at once looks better" (inbox #2673); and of its door, which stood open for 0.2
seconds with both men outside before it shut: "in general doors should close immediately after the person appeared" (inbox #2673).

**Built.**
- **Two who get out of one door are outside in the same picture**, side by side before it, and neither steps aside.
  `VehicleDoor.stands_at()` takes which of how many; the wait for the second and the step aside are gone. They stand
  28 px apart, feet to feet (`TWO_APART`), which keeps each one's raised hand, cap and arms off the other.
- **The door shuts as soon as they are there**, for every vehicle, on hinges or sliding. It opens, it stands open in the first
  picture they are seen outside in, and it shuts from the next one on: a door on hinges is shut there, a sliding one has slid
  shut at most 0.15 seconds after the first. The rule holds that moment itself, one `Passage` to each opening
  (`VehicleDoor.passage()`), so it is the same at any tick and frame rate. Nobody runs or walks off before it is shut. The raised hand is up
  from the picture he is first seen in, as in the game, and is up while the door shuts. Back in by the same order: it opens,
  they are in, it shuts, and only then the vehicle drives on.
- The clips and sheets of `docs/evidence/brisk-toad-the-doors-open-2026-12-22/`, made again. **The game still draws no door.**

**When each is there and runs**, in seconds from the vehicle's stop, the door beginning to open with it. "Today" is the game,
which draws no door: the men are there at once and run after their second with a hand up. "Before" is the order of the record
brisk-toad-leafy-hedgehog.

| Who | Today | Before | Now |
|---|---|---|---|
| Sliding door (both vans across the screen), there | 0 | 0.15, the riot van's second 0.55 | 0.15, both |
| Sliding door, runs | 1.0 | 1.15, the riot van's two 1.55 | 1.15 |
| Sliding door, shut again | | after they ran | 0.3 |
| Door on hinges (police car, the vans' back doors), there | 0 | 0.2, the riot van's second 0.6 | 0.2, both |
| Door on hinges, runs | 1.0 | 1.2, the riot van's two 1.6 | 1.2 |
| Door on hinges, shut again | | after they ran | 0.2, the picture after they are there |

**How much nearer she can be by then**, in pixels, going straight at the vehicle, at today's pace (92 px a second walking, 168 running) and at 1.35
times it, which comes with pull request #2615.

| Seconds | Walking | Running | Walking at 1.35 | Running at 1.35 |
|---|---|---|---|---|
| 0.15 | 14 | 25 | 19 | 34 |
| 0.2 | 18 | 34 | 25 | 45 |
| 0.55 | 51 | 92 | 68 | 125 |
| 0.6 | 55 | 101 | 75 | 136 |
| 1.0 | 92 | 168 | 124 | 227 |
| 1.15 | 106 | 193 | 143 | 261 |
| 1.2 | 110 | 202 | 149 | 272 |
| 1.55 | 143 | 260 | 193 | 352 |
| 1.6 | 147 | 269 | 199 | 363 |

**Nobody gets less notice than today, in time**: each man stands with his hand up for a second from the frame he is there, and
from the stop to his run is 0.15 or 0.2 seconds longer. **In distance she can be nearer when he appears** than today, by the rows
for 0.15 and 0.2, as before for the first man and far less than before for the riot van's second. Against the order before, the
riot van's two run 0.4 seconds sooner, and its first man, who stood 0.4 seconds longer for the second, has his second alone. Each
install checks the fairness contract of the man who gets out with these pixels in it.

**Picks, open to the player's overturn** (the builder's).
- The picture in which somebody is first seen outside, or first gone into the vehicle, shows the door still open, and the
  shutting is seen from the next one on. The other reading of "immediately" has the door already shut in that picture, so that
  a door on hinges is never seen open with anybody before it.
- The two stand 28 px apart about the middle of the opening, the distance the game puts between two who get out of one
  vehicle, so the install moves neither along it. The raised hand reaches 17 px ahead of its man's feet, and at 23 px or less
  one man's hand lies on the other's cap. The sliding door's opening is 24 px wide, so each has 7 of his 18 px before it
  and the rest beside it; at the back they cover 46 px of an opening 45 wide.
- That the door shuts first for every vehicle, the fire truck and the police car too, is read from "We should be consistent
  there" (inbox #2614 in merry-alpaca), as the queue's entry reads it.

**Rejected.** Counting the shutting from the moment they are through the door (`through_after()`), with each install and the
clips finding the first picture for themselves: a clock seldom lands on that moment, and at the game's 30 ticks a second the
first tick with them outside came later and found a door on hinges already shut. The two one behind the other at the same place with the first stepping aside, which the player did not like. The
two 1 px apart, each half before the sliding door's opening: the rear one's raised hand lay on the front one's cap, and
the hand is the warning. Keeping them that close with the rear one raising his other hand, for which there is a picture: it
turns him away from where both run, and in the game a man turns to her, so it would hold for one direction only. The
door standing open for 0.2 seconds with them outside before it begins to shut: the player wants it shut immediately. Holding the
raised hand until the door is shut, which would add to the time before the run for nothing.

**Not tried.** The game. The back-in order is held by the rule and seen in the police car's and the unmarked van's clips, not in
the riot van's, whose men do not come back.
