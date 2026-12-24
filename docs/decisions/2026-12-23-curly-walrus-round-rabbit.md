# curly-walrus — The two ways out and the city's edge are drawn from their models · 2026-12-24

Of the entry's steps 11 and 12: the tunnel at the north end of the main road, the bridge at its south end, the mountainside, the
sea wall with its rail and lanterns, and the fence. The models, the pictures and the clips are in
[the evidence folder](../evidence/curly-walrus-the-tunnel-and-the-bridge-2026-12-24/README.md).

**What is built.**

- **`CityEdge` draws each way out in pieces, told apart by which side of a car they are on.** Of the tunnel's front only the
  lowest 50 px stand among the walkers; everything higher lies over the traffic with the dark inside. A car's foot is its rear
  bumper, so sorted by its feet its nose lay over the arch's crown until the whole car was in. The bridge's towers, beams and
  cables lie over the cars, its deck and shadow under them.
- **The ground lays the edge**: the mountainside comes round every 640 px counted from the tunnel's middle, so the front, which
  has the same mountain round it, takes the place of one; the sea wall every 320, the fence every 64, turned over at the east.
- **The bridge is drawn 512 px further than she and the cars go on it.** She is walked to 1280 px in the escape, and there the
  view reaches some 257 px on: the old deck ended in the last picture.
- **The lanterns burn with the street lamps** (`StreetLamps`) and lay their light on the ground. The lamps inside the tunnel burn by day
  too, as a tunnel's do. With the power off all of them are out.
- **Each has its name on a plate.** The bridge's hangs on the first tower's upper beam: the camera looks from the south, so what
  one sees of a beam is the side that looks away from the city, and the beam stands where she reads it whole from the quay's
  sidewalk with the camera at rest. The stone piers at the quay are too narrow for it.
- **The quay's rail goes up to the bridge's stone** on either side, where it had stopped at the street's edge, 25 px short.

