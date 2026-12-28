# Parked vehicles lower on their sidewalks

A pair of moving vans on a street running across, at four heights: with the footprint in the middle of the sidewalk, as the rule has it, and 6, 12 and 18 px lower. The roofs reach 16 px over the lower sidewalk, which is what the entry fluffy-otter builds. Put together from the art, daylight, not captured from the game. The question comes from the player: the vans' "horizontal sidewalk position is too high up on both sides" (inbox #2554).

- `vans-lower-on-their-sidewalks.png`: the four side by side.
- `heights.py`: lays them side by side. Each `street.png` is the one of `docs/evidence/brisk-toad-moving-vans-real-size-2026-12-21/sheets.py` at 14a4f4519a7b6ea694dfe0b2db9ee8f237e99051 (`refs/pull/2545/head`; its README has the commands and the commits of the streets, the ground and the fronts), `--only street`, with two lines changed: `spot = (low + high) / 2` is 0, 6, 12 or 18 more for a street running across, and the roof stands at `self.across.ends - 16`.

Free beside the box, above and below it, in px of the sidewalk's 72: 18.5 and 18.5, then 24.5 and 12.5, 30.5 and 6.5, 36.5 and 0.5. She needs 28 to pass, so from 12 px on the van's body has to shut the whole sidewalk by a rule of its own.

## On a street running up

The player's test: "can the player sneak past it on the street side while being impossible to hit by cars?", and the rule after it, "pressed against the truck" she has to be hit (inbox #2554). `vans-nearer-the-street.png` has the pair in the middle of the sidewalk (A) and 9 px closer to the street (B), her pressed against one of them and a car in its lane. In A her middle is 1.2 px past the curb, in B 10.2. A car as wide as it is drawn (23.4 px on each side of its line, 32 px from the curb) reaches her from 8.6 px on. In B 3.8 px are left between the van's box and the curb's edge and 21.8 px at the wall, where she needs 28.

`up-the-street.patch` is what `sheets.py` of the moving vans got for B (for A its two 9s are 0); `pair.py` lays the two side by side.
