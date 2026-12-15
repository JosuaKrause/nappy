# A parked vehicle heads the way the lane beside it goes, before and after

**Claim.** On a street running up the screen, the delivery van, the ice cream van and day 10's riot
van stood side on across the sidewalk before the change and stand end on along it after, seen from
the front where the lane beside them goes down the screen and from behind where it goes up. On a
street running across, the moving van and the repair van pointed west on both sidewalks before and
point the way their lane goes after. On a street running up, the moving van on the west sidewalk,
headed down the screen, showed its ramp before and shows its front after; the repair van looks the
same before and after, having one end picture.

**Limits.** Each pair is one still of a run before the change and one after, the same seed, day and
place; the crowd and her own place differ a little between the two, since a run is not replayed
frame for frame. The stills are cropped from 1280x720 frames at the size they are drawn on screen,
without scaling. They show what is drawn; the bodies, which do not change, are measured in the
record gentle-plover.

**Files.** `up.png`: a street running up, each row before (left) and after (right): two delivery
vans either side of a street with a repair van beyond them (seed 4242, day 8), a delivery van on an
east sidewalk (seed 4242, day 9), an ice cream van on a west sidewalk (seed 4242, day 9), the riot
van on a west sidewalk (seed 4242, day 10), a repair van (seed 77, day 8) and two moving vans (seed
4242, day 8, west and east sidewalk). `across.png`: a street running across: a repair van on a south sidewalk (seed 4242,
day 8) and two moving vans, north and south (seed 4242, day 1).

**How.** Before: commit `ca531d3d2a9bd24cb2c6321ab5d27688b9044460`. After: commit
`311078726dd1f4b92210345835d9ec29426d65c0`, except the moving vans on a street running up, taken at
commit `911ef75ae8dd1c6a8e22e83b9b62fe937a1da042`, which draws the van headed down from its front
(`refs/pull/2344/head`). Each frame:

    tools/shot.sh <out>.png 3 --seed <seed> --day <day> --spawn event:<row> --invincible --no-save --player-view

with the rows `delivery_van`, `ice_cream_van`, `night_raid`, `repair_van` and `moving_van`. The
frames are cropped round each vehicle and laid two to a row; only the crops are kept.
