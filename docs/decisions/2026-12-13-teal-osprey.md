# teal-osprey — The crowd's pedestrians are the modelled ones, in two walks of eight pictures · 2026-12-14

The item "Two walks of eight frames in the crowd" (pull request #2218). Every pedestrian of the crowd is drawn from the model of speckled-magpie, in one of its two walks, which it is given at random when it appears and keeps as long as its coat. It stands with both feet down when it stops.

**From behind there is hair alone, to the collar**, after the player's "why are the ears showing in the south to north walking pedestrian one?" (inbox #2221 in sandy-ibis). The back and the two back diagonals have a head of their own, shorter at the nape, since the first one's hair hung 2px below the collar.

**The pace, open to the player.** One cycle, two steps, for every 54px of ground in every direction: the rate the player picked for the mother at her speed ("1.7 (b) looks good", inbox #2214 in woolly-lemur). That the pedestrians follow it is proposed. The model's own stride covers 35px of the game's ground going east, 27 on a diagonal and 22 going north or south, so the standing foot slides 10, 14 and 16px a step. The item asked for a foot that stays where it was put down; that takes one and a half times as many steps going east and two and a half times as many going north or south.

**Nobody moved.** The walk is read off the walker's own random state without drawing from it. The position, speed, heading, coat and facing of the whole crowd are the same before and after at every tick of 35 seconds, in three cities on days 1, 9 and 14. The size counted at the map's edge and the stride the walking strategy prices keep the old picture's values as constants, and the mother has a stride rate of her own.

**Cost, on one desktop; no phone was measured.** Walkers are redrawn two and a half times as often and not four, since a cycle covers more ground. The redraws take 0.06 ms more a frame; the whole frame's median is 0.15 ms longer at about 12 ms, inside the 1 ms by which runs of one version differ. The crowd's atlas page goes from 272×218 to 522×490, 39 to 197 KB to download and 0.2 to 1.0 MB in memory. Eight pictures a cycle stay, and fewer are the first thing to lower if a phone shows it.

**The western views are the eastern ones mirrored**, after the player's doubt that mirroring works for a modelled picture (inbox #2222 in sandy-ibis). Nothing on this model is on one side only. The three western views were rendered for real and compared: the walk posed by hand differs in at most 5 pixels a picture, the library's in 66 to 127, out of 2184 in the coat and the trim together, since its measured body sways a degree or two unevenly. Six pairs side by side showed no difference to the eye. A mirrored picture is the true western one half a cycle later, so somebody who turns from south to south-west, or from north to north-west, swaps the forward leg at that moment, about 16 such turns in view in 35 seconds of a day 1 by the review's count; the picture changes about as much as in a turn to the east. Rendering them would add 102 pictures. Kept mirrored on that, a pick open to overturn.

**Other picks open to overturn.**
- The people who get up and leave a closed park on day 12 are the modelled ones too, since they were drawn with the crowd's pictures. They change looks as they get up.
- The two walks are shared out evenly.

**Not done as first planned.** The pictures are a direct PNG family, `art/illustrated/crowd-walkers/`, and not transfers of the 20 drawings, which are deleted: a transfer keeps its drawing's size, and a stride does not fit a standing figure's.

**Still drawn by hand:** people at rest in a park, the passer-by a van's man holds, café guests, workers and other people of the events, and everybody in uniform (the entry's next item).

The pictures, the numbers and the commands are in `docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13/`.