**Unchanged beside main.** No file that places, plans or moves anything is changed but for one line: a car coming in is put no
deeper into the tunnel than the 384 px the mountain covers, which is the depth it had (the border band is 12 tiles of 32 px at the
game's sizes) and matters only in a city laid out on deeper blocks. So the ground she can walk, the day's events and the traffic
are main's, and nothing was measured over cities. Nothing here does work in a tick.

**In memory** the pages grow from 83.2 to 86.4 MB, and the ground's composed sheet by 1.0: 4.3 MB together, held on every day, since
she can walk to either end on each. As first rendered the pictures would have needed 6.7. What saved most: the bridge's
shadow at half its size without what the deck hides (0.3 for 2.1), and one tower with two strips of cable that repeat (0.4 for 1.3).

**Choices the words left open, each open to the player's overturn.**

- No lamp shines on the plates, so at dusk their letters are dim, though one reads them. The alternative is a small hooded lamp over each.
- The lamps inside the tunnel burn by day. The alternative is that they come on with the street's.
- Above 384 px the mountain repeats with a seam that only a view of the whole city shows. The alternative is a second picture, 0.9 MB more.
- The fence stands on the ground's layer, under everybody: nobody can stand where it would cover them.

**Tried and rejected.** The front as one picture sorted by its foot (a car's nose over the arch); the sheet's letters half a pixel off (blurred);
the bridge's cables, towers and shadow as whole pictures (3.4 MB, and they end at 1280 px); both ways out lit in the escape by a power of
their own, against the player's words.

**The old drawings** are in the archive of rejected graphics (`the-citys-edge-2026-12-24`), with their code gone.

## What the player asked of it

Every sentence of the player's on the two ways out and the edge between them, and how the game meets it.

- "There should be one tunnel in the north (for the main road), one bridge at the bottom (for the main road) [...] The player should be able to walk into those, which would be certain death once a car comes. That way it's not an artificial end but an emergent end." (PLAYTEST-11). **Met**: the walkable ground and the traffic are untouched, only the pictures are new.
- "in the south there needs to be a bulkhead first then water — no buildings — in the east and west there needs to be a fence, then grass and forest — in the north there needs to be a mountainside. The only exception is the tunnel (which needs the street to continue with a slight darkening of the tiles each step) and the bridge in the south." (PLAYTEST-14 2). **Met**: `quay-by-day`, `corner-north-west`, `mountainside`; the road goes on into the arch and darkens over 64 px.
- "cars driving over the bridge currently just disappear. they should drive until they leave the visible area" (PLAYTEST-15 7). **Met**: `clip-cars-at-the-bridge`; the bridge is drawn 1792 px long, a car on it goes 1280 less its own length, as before.
- "also people are walking over the bridge (and disappearing) when only cars should be able to" (PLAYTEST-16 3). **Met**: the bridge has no sidewalk, and the crowd's rules are untouched.
- "at the corner of the map the mountain and sea textures should just continue not become diagonal (diagonal doesn't really make sense in this context)" (PLAYTEST-17 11). **Met**: `corner-north-west`, `corner-south-east`.
- "the tunnel in the north has its road texture _above_ the tunnel entrance and the tunnel entrance itself is black" (PLAYTEST-24 5). **Met**: over the arch are stone and mountain, and one sees the road and the lamps inside.
- "the tunnel is wrong. the fading out should happen inside the tunnel entrance above the tunnel entrance should just be the mountain. and the road texture should be the normal road texture not the pedcrossing" (PLAYTEST-39 1). **Met**: `tunnel-by-day`.
- "the ask was that the progressively shaded part to be added in the mouth. i don't see that in the evidence and I don't see evidence of a car getting darker when driving in as well?" (PLAYTEST-39 1). **Met**: `clip-cars-at-the-tunnel`.
- "why did you remove the crossing texture in front of the bridge? it's a valid pedestrian crossing" (PLAYTEST-39 1). **Met**: the crossing's dotted lines before the bridge are there, `bridge-by-day`.
- "also, no car ever comes *out* of the tunnel or from the bridge." (PLAYTEST-47). **Met**: both clips of the cars.
- "currently, the water front just goes directly into a short wall and then water. it should be improved, also either have a guard rail or ship bollards. and maybe laterns" (inbox #451 in minty-hedgehog). **Met**: the rail and the lanterns are models now, and the lanterns burn at dusk, `quay-at-dusk`.
- "the water currently goes all the way to the street. there should be a wall ~one tile high." (coral-osprey). **Met**: the wall is 32 px high. The water that splashes up it and leaves it wet is unchanged.
- "cars are visibly driving behind the tunnel on the mountain -- they should either be behind the mountain or despawn once they enter the tunnel fully" (inbox #579 in olive-hedgehog). **Met**: the front and the mountain over the arch lie over the cars, 384 px deep, as deep as a car is ever put in.
- "the final zoomout has some black bars left and right -- should be green grass and the water and mountains" (olive-hedgehog). **Met**: the land is laid for whatever view asks; looked at in a view of a third of the size at both ends.
- "the escape should end when actually entering the tunnel or crossing the bridge not when reach that intersection." (inbox #1733 in spry-ferret). **Met**: `clip-out-by-the-tunnel`, `clip-out-by-the-bridge`, `last-picture-on-the-bridge`; the place where it ends has not moved.
- "yes all lights should go out. that actually applies also to the escape sequence" (PLAYTEST-119 17), and of the street's lamps "duing escape they're gonna be off due to the power outage" (inbox #2655 in silky-bison). **Met**: `tunnel-in-the-escape`, `bridge-in-the-escape`.
- "you called the tunnel "north tunnel" can you add a name plate for the bridge and call it "south bridge"" (inbox #2786 in velvet-sparrow). **Met**: `both-plates-close`, `bridge-by-day`.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten). **Met** for the tunnel, the bridge, the mountainside, the sea wall, the rail, the lanterns and the fence. The grass and the wood beyond the fence are still the old tiles: the queue has them with the grounds.
- "why is it the small cars?" · "why do you keep adding small things?" (inbox #2752 in calm-gecko). **Met**: the pictures are of the running game, with its cars and people at real size and no old tree or stall in them.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). **Met** as to the game; the page of pictures is the orchestrating session's to add to.
