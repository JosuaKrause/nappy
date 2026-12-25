# She walks round a park tree's trunk and under its crown

For striped-kestrel, the parks' trees stop her at the trunk (`ParkThings.FEET`, `ParkFurniture`, `ParkThing`).

**Claim.** In the running game she walks up to a maple 9 px aside of its trunk's middle, slides round the trunk, goes on behind it
under the crown, and comes back down its other side, between it and a second maple.
**Limits.** One tree of one city, in a park she has not used, on day 5 with the day not ended by anything (`--invincible`); she is put
in front of the tree and walked by held keys. What she does at every other place, side and kind of tree is `tests/test_park_trunks.gd`'s.

**Where it came from.** Commit `ef4e53036f544178c6618af22237da6d7ebc5c5e` (`refs/pull/2855/head`), city 4242, the tree at
(3398, 5709):

    CLIP_KIND=park_maple CLIP_AT=0 godot --path . --resolution 1280x720 --write-movie DIR/f.png --fixed-fps 60 \
            res://tests/tests.tscn -- probes/striped_kestrel_round_a_trunk.gd

`round-a-trunk.clip.webp` is pictures 185 to 391 of that, every third shown for 50 ms, so she walks at the game's own pace (124 px a
second, 108 over the quarter second in which she sets off), cut to 428 by 500 px from (396, 130), at quality 68, with `cut.py` of
`golden-pelican-the-fire-truck-at-real-size-2026-12-24`. The cut leaves out the street beside the park. Files: 2.
