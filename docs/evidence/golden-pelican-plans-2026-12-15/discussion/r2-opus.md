# Round 2, the Opus side: the six points still disagreed in plan-draft.md, and what else to change

Read: plan-draft.md whole, `discussion/r1-fable.md`, main at 674aeeb1d. New evidence: `probes-opus/lane_rules_d1.py`
with its output `lane_rules_d1.out.txt` (the three-body test D1 names, as arithmetic on the joint plan's geometry:
the test the draft names runs on the fixture after pull request D, which does not exist yet, and every number it
would compare is a position across the road, so it can be worked out exactly now), and the evidence READMEs of the
three models on their branches. **All six are agreed below; one (D3) goes to the player as the fork already does, with
a joint pick proposed.**

## D1. Which lane a standing body shuts: **agreed, the draft's rule (line or band)**

`lane_rules_d1.out.txt`, on a road of 96 (near lane 0 to 48, line 24; far lane 48 to 96, line 72; a real-size car on
its line covers 0.65 to 47.35 or 48.65 to 95.35):

| Body | Line-or-band rule (draft 3.4) | Shared middle tile | Overlap with the far lane's cars |
|---|---|---|---|
| the fire truck's width, 53.2, centred in the near lane (-2.6 to 50.6) | near | near and far | 1.95 |
| a disc of 12 at 38 from the curb (26 to 50) | near | near and far | 1.35 |
| the firefight, 18 to 78 | near and far | near and far | 29.35 |

The rules part only where a body overlaps the other lane's cars by under 2 px, and the plan already lets the driving
fire truck overlap the oncoming cars by 2.6 (draft 4.1, "wider than its lane while driving"). My round 1 counted any
overlap as "in their way"; today's code does not. Today's rule is "a body shuts a lane when it covers the lane's
line" (`GroundShape.tiles_under()`, ground_shape.gd:120-127, a tile middle being a lane's line today), and it lets a
body reach to just short of the next line, overlapping that lane's 28-wide car by 14, half its width. The draft's rule
at Q lets the same: 23.35 of a 46.7 car, half its width. So the line-or-band rule is today's rule carried over, and
the shared tile is stricter than today, shutting both directions for a stopped fire truck, army truck or unmarked van.
The band clause covers a small body between a line and the yellow line (the disc of 12). r1-opus.md's A3 concession
to design.md 4.1 is withdrawn in favour of the draft's 3.4.

## D2. Whose road the horn's time is for: **agreed, the road she stands on, the wider in a box**

It is the contract's wording (**crowd-traffic**: the horn "long enough to walk the whole width of it", the painted
carriageway she chose to step onto), and it covers my turning case and Fable's straight case (a car crossing the main
road's box while she stands on its 96) with one rule and no question of where a car is in its turn. It is also the
simpler code: the time is read once per tick from her tile, not per car. The extra horn is 0.6 s for cars at a box of
the wide roads only. The watch stays 452 (185 × 2.2 + the longest half-length, 44.3).

## D3. The backing truck: **goes to the player, as the draft's fork does; joint pick proposed: option 1**

The draft's fork is right that this is the player's. For one pick in it rather than two:

- **Option 2 changes where the row may stand**: it would stand on half the streets it does today. That is a change of
  placement, and the player said "the overall placement logic will still stay the same and blocked paths will still be
  blocked the same way" (amber-lemur #2336 statement 5). **Option 3** changes what it blocks (a lane from junction to
  junction). **Option 1** keeps both: it stands where it stands today, shuts its sidewalk and no lane. Its cost is
  the picture, 47 px of truck inside a wall on a street running up where today about 12 px are (the row's comment
  already buries "its box end ... in the frontage", event_catalogue.gd:1803-1804).
- So the joint pick is option 1, because it is the one that keeps the player's own words, and the picture is the thing
  they are asked to judge. If the Fable side keeps option 2, the fork carries both picks with these reasons, which is
  what it does now; the disagreement is then the player's to settle and not ours.
