# snowy-chipmunk — The harbor's water is worked out live, and its splash runs along the whole wall · 2026-12-25

The water south of the sea wall and its splash up the wall are worked out by shaders while the game runs (`HarborWater`,
[docs/GRAPHICS.md](../GRAPHICS.md), "City ground and buildings"). They took the place of the drifting Voronoi lines, of their tile, of the wall's
records and of all their shaders; no switch between the two is kept.

**What it costs**, measured beside the water before it by turns
([the evidence](../evidence/curly-walrus-the-harbors-water-in-a-shader-2026-12-25/README.md)): 1.0 ms a frame at 1920 by 1080 where the one before took
2.7, and 1.1 for 3.0 at a phone's size, on a desktop's card through a driver that makes every picture dear. Out of view no picture is drawn. No phone has been measured; `water_pictures` in the frame record says which frames drew it, and the review
item snowy-chipmunk asks for one.

**Decided on the way**, each the builder's or the orchestrating session's pick and open to the player's overturn:

- **It moves more slowly on a slow phone than in the clips the player approved.** Those show 20 moments of the water a second, and so does a page
  that draws 60 pictures a second. A moment is drawn half on one frame and half on the next, so at 30 pictures a second it is 15, at the 22 to 33 of the
  player's phone with cars about 11 to 16, and at 12 to 15 it is 6 to 8. A whole moment on each frame would give 12 to 15 there and make every
  such frame draw twice as much; the review item asks whether the water moves or jerks on the phone.
- **No sea is missing at the edge she moves toward.** The water is told the view of every frame, after the camera has moved, and draws as far on
  as the view will move until the next moment is laid, 12 px round that; where the view still leaves it, as when she sets out or turns, it draws a whole moment on that
  frame. A fixed margin was tried and is not enough: with 48 px, told of the view only once it had moved 16, up to 77 of the picture's 1280 px
  stood empty as she ran at 15 pictures a second.
- **A turned phone shows the city turned at once** (`ScreenOrientation.apply_to_camera()`). Her camera is drawn between its places on the last two
  ticks, so for two or three pictures after a turn the city stood unturned under a turned HUD, and then for one at a slant from elsewhere, the water with it.
- **Four pictures and not six**, since each picture costs the renderer more than what is drawn in it: the rows of the wall lie under the
  water's surface and the stone's under the water. The stone is drawn before the mark is told of the same moment's water, which lies over it.
- **Only what the view shows is drawn.** The pictures reach 200 px south, 64 further than in the trial, since she sees further
  down when she stands at the rail; past that, for a developer's wide view alone, the water lies mirrored.
- **Stone she comes to is wet already**, up to a ragged line, since the waves have wetted it while nobody looked. Otherwise the wall would be dry at
  her first look and darken in the first seconds.
- **The noise is a picture the engine imports**, 65 KB, beside the shaders. How rough a burst is reads it one and a half times round in the
  1280 px after which the water comes round, so the roughness jumps at one column there, by 22 of 255 on the wall where its neighbors differ by 13. It cannot be
  seen in ten moments enlarged, and stays, since a whole number of rounds would make the approved splashes finer or coarser.
- **Nothing takes the shaders' place in a browser that lacks something**: they need eight bits a channel and WebGL 2, without which no part of the
  game runs. Tried in Chrome with the float textures taken away.

**What was tried and is not in the game.** A prerendered loop of 96 pictures, 5.9 MB, whose splash stood at single points. In the live water the
drops fly straight up and down and not aside, foam stays with the water it lies on and does not gather, and the finest drops are a px and more wide.

The two review items about the Voronoi water, amber-puffin (its outlines, its settings, how it is drawn) and quiet-lemur (which of two surges), ask
about something that is gone, and are deleted with it.

## What the player said of it

From its model's item (the water at the south, of curly-walrus), from the entry snowy-chipmunk, from the review item quiet-lemur and from a search of
the playtests for the water, the splash, the bulkhead and the wet stone.

