# The water at the south and its splash

**Step 12 of the order.** 

**What the player gets:** the sea in the south and its splash on the wall look as good as they do today beside a modelled wall. Shaders draw them, flat; the list of the old graphics counts them, since they lie in the world.

**What is open is whether a new water, prerendered or drawn live by a shader, takes their place.** The player worked out today's water word by word and said "water looks good" (below), then asked for a try at a prerendered one and, having seen it, whether a shader can give that look. Until they have seen it and said yes, the water keeps its shaders, and only the wall and what stands on it get a model (the assistant's pick, open to the player's overturn). **The try is planned in** the entry [snowy-chipmunk](../2026-12-25-snowy-chipmunk/README.md), the harbor's water prerendered.

## What the player said of it

- 2026-10-11: "we basically just need a blue base and we can create white lines via randomly placing centroids and drawing the voronoi outlines of each region. then we oscillate the intensity of each centroid which will move the voronoi boundaries around in a way water looks." (inbox #708 in mossy-ferret). Met on main: today's water is this, their own design.
- 2026-12-03: "the scale of the voronois need to be maybe 2x smaller." (inbox #1949 in coral-osprey), and 2026-12-04, of the wall, "white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up." (inbox #2017 in jolly-bison). Met on main; the height is replaced by the next.
- 2026-12-20: "only the white part actually goes up instead of the entirety" (inbox #2484 in tall-goose). Met on main.
- 2026-12-21: "wave D is my pick." (inbox #2522 in dappled-heron), "regarding the bulk head -- the shapes should come from the voronoi. if it's hand drawn then we might as well scrap the whole approach" (inbox #2517 in olive-hawk). Met on main. **It speaks against a picture in the shaders' place.**
- 2026-12-21: "splash is good -- let's limit how dark it can be though -- should be more subtle" (inbox #2560 in fluffy-koala), "drying of the wall should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala). Met on main.
- 2026-12-22: "water looks good" (inbox #2571 in frosty-elk). An approval.
- 2026-12-23: "is the voronoi weighting interpolated linearly? can we do sinusoidal?" (inbox #2696 in spry-marten). Met on main; one of two ways is asked in the review item quiet-lemur.
- 2026-12-25, after their yes to the moving water of the burst main: "in the style of the water main break." · "can you try manually recreating the harbour water and splashing up the bulkhead." · "maybe prerendering is just the way to go." · "maybe use the current water as reference or maybe not if you think a direct new render would look better" (inbox #2833 in bouncy-bunny). **Open**: a try, shown first. Read as (the orchestrating session's reading): "manually" lets the try's shapes come from elsewhere than the Voronoi, which their words above ask of the shaders' water (inbox #2517 in olive-hawk); what holds for good is theirs to say when they have seen it.
- 2026-12-25, of the clip of the first prerendered round beside today's water (commit 17bb0dadb, pull request #2838): "the water does look better although the splashing is at discrete points instead of across the side." · "is there a way we could achieve something like this in a shader instead of rendering multiple megabytes?" (inbox #2833 in bouncy-bunny). **Open**: the splash runs along the side of the wall, and a shader is tried for this look.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model.