- **Its lethal core: agreed with the draft**, and my "at the box end" withdrawn. The core stays where today's field
  stands, on the sidewalk 48 from the curb (today's body covers 20 to 76, so its middle is 48), not 47 px inside a
  wall. With option 1 she can come within 15.9 + 14 = 29.9 of it on a street running up and 24.7 + 14 = 38.7 across
  (the box's width, D5), both under 46, so it still ends the day when touched.

## D4. A parked vehicle's field: **agreed**, with one sentence to add

`GroundShape.distance_to_spine()` is zero inside a rectangle (ground_shape.gd:178-183) and `field_distance()` prices a
standing body's field over it (ground_shape.gd:202-205), so a body that became a rectangle would carry every radius
out by its half extents: noise the player left for later. The field keeps today's shape (a point) and radii; only the
solid becomes the footprint, as the crash already separates them (`BodySpec.declared_pieces()`).

The sentence to add to the draft's 4.2: **the field's point is the vehicle's own middle where it now stands.** A
van that moves from the curb to the middle of a sidewalk running across carries its field 16 px with it (32 from the
curb where today 16), and 9 px on a street running up (25.1 where today 16). That move is the whole of its noise
change and goes on section 7's list for the noise pass. The alternative, a field left at today's 16 from the curb
while the van stands at 32, is a field off the thing that makes it, which the player would see as noise from nowhere.

## D5. The three widths: **agreed that the install measures them; the draft's numbers are corrected**

The three "at most" numbers are not footprints by the study's measure (the tire box, without the mirrors), and
their own READMEs say so:

- the backing truck: "58 long and 30 wide over its mirrors, 26 over its box" (README line 134 on
  art-brisk-toad-backing-truck), so 49.4 at 1.9 by the box, not 56.6. That is the 26 both first plans used.
- the riot van: "On the ground it covers 50 by 31, its running boards and mirrors included" (README line 115 on
  art-brisk-toad-riot-van);
- a moving van: "54.5 long, from the bumper to the foot of the ramp, and 33.9 broad, from one open door to" the other
  (README line 125 on art-brisk-toad-moving-vans).

So neither the riot van nor the moving van is shown by its file to stand at the curb on a street running across; the
draft's 5.3 is right to leave it to the install and the suite. One measure to fix for that install: the footprint is
the tire box plus what rests on the ground (the moving van's ramp), not what hangs over it (mirrors, open doors), the
same measure as the delivery truck's 50.2. The draft's 4.2 "42.3 and 32.2 with the model's width" becomes 38.7 and
29.9 with the box's; neither changes a verdict.

## D6. How many questions: **agreed, one**

The board's rule (`.claude/skills/board/SKILL.md` line 15: a pick that can be built is built and played, not asked,
unless undoing it is very costly or it overturns what the player asked for). The horn on the wide roads is forced by
the contract and is one number; the drawings at 1.9 are both sides' pick and undone by a render. Both are told, as
the draft's "Told, not asked" list already has them.

## Other changes to the draft

- **3.4, the turn's relation**: 60² / 24 = 150, not 156 (156 would be a radius of 23.1, under the car's half width).
  State the radius the suite checks at.
- **3.5, a lane's capacity today**: a street running across runs along x, whose period today is 14 tiles, 448 px: 448
  / 66 = **6.8** today, not 7.3 (480 / 66 uses Q's period for today). At Q it is 480 / 102.5 = 4.7; up, 448 / 70.9 =
  6.3 (6.8 today).
- **4.1, the backing truck's row**: "110.6 by at most 56.6" becomes 110.6 by 49.4 (by its box, D5).
- **4.2**: the field's point is the vehicle's middle where it stands (D4); `validate()`'s figures 38.7 and 29.9 (D5).
- **5.2, the truck backing in**: with option 1 as the pick, "the player's" can carry the pick's figures meanwhile:
  across, 0 / 0 (its nose at the curb, its box 7 px into the frontage); up, 0 / 0 (47 px into it).
- **7, the noise list**: add the parked vehicle's field moving with the vehicle across its sidewalk (D4).
- **11, the fork**: My pick, option 1, joint (D3); the other side's reasons for option 2 may stay as one line of
  Context.
- **12**: empty but for D3, which is the fork's.
