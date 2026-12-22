# The houses of the game in the modelled fronts

What each house of the running game looks like with a bay and a floor of two tiles, drawn from the parts of
`art/illustrated/house-fronts/`: seed 4242, day 2, the player's view, zoomed out so that a whole house is in
the frame.

Taken on the pull request's branch at commit 0f67fe2d2031c292b7e81c79ffe605144d0879ee, with
`tools/shot.sh <file> 3 --seed 4242 --day 2 --player-view --invincible --no-title --zoom <0.45 to 0.75>` and
her stood before each house by a start tile that is no flag of the game. The colors are cut to 256 per picture.
What they do not show: how fast it draws, and any day but the second.

The four `bricks-*.png` are the commit after, the one that adds them: the same places and more with the houses in
the yellow and the red bricks of the approved fronts, brown between, and her own house brown.

The other pictures are the commit that adds them, or its uncommitted state just before: `windows-*.png`, where every
window of a house is dealt its own kind; `day-13-*.png` and `blackout-*.png` (day 14 with `--blackout`), the late
days; `burnt-*.png`, day 6 with every house of the city set burnt by a line that was never committed, since no house
of seed 4242 burns by itself where she can be stood. In the late and burnt ones a boarded house's door still shows
its light and the windows are the ones from before they were dealt one by one.
