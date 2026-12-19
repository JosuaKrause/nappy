# The arrow in every thought that names a way, and the dog walker who looks good standing

The plan for two open items of the queue entry feathery-sparrow (his thought gives a player who follows
the line time to act): "the arrow in every thought that names a way" and "how he looks while he stands".
It names the classes, the files and the gates for builders who read nothing else, and builds nothing. It was
drawn by one designer, criticized against the code by another (18 points) and revised; what the critique
changed and what was set aside is the record `tools/decisions.sh feathery-sparrow-frosty-osprey` finds. Read against the `main` the evidence README names. **The evidence folder** is
`docs/evidence/feathery-sparrow-arrows-2026-12-19/`: the critique, the runs and their readers, with a README
saying what each is and how it was run; a `probes/...` below is a file in it.

## 0. The player's words, and two facts

- **The arrow** (inbox #2393 in jolly-otter): "whenever the player has a thought about going a certain
  (defined) way we should use the arrow."
- **The stop** (inbox #2392 in jolly-otter): "we can do it but then it'll have to look good. We can do
  things in the tutorial only if it teaches a general lesson which I think this does. Once the player
  learned about dogs we don't need to stop in later cases anymore".
- **Earlier words that decide rows below**: the barrier and wrong-way bubbles "should have a reversing
  arrow *in the direction* the player should return to. other places the arrows would be okay if they
  actually give a sensible direction. for crossing the street we could do an arrow *on top of* the street
  spelling out the move exactly" (inbox #1830 in jolly-llama); the chalk mark's arrow was asked about
  (inbox #1771 in spry-wombat, a question to the player, not a ruling); "'...the park must be on the left/right' how would she know this?" (inbox #2152 in
  speckled-pelican); "making the player rely on things that won't exist after the tutorial doesn't teach
  anything" (inbox #1841 in merry-wombat); "the player can make and learn the connection by themselves by
  correlating the thought bubble and the halo" (inbox #2086 in merry-bison).

**No route line is drawn in play.** The route is shown once, by the opening shot's camera; "the route's
line" is the model's (`RouteLine`), which thoughts are sorted against and the probe's "line follower"
walks. At the tutorial's corner the arrow is the only direction on the screen.

**Today he stands at the screen's edge.** The stop that is built (the tutorial's first dog walker, the man
with a barking dog on a lead, stands 2.5 s to look at the pram) begins when a third of his 18 by 42 px
drawn box is in her view: 14 px of him at the top or bottom edge, for the whole stand where she stands to
read. A pose drawn for a man who is not on the screen is no answer to "it'll have to look good", so
section 5 settles where he stands before what is drawn.

## 1. Every thought

Her thought is a cloud over her with one picture and at most one sign, and the same thought as one line of
words on the HUD: sixteen lines (`src/ui/texts.gd`), raised by nine hints (`HintKind`) and, for a thing
she has seen, six cases (`SeenCase`). **Slim arrow**: `art/ui/hint_sign_move.svg`, straight, blue, 18 by
8 px. **U-turn arrow**: `hint_sign_turn.svg`, blue, hooked, 14 by 14. **Sound lines**:
`hint_sign_noise.svg`, three amber arcs.

| # | Thought (hint, case) | Her words | Sign today | One defined way? | Sign it gets |
|---|---|---|---|---|---|
| 1 | a thing to cross for (`walk_wide`, *cross*) | "That dog is barking. I'll cross the street." | sound lines | **Yes**: over the street the thing is on, to its far sidewalk | **slim arrow beside the thing, pointing that way, in place of the sound lines** (inbox #2393 in jolly-otter); the U-turn arrow where that sidewalk lies behind the way she walks (2.1) |
| 2 | the sidewalk is blocked (`cross_street`) | "The sidewalk is blocked. I should cross the street." | slim arrow on the crosswalk's stripes | Yes: over her own street | unchanged (inbox #1830 in jolly-llama) |
| 3 | turn back, a way back known (`turn_back`) | "The way is blocked. I'd better turn back." | U-turn arrow beside the barrier | Yes: back along the shut street | unchanged (inbox #1830 in jolly-llama) |
| 4 | turn back, none known | "I can't get through here." | none | No | none |
| 5 | the wrong way, a walk back (`back_to_route`) | "This doesn't look right. I'll try a different way." | U-turn arrow beside the park tree | Yes: the first step of the walk back to the route | unchanged (inbox #1830 in jolly-llama) |
| 6 | the wrong way, no walk back | "I should find a park." | none | No | none |
| 7 | use the crosswalk (`use_zebra`) | "I shouldn't walk in the road. I'll use the crosswalk." | none (the pram on a band of stripes) | **Open**: it names a thing to use, in sight; the way to it is two moves | none, built on the pick; asked on the board (`crosswalk-arrow`, section 8) |
| 8 | the way to the park (`way_to_park`) | "I should take her to a park. She'll sleep there." | none (the park tree) | **Yes on day 1, decided by the player** (inbox #2417 in golden-raven): the route's next step, at both of its moments; **no on day 2**, where the tree stands alone | **day 1: the slim arrow beside the tree, pointing the route's next step** (step A2); day 2: none |
| 9 | the chalk mark (`chalk_mark`) | "Hmm, what is that chalk mark?" | question mark | No: a question; the plan's reading is the question mark and no arrow (inbox #1771 in spry-wombat asked it) | unchanged |
| 10 | walk through the hut (`walk_through_hut`) | "I can walk through the guard hut." | none | No: what she can do at a thing; an arrow would turn "I can" into "go" | none |
| 11 | the same, a guard at an alley's post | "The guard will let me through." | none | No, the same | none |
| 12 | a thing to keep away from (*keep away*) | "That loose dog is barking. I'd better keep away." | sound lines | No: away is every way but one | unchanged |
| 13 | a thing not on her way (*not that way*) | "That leaf blower is roaring. I'm not going that way." | sound lines | No: it names a way only to refuse it | unchanged |
| 14 | fine, far (`walk_past`) | "That dog is barking, but not on my side." | none | No | none |
| 15 | fine, with room | "That food cart is sizzling, but I can get by." | none | No | none |
| 16 | fine, quiet | "I can get past that moving van on this side." | none | No: the way she already walks | none |

**One rule states the table**: a thought shows an arrow where its words say she goes one way that the
world defines as a single screen step, and nowhere else; the slim arrow for a way she walks on, the U-turn
arrow for a way back; the one exception is the park's thought, which the player asked an arrow for on day 1 only (inbox #2417 in golden-raven, section 8). Blue stays the color of "where to walk" (**cues**).

## 2. How each arrow is kept true

The standing rule is **cues**': an arrow is one of the four screen directions, read from the world and
never from the way she faces; one that stops being true comes off the cloud that tick and the cloud is
obsolete (one more second, then it fades); one she is following stays to the end. The plan keeps it.

### 2.1 The new arrow (row 1)

- **Its direction is the street's own fact.** `SeenThings` sorts each thing against the street across her
  way where the thing stands (`FarSidewalk`). A new reader, `FarSidewalk.way_across() -> Vector2i`, gives
  the screen step toward the far sidewalk. *Cross* is only said of a street that has one, so every *cross*
  goes up with an arrow.
- **Which street**: the street of her way at the point nearest the thing, the one "I'll cross the street"
  already means. At the tutorial's corner, where the route turns onto his sidewalk, it is his street: the
  arrow points straight on over it (the critique's probe, `critic/day1.txt`: 60 of 60 seeds).
- **Which arrow.** The slim one, except where the far sidewalk lies behind the way she walks when the
  thought goes up. On 3 of 60 day-1 cities (seeds 22, 37, 59) the man shouting's *cross* goes up as she
  steps onto the stripes of his street toward his side, and the far sidewalk is the one she has just left.
  The way is true and it is a way back, so the cloud takes the sign that says "go back that way", the
  U-turn arrow. *Proposed, not asked for*: inbox #1830 in jolly-llama asks the reversing arrow on the barrier and
  wrong-way bubbles, and the plan reads it as the sign of every way back, this one included. A slim arrow there
  says "walk on" against her own walk; no arrow there would narrow the player's "whenever". Her heading picks
  the drawing only; the direction is the street's.
- **Each look while the cloud stands** (every 0.1 s) the watcher answers whether the arrow is over:
  - she is crossing that street toward the far side or is across it (`HerPlace`): she follows it, it
    stays, and the cloud is obsolete by the rule that stands;
  - otherwise `SeenThings.is_still_to_cross_for(thing)` (4.2) asks three facts of the same street the
    thing was sorted on, abreast of where the thing is now: it has not left that street or gone over to
    the far side; its noise still reaches her side; crossing still answers (the far sidewalk open and
    quiet, as the sort asks). One false, and **the arrow is over**: the man who turns the corner, the
    thing that walks over, the far sidewalk something loud has come to stand on.
- **Neither her way nor her facing is asked again.** On a day with no route her way follows her facing,
  and turning diagonally toward the far side sorts the thing as nothing on 27 of 71 *cross* thoughts (the
  critique's probe, `critic/noroute.txt`); an arrow that re-read the sort would leave as she began to obey it. Facts of the street
  do not move with her.
- **The arrow does not re-point**, and its drawing does not change. A way that changes was untrue.

### 2.2 The arrows that stand today

| Thought | Direction read from | Comes off when |
|---|---|---|
| the sidewalk is blocked (row 2) | the step from her sidewalk tile toward the carriageway | she stands on the far sidewalk or on another street's |
| turn back (row 3) | `WayBack.from()` | the way back is no longer the one the press began with |
| the wrong way (row 5) | `WayToRoute.toward()`; on the route, `TutorialRoute.way_on()` | no walk back exists, or the step is another than the cloud went up with |

**One of them changes on the screen, and step A says so.** Today `HintWatch` reads the watcher's direction
every tick. When she walks back onto the route under the wrong-way cloud, the direction is zero, the arrow
comes off and her words become "I should find a park.", though the watcher's own `is_over()` says "she has
followed it, and an arrow she is following stays to the end", as **cues** does. With the way stated once
(4.1), the arrow stays until the watcher says it is over: the rule as written, and a change a player sees.

**With no arrow, a cloud shows the sign it has today** (the filer's proposal, kept): a thing to cross for
whose arrow came off shows the sound lines for its last second, with its words unchanged (a thing's words
follow its case, never a direction); turn back and the wrong way show their picture alone and their
second line; the blocked sidewalk is never asked without a way across.

### 2.3 Four things about the new arrow that are stated, not solved

- **It can be read as the thing's heading.** The sign sits left of the picture when it points left, right
  otherwise, so it points away from the picture. The dog's side picture faces right; an arrow on its right
  can read "the dog goes that way". Nothing measures this; step B's stills show all four directions. Held
  ready, not built: the picture mirrored to look away from the arrow.
- **It points across from where she stands, not at a crosswalk.** On days with no route, 15 of 71 *cross*
  arrows had bare road across from her (the critique's probe, `critic/noroute.txt`). A player who steps there gets "I shouldn't
  walk in the road. I'll use the crosswalk.", which replaces the cloud at once. Accepted: the arrow says
  which side, the stripes are how (the lesson's words in `docs/EVENTS.md` are "cross the street at the
  crosswalk"), and the second thought refines the first. Step B counts these and shows one.
- **Other arrows are on the screen.** The home arrow (blue, at the screen's edge, while she carries the
  sleeping baby home) and the task arrow (red) answer other questions and can point another way. Step B
  shows one walk home with both.
- **At the tutorial's corner it does not say the turn after it.** The far sidewalk is on the route's
  ground (`TutorialRoute.runs_over()`), so no wrong-way thought follows the crossing; a player who walks
  on past the far corner is turned by the wrong-way cloud, as today.

## 3. What carries "this is noise" once the sound lines leave that cloud

Four things still say it: **her words** in the same glance ("That dog is barking."); **the picture** of
the thing that makes the noise (the dog, not the man); **the rim** on the thing when it costs her, which
the player named as how the connection is learned (inbox #2086 in merry-bison); and **the sound lines**,
still beside every thing to keep away from or not on her way.

**Where that is not enough.** A player who obeys every *cross* on day 1 sees no sound lines and no rim
(the stall is *fine, far*, the dog walker *cross*, the man shouting *cross* on about half the walks), so
"this is noise" rests on her words and the dog in the street. What this plan adds is in the street:
while he stands, his dog visibly barks (5.3), at the moment the cloud is up. The general answer is sound
lines drawn off the source itself, the queue entry spry-osprey (sound lines come off a thing on its
pulse), which this plan neither builds nor waits for; a second sign in the cloud is not the remedy.

## 4. The classes

**What is wrong today**: a watcher states its arrow as a bare `Vector2i` (`HintWatcher.direction()`), and
which drawing it becomes is listed by hint in `HintSigns.of()`; `direction()` has a second meaning for the
crosswalk thought (how the street lies, so the stripes are laid right); `HintSign.is_on_picture()` is
hard-wired to the slim arrow; `HintWatch` re-reads the direction every tick (2.2).

### 4.1 A thought's way is one value

**`ThoughtWay`** (`src/player/hints/thought_way.gd`, new; a frozen value like `HintSign`):

```gdscript
class_name ThoughtWay
## How she goes that way, which is which arrow says it.
enum Manner { NONE, WALK, BACK }
static func none() -> ThoughtWay
static func walk(direction: Vector2i) -> ThoughtWay   # a way she walks on: the slim arrow
static func back(direction: Vector2i) -> ThoughtWay   # a way back: the U-turn arrow
func is_none() -> bool
func manner() -> Manner
func direction() -> Vector2i                          # one of the four screen steps; zero for none
```

`walk()` and `back()` answer `none()` for a direction that is not one of the four screen steps, so "an
arrow is true or it is not there" is held by the value.

- **The watcher states its way once**: `HintWatcher.way() -> ThoughtWay` replaces `direction()`, read by
  `HintWatch` on the tick the hint goes up and shown until `is_over(frame)`, which stays.
- **`HintWatcher.across_the_street() -> Vector2i`**, new, default zero: the step across the street a
  crosswalk picture shows, all `HintPictures.of()` reads. The two meanings are two methods.
- **The sign follows from the way** (`HintSigns.of(kind, way)`): a way gives the arrow of its manner; no
  way gives the sign the hint stands with (the question mark, the sound lines, or none). `CROSS_STREET`'s
  arrow lies on its picture, every other beside it; `HintSign` carries that as a field.
- **Unchanged**: `EventBus.thought_put_up` still carries the direction as a `Vector2i`, so `HudLines`,
  `HintWords` and the run log read what they read today; the pictures, the ledger, the watchers' order.

### 4.2 The cross thought states its way

- **`FarSidewalk.way_across() -> Vector2i`**, beside `has_a_far_side()`.
- **`SeenThings.is_still_to_cross_for(thing: SeenThing) -> bool`**: the three facts of 2.1, asked of
  `thing.place().street()`. `SeenThings` is the one place a thing's case is decided, and this re-asks the
  test of *cross* there and nowhere else. **The trap**: that street's `FarSidewalk` is anchored where the
  thing was when sorted, and a dog walker walks; noise and room are read abreast of where he is now.
- **`SeenThingWatcher.way()`**: for *cross*, `ThoughtWay.back()` where the frame's heading has a part
  against the way across, else `ThoughtWay.walk()`; none for every other case. **`is_over(frame)`**: 2.1.

### 4.3 The cloud's seat

A sign beside a picture is laid in a seat 14 px wide, 2 px from the picture, the pair centered on the
cloud's paper (44 by 20 px), the picture fitted into the 28 by 20 that leaves (`ThoughtBubble`). The slim
arrow pointing sideways is 18 wide. **Pick: the seat is as wide as the sign laid in it, never under 14.**
Beside a sideways slim arrow the picture's box is 24 by 20: a picture wider than six to five shrinks by up
to a seventh (the dog, 26 by 20, to 24 by 18.5; the ice cream van, 50 by 40, to 24 by 19.2), every other
is bound by its height. Not picked: a second, 14 px arrow, which is how a short vocabulary gets long.

**Layers**: all of this is under `src/player/hints/`, the simulation layer; `src/ui/` reads the bus and
does not change. `HintWatch` asks the watcher, the watcher `SeenThings`, `SeenThings` `FarSidewalk`.

## 5. The dog walker standing

The stop stays the tutorial's first dog walker's alone (inbox #2392 in jolly-otter). Nothing here reaches
the catalogue's row or a later day.

**Proposed, not asked for** (the designers', open to the player's overturn): the whole-box rule, the send a
tile earlier from below, and the straining, barking dog with its taut lead. The player's words are that the stop
stays for the first dog walker and "it'll have to look good" (inbox #2392 in jolly-otter); these are how the
plan answers them.

### 5.1 He and his dog are drawn figures

The man is five drawings, `art/events/person_{front,back,side,front_diagonal,back_diagonal}.svg`, each
with a stride frame, on an 18 by 42 px canvas, feet at its bottom center. The dog is fifteen drawings,
`art/events/dog_{view}.svg` with `_b` and `_c`, each with a comic picture under
`art/illustrated/svg-transfer/events/` that the default bake takes in its place. The lead is a line drawn
in code (`FigureLook._draw_dog_walker()`), the dog 20.8 px east or west of him. Standing today is both on
their rest frames: a walking figure held still. So the standing pictures are drawn, under **svg-art**
(step C). Modelling him is the queue entry brisk-toad's (further models are built apart and shown
together); none exists, and this item does not wait for one.

### 5.2 Where he stands, and when he is sent

**The rule: he stands from the first tick the whole of his drawn box is in her view, whichever way he
comes; and where his way runs up the screen he is sent one tile earlier.**

- **Whole in view** replaces "a third of his box" (`EventDirector.LESSON_WALKER_STOP_SHARE`), judged by
  `VisibleView.sees_all()` (inside the view and under no corner the touch controls cover).
- **Sent a tile earlier from below**: `EventDirector.LESSON_WALKER_SEND_TILES` is seven (she is seven
  tiles short of the end of the market stall's street, the street before his); where he comes up the
  screen it is eight, the stall street's first tile.
- **Why the two ways differ.** He is created where nothing he can draw is in her view, and that box holds
  the danger caret over his head. Coming up the screen the caret reaches her view first, so he is created
  68 px further from her street, and his thought goes up 1.4 s later (6.7 s of the walk against 5.3 s), in
  which she walks 129 px nearer the corner. Standing whole in view puts him 26 px nearer than today; with
  today's send the line follower is then 104 px from him, inside the 105 px at which he is let go, and he
  walks into her (16.0 a second on her on 7 of 7 walks).
- **Why one tile and not two.** `TutorialRoute.steps_short_of()` counts a junction box as one step, so a
  mark of nine is the whole box before the stall's street: he is sent at 2.0 s, where eight sends him at
  4.3 s, and his thought cuts the stall's to 3.5 s. A send 0.7 s earlier than eight, measured in pixels,
  gains nothing: his thought goes up the same second, held 0.2 s behind the stall's, which keeps its four
  seconds. One tile is the most the stall's thought allows and all the dog walker's needs.

**Measured** (`probes/tally-whole.txt`; the rule on seeds 1 to 150 and the six once sent late, both
readers: 79 walks from the top, 77 from the bottom; today on seeds 1 to 150 for the line follower and 1 to
30 for the standing reader; every walk of a layout gives the same numbers):

| He comes | Reader | | Today (a third) | The rule |
|---|---|---|---|---|
| down from the top | line follower | seconds of the 2.5 with the whole of him in view | 0.0 | 2.5 |
| | | her nearest to him | 128 px | 119 px |
| | standing reader | seconds whole in view | 0.0 | 2.5 |
| | | her nearest to him while he stands | 183 px | 138 px |
| up from the bottom | line follower | seconds whole in view | 1.4 | 2.5 |
| | | her nearest to him | 114 px | 125 px |
| | standing reader | seconds whole in view | 0.0 | 2.5 |
| | | her nearest to him while he stands | 206 px | 180 px |

His noise on her is 0.0 on every walk, today and under the rule; from below his thought goes up at 6.3 s,
0.4 s sooner than today; he stands 0.9 s after his thought goes up, both ways.

**The room that is left.** His noise reaches 112 px ahead of him (105 px stretched by his 32 px a second
against sound's 500), and at 105 px (`EventDef.heard_within()`) he is let go and walks on. The line
follower's nearest is 119 px from the top and 125 px from the bottom: 7 and 13 px clear of any noise, 14
and 20 px from where he is let go. A player 0.1 s slower than the gate's 1.5 s walks 9 px further.

**Whole in view means the bare box, with no margin, and the burst judges the edge.** His head is on the
view's first row from the top (0.4 px to spare), his feet on its last from the bottom. Every pixel of
margin is a pixel of the 7. On seeds 1 to 12: 4 px inside the edge leaves his noise at 0.0 with the line
follower 113 px from him; 8 px puts 2.0 a second on her; 16 px lets him go and fails (12.7 a second on
every walk from the top). The HUD covers nothing of him, bar one moment: the clock's digits are at the top
center (rows 9 to 21, 22 px wide) and from the top his head can pass under them near the end of the stand.

**Not picked**: his head in view (from the bottom it is today's rule, a head at the edge in half the
cities, `probes/tally.txt`); moving the camera (the queue entry leafy-moose's, the camera keeps in view what
matters, and a view that moves changes where things are created).

**From the bottom he is seen from behind**: he walks up the screen toward her street, so the standing
reader sees his back and the dog ahead of him. Half the cities show the back and back-diagonal pictures.

### 5.3 What is drawn while he stands

**The man: one new picture a view, `art/events/person_stand_{view}.svg`** (five; the same canvas, anchor,
coat, hair and palette). Feet flat and a little apart, the nearer foot where the rest frame's is, so he
does not hop; his weight back against the lead, the lead arm out before him and down, the hand closed on
the lead; head and body face the way the picture faces. Every outline that does not move is the rest
frame's, path for path.

**The dog: two new pictures a view, `art/events/dog_bark_{view}.svg` and `_b`** (ten; on the dog's own
canvases: 26 by 20 side, 30 by 28 front and back, 38 by 28 diagonal). **It strains and barks; it does not
sit**: a sitting dog says calm, and her thought says "That dog is barking." Picture a: forelegs braced
wide, chest low, neck stretched, the jaw open on a dark mouth; picture b: the same stance rocked back a
pixel, the jaw shut; they alternate every quarter second. From behind, the head thrown up and the rock of
the body carry the bark. The same pet: tan coat, cream chest and muzzle, hanging ears, blue collar.

**The bark has no comic picture.** The dog's walk is drawn from its comic transfers; the ten new pictures
are drawings, since a Claude Code session has no image generator (**illustrated-png**); a session with
one could make the ten transfers. The game has this seam already: the charging dog's rest and alert are
drawings beside a comic gallop (`docs/GRAPHICS.md`, "The comic dogs"). **The fifteen pictures go to the
player as a sheet before any code**, each beside its rest frame, with that seam named.

**Which view: the one that faces her.** While he stands the look draws him toward her, as it draws the
robber who watches her (`PursuerLook._drawn_heading()`): `FigureLook._drawn_heading()` answers the way to
her while he stands and his own heading otherwise. **The model does not turn him**: his heading stretches
his noise (`EventInstance.travel_velocity()`) and aims the caret, and turning it would point the long side
of his noise at her for the whole stand. As she walks the view can change by one sector; the pictures swap
in place.

**Where the dog is: ahead of him on his own way, on a taut lead.** Walking, it is 20.8 px east or west of
him, the span his noise owns. Standing, it is no further than that from him, ahead of him along the way he
walks (at this corner toward her street: below him where he comes down the screen, above and to the side
it was led on where he goes up it, so his body never covers its head and chest). **Its place does not
follow the view**: it is set by his heading and the side it was led on, both the model's. It is drawn
before him where it stands further up the screen. The lead runs straight from his lead hand to the dog's
collar, two points written beside each picture's entry in `EventPictures`.

### 5.4 From walking to standing and back, without a jump

1. **He stops**: both are on their rest frames, as today.
2. **He faces her**: the view follows the look's heading through `select_view()` and its hysteresis.
3. **The dog comes round ahead of him** over the first 0.3 s, along the straight line between the two
   places, on its walking pictures, stepped by the ground the dog itself covers.
4. **Half way through**, his picture changes to the stand picture and the lead's upper end moves to his hand.
5. **The dog barks** from 0.3 s until he walks on.
6. **He walks on** (after 2.5 s, or the moment she is inside his noise). Over the first 12 px he covers,
   the dog goes back to where it is led; his picture is his walk's from his first step.

**The state this needs, which the model does not have.** `EventRouteWalk` keeps one number, `_stood_for`,
and sets it to the whole stop when he is let go, so a stand cut at 0.1 s, or never begun, reads as 2.5 s
stood; and only the total ground covered exists. The walk keeps three facts and saves them (`save()`,
`restore()`): **the seconds he has stood** (never rewritten), **whether the stand is over**, and **how far
along his route he was when he walked on**. The pose is a function of those and the ground covered since,
so a stand cut at any tick leaves no picture half way, and a stand that never began draws the walk.

### 5.5 The classes

- **The model says that he stands and what the pose needs**: `EventInstance.is_standing_to_look()`,
  `stood_to_look_for()` and `walked_since_its_look()`, beside `is_waiting()` and `is_chatting()`, each
  handing on the walk's answer. His field, speed, heading and place are untouched.
- **One value holds the pose** (`src/events/simulation/views/dog_walker_pose.gd`, new, `DogWalkerPose`):
  made from the view's sector and mirror, his heading, the side the dog is led on, the three answers above
  and which half of the bark's half second it is; it answers the man's picture, the dog's picture and
  place, the lead's two ends, which is drawn first, and **a number for the redraw key**. It draws nothing
  and loads no picture.
- **The look draws what the pose says** (`FigureLook._draw_dog_walker()`) **and puts the pose's number in
  the key.** An event redraws only when its picture key changes: "A term missing from the key is a frozen
  picture rather than a crash" (`event_look.gd`). The stand covers no ground, so without it the stand
  picture, the dog's move and the bark would never reach the screen. The number rides where the man who
  holds a passer-by puts his (`EventLook._beside_the_figure()`), and is zero for a pose that is the
  walk's, so a dog walker who never stands redraws no more than today and draws today's pixels.
- **The pictures are named in one place** (`EventPictures`): the stand and bark pictures by view, the
  hands and the collars.

## 6. How it is measured

### 6.1 The entry's gates, which stay

On day 1 over 450 seeds (1 to 150, 1000 to 1299), `tests/probes/walk_thoughts_by_seed.gd` with
`WALK_MODES=HIS` (the record `tools/decisions.sh feathery-sparrow-downy-koala` holds the numbers): **the
line follower** (walks the route's line 1.5 s after his thought, then crosses) and **the standing reader**
(stands 2 s where his thought finds her, then crosses) each have his noise on her over the walking decay
(6.0 a second) on at most 5 walks; he is **sent on time** on every walk (no more than 0.3 s after the mark
of the way he comes); and **gate 3a**, the stall's thought stands 3.7 s or more on as many walks as on
main. Step D runs all four over the 450 seeds, bare and with the touch controls' covered corners, and
prints his loudest noise on her beside her nearest distance. Step C runs them to show a picture moves no
number. Steps A and B run both readers on seeds 1 to 30, both days.

### 6.2 What was run for this plan

`probes/whole_in_view.patch` is the local edit the runs were made with (switched by environment, reverted
since); `probes/stand_whole.py` reads the probe's per-tick lines; `probes/tally-whole.txt` is its output.

| Run | Seeds | Line follower over the decay | Standing reader over the decay | Stall's thought 3.7 s or more |
|---|---|---|---|---|
| the rule | 1 to 150 | 0 of 150 | 0 of 150 | 147 of 148 |
| main | 1 to 150 | 0 of 150 | not run past seed 30 | 147 of 148 |
| the rule | the six once sent late | 0 of 6 | 0 of 6 | 6 of 6 |
| the rule, touch corners | 1 to 30 | 0 of 30 | 0 of 30 | 15 of 30 |
| main, touch corners | 1 to 30 | 0 of 30 | not run | 15 of 30 |

- **Gate 3a holds seed by seed**: the stall's thought stands the same tenth of a second under the rule as
  on main on each of the 150 seeds and on each of the 30 with touch. His thought is *cross* on every walk.
- **A finding that is not this plan's**: with the touch corners covered, the stall's thought stands 2.1
  to 2.5 s on all 14 walks where he comes down the screen, on main as under the rule (the stall is seen
  later and his thought replaces it).
- **Sent on time**: from the top he is sent on the seven-tile mark on every walk. From the bottom the
  probe's mark is still seven tiles and he is sent before it on every walk; step D moves the probe's mark
  to the mark of his way and holds the 0.3 s bound there.
- **Not measured**: the other 294 seeds (156 is taken as enough to pick on, not as the gate); touch past
  seed 30; the crowd; day 2; the game in a window. The probe walks bare streets.

**The after-landing case stays open.** The entry says a follower who crossed as told on seed 6, landed on
the far sidewalk and walked on along her route met him at 15 px, and that a fix "is measured by the game's
own runs". Step B tells her to make that crossing and step D moves where he is when she lands; neither
fixes it. Step D runs the game's own burst of that walk before and after and reports his distance and
noise at her nearest; it is no gate of this plan.

### 6.3 The arrow

- **Every cloud, seen**: the sheet of every cloud (`tools/test.sh probes/olive_yak_thought_sheet.gd`)
  gains each row that may be crossed for with its *cross* cloud in the four directions, slim and U-turn.
  Step A leaves the sheet pixel for pixel; step B changes those clouds and no other.
- **Every *cross* has its arrow, and none is a slim arrow against her walk**: over both tutorial days,
  seeds 1 to 150, both readers, the by-seed probe prints each thought's way as it goes up. Every *cross*
  has one of the four directions; where her heading has a part against it the manner is *back*, each such
  walk listed (seeds 22, 37 and 59 expected among 1 to 60); no other case has a way, bar the park's thought on day 1.
- **Arrows over bare road**, counted on a day with no route, with one still. **Arrows that came off**,
  each with the fact that took it off; at the tutorial's first dog walker the expected count is 0.
- **Nothing else moves**: every other thought's seconds equal main's on those walks.
- **The suites**: `tests/test_far_sidewalk.gd` (the way across each way a street lies),
  `tests/test_seen_things.gd` (each of the three facts turning false; a dog walker who has walked 64 px on
  along her sidewalk still true), `tests/test_hint_watchers.gd` (slim and U-turn by her heading; no way
  for the five other cases; **on a day with no route she turns diagonally toward the far side and the
  arrow stays**), `tests/test_hint_watch.gd` (the way is read once; the wrong-way arrow stays as she steps
  back onto the route), `tests/test_hint_signs.gd`, `tests/test_thought_bubble.gd` (the seat).

### 6.4 The standing dog walker

- `tests/test_dog_walker_pose.gd` (new): every row of 5.3 and 5.4 with no picture loaded; a stand cut at
  0.1 s, one never begun, one saved and restored half way.
- `tests/test_event_redraw.gd`: a standing dog walker asks for a redraw at each change (the dog's move,
  his stand picture, each bark, a change of view, the way out) and a walking one for none beyond today's.
- `tests/test_event_route_walk.gd`: the three facts, saved and restored; his heading the same before,
  during and after the stand.

### 6.5 What the player is shown

In the pull requests, never in chat.

- **Step B, stills**, each beside the same frame on main: the tutorial's corner as the cloud goes up, from
  the top and from the bottom (seeds 6 and 1); the man shouting on seed 22 with the U-turn arrow; a dog
  walker on her own sidewalk on a later day; one arrow over bare road; one walk home with the home arrow.
- **Step C, the sheet first**: the five stand and ten bark pictures at their own size and three times it,
  each beside its rest frame; then a sheet of the pose in all eight sectors, in, standing and out.
- **Step D, bursts and a clip**: seeds 6 and 1, both readers, a burst from his stop to his walking on
  (`--press snapshot_burst`) and its clip (`tools/clip.sh`); seed 1108, where a passer-by once covered the
  dog. These are what the entry asks for before the item is done, and where the edge of 5.2 is judged.

## 7. The steps

One mechanism a pull request. **A first; then B, and A2 after B; C beside them; D last.** A, B and D change the
by-seed probe (`tests/probes/walk_thoughts_by_seed.gd`: A where it stands in for the hint classes, B in the
probes of 6.3, D the mark of the way he comes); C only runs it. A2 and B both add rows to the sheet of clouds.
**C waits only for whoever holds `assets/atlases/membership.json`, not for B**: its drawings are made beside
A and B. **D waits for B merged and for C**, so the probe is edited in turn and the man who stands whole on
the screen is the standing picture.

**A. A thought's way is one value, and its arrow follows from it.**

- Changes on the screen: one thing, the wrong-way arrow stays while she follows it back onto the route
  (2.2). The builder writes that test from **cues**' rule first, shows it failing on main, and the pull
  request shows the cloud before and after (`tests/probes/wrong_way_bubble.gd`).
- Owns: `src/player/hints/thought_way.gd` (new), `hint_watcher.gd`, `hint_watch.gd`, `hint_sign.gd`,
  `hint_signs.gd`, `hint_pictures.gd`, `cross_street_watcher.gd`, `turn_back_watcher.gd`,
  `back_to_route_watcher.gd`, `use_zebra_watcher.gd`, `thought_bubble.gd` where it reads the sign;
  `tests/test_thought_way.gd` (new), `test_hint_signs.gd`, `test_hint_watch.gd`, `test_hint_watchers.gd`,
  `test_hint_pictures.gd`, `test_thought_bubble.gd`; the probes that stand in for these classes
  (`walk_thoughts_by_seed.gd`, `olive_yak_thought_sheet.gd`, `wrong_way_bubble.gd`); `docs/EVENTS.md`
  where it says the words change when the arrow comes off.
- Waits for: nothing. Measured by: its suites; the sheet equal before and after; the probe's thoughts
  equal on seeds 1 to 30, both days.

**A2. The park's thought points the way on day 1.** Row 8 (inbox #2417 in golden-raven).

- Changes on the screen: on day 1, "I should take her to a park. She'll sleep there." shows the slim blue
  arrow beside the park tree, pointing the route's next step, at both of its moments (eight seconds at her
  door without leaving the doorstep, and the park coming into her view); on day 2 the tree stands alone, as
  today. The arrow is true or it is not there: it is over where the route's next step is another (the route
  turns) and comes off the cloud that tick, as step A's rule says.
- Owns: `way_to_park_watcher.gd` (it states the route's next step as a `ThoughtWay` through the route's own
  reader, `TutorialRoute.way_on()`, on day 1 only, and none on day 2), its suite (day 1: the arrow at each
  moment and its end where the next step is another; **day 2: none**), the sheet of clouds
  (`olive_yak_thought_sheet.gd`: the day-1 park cloud with its arrow, the day-2 cloud without),
  `docs/EVENTS.md` and **cues** where they say the park's cloud has no sign.
- Waits for: A, and B: its slim arrow stands sideways beside the tree, 18 px wide in a 14 px seat and
  48 px (28 + 2 + 18) on 44 px of paper, so it needs B's wider seat and **A2 comes after B**. A2 and B
  each add rows to `olive_yak_thought_sheet.gd`, so A2 merges `main` and keeps both sets of rows.
- Measured by: its suite; the sheet; the probe's thoughts equal to main's on day 2 and, on day 1, equal but
  for the arrow.

**B. "I'll cross the street" shows which way across.** Row 1.

- Owns: `far_sidewalk.gd`, `seen_things.gd`, `seen_thing_watcher.gd`, `thought_bubble.gd` (the seat),
  `hint_signs.gd` (its words); `docs/EVENTS.md` ("What each thought teaches", the thought bubble's cell),
  `docs/GRAPHICS.md` (the bubble's row), `.claude/skills/cues/SKILL.md`; the suites and probes of 6.3; its
  evidence folder.
- **A skill changes**: **cues** then says sound lines stand beside a thing to keep away from or not on her
  way, that a thing to cross for carries the slim arrow toward the far sidewalk, or the U-turn arrow where
  that lies behind her walk (inbox #2393 in jolly-otter; the U-turn arrow there is the plan's reading of inbox #1830 in jolly-llama), and that her heading
  picks that drawing and never the direction. The report to the player names it.
- Waits for: A. Measured by: 6.3; shown: 6.5's stills.

**C. He stands and looks, and his dog barks.** Sections 5.3 to 5.5, at the place he stands today.

- Owns: `art/events/person_stand_{front,back,side,front_diagonal,back_diagonal}.svg`,
  `art/events/dog_bark{,_front,_back,_front_diagonal,_back_diagonal}.svg` and each one's `_b`; their lines
  in `assets/atlases/membership.json`; `src/events/simulation/views/event_pictures.gd`, `figure_look.gd`,
  `dog_walker_pose.gd` (new); `src/events/simulation/event_instance.gd` (the three questions) and
  `behaviours/event_route_walk.gd` (the three facts); the suites of 6.4; a sheet probe; `docs/GRAPHICS.md`
  (the dog walker's row, "The comic dogs"), `docs/EVENTS.md`; its evidence folder.
- Who: the fifteen drawings are **svg-art** work, come first in the branch and go to the player as a sheet
  before the code (the back views first); one builder if it draws, or a drawing agent and then a coder on
  one branch.
- Waits for: whoever holds `assets/atlases/membership.json` at the time, and for nothing else (not for B).
  Measured by: 6.4; the entry's
  gates equal to main's to the walk; shown: the sheets.

**D. He stands whole in her view, and is sent a tile earlier where he comes up the screen.** Section 5.2.

- Owns: `src/events/simulation/event_director.gd` (the stop's share, the send's tiles by the way he
  comes, their reasons), `src/events/data/parts/route_spec.gd` and `src/events/data/event_def.gd` (the
  words of the setting), `src/events/simulation/event_instance.gd` (a whole box judged by `sees_all()`);
  `tests/test_event_director.gd`, `test_event_route_walk.gd`, `test_tutorial_dog_walkers.gd`,
  `test_route_spec.gd`, `tests/dog_walker_tracks.gd` (a replay from each way); the by-seed probe (the
  mark of the way he comes, and the rows of 5.2's table, so `probes/stand_whole.py` is not needed
  again); `docs/EVENTS.md` ("The lessons on the tutorial route").
- Waits for: B merged (the shared probe) and C merged, so that the man who stands whole on the screen is the
  standing picture and not a walking figure held still, which the entry rules out.
- Measured by: 6.1 on 450 seeds, bare and with touch; the game's run of seed 6 (6.2); shown: 6.5's
  bursts and clip.
- Its numbers are of today's streets: eight tiles is the stall street's whole length. The queue entry
  sandy-penguin (the city at people's scale) re-measures his send when the scale changes.

**What the crosswalk's answer adds, only if the player asks, a small step after A**: the crosswalk's thought
points along her street to the stripes (`use_zebra_watcher.gd`, `nearest_crossing.gd`, section 8).

## 8. What the player decided, and one question

**The park's thought is decided; one question is asked and blocks nothing.** The player's words leave the
crosswalk's choice open, searched against their notes and the records first (the nouns: the crosswalk and its
cloud, the park's cloud, arrow, direction). Its pick is the sign the cloud has today, so no step builds
anything for it.

### The park's thought: an arrow on day 1, none on day 2 (decided)

"The first day's park thought can have an arrow if on the second day it doesn't have an arrow", and the reason:
"that way the player is weaned gradually" (inbox #2417 in golden-raven). So her thought "I should take her to a
park. She'll sleep there." shows the slim blue arrow beside the tree on day 1, pointing the route's next step,
at both of its moments: when she has stood eight seconds on her doorstep without walking, and when the park
comes into her view. On day 2, where the second park comes into view, the tree stands alone. No later day has
the thought: day 1 helps, day 2 no longer does, and the help is taken away. Step A2 builds it.

**What it replaces.** The record `tools/decisions.sh speckled-egret-silver-kestrel` reads inbox #1841 in
merry-wombat (that the tutorial teaches how to work out the way to a park, and that "making the player rely on
things that won't exist after the tutorial doesn't teach anything") as "The way to the park carries no
arrow", and an arrow designed for this cloud was not built. That holds for day 2 and is replaced for day 1,
as the player's newer words say (inbox #2417 in golden-raven; the rule "whenever the player has a thought
about going a certain (defined) way we should use the arrow" in inbox #2393 in jolly-otter and the narrowing
in inbox #2392 in jolly-otter point the same way). Before that they had said a thought bubble "can be a
direction to a park (on day 1)" (inbox #819 in curly-moose); at the door her words once said left or right
with nothing to know it by (inbox #2152 in speckled-pelican), and the arrow is what gives it.

### crosswalk-arrow: asked on the board, blocks nothing

- **Question:** should her thought "I shouldn't walk in the road. I'll use the crosswalk." show a blue arrow along her street toward the nearest crosswalk? (built on my pick, which builds nothing; it blocks no step)
- **Context:** the cloud with the pram standing on a band of stripes.
  - **When it shows:** when she steps onto the road away from a crosswalk and one lies within ten tiles of her. It has no sign today.
  - **Your rule:** an arrow "whenever the player has a thought about going a certain (defined) way" (inbox #2393 in jolly-otter); arrows are fine where "they actually give a sensible direction" (inbox #1830 in jolly-llama). Your notes on this cloud say when it shows and when it should not (inbox #2042 in dappled-hawk, inbox #1951 in mossy-hare); none speaks of an arrow on it.
  - **Why it is open:** "use the crosswalk" names a thing to use. Whether that is a thought about going a way is a reading, and it is the plan's either way.
  - **Measured:** on every road tile of twelve cities (47,332 tiles; `probes/crosswalk-in-view.txt`) stripes lie within ten tiles, on her own street; the nearest are 82 px away on average and 322 px at most, and they are on the screen from 99.4% of the tiles (off it only on streets that run up the screen, where her view reaches 180 px). So the crosswalk the cloud means is nearly always one she can see.
  - **It also follows the new arrow:** "I'll cross the street" now points across from where she stands, and on about one such thought in five on later days that is bare road. A player who steps there gets this thought next.
  - **With the arrow:** the slim blue arrow beside the picture, pointing along her street toward the nearest stripes. Costs: the true move is two (off the road, then along the sidewalk to the stripes), and the one arrow can only show the second from where she stands, along the road her words say she should not walk in; the game must learn where the nearest crosswalk is, where today it only asks whether one is near (`use_zebra_watcher.gd`, `nearest_crossing.gd`, one small step after A).
  - **Without, as today:** the cloud says what to use and not where; the stripes are in sight.
  - **My pick:** no arrow. The thought names a thing to use that she can nearly always see, and the way to it is not one step. This is the narrower reading of your "whenever", which is why it is put to you and not only decided; the arrow can be added later without touching the rest.

**Not put to the player, since their words answer them**: the park's thought (above); the U-turn arrow on turning back and on the wrong
way (inbox #1830 in jolly-llama); the stop staying the tutorial's first dog walker's (inbox #2392 in
jolly-otter); how the standing man and the barking dog look, judged from the sheet, the bursts and the clip
the entry already asks for.

**The plan's readings, *Proposed, not asked for*, open to the player's overturn**: the U-turn arrow beside a
thing to cross for whose far sidewalk is behind her (2.1; #1830 speaks of the barrier and wrong-way bubbles);
the chalk mark's question mark and no arrow (inbox #1771 in spry-wombat was a question to the player).

## 9. What this plan is least sure of

1. **The room from the top is 7 px of silence**, 14 px from where he is let go, on bare streets at a
   reaction of exactly 1.5 s (5.2). The rule brings him 9 px nearer the line follower than today there,
   and nothing widens what is left.
2. **Whether the arrow beside a walking thing reads as her way or as the thing's heading** (2.3).
3. **The U-turn arrow beside a thing** (2.1): a third place for that sign, on 3 of 60 cities, where her
   words still say "I'll cross the street" while she is on its stripes, as they do today.
4. **The back views carry half the cities** (5.2): a man seen from behind with a dog ahead of him has to
   read as looking at the pram, and no picture of it exists yet.
5. **The dog's bark as a drawing beside a painted walk** (5.3), in the one scene judged on looks.
6. **The 294 seeds, the crowd and touch on the full set are step D's** (6.2).
7. **Rows 7, 10 and 13 are readings** (the crosswalk, the hut, *not that way*): "names a way" is where
   the rule can be read wider, and the crosswalk's question and the plan pick the narrow reading.
