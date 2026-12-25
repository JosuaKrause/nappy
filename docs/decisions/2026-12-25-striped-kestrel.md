# striped-kestrel — A park's tree stops her at its trunk · 2026-12-25

The parks' part of the entry's item. The street trees are measured here and stay in the item, with what they wait for.

**The player's words**, and what became of them:

| Said | Here |
|---|---|
| "also the new trees maybe we should add a small collision" · "at the base" (inbox #2846 in gentle-sparrow) | Built for the parks' trees, which are the new ones in the game: the clip in `docs/evidence/striped-kestrel-round-a-trunk-2026-12-25/`, `tests/test_park_trunks.gd`. Open for the street trees |
| "trees shouldn't have a hitbox at all. trees in parks don't why should the ones in the street be treated differently?" (PLAYTEST-58) | Replaced for the parks' trees by the words above. That both kinds are treated alike is open until the street trees' models come |

**Built.**
- **The body is the ground the model covers**: the `covers` of each tree in the render's `places.json`, everything of the model lower than 3 px, which is the trunk where it comes out of the ground and its roots (9 by 6 px for the birch, 15 by 9 for the pine, 19 by 12 for the maple, 20 by 13 for the beech, 23 by 14 for the oak, 19 by 7 for the bush). It stands in the table all the other things of a park have theirs in (`ParkThings.FEET`), which `tests/test_park_things.gd` now holds to the render's file for every thing, and it is an oval, as the fountain's is.
- **A tree is one of the things that stand in a park** (`ParkFurniture.Planted` is a `Standing`) and one of its solids, so everything that asks for those has the trunks with no word of its own: her way past what a day stands in a used park (`leaves_her_way()`), and day 12's officers and the people they send out, who walk round (`way_round_what_stands()`).
- **Her way, 32 px, stays free** between any two trunks and past everything else solid, asked before a tree is planted. To the park's edge a trunk may leave less, since the sidewalk goes on there.
- **Who goes round a trunk:** she, and whoever day 12 walks through a park. Nobody of the crowd walks through a park, nor do its cars. **Whoever chases her runs over a trunk, as over a bench**, dogs too: what keeps a chaser off is kept in whole tiles, and with the benches there a waiting dog no longer saw her behind one and stayed where it was (the record minty-ibis-mossy-ibis). A trunk is smaller still, so its tile would hold him off ground that looks open. The squirrels run over one too.

**Measured.**
- **How she comes past** (`tests/test_park_trunks.gd`, her own body and the game's tick, six trees from eight sides at eleven places across): she slides by wherever the trunk's middle is more than 12 px aside of her way. Nearer she may stand, mostly within 4 px, and comes past as soon as she leans.
- **Every way through every park** (`tests/probes/minty_ibis_park_walks.gd`, days 3 and 11, three cities each, half the parks used and full of the day's things): 180 of 180 walks from side to side arrive, as on main, the longest standstill 0.05 s for 0.02 s. The narrowest lane beside a trunk is walked both ways by `tests/test_park_lanes.gd`.
- **The trees** of 24 cities' 76 parks (`tests/probes/striped_kestrel_park_trees.gd`): 816 for 927, 12% fewer; in a park of one block 4.1 for 5.1, in one of four 66 for 68. 274 stand where they stood; the others moved, since one place refused changes every place drawn after it. On main 523 of the 927 stood nearer to another trunk than her way; none does now.
- **A frame:** in the largest park with its 56 trees, walking, one run with all 71 trunks of the parks near by turns solid and not (`tests/probes/striped_kestrel_round_a_trunk.gd`, `FRAMES=1`): a physics tick takes 13.4 ms solid and 14.1 not, on a busy machine, so nothing that can be told from the noise. Laying out the largest park takes 50 ms for 33, once a city.
- **The day's plan** of the recorded log (`tests/test_observers.gd`) is the same line for line.

**The street trees, measured and not built** (`tests/probes/striped_kestrel_street_trees.gd`): with the foot of each new model where the trees stand now, all 314 of twelve cities leave her 49 px or more by the buildings, on both kinds of street, and none of them closes a way beside something a day stands there. So both kinds can be treated alike. It is not built with this, for two reasons, the builder's and open to overturn: the trees on the streets are still the old pictures, and the words are about the new ones; and there the crowd walks where a trunk is, its curb lane 8 px beside the middle, so a body for her alone would have everybody but her walk through it. The fixtures' own rule for a body sends the walkers round and keeps the day's things off, and comes with the models.

**Tried and left.**
- **Trunks as near as before, a close pair being one thing to walk round**, as a trash can and its bench are. It keeps the trees where they were, and leaves gaps of 11 to 30 px between two trunks that look open and hold the stroller.
- **The bush planted last in its group**, as before: with her way between the trunks few groups are filled, and the parks had 42% fewer bushes. It is the third to be planted at the latest now, and there are 54 for 57.