- "we basically just need a blue base and we can create white lines via randomly placing centroids and drawing the voronoi outlines of each region. then we oscillate the intensity of each centroid which will move the voronoi boundaries around in a way water looks." (inbox #708 in mossy-ferret): replaced by their yes to the new water, the last bullet.
- "the scale of the voronois need to be maybe 2x smaller." (inbox #1949 in coral-osprey): replaced with the Voronoi water.
- "white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up." (inbox #2017 in jolly-bison): the splash is highest where the water rises fastest and low elsewhere, as `bridge.clip.webp` shows; the eighth of a tile they had replaced themselves before.
- "only the white part actually goes up instead of the entirety" (inbox #2484 in tall-goose): the whole water rises up the wall, blue and white, as `bridge.clip.webp` shows.
- "why is the blue part 0? it should still extend in a voronoi region?" (inbox #2487 in tall-goose): the blue rises with the white; the region is replaced with the Voronoi water.
- "B would be good but the shape of the wave is wrong" (inbox #2517 in olive-hawk), of a rise of up to a quarter of a tile: replaced by their yes to the new water, whose waves have the shape of waves.
- "wave D is my pick." · "can we do the E effect but just base it on the position of the peaks?" (inbox #2522 in dappled-heron): D, the Voronoi's edge on a slow swell, is replaced; the water at the wall is the open water's own waves. E's white foam and wet stone are there, and come from where and when those waves rise.
- "do Water D alone but at the top at the swell above" · "when it reaches the peak" (inbox #2526 in dappled-heron): the water at the wall is the plain water, and the white is thrown over its edge where a wave rises.
- "also wet stone when receeding" · "wet stone is like an afterimage" (inbox #2526 in dappled-heron): met; the stone keeps the shape of the water and the splash that were on it, and it shows as they sink back, as `bridge.clip.webp` shows.
- "the splash is too fast" · "and it isn't at the highest points" (inbox #2526 in dappled-heron): a burst flies up and falls as a thing thrown does, up to a second and a half, and stands where the wave rises fastest; their yes to the live water is to this pace.
- "it should go highest at the highest points and then become smaller as the points are lower" (inbox #2526 in dappled-heron): met; how high a burst goes follows how fast the water rises at each place, without a step, so it falls off to both sides of a wave.
- "so for the water what would look good is if the splash happens when a horizontal line would reach the wall (right now they're fading out)" (inbox #2526 in dappled-heron) · "I would expect the moment a white line hits the wall I get the splash" (inbox #2560 in fluffy-koala): met by waves in the place of the lines; a wave does not fade before the wall, and its splash begins in the moment it lifts the water there.
- "regarding the bulk head -- the shapes should come from the voronoi. if it's hand drawn then we might as well scrap the whole approach" (inbox #2517 in olive-hawk): replaced by "can you try manually recreating the harbour water", below. No shape is drawn by hand; each comes from the waves.
- "if the splash goes up the wall that area needs to be wet afterwards." · "wherever there was any water/splash drawn it is wet and fades back to dry" (inbox #2560 in fluffy-koala): met; the wet stone is made from the drawn picture itself, each px that had water or splash on it.
- "the splashes now make sense but the wetness is broken -- it doesn't always update etc." (inbox #2560 in fluffy-koala): each px is marked anew at every moment of the water on it.
- "splash is good -- let's limit how dark it can be though -- should be more subtle" (inbox #2560 in fluffy-koala): the wet stone is no darker than it was, 0.35 at most.
- "drying of the wall should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala): it dries in twenty seconds, slower the drier it is, as before.
- "we can do 0.35 for wet if the drying takes like 20s or so?" (inbox #2571 in frosty-elk): met, both.
- "water looks good -- the timer gets reset when a new splash hits at the same spot, right?" (inbox #2571 in frosty-elk): said of the water before this one; yes, here too.
- "is the voronoi weighting interpolated linearly? can we do sinusoidal?" (inbox #2696 in spry-marten): replaced; every wave is a sine, and the splashes come as the waves meet the wall and pause between.
- "yes on the water" (inbox #2696 in spry-marten), to water that pushes in and eases off, with its splashes in surges: met; the waves come in groups, since no two of them swing alike, so the splashes at a place come in surges and pause.
- "in the style of the water main break." · "can you try manually recreating the harbour water and splashing up the bulkhead." (inbox #2833 in bouncy-bunny): the look is the burst main's, few hard colors and white foam in ragged streaks.
- "maybe prerendering is just the way to go." · "maybe use the current water as reference or maybe not if you think a direct new render would look better" (inbox #2833 in bouncy-bunny): the first round was a new render and prerendered; the next two bullets led away from its pictures.
- "the water does look better although the splashing is at discrete points instead of across the side." (inbox #2833 in bouncy-bunny): the splash runs along the whole wall with the wave, as all three clips show.
- "is there a way we could achieve something like this in a shader instead of rendering multiple megabytes?" (inbox #2833 in bouncy-bunny): yes, this is it, with 65 KB stored.
- "New: the harbor's water, worked out live -- looks good" (inbox #2878): their yes to the live water; it is in the game with the picks above.
