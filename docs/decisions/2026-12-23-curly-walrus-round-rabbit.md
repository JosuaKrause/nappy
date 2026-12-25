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
- **No mark is covered by the edge.** The front with its dark and the bridge's towers lie on a layer of their own between
  whoever walks or drives and the warnings (`DrawLayer.Layer.OVERHANGS`), under her exclamation mark, the baby's cue and
  the thought. The caret is drawn with its thing, on the thing's own layer, so under those pieces, and under a quay
  lantern, it is drawn on a node of its own raised to the warning layer (`Overhangs`, `MarkNode`). Raising every caret
  everywhere was rejected: it would put each over the buildings, which hide one now. The dark inside the tunnel is under
  the marks too.
- **A vehicle still wholly in the tunnel's full dark has no caret** (`Overhangs.hides()`): the caret comes once the end of it
  nearest the camera is less than 64 px inside, whichever way it drives and however long it is, the crowd's cars and the events'
  vehicles alike. Raised from the first, it slid down the bare mountainside with no car under it. Beside main it is
  still the earlier warning: standing in the lane at the mouth she has 1.0 to 2.0 s from a caret to the strike of the five cars
  measured, where main's portal hides the caret and leaves none to 0.27 s (the evidence folder's README has the table). A car
  faster than those five leaves less. At first the whole caret lies on the lowest rocks over the cornice, for about 0.15 s, then
  its upper half; waiting until it is all on the stone would show it later than the car. That limit is the reviewer's pick, open to the player's overturn.
- **What hangs over her goes dark with her as she is walked into the tunnel** (`Stroller.go_into_the_dark()`): the baby's "Zzz", her
  exclamation mark and her thought are drawn over the stone, where the dark cannot reach them, and "Zzz" had stayed lit there after
  she was gone, on main too.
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

Every sentence of the player's on the two ways out and the edge between them, and how the game meets it. The open ones come first.

**Open**

