# The vehicles' pictures at real size, in the game's pages

**Claim.** Every event vehicle whose real-size model is accepted has its pictures and long shadows under
`art/illustrated/`, on a page of its own, with a row in `VehicleKit` (`src/events/data/vehicle_kit.gd`).
Nothing draws them and nothing loads their pages.

![The vehicles side on, today's above the real size](sheet.png)

The sheet is at the game's size, side on: what the game draws today above the picture at real size, each row
beside her and the stroller. A gap in the top row is a vehicle the game has no picture of its own for. It shows
the pictures and not the game: nothing there is composed by the game, and no shadow is on it.

[front-and-ends.png](front-and-ends.png) is the same for the delivery van's front and each burnt-out car's end.

## Where each comes from

| Vehicle | Pictures from |
|---|---|
| unmarked van | `brisk-toad-unmarked-van-real-size-2026-12-21`, doors from `brisk-toad-the-doors-open-2026-12-22` |
| army truck | `brisk-toad-army-truck-real-size-2026-12-21` |
| riot van | `brisk-toad-riot-van-real-size-2026-12-21`, doors as above |
| delivery van | `golden-pelican-a-van-fills-its-sidewalk-2026-12-19` (`models-long/1.90`) |
| boxy truck | `busy-marten-boxy-delivery-truck-real-size-2026-12-21` |
| mail truck, parked | `brisk-toad-a-mail-truck-2026-12-19` |
| moving van | `brisk-toad-moving-vans-real-size-2026-12-21` |
| ice cream truck | `rosy-kestrel-ice-cream-truck-real-size-2026-12-21`, the seller from `rosy-kestrel-the-seller-does-something-2026-12-21` |
| sewer repair van | `quiet-bunny-sewer-repair-van-real-size-2026-12-21`, the worker and the cones from `silver-alpaca-the-worker-goes-up-and-down-2026-12-21` |
| backing truck | `brisk-toad-backing-truck-real-size-2026-12-21` |
| four burnt-out cars | rendered here, at 1.9 times their modelled size, by `art-real-size-standing-scenes-2026-12-15/standing.py`: no record held them at that size in these files (`models/1.90/`) |

## Commands

`collect.py` lays a model's renders out under the game's names: the pictures and `<name>_places.json`
into `event-vehicles/`, the long shadows of one vehicle onto one canvas, and their canvas and ground
point as entries of `shadows.json`. `sheet.py` makes the sheet from the baked pages.

From the repository's root, with the `art/illustrated` output of each run copied over the game's:

```sh
H=docs/evidence/golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23
E=docs/evidence
D=$E/brisk-toad-the-doors-open-2026-12-22/patches.zip
C="uv run python $H/collect.py --out out"
$C --vehicle unmarked_van --models $E/brisk-toad-unmarked-van-real-size-2026-12-21/models/1.00/unmarked_van --doors $D
$C --vehicle army_truck --models $E/brisk-toad-army-truck-real-size-2026-12-21/models/1.00/army_truck
$C --vehicle riot_van --models $E/brisk-toad-riot-van-real-size-2026-12-21/models/1.00/riot_van --doors $D
$C --vehicle delivery_van --models $E/golden-pelican-a-van-fills-its-sidewalk-2026-12-19/models-long/1.90/delivery_van
$C --vehicle boxy_truck --models $E/busy-marten-boxy-delivery-truck-real-size-2026-12-21/models/1.00/boxy_truck
$C --vehicle mail_truck --models $E/brisk-toad-a-mail-truck-2026-12-19/models/1.00/mail_truck
$C --vehicle moving_van --models $E/brisk-toad-moving-vans-real-size-2026-12-21/models/1.00/moving_van
$C --vehicle ice_cream_truck --models $E/rosy-kestrel-ice-cream-truck-real-size-2026-12-21/models/1.00/ice_cream_truck \
    --seller $E/rosy-kestrel-the-seller-does-something-2026-12-21
$C --vehicle repair_van --models $E/quiet-bunny-sewer-repair-van-real-size-2026-12-21/models/1.00/repair_van \
    --models $E/quiet-bunny-sewer-repair-van-real-size-2026-12-21/models/1.00/repair_van_ahead \
    --worker $E/silver-alpaca-the-worker-goes-up-and-down-2026-12-21
$C --vehicle repair_van_cones --models $E/silver-alpaca-the-worker-goes-up-and-down-2026-12-21/models/1.00/repair_van_cones
$C --vehicle backing_truck --models $E/brisk-toad-backing-truck-real-size-2026-12-21/models/1.00/backing_truck
$C --vehicle burnt_out_cars --models $H/models/1.90/burnt_out_cars
tools/bake-atlases.sh
uv run python $H/sheet.py --out $H/sheet.png
uv run python $H/sheet.py --out $H/front-and-ends.png --ends
```

`tools/render-models.sh <family>` does the same from the models themselves, one family a vehicle
(`unmarked-van`, `army-truck`, `riot-van`, `delivery-van`, `boxy-truck`, `mail-truck`, `moving-van`,
`ice-cream-truck`, `repair-van`, `backing-truck`, `burnt-out-cars`).

## Source revision and limits

The models and their renders are those of `4f1c28f3e6bf49488fcbdc4ead648a1cf9b1b53f`. The pictures are
copies of the records' renders but the burnt-out cars'. Rendered again from their models, the boxy truck's
and the riot van's pictures, doors, long shadows and shadow entry are the committed ones. The other families
have not been run from their models through `tools/render-models.sh`.
