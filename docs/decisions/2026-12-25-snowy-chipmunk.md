# snowy-chipmunk — The harbor's water is worked out live, and its splash runs along the whole wall · 2026-12-25

The water south of the sea wall and its splash up the wall are worked out by shaders while the game runs (`HarborWater`,
[docs/GRAPHICS.md](../GRAPHICS.md), "City ground and buildings"). They took the place of the drifting Voronoi lines, of their tile, of the wall's
records and of all their shaders; no switch between the two is kept.

**What it costs**, measured beside the water before it by turns
([the evidence](../evidence/curly-walrus-the-harbors-water-in-a-shader-2026-12-25/README.md)): 1.8 ms a frame at 1920 by 1080 where the one before took
3.0, and 2.0 for 4.3 at a phone's size, on a desktop's card through a driver that makes every picture dear; with no card 5.1 for 7.9 and 6.0 for
8.6. Out of view no picture is drawn. No phone has been measured; `water_pictures` in the frame record says which frames drew it, and the review
item snowy-chipmunk asks for one.

**Decided on the way**, each the builder's or the orchestrating session's pick and open to the player's overturn:

- **A third of the drawings.** A moment of the water is drawn over three frames, so it moves 20 times a second at 60 frames a second, as in the
  clips the player approved, and slower on a page that is slower.
- **Only what the view shows is drawn**, with 48 px round it. The pictures reach 200 px south, 64 further than in the trial, since she sees further
  down when she stands at the rail; past that, for a developer's wide view alone, the water lies mirrored.
- **Stone she comes to is wet already**, up to a ragged line, since the waves have wetted it while nobody looked. Otherwise the wall would be dry at
  her first look and darken in the first seconds.
- **The noise is a picture the engine imports**, 65 KB, beside the shaders.
- **Nothing takes the shaders' place in a browser that lacks something**: they need eight bits a channel and WebGL 2, without which no part of the
  game runs. Tried in Chrome with the float textures taken away.

**What was tried and is not in the game.** A prerendered loop of 96 pictures, 5.9 MB, whose splash stood at single points. In the live water the
drops fly straight up and down and not aside, foam stays with the water it lies on and does not gather, and the finest drops are a px and more wide.

The two review items about the Voronoi water, amber-puffin (its outlines, its settings, how it is drawn) and quiet-lemur (which of two surges), ask
about something that is gone, and are deleted with it.

## What the player said of it

Everything they said of the harbor's water, from its model's item (the water at the south, of curly-walrus) and from the entry snowy-chipmunk.

- "we basically just need a blue base and we can create white lines via randomly placing centroids and drawing the voronoi outlines of each region. then we oscillate the intensity of each centroid which will move the voronoi boundaries around in a way water looks." (inbox #708 in mossy-ferret): replaced by their yes to the new water, the last bullet.
- "the scale of the voronois need to be maybe 2x smaller." (inbox #1949 in coral-osprey): replaced with the Voronoi water.
- "white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up." (inbox #2017 in jolly-bison): the splash is highest where the water rises fastest and low elsewhere, as `bridge.clip.webp` shows; the eighth of a tile they had replaced themselves before.
- "only the white part actually goes up instead of the entirety" (inbox #2484 in tall-goose): the whole water rises up the wall, blue and white, as `bridge.clip.webp` shows.
- "wave D is my pick." (inbox #2522 in dappled-heron): replaced; the water at the wall is the open water's own waves.
- "regarding the bulk head -- the shapes should come from the voronoi. if it's hand drawn then we might as well scrap the whole approach" (inbox #2517 in olive-hawk): replaced by "can you try manually recreating the harbour water", below. No shape is drawn by hand; each comes from the waves.
- "splash is good -- let's limit how dark it can be though -- should be more subtle" (inbox #2560 in fluffy-koala): the wet stone is no darker than it was, 0.35 at most.
- "drying of the wall should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala): it dries in twenty seconds, slower the drier it is, as before.
- "water looks good" (inbox #2571 in frosty-elk): said of the water before this one.
- "is the voronoi weighting interpolated linearly? can we do sinusoidal?" (inbox #2696 in spry-marten): replaced; every wave is a sine, and the splashes come as the waves meet the wall and pause between.
- "in the style of the water main break." · "can you try manually recreating the harbour water and splashing up the bulkhead." (inbox #2833 in bouncy-bunny): the look is the burst main's, few hard colors and white foam in ragged streaks.
- "maybe prerendering is just the way to go." · "maybe use the current water as reference or maybe not if you think a direct new render would look better" (inbox #2833 in bouncy-bunny): the first round was a new render and prerendered; the next two bullets led away from its pictures.
- "the water does look better although the splashing is at discrete points instead of across the side." (inbox #2833 in bouncy-bunny): the splash runs along the whole wall with the wave, as all three clips show.
- "is there a way we could achieve something like this in a shader instead of rendering multiple megabytes?" (inbox #2833 in bouncy-bunny): yes, this is it, with 65 KB stored.
- "New: the harbor's water, worked out live -- looks good" (inbox #2878): their yes to the live water; it is in the game with the picks above.
