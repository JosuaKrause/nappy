priority: next
after: 2026-12-14-golden-pelican
after: 2026-12-25-sandy-bunny

# leafy-moose — The camera moves smartly and keeps in view what matters · filed 2026-12-14

**The player's words** (the playtest file is `docs/playtests/2026-12-14-amber-lemur.md`). Of how a wider street is kept in view, direct quote: "main test I guess is walking horizontally can we still see both street sides in full? vertical will always work because there is more room" (inbox #2336 in amber-lemur). Of the camera, direct quote: "we can move the camera smartly and keep things in view that matter" · "like moving it towards the middle etc" · "when the player steers towards an alley it can move up and won't have to show the other side of the street anymore" · "(assuming the alley goes up in this example)" (inbox #2336 in amber-lemur).

**Read as:**
- The view is not zoomed out; the camera moves, and more than toward the street's middle alone: it keeps in view what matters at the moment.
- Where she steers decides what is shown: steering toward an alley that runs up, the camera leaves the street's middle and moves up, the way she goes, and the far side of the street may go out of view.
- The camera's job is therefore alleys, danger and what she steers toward, and not making wider streets playable: under the plan Q (the entry golden-pelican) a street running across the screen stays today's 192 and only streets running up the screen get wider, and the player says "vertical will always work because there is more room". The test the player names, that walking along a street across the screen shows both sidewalks in full, holds as it does today.
- She and what she must see never stand under the touch controls' two rings (the entry bouncy-penguin moves the rings; the player asks how the controls work when she walks on the lower sidewalk, inbox #2349 in woolly-elk). The camera builds this; the entry quiet-beaver (her sidewalk never lies under the thumbs) has the player's second question on it and the numbers: a camera on the street's middle puts her lower sidewalk under the rings, and the bounds it may move in there are section 3.9 of `docs/todo/2026-12-14-sandy-penguin/plan.md`.
(The assistant's reading, not the player's words.)

**Context.** The streets are the entry golden-pelican's; this entry is a design of its own, lighter than a structural one (a path design, not two planners): what the camera follows, how it moves and what it never does. The camera's present code and its smoothing are read first (**godot** has the camera's traps), and the design says what it needs of the streets' sizes and what it leaves to them. If the design finds a street running across that no longer shows both sidewalks, that is a fork back to the player.

**Items.**
1. [the-design-of-the-camera-that-keeps-in-view-what-matters.md](the-design-of-the-camera-that-keeps-in-view-what-matters.md).
2. [the-camera-in-the-game.md](the-camera-in-the-game.md), after the first and after the entry bouncy-penguin, the controls lower on the screen.

**Proposed, not asked for:** the band `next`; that the entry waits on golden-pelican, since it is judged on the new streets; that what matters, which the player does not list, is: both sidewalks of the street she walks along; the far side and the cars that come when she is about to cross; what is after her or warns her, danger first; the red arrow's goal when it is near; and that the moves are slow and even, so that the picture never swims. The plainer alternative is a camera that only follows her as it does today.