- "the timer for the sequence is the same length and running out loses (the bridge/tunnel collapses or something like that)" (the record `2026-09-09-M102-the-finales-brief-and-the-collisions-the-player-answered`). **Not met**: the time runs out, the section begins again behind a loss screen and nothing falls in. The queue item of the whole escape holds it.
- "either we keep the oval for shadows and adjust their number and extent to what makes them look reasonable or we draw a custom shadow for each object that resembles what we would expect a shadow of that object to look like" (inbox #423 in minty-hedgehog), "We should draw shadows in pictures (move it into it's own atlas at build time)." · "We will want better shadows anyway soon." · "The ellipse ones don't work well." (inbox #700 in velvet-marten). **Met in part**: the bridge's shadow on the water and the mountainside's are pictures of their own shape; the tunnel's front, the fence, the rail and the quay's lanterns cast no long shadow. The queue holds it: the items of the sea wall's and of the fence's long shadows, and for the tunnel's front the item of the whole escape.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten). **Met** for the tunnel, the bridge, the mountainside, the sea wall, the rail, the lanterns and the fence; **not** for the grass and the wood beyond the fence, still the old tiles, which the queue's item of the grounds holds.

**Of the tunnel and the bridge**

- "There should be one tunnel in the north (for the main road), one bridge at the bottom (for the main road)" · "The player should be able to walk into those, which would be certain death once a car comes." · "That way it's not an artificial end but an emergent end." (PLAYTEST-11). **Met**: the walkable ground and the traffic are untouched, only the pictures are new.
- "the side-to-side main road just going towards east/west in one space" (PLAYTEST-11), taken back by "there should be one north to south main road I had multiple (and there should be no east to west ones at all)" (PLAYTEST-12 2). **Met**: no road leaves to the east or the west.
- "All other edge tiles should have T-intersections." (PLAYTEST-11), "while the agent is at it -- the border of the city grid also should have t-junctions (except for tunnel and bridge)" (PLAYTEST-37 2). **Met** before and unchanged: every other street ends in a T.
- "The only exception is the tunnel (which needs the street to continue with a slight darkening of the tiles each step) and the bridge in the south." (PLAYTEST-14 2). **Met**: the road goes on into the arch and darkens over 64 px.
- "cars driving over the bridge currently just disappear. they should drive until they leave the visible area" (PLAYTEST-15 7). **Met**: `clip-cars-at-the-bridge`; the bridge is drawn 1792 px long, a car on it goes 1280 less its own length.
- "also people are walking over the bridge (and disappearing) when only cars should be able to" (PLAYTEST-16 3), "only cars should be able to" (PLAYTEST-37 4). **Met**: the bridge has no sidewalk, and the crowd's rules are untouched.
- "the tunnel in the north has its road texture _above_ the tunnel entrance and the tunnel entrance itself is black" (PLAYTEST-24 5). **Met**: over the arch are stone and mountain, and one sees the road and the lamps inside.
- "the tunnel is wrong. the fading out should happen inside the tunnel entrance above the tunnel entrance should just be the mountain. and the road texture should be the normal road texture not the pedcrossing" (PLAYTEST-39 1). **Met**: `tunnel-by-day`.
- "how does the tunnel get improved? the ask was that the progressively shaded part to be added in the mouth. i don't see that in the evidence and I don't see evidence of a car getting darker when driving in as well? all you did is make the mouth taller which was *not* the ask" (PLAYTEST-39 1). **Met**: `clip-cars-at-the-tunnel`.
- "let's fix the bridge too", replaced by "why did you remove the crossing texture in front of the bridge? it's a valid pedestrian crossing" (PLAYTEST-39 1). **Met**: the crossing's dotted lines lie before the bridge, `bridge-by-day`.
- "also, no car ever comes *out* of the tunnel or from the bridge." (PLAYTEST-47 2). **Met**: both clips of the cars.
- "cars and people still go off the map" (PLAYTEST-16 1), "it's now correctly t-junctions but the cars and people still go off the map" (PLAYTEST-37 4), "the north edge still has people and cars walking into the mountain and disappearing" · "it happens on all sides" (PLAYTEST-19 8), "while people or cars cannot leave the map anymore from non-tunnel/bridge edge locations they can still spawn there and walk/drive out of nowhere" (PLAYTEST-66), "one thing I noticed is people still come out from outside the map" (PLAYTEST-69). **Met** before and unchanged: nothing that moves or places anybody is touched but the depth a car is put into the tunnel, which is the depth it had.
- "cars are visibly driving behind the tunnel on the mountain -- they should either be behind the mountain or despawn once they enter the tunnel fully" (inbox #579 in olive-hedgehog). **Met**: the front and the mountain over the arch lie over the cars, 384 px deep, as deep as a car is ever put in.
- "traffic on the main road always needs to be able to go from the tunnel to the bridge unhindered" · "(this doesn't apply to escape)" (inbox #1186 in gentle-owl). **Met** before and unchanged: nothing is placed.
- "the escape should end when actually entering the tunnel or crossing the bridge not when reach that intersection." (inbox #1733 in spry-ferret). **Met**: `clip-into-the-tunnel`, `clip-out-by-the-bridge`, `last-picture-on-the-bridge`; the place where it ends has not moved.
- "you called the tunnel "north tunnel" can you add a name plate for the bridge and call it "south bridge"" (inbox #2786 in velvet-sparrow). **Met**: `both-plates-close`, `bridge-by-day`.

**Of the edge between them**

- "Did you do the border yet? It's just black." · "in the south there needs to be a bulkhead first then water — no buildings — in the east and west there needs to be a fence, then grass and forest — in the north there needs to be a mountainside." (PLAYTEST-14 2). **Met**: `quay-by-day`, `corner-north-west`, `mountainside`.
- "The fence is rotated the wrong way." (PLAYTEST-14 2), "The fence still doesn't look like a fence — it just looks like a fence from the front but rotated sideways, which doesn't make sense." (PLAYTEST-14 12), "Same issue with other borders." (PLAYTEST-14 14). **Met**: the fence runs up the screen as one sees it from above, posts that lean out and wires along them, `corner-north-west`, `corner-south-east`.
- "at the corner of the map the mountain and sea textures should just continue not become diagonal (diagonal doesn't really make sense in this context)" (PLAYTEST-17 11). **Met**: `corner-north-west`, `corner-south-east`.
- "at the eastern and western edge one column of tiles is missing leaving a black band" (PLAYTEST-66). **Met**: no band in either corner's picture.
- "hmm fence is invalid" · "confirmed the new file is valid" (PLAYTEST-50 5). Said of a drawing's file, which is in the archive now.
- "currently, the water front just goes directly into a short wall and then water. it should be improved, also either have a guard rail or ship bollards. and maybe laterns" (inbox #451 in minty-hedgehog). **Met**: the rail and the lanterns are models, and the lanterns burn at dusk, `quay-at-dusk`.
- "the water currently goes all the way to the street. there should be a wall ~one tile high." (inbox #1949 in coral-osprey). **Met**: the wall is 32 px high.
- "regarding the bulkhead if the splash goes up the wall that area needs to be wet afterwards. it's a simple rule. wherever there was any water/splash drawn it is wet and fades back to dry" (inbox #2560 in fluffy-koala). **Met**: the water's own wet record lies over the modelled stone, `the-wall-stays-wet`: after a splash the stone stays dark in its shape.
- "splash is good -- let's limit how dark it can be though -- should be more subtle" (inbox #2560 in fluffy-koala), "drying of the wall should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala). **Met** before and unchanged: the darkness and the drying are `SeaWallWater`'s, which this leaves as it is.
- "the sdf could allow some overdraw up the wall. white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up. that way we could emulate waves splashing against the walls" (inbox #2017 in jolly-bison). **Met**: the water is unchanged and splashes up the new wall and leaves it wet, `quay-by-day`, `test_sea_wall_splash`.
- "also the final zoomout has some black bars left and right -- should be green grass and the water and mountains" (inbox #579 in olive-hedgehog). **Met**: the land is laid for whatever view asks; looked at in a view of a third of the size at both ends.

**Of every model**

- "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron), "I want to retain our current general art style but based on better models" (inbox #2201 in bouncy-hedgehog). **Met** as far as the assistant judges it; the look is the player's to say.
- "they only need to look fitting during gameplay" (PLAYTEST-30), "the high resolution graphics don't fit the low resolution screen and it just looks noisy" (PLAYTEST-42). **Met**: every picture is of the running game at its own size, and the letters stand on whole pixels.
- "let's focus on the size first. take a few example placements and try out different sizes with people comparisons" (inbox #2336 in amber-lemur). **Met**: she and the cars stand beside each in the pictures, at the sizes of `tunnel-by-day` and `bridge-by-day`.
- "never draw in code -- at the very least use svgs" (PLAYTEST-29 3). **Met**: every piece is a rendered picture.
- "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten), "needs to be in context of the actual surroundings you'd see in game" (curly-alpaca). **Met**: the pictures are of the running game.

**Of the escape and the pictures**

- "yes all lights should go out. that actually applies also to the escape sequence" (PLAYTEST-119 17), and of the street's lamps "duing escape they're gonna be off due to the power outage" (inbox #2655 in silky-bison). **Met**: `tunnel-in-the-escape`, `bridge-in-the-escape`.
- "why is it the small cars?" · "why do you keep adding small things?" (inbox #2752 in calm-gecko). **Met**: the pictures are of the running game, with its cars and people at real size and no old tree or stall in them.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). **Met** as to the game; the page of pictures is the orchestrating session's to add to.
