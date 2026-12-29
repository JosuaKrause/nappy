---
name: cues
description: The visual danger vocabulary — what may be drawn to signal danger, why there are no rings, and the rules that make a short vocabulary work. Load this BEFORE adding or changing any danger cue, caret, screen-edge badge, exclamation mark, HUD element, or anything in src/ui/ or Sprites.
---

# The visual vocabulary

**The rules not to miss:**

- **No rings, no circles around entities.** How dangerous a thing is shows on the thing itself.
- **The vocabulary is short on purpose**: a new cue picks a row that exists, or is a design decision.
- **The halo is one narrow exception**: traced from the thing's own silhouette, for the cost it is
  charging now, never sized to its reach, and nothing else gets one by analogy.
- **A lit street lamp is no cue**: its light on the ground is a picture of light, the same at every
  lamp, and nothing about her moves it ("A lamp shines, and says nothing", below).
- **The lit lamp of a light for people on foot glows**, and it is a light's color and no danger's mark ("A light for
  people on foot glows", below).
- **With the power out nothing on a light of the street is red, amber or green**, neither a glow nor the glass (inbox #2703 in spry-marten).
- **Text in play is her thought put into words, never an explanation** (inbox #2073 in striped-hare), "Text in play is her thought and nothing else" in the thought bubble's section.
- **One picture per row**: no two rows share a look, no two looks a silhouette.
- **A mark shows what a thing is projected to net her**, computed on its own source, never a second table.
- **Only an event that ends the day (`LethalSpec.ends_the_day()`) and a closing car raise the exclamation mark; the one exception is the man an unmarked van lets out (the escape van's included, `WarningSpec.by_the_raised_hand_alone()`), who raises neither it nor the doubled caret while his hand is up.**
- **Every caret is `Sprites.draw_caret()`**: no second hand-drawn chevron.
- **The lamps of a vehicle on a call flash** (inbox #2681 in fluffy-chipmunk): on its roof, and lower down on its
  front and its back. *Read as no mark, and as no licence for another thing that blinks* ("Proposed, not asked for"): they stand on the
  vehicle, in its own picture, and say only that it is on a call (`docs/EVENTS.md`, "The visual vocabulary").
- **A picture is an asset, never code** (PLAYTEST-29 3): a new symbol is an image file. Three
  symbols are drawn in code today (the caret, the home arrow, the badge's pointer).
- **Everything the game tells the player reaches them through at least two channels that work
  with the sound off** (a picture and words, a colour and a shape, a motion and a mark), never one
  alone (inbox #1976 in dotted-heron). Sound is a further channel and the game plays identically
  with it off (see "Proposed, not asked for" for how sound counts).
- **A thought bubble is a cloud, a picture and at most one sign, and holds no "!", no caret, no
  ring and no words**: the signs are the bubble's own row of the vocabulary, and its second
  channel is her thought in words on the HUD while the cloud stands, except while the run lesson
  holds the line of text, when the cloud stands alone (below).

Three reference files beside this one are read whole before the first edit in their area:
`references/halo-and-projection.md` before touching `ExcitementHalo`, `EntityHalo` or what a caret
projects; `references/drawing-and-redraw-gates.md` before touching what `EventLook`, `CrowdAgent`
or `EntityHalo` draw or the key a redraw gate compares; `references/picture-is-an-asset.md` before
drawing anything in a `_draw()` that a person would call an image.

## No circles around entities

**Standing decision for danger. Do not add a ring, and do not reach for one when something new
needs signalling.**

> How dangerous a thing is has to be visible from looking at **the thing**.

A ring communicates a falloff radius, which is a number. A silhouette communicates a threat.

The vocabulary is in `docs/EVENTS.md`, "The visual vocabulary" — four cues, four sentences, and
one language: **caret**, *stand here and this will cost you* (amber) or *end your day* (doubled
red); **halo**, *this is costing you now, and this much*; **exclamation over the player**, *the
clock on you has started*; **badge**, *something lethal or faster than a walk is coming, and this
is what*, and the escape city's explosion, the player's explicit ask. One number decides the caret
and the halo — the points a source nets her. The red caret is measured with her held still,
because *this ends your day* is a claim about the thing's own course; the badge measures nothing,
since it is a warning put up before its thing exists.

- the **entity itself** carries most of it
- a **caret above the entity** for anything projected to net her that much if both keep doing what
  they are doing — amber at `Tuning.EXPECTED_IMPACT_POINTS`, or when a man whose catch is a stop, the one a
  patrol car lets out, is about to stop her (`references/halo-and-projection.md`); doubled deep red when the source's own
  course, her position held fixed, reaches its lethal reach, except for the man an unmarked van
  lets out (the escape van's included, `WarningSpec.by_the_raised_hand_alone()`) while his hand is up;
  flashing and hollow while it has not started yet, steady and filled once it has
- a **badge at the screen edge** for something lethal or faster than a walk that is warned of
  before it exists, and for the escape city's explosion, the player's explicit ask
  (minty-lemur #785), as the loose dog is their explicit exception the other way: up for the
  whole of its warning, pointing at where it will come from, then carried on to the thing until
  any of it is in sight (`VisibleView`) or it is gone (minty-dolphin #852), carrying its own
  silhouette so it says *what* is coming rather than that something is; **a charger already in
  the world never carries one, wherever its charge begins**: only an off-screen charger has a
  badge, and an on-screen one warns in her view instead (velvet-marten #699, #705;
  bouncy-owl #1774); nothing in the world is measured for one — **for the things that telegraph**: a thing telegraphs
  its coming only if it goes fast, comes toward her (PLAYTEST-145 18-23), and carries a heavy
  penalty (olive-hedgehog #598), ending the day or a heavy hit. One that does not
  (`EventDef.telegraphs_its_coming()`) — the loose dog and the cat, the player's own — is outside the badge and
  warning-first placement rather than exempted from them, as are `alley_mouse`, `pigeon_flock`,
  `police_patrol` and the `dog_walker` the director sends ahead of her by the rule's numbers
  (`docs/EVENTS.md`, "What telegraphs")
- above the **player**, a flashing exclamation mark for a soon-to-be-bad spot, doubled and red for
  danger already on her
- over the **pram**, the only cue that is not about the world — four states of the baby herself
- a **thin rim tracing an entity's own silhouette while it is charging the meter right now** — see
  "A glow, not a field" below

## A glow, not a field

**One cue is drawn around a thing, because the player asked for exactly this**: a soft halo around
the entities actively causing excitement, a hint at what to walk away from
(M89-a-halo-says-what-is-costing-her).

**The reasoning above is about danger — what a thing will do to you — and it is not what this cue
answers.** What it answers is *the meter is going up right now and nothing on screen says which of
the things around her is doing it.* The arithmetic is the `ExcitementHalo` class docstring and the
"Entity halo" row of `docs/EVENTS.md`, "The visual vocabulary". **The exception is narrow, and the
narrowness is what stops it from being the next ring somebody wants:**

- **One cue, not a general licence to draw.** Nothing else gets a halo by analogy to this one;
  `ExcitementHalo._select_sources()` decides which entities earn one and `EntityHalo` is the one
  place that draws.
- **Traced from the thing, never sized to its reach** (M89-a-halo-says-what-is-costing-her). **A
  radius that means anything about reach is the ring this exception does not authorise.**
- **For the cost being charged right now, not for what exists.** A rim reads red only while the
  bar is climbing because of it (PLAYTEST-112 2); only the amount received counts, and colour and
  transparency are not the same number (PLAYTEST-38 3).
- **Soft and under everything**, so the caret, the badge and the exclamation mark keep meaning
  exactly what they meant.

How each of the four is built, with the whole crowd in the candidate set
(M92-the-halo-says-how-much-it-cost), is `references/halo-and-projection.md`.

If something new wants a glow of its own, that is a design conversation this one has not already
settled.

## A lamp shines, and says nothing

**A lit street lamp glows without saying anything about her** (inbox #2655 in silky-bison): its glass keeps
its own color when the day's light dims the city, and a soft warm light lies on the ground under its head, from
half the day's light on. In the escape glass and light are off with the power (the same note). The lit lamp of a
light for people on foot says nothing about her either: its glow tells whether the walk is open, and neither she,
the baby nor the meter changes it ("A light for people on foot glows", below). Nor does a lit lamp of a vehicle
on a call; *that nothing besides these three glows so* is a reading ("Proposed, not asked for").

*The builder's readings, open to the player's overturn* ("Proposed, not asked for"): a glow that says
something about her means one thing, what upsets the baby, so this light is kept unlike the halo on every
count.

- **The rim is drawn over it, and is never changed for it.** In the light a rim's head and arms read, and rims of
  15 points and up read whole. The palest rim is a yellowish tan, the color a road takes under about three quarters
  of this light, so **the feet of a rim of 5 points and fewer are lost on the road and the crosswalk for about half a
  minute late in the day**, at its very end on day 1 and a little before it on day 9. A change to the light's color,
  strength or shape, or to the rim's, is measured with `tests/probes/spotted_moose_rims_in_the_lamp_light.tscn` at
  its nine moments and looked at, since a pale rim is lost at whichever moment the lit ground passes through its color.
- **It is the same at every lamp**, and never changed by her, the baby or the meter: only the day's light
  and the city's power reach it (`StreetLamps`).
- **It never moves, pulses or flickers**, and its strength grows with the dusk in steps too small to see.
- **It lies on the ground**, under every mark, halo, shadow, figure and vehicle
  (`DrawLayer.Layer.GROUND_LIGHT`).
- **It fades to nothing at its rim**: no edge, no ring, and no size that means a reach.
- **A park's lamp is lit by the same switch and lays the same light**, round its foot (`ParkThing`; the record minty-ibis).
- **The lanterns at the city's edge are lamps of the street too**: the tunnel's, the bridge's and the quay's burn by the same switch and lay the same light (`CityEdge`, `QuayLantern`; the record curly-walrus-round-rabbit).
- **Nothing else gets a light by analogy**: no thing but the lamps of the streets, the parks and the city's edge lays a light on the ground, and the glow of a
  light for people on foot, which stays on its post, is no licence for another.

`FixtureSprite` and a park's `ParkThing` draw it, each through one `LampLight` (`LampShine`).

## A light for people on foot glows

**The lit lamp of a light for people on foot glows**, a soft light of its own color a px or two round its glass, over
the housing and the air beside it, so that red is told from green from the side, which is how the main road's
crossings show it. **It is a light's and no danger's mark**: a few px on a post, smaller and calmer than a caret,
still, with no badge; it lays nothing on the ground or on anybody; the traffic lights beside it have none. It is shown
for the lit figure alone and is off with the power. It is the orchestrating session's pick ("Proposed, not asked for").
`WalkLight` draws it (`LampShine`, the `_glow` picture of the way it is turned).

**With the power out nothing of any light of the street is red, amber or green** (inbox #2703 in spry-marten): no glow, no lit
picture, and the glass of a lamp that is off, on both kinds of light, is near black and of no hue, since a dim red or
green glass reads as lit at the game's size. `tests/test_walk_light.gd` and `tests/test_traffic_light.gd` hold it on
the pictures' own pixels.

## The rules that make a short vocabulary work

`docs/EVENTS.md`, "The visual vocabulary", states them in full and numbers them; these are the parts
that bite when you are writing the code.

### The entity carries most of it, so one picture per row

**No two rows share a look, no two looks share a silhouette.** `EventPictures.icon_for()` is the
single table, and it is also what the badge draws. `tests/test_events_catalogue.gd` holds both
halves.

**A *category* in an enum is a list waiting to happen.** Rows collapse into it until several are
one drawing, and a player can only report *"the robber"* — so two rows drawn as the same man are one
row as far as any feedback is concerned. The crowd is the deliberate opposite; see the
**crowd-traffic** skill, "The crowd is one picture on purpose".

### A cue that marks everything says nothing

**And a cue that marks the wrong things says something false** (PLAYTEST-37 5). What decides the
mark is what the thing is **projected** to net her, not a row's declared cost: every source
(`ExcitementSource`, which `EventInstance` and `CrowdAgent` each compose) answers
`expected_impact_at()` and `will_be_lethal()`. `tests/test_danger.gd` holds
the scenarios: a cat dashing at her is unmarked, a cyclist or a car whose line reaches her is red
and one passing wide is not, and a crowd at ordinary arterial density around a standing player marks
nobody.

- **The projection lives on the entity's source, not on a second table.** It is written once
  (`ExcitementSource`) over the same field the present rate is (`contribution_at()`) and, for an
  event, the reach `is_lethal_at()` uses, so there is no second formula for what a thing costs to
  disagree with the first.
- **A colour is the wrong channel for a phase.** `EVENT_STREAM_RADIUS` is 900px and a telegraph
  lasts a few seconds, so an "amber means telegraphing" rule would only ever be seen on the rows
  sited in front of her and would read as *near*. **The flash and the hollow caret carry the
  phase**: a flash is read over time, a shape in one glance, so each covers what the other misses.
- **Cache the projection once a frame.** `_wants_a_mark()`, `_mark_colour()` and the drawing all ask
  in the same frame; `ExcitementSource.caret_strength()` computes it once, keyed on the entity's
  own clock, and for an event on where she is too.

### The mark breathes

Tracking current emission — the one thing the ring did that a discrete symbol does not get for free.
Without it a pulsing event stops being something to time a pass through and becomes something that
hurts at random.

### A cue is a claim about a *moment*

**A cue is lowered by the system that can see its condition.** `Stroller.warn()` takes a source and
`stand_down()` lowers only that source's own mark, so a hold that bridges a gap in the danger — the
space between two cars in one lane — does not also bridge the danger being over.

**And measure the thing, not the gap — except where the player asked for the gap on purpose.**
`will_be_lethal()` is the source's own course with the player held still, because a rate that
includes her own walking is a cue for walking and *this ends your day* has to stay true whatever she
is doing right now. The badge measures nothing in the world: it is a warning put up before its
thing exists, so her walking can neither raise one nor bring one down (minty-dolphin #852).

**The amber caret is the one exception**: it is the net gain she very likely gets if she keeps doing
what she is doing, so it moves her too, and the halo roughly matches it when she does
(PLAYTEST-115 7). How `expected_impact_at()` nets it is `references/halo-and-projection.md`.

Nothing in `tests/test_danger.gd` can see a moment, which is why the `cue` telemetry entry exists.

## The exclamation mark is the load-bearing one

Every other cue says *a thing exists*. That one says **the fairness contract is now about you and
the clock has started**, which is the difference between information and instruction.

**Only an event that ends the day (`LethalSpec.ends_the_day()`) and a closing car raise it, and not the man an unmarked van lets out (the escape van's included) while his hand is up**: the man who comes for her and the man who takes a passer-by give the same raised hand, told apart once he is out by the one each looks at (inbox #2329 in pebbly-otter), and he raises it from his first charging frame. His warning in that second is still two channels with the sound off, the raised hand (a picture) and the van stopping to let him out (a motion), after the van's badge, so the two-channel rule holds and only the mark is withheld. Raised for every telegraph it would mean "a
number is about to move faster" for most of the catalogue — which the meter already says, and the
player's verdict on that (PLAYTEST-05 3) was that she can just keep doing what she was doing.

Its `NOW` level is **two** conditions: within `WarningBoard.LETHAL_MARK_LEAD` of the radius that ends the day,
**and closing**.

Note that it uses the **relative** rate where the badge measures no rate at all: the badge says *a
thing is coming*, a warning put up before it exists, so her walking cannot raise one, and this mark
says *the contract is now about you*, which is a statement about the pair of them. **Two cues, two
sentences, two answers to the same-looking question — do not unify them.**

## A cue that belongs to the vocabulary does not belong to a class

The caret lives in `Sprites.draw_caret()`, not on `EventInstance` — otherwise "the entity carries
its own cue" quietly means "the *event* entity does", and the one lethal thing in the game that is
not in the catalogue, a car, has nothing at all.

If a new kind of thing needs a cue from the table, it draws the same shape from the same place. **A
second hand-drawn chevron is how a deliberately short vocabulary gets long.**

**Nothing the world hangs over the street covers a mark.** Her exclamation mark, the baby's cue and the thought are on
`DrawLayer.Layer.WARNING`; what rises over whoever stands there, the city edge's tunnel front, bridge and quay
lanterns, lies under that layer and says what it covers (`Overhangs`), and a caret there is drawn on a node raised to it
(`MarkNode`). Something new that hangs over the street adds its area there. **A caret never stands over a thing nobody can see
yet**: where what hangs there hides a thing whole, the tunnel's full dark, the thing has none until its near end is out
(`Overhangs.hides()`), so it never points at bare rock.

`Stroller.warn()` is additive rather than a setter, because the crowd and the events both watch the
ground she is standing on in the same frame and a setter lets whichever runs second clear what the
first just said. `stand_down(source)` is the smallest thing that is not a setter.

## The thought bubble is a cloud, a picture and at most one sign

**Every thought bubble teaches one true lesson** (inbox #2066 in velvet-kestrel): every possible bubble is judged for the lesson it teaches and how, and one that teaches nothing or a wrong lesson is not raised or is altered until it teaches one. Before a bubble is added, or its trigger or its picture is widened, its case is written down in `docs/EVENTS.md`, "What each thought teaches": what the player knows or does after it, and how the picture, the sign and the words each say that.

*The orchestrator's readings of those words, open to the player's overturn:* a bubble teaches nothing or a wrong lesson when its lesson is false for that thing; when its picture shows a part that is not the lesson (the picture is the part of the thing that is the lesson, the source of the noise, never a figure who only stands beside it: the dog and not the walker who holds its lead); when she cannot act on it in the time it gives; or when the thought that follows undoes it. A passer-by is neither to avoid nor to point at, so a person who makes no noise is in no cloud. **A row declares which thought it may raise, or none** (`ThoughtSpec`, written in the catalogue under a `# **Thought**:` comment with its reason), and a thing is named only by the cases its row declares: no thought comes from a rule that sorts every row alike (**events**, "Adding a row").

**A thought about a thing in the street, or a guard's door, comes only for what she sees, ahead of her on her own side of the street she walks, and has to act on**
(inbox #2578 in plush-magpie): the thing itself is in the picture on the tick the thought goes up, never one across the street, round a
corner she has not turned, at the picture's edge in part or seen before and gone, nor one she is already walking away from
(crossing the street at a slant, she has it ahead of her still). The thoughts about where she is or goes
(turn back, wrong way, the crosswalk, the turn where the tutorial's route leaves a blocked street, the park, the chalk mark, the walk home once the baby sleeps) have triggers of their own. **No thought says that a thing is
harmless** (inbox #2587 in tiny-pelican), and a thought that comes late is better than one that confuses or is
wrong (inbox #2593 in tiny-pelican).
`tests/probes/grassy_kestrel_thoughts_on_every_day.gd` measures it over every day after a change to when a thought is asked.

**The cloud holds no words; the same thought stands in words on the HUD** (inbox #1976 in
dotted-heron): while the cloud is up, one short line in her voice, to herself, stands in a
label low in the picture that the teaching line gives way to while it stands, never two texts at once
(`HudLines` ranks the run lesson, her words and the teaching line; `HintWords` says which hint says what, from `Texts`).
`HintWatch` reports what the cloud says through one place (`EventBus.thought_put_up` with the hint's
id and its arrow's direction, `thought_taken_down`), so the line mirrors the cloud: up when it
goes up, changed when its arrow comes off or a higher hint replaces it, down when it comes down, and
down while the exclamation mark has the column, with no timer and no tail of its own, **except while
the run lesson holds the line of text** (`HudLines`: one line of text at a time, inbox
#2040 in dappled-hawk), when the cloud stands alone and its words wait under them. That is the one place the
two-channel rule's second channel is knowingly withheld: the run lesson is an instruction about danger. The line shows
whether or not the control lessons are learned, since the bubble is already rationed by the run's
`HintLedger`. It names no place she could not know (inbox #2152 in speckled-pelican): the
wrong way on day 1 says only that this is not the way she planned and that she will go back to it, or, on a
shut street, that this does not look right and that she will try a different way, since
she cannot know where the park is, and no line names a direction at all (the orchestrator's pick, below). Its box stands between the two corners the on-screen controls cover, under where she and the pram come to
however far the camera leads her, so that it never lies over them, and every line fits it on one line.

**Text in play is her thought and nothing else** (inbox #2073 in striped-hare): no text explains a cue, a rule or a picture, and the text that stands in play is her thought put into words, in her voice. The player gave two reasons as examples: a line that says what a glow means is outside her world, since she would not say it; and the lines that belong are her own remarks on a dog she sees and on a man who seems to be muttering and shouting. A new text that says what a cue, a rule or a picture means is not written; what the player must learn from a cue is learned from the cue and from her thought beside it, and the words that are the second channel of a cue (the two-channel rule) are her thought's words.

**No text says what a rim means.** The rim round a thing that costs her is a cue the picture carries, beside her thought about the thing; no line on the HUD explains it, and the player learns the connection unaided by correlating the thought bubble with the halo (inbox #2086 in merry-bison).

**Her words are first person singular, to herself, and name what the thing does** (inbox #2079 and #2080 in dappled-otter): a man shouting is "that guy is yelling", and a thought about him goes on to what she does ("I should cross the street"); no line says a burst, a timing or a rule. *Proposed, not asked for* (leafy-goose's filer; the plainer alternative is a table of names keyed by row id, which a new row would have to remember to join): each row that raises a thought declares what she calls it and, where it is loud, the sound it makes (`ThoughtSpec.called()`; `Texts.THING_NAMES` and `THING_SOUNDS`), and `HintWords` says the sentence of its case about that name, "That guy is yelling. I'll cross the street." A new line is written in that voice, and a new thing is named by its row, never by a sentence of its own.

*The orchestrator's readings of those words, open to the player's overturn:* (1) a thought names the thing she sees ("a dog") and not a case of it, and it is also the thought of the hints that are not about a thing seen (the way to the park said on the doorstep, the wrong way), which are her words about where she is and not a rule; the note says neither. (2) The rule's width, that no text explains a cue, a rule or a picture, is the filer's; the note says that text should not explain things and should be only her thoughts, and does not list what else is reached. (3) *Not covered, kept on the player's earlier words:* the walking lesson and the title and pause bodies (PLAYTEST-33 4; the run button's wording, inbox #533 in misty-toad), the pause and run lessons (M60-what-a-thumb-can-reach; inbox #533 in misty-toad), the day briefs (PLAYTEST-142 1; inbox #479 in quiet-yak), the chalk marks' words and the task line (PLAYTEST-117 12, PLAYTEST-117 13, PLAYTEST-122 4; inbox #479 in quiet-yak; olive-koala 5). *Not covered on the filer's reading alone, no earlier word of the player's asking for them:* the endings and the arrows' and meters' labels, which name an ending, a bar or a direction. (4) *A lost day's reason collides with the note*: the player asked for the loss message during the scene (inbox #1974 in tall-lemur, statement 7) so that ambiguous scenes are still explained (statement 10), and the new note says text should not explain things. The reading: both hold, the reason stays and is said as her thought about what happened, in her voice, first person ("He caught me on the stairs."); if the player means the reason gone, it goes.

The bubble over her (`ThoughtBubble`, the "Thought bubble over the player" row of
`docs/EVENTS.md`) is the vocabulary's one *hint*: a paper-white cloud unlike every danger cue in
shape and colour, holding the picture of the thing as the street draws it (the crosswalk's
stripes excepted: they are a glyph of their own, since the street's own tiles did not read at the
bubble's size, and the pram standing on them is the pram's own picture; inbox #1952 in
woolly-plover, brisk-squirrel) and at most one **sign** beside or on it. The picture answers *what*; the sign is the verb and answers *what about it* (inbox
#1830 in jolly-llama): a question mark in the outline's near-black says *go and look*, three amber
sound lines beside a thing she has seen that is to be kept away from say *this is noise, keep off* (a thing to cross for carries an arrow in their place, below), a U-turn blue arrow, its head large and its hook small so that the head is what reads, says *go back that way*, beside a
barrier that shuts the way and beside the park tree when she has gone the wrong way on day 1, the slim blue arrow beside the park tree on day 1 for the way to the park (the route's next step, at both its moments; day 2's tree stands alone, so the player is weaned gradually, inbox #2417 in golden-raven), and a how-to (the crosswalk, the hut) has
nothing beside its picture, bar one: cross the street, whose how-to is a move, lays a slim blue arrow
**on** the crosswalk, from her sidewalk to the far one, which says *do this move*. **A thing to cross for
("That dog is barking. I'll cross the street.") carries the slim blue arrow beside it, in place of the sound
lines**, pointing across its street to the far sidewalk, or the U-turn arrow where that sidewalk lies behind the way she
walks (her heading turned 45 degrees or more from the street's line, away from it) as the thought goes up (the arrow of a way back); her heading picks that drawing and never the direction (inbox #2393 in
jolly-otter; the U-turn arrow there is the plan's reading of inbox #1830 in jolly-llama). A cloud holds one sign, so the
noise is told by her words, the picture of the thing that makes it and the rim, and the sound lines come back for the
cloud's last second if its arrow comes off. Two blue arrows, then, each beside a picture or on one: the U-turn for a way back
and the slim one for a way walked on, which lies on the crosswalk's stripes for crossing the street and beside the picture
for a thing to cross for and for the turn (beside the barrier ahead of her, pointing down the street the route takes); using the crosswalk shows the same stripes with no arrow and the pram standing where the arrow lies. `HintSigns` is the one place that says
which hint carries which sign.

**An arrow is true or it is not there**: one of the four screen directions, read from the world (the
street and the side of the barrier she is on, the first step of the shortest walk back to the route,
`WayToRoute.toward()`, or the route's own way on, `TutorialRoute.way_on()` and `TutorialRoute.Bend.way_on()`) and never from the way she
faces, bar one tie: of two equally good steps the wrong-way arrow takes the one more against her
heading (`WayToRoute.toward()`), which happens off a street (a junction box, an alley, open ground), on
a street where both of its ends lead to the route, and on a tile a seal or a closure holds that she
stands on. The turn-back arrow is a way she can walk from where she stands; the wrong-way arrow is the
first step of a walk back that knows the day's closures and soft seals and no other body, so **its first
step can land on a tile a stall or another body stands on**, a pick open to the player's overturn (the
alternative is every standing body shut and the field swept again as bodies are drawn). Her heading
otherwise says only whether the wrong-way bubble speaks: not on a tick she already walks the arrow's way. A bubble whose whole message is its arrow (the wrong way) does not go up
with no true direction; the turn-back bubble's message is the barrier, so where no direction is true it
goes up with the barrier's picture and no arrow (the player limits where an arrow goes and takes no
bubble away, inbox #1830 in jolly-llama; turn around at a dead end or where both sidewalks are
blocked, curly-moose #819). The cross arrow's direction is the street's own fact (`FarSidewalk.way_across()`), and it is over where crossing is no longer
the answer to the thing, which `SeenThings.is_still_to_cross_for()` asks of the same street abreast of where the thing stands
now, unless she follows it (crossing that street toward the far sidewalk, or across it). An arrow that stops being true comes
off the cloud that tick
(`HintWatcher.is_over()`; the way itself, `HintWatcher.way()`, is read as the cloud goes up and again only when its own watcher asks again under it: a barrier pressed twice, and the park's cloud on day 1, which asks again on every tick it stands and so carries the route's next step as it turns) and the bubble becomes obsolete, an arrow she is following being true
and staying to the end; **the turn's arrow** is over once she stands where the way on cannot be walked (`TurnHereWatcher.is_over()`), and the thought belongs to the way out alone, never put up once she has been past the turn or in the park; **the turn-back bubble is obsolete as soon as she walks away** (`TurnBackWatcher.is_obsolete()`: she is no longer
pressed into the barrier and has moved a quarter tile from where she was pressed, in any direction, across a
junction box or along its arm as well as straight back), so it never stands past its second while she walks toward the route or
the park, and it stands while she is held at the barrier (inbox #1860 in speckled-ibis); **the wrong-way bubble** is obsolete when she has walked a quarter tile the arrow's way from the point
furthest against it she has stood at since it went up, and beside the park (`BackToRouteWatcher.is_obsolete()`), loses its arrow when the way back is no longer the one it went
up with, or when she stands off the route and no way back exists (`is_over()`), and otherwise stands its
time; one with no arrow otherwise stands its time.

**A bubble does not go abruptly, and none is put up for a move she already makes** (inbox #2042 and #2043 in
dappled-hawk). **The walk home is the one exception to the second**: it says what has just happened, so it comes
although she may already be walking home, and turning home does not end it (inbox #2853 in spotted-squirrel; the
filer's reading, open to the player's overturn, "Proposed, not asked for"). Each watcher owns its test of "she already does what this asks" (`HintWatcher.is_obsolete()`: the crosswalk's on the
stripes, on the sidewalk beyond them or on the road headed onto them, the turn's heading the way the route takes, cross the street's between her own street's sidewalks (its road or stripes, whatever her heading), on the junction's tiles in her
sidewalk band (the corner square, a side street's stripes) only headed across (`HerPlace`), or stepping toward the
carriageway, turn back's walking away, the wrong way's walking its arrow's way) and does not ask while it holds. A standing
bubble whose test starts to hold, or whose arrow is untrue, is **obsolete**: it stands `HintWatch.OBSOLETE_SECONDS` (1 s) more
or what is left of its four seconds if that is less, and has its time back if she stops doing it before the fade begins. **Every bubble
ends in a fade**: the last `HintWatch.FADE_SECONDS` (0.4 s) of its time, obsolete or timed out, the cloud
(`ThoughtBubble.fade_to()`) and her words (`EventBus.thought_leaving`) fade together. A thought whose test is not built yet, or that asks no move, stands its time. The U-turn arrow goes
only on a head-on press against its barrier, since from the side no side of the barrier is the one she
came by; pressed from a junction box (every road closure's barrier stands against one) it points back
along the street she last walked that the day has not shut (`WayBack`). With no such street an arm of
the box, on the fenced park's ground, or from the side, the bubble stands with no arrow. Blue is the only colour an arrow takes, and no other sign is blue.

### A small picture is judged small and blurred

**Every small cue, a bubble's picture, a badge, a mark, an icon, is judged as a glance on a small screen gives it, never by its sharp
picture alone** (inbox #3053 and #3056 in mossy-elk): scaled down to the pixels of the smallest phone, and blurred, alone on a light and on a
dark ground. What does not read in both is drawn again, with fewer and heavier parts. `tools/glance_sheet.py` lays the
three out beside each other; its header says how small and how blurred. In practice, at the size a bubble has: a shape or
a gap under 3 world px wide is lost, a line of its own under 2 turns gray, lines beside each other run into one gray, and **an action laid on its thing
is lost with it, so it stands beside the thing with paper round it** (inbox #3053 in mossy-elk).

**A bubble never holds a danger cue.** No "!" inside it: the exclamation mark over her keeps its
one meaning, *the clock on you has started*, and it stands in the same column as the bubble and
wins it, so a second one inside a cloud would be a second exclamation that means something else.
No caret inside it: a caret is a claim about a moment, raised and lowered each frame by its own
entity's projection, and a copy in a bubble that stands for seconds claims a moment that has passed.
No ring. And no frame or tint per purpose: one cloud is what makes every bubble a hint and never a
warning, and a tinted cloud borrows a meaning colour has in this vocabulary (amber for cost, red for
the day ending).

**The signs are the row's own symbols, each an image file under `art/ui/` laid at its own size
beside the picture (the move arrow of crossing the street, on it, at the picture's middle), never drawn in code.** **The seat beside a picture is as wide as the sign laid in it, never under 14 px** (the slim arrow lying sideways is 18), the picture fitted into what the paper leaves, so a wide picture beside it shrinks by up to a seventh. The sound lines are the "Sound lines" row's three open
arcs in its two colours, drawn for a small seat, so a bubble about a noise says what the mast's
pulse says. A new sign is a new symbol: it joins the bubble's row and is a design decision.

## Two channels at least

**Whatever the game tells the player — a danger, a cause, a state, a direction, a result — reaches
them through at least two channels that work with the sound off**: a picture and words, a colour and
a shape, a motion and a mark. Never one alone, so a moment that one channel leaves ambiguous is
still clear through the other (inbox #1976 in dotted-heron). Asking of a new cue, message or screen
"what carries this if the player misses, or cannot read, the first channel?" is part of designing it.

How it sits beside the other rules:

- **The vocabulary stays short and one picture per row.** A second channel is not a second cue: a
  caret already tells by its shape and its colour, and a mark by its place and its size. A new row
  is not needed to meet the rule; the channel is added to the row's own cue or beside it (words on
  a screen that can hold them, which are her thought's words and no other text, "Text in play is her thought and nothing else" below; a motion on a mark).
- **No rings** is unchanged: a second channel is never a ring.

### Sound comes on top of a visual that works alone

Every cue that will eventually be audio must **also** exist visually, and the visual must be
sufficient on its own — **the game has to play identically with the sound off.** Build the visual
first and judge it alone; audio is added afterwards as redundancy.

An event whose telegraph only works "because you hear it coming" is unfinished, and the fairness
contract cannot catch it: `validate_event()` checks the geometry, not whether the player was
actually warned. See `docs/EVENTS.md`, "Showing the danger".

## Adding things

**Add a danger cue** — first read `docs/EVENTS.md`, "The visual vocabulary", and **pick a row that
already exists.** The vocabulary is deliberately short and adding to it is a design decision, not a
drawing one. Never a ring.

**Add a HUD element** — `scenes/ui/hud.tscn` plus `src/ui/hud.gd` (her thought line is one: it hears
`EventBus.thought_put_up` and `thought_taken_down` and asks `HintWords`, holding nothing of the world; what stands is `HudLines`'). The HUD listens to `EventBus`, hears
the day being walked from the run flow (`use_the_day()`, which `main` connects to
`RunFlow.day_started`) and holds **no reference to the world or the event system**; it keeps the
run it is handed (a `RunState`, through `use_run()`) and the baby and the stroller, each found by a
group lookup. Anything that has to *ask the world* where things are every
frame does not belong in it: `DangerEdge` is its own layer, created by `main`, for exactly that
reason.

## A picture is an asset, never code

**Anything that is a *picture* — a glyph, an icon, a silhouette, a symbol — is authored as an image
file under `art/` and drawn as a texture, never assembled at runtime out of `draw_circle`,
`draw_rect`, `draw_line`, `draw_arc` or `draw_colored_polygon`** (PLAYTEST-29 3). The reason is the
feedback loop (woolly-finch 3): a file can be opened and judged on its own, and a picture assembled
in `_draw()` can only be judged by booting the game. Layout is not a picture: a bar's fill, a scrim,
a debug overlay, a knob whose position is live state.

**Three symbols are drawn in code today**, each a filled polygon with an outline
(`draw_colored_polygon()` and `draw_polyline()`): the caret above an entity
(`Sprites.draw_caret()`), whose hollow form for a thing still in its warning is its own second
state, drawn where the caret is drawn, and would be its second image file if the caret became a
picture; the arrow that points the way home and, from a second instance, to the
day's resistance task (`HomeArrow._draw_chevron()`); and the pointer on the screen-edge badge
(`DangerEdge._draw_chevron()`), whose backing disc and rim are a `draw_circle()` and a
`draw_arc()`. The player's rule names none of them as an exemption (PLAYTEST-29 3). A new symbol is
an image file.

The rule in full — SVG or PNG, why an icon on a control is no exception, where the line between a
picture and layout runs, and the engine's own data before any drawing — is
`references/picture-is-an-asset.md`. The **godot** skill carries the short version for every
`_draw()`.

## Proposed, not asked for

- **The walk home comes although she may already be walking home** ("A bubble does not go abruptly"): the
  player asked for the thought the first time the baby falls asleep and set no condition (inbox #2853 in
  spotted-squirrel); that this outweighs their older word against a bubble for a move she is already making
  (inbox #2043 in dappled-hawk), since it names where she is going and carries no arrow, is the filer's reading,
  open to the player's overturn. The alternative is no thought while she heads home, which needs a test of
  walking home, and then the thought comes at her first step away, as the correction that word warns of, or not
  that day.

- **The glow of a light for people on foot** ("A light for people on foot glows"). The player asked for no glow: the
  question whether the lights should get one, so that they can be seen, was put to them with yes as the pick and their
  answer did not speak of it (inbox #2693 in azure-sparrow). The pick is the orchestrating session's, open to the player's overturn, and
  with it that the glass, not the figure alone, is bright, and that the lens stands out under its hood. The alternatives
  are no glow, which leaves two or three px of color seen from the side, and a larger light.

- **A lamp's light** ("A lamp shines, and says nothing"). The player chose a lit lamp whose glass shines with
  a soft light on the ground, said it is off in the escape and that halfway through the day is fine (inbox #2655
  in silky-bison), and named nothing else. The builder's, open to the player's overturn: every point of
  that section's list; and the size, the color and the growth: the player approved a picture (the record
  spotted-moose-woolly-llama) of the light as first built, an ellipse 96 by 64 px in a warm yellow (`#ffc46e`) of which
  full dusk adds 0.42 at its middle, 0.35 of that strength as the lamp comes on and growing evenly to dusk
  (`art/props/street_lamp_light.svg`, `StreetLamps.GLOW_AT_FIRST`). That the light stays so although the feet of a pale
  rim are lost in it for a while is the orchestrating session's reading of that approval, not put to the player as such.
  The alternatives are an even middle, which moves the loss earlier in the day and not away, and a weak orange light,
  which keeps the pale rims and reads pink and dull, a red cast in a game whose red means danger.

- **The lamps of a vehicle on a call are no mark, and nothing else glows or blinks by analogy to them**: the
  player said which lamps the real vehicles have and that they flash (inbox #2681 in fluffy-chipmunk). That they are
  no row of the vocabulary, that nothing else that blinks is added by analogy, and that nothing besides them, a lit
  street lamp and the lit lamp of a light for people on foot glows without saying anything about her, are the filer's
  and the builder's readings, open to the player's overturn. The alternative is a row of the vocabulary for the lamps.

- **The amber caret over the man a patrol car lets out counts his stop whole, on every ground**: the
  planners' pick (the record gentle-tapir), open to the player's overturn. The words it extends are
  PLAYTEST-115 7 (the caret is the net gain she very likely gets, and the halo roughly matches) and inbox #669
  in coral-lark (his catch is a substantial cost that ends the day only from a meter already high). **The
  pick departs from PLAYTEST-115 7 where the ground gives part of the stop back**: counting the stop whole
  there reads more than she nets (the record gives how much). The alternative is a caret only where what she
  nets reaches the amber line, which leaves most of his stops on an ordinary street with no caret.

- **The man an unmarked van lets out raises neither the mark over her head nor the doubled caret
  while his hand is up** (the escape van's included): the orchestrator's pick in the design of the
  abduction van, open to the player's overturn. The player's words it extends are
  PLAYTEST-05 3 (the mark that does nothing is ignored) and inbox #2016 in downy-owl (the two vans
  cannot be told apart); neither says how to make them look alike. The alternatives are the mark for
  both men, which says something false on every day below the hunting rung and rebuilds the
  PLAYTEST-05 3 complaint, and the mark for the dangerous man only, which is honest and is the tell a
  second before the lunge. Once he is out, the way he looks tells the two men apart, which the player
  asked for (inbox #2329 in pebbly-otter); the pick here is only that no mark says it too. The setting is the vehicle's own (`HuntSpec.warning_by_his_raised_hand_alone()`),
  the alternative being every man a vehicle lets out, the raid's included.

- **A thought bubble's hint is also said as a short line of words on the HUD, every time the bubble
  shows**: the player asked for multiple channels for what the game tells them (inbox #1976 in
  dotted-heron) and, on the lost day, for the reason in words so ambiguous scenes are explained
  (inbox #1974 in tall-lemur). The orchestrator's reading, open to the player's overturn: the
  later word governs over the player's liking for bubbles that need no reading and the thought that
  they might make text obsolete (curly-moose #819), as it did on the lost day, and the bubble
  itself stays wordless. The alternatives are a motion on the sign (the arrow slides its way, the
  question mark bobs; three of the eight hints have no sign) and words only where an icon cannot
  say it. The line's other picks, each open to the player's overturn: it mirrors the cloud with no tail,
  except while the run lesson holds the line of text (above); it is never up beside the teaching line (one line of text at a time, inbox #2040 in dappled-hawk; the teaching line
  is covered and shows again when time is left), in the same lettering at a smaller size so the longest line fits between the
  controls' corners; the lines are drafts in her voice (the design's, after the player's own example in curly-moose #819);
  and no line names a direction, the wrong way's included (the orchestrator's pick, cozy-swan, argued from inbox #2073 in
  striped-hare: her words are her thought and the arrow already shows the way; inbox #2152 in speckled-pelican
  says only that she cannot know where the park is). The plainer alternative is a direction she can know, such as
  back the way she came, said as she would say it.

- **The telegraph phase's second channel is the caret drawn hollow until its thing starts, round a
  pale middle, with the flash kept** (amber-yak): the player asked for at least two channels and
  named none for the phase (inbox #1976 in dotted-heron); the hollow caret is the design's pick and
  the pale middle the fallback it set, built because a middle left open or dark left the doubled red
  too weak on dark asphalt. The phase is told only where a caret is up, and the loudspeaker mast's
  repeating warning keeps its lamp as its telling. The alternatives: a caret that fills up as the
  warning's clock runs, and a warning posture on every row's own picture.

- **Sound is never one of the two channels**: the player asked for multiple channels and said
  nothing about sound (inbox #1976 in dotted-heron). That the pair is two channels besides sound is
  the orchestrator's reading of that note together with the rule that the game plays identically with
  the sound off, open to the player's overturn. The plainer alternative: sound may be the second
  channel, as long as the visual alone is sufficient.

- **What a thought bubble never holds, and that it is one cloud with at most one sign**: no "!", no
  caret, no ring, no frame or tint per purpose. The player asked that bubbles of different purposes
  be told apart and named the "?" and the arrows (inbox #1830 in jolly-llama); every rule in "The
  thought bubble is a cloud, a picture and at most one sign" but its opening one is the design's proposal (P1 and P2),
  built and open to the player's overturn in play. The alternatives are a frame or a tint per
  purpose, and a "!" beside a warning's picture.

- **The readings under the rule that text in play is her thought** (inbox #2073 in striped-hare): the player's words are that text does not explain things (a glow's meaning the example) and is her thoughts put into words. The orchestrator's readings, open to the player's overturn: the width, that no text explains a cue, a rule or a picture; a thought naming the thing and not a case of it, also for the hints that are not about a thing seen; the kept texts and the two kept on the filer's reading alone; and the lost day's reason, kept and said as her thought. The plainer alternative is the rule's first sentence alone, with every other text untouched and the thought lines as they are.

- **The readings under the opening rule of the thought bubble's section**: the player asked that every
  bubble teach a true lesson (inbox #2066 in velvet-kestrel); that a lesson is false when its picture shows
  a part that is not the lesson, when she cannot act on it in the time it gives, or when the thought that
  follows undoes it, and that a person who makes no noise is in no cloud, are the orchestrator's readings
  of those words, open to the player's overturn. The plainer alternative is the rule's first sentence
  alone, each bubble judged case by case with no reading written down.

- **Which bubbles carry an arrow, and the rule that makes one true**: the player asked for a
  reversing arrow at a barrier pointing the way back and for other arrows only where they give a
  sensible direction (inbox #1830 in jolly-llama), and, on going the wrong way on day 1, for the
  turn-around and not the crosswalk (inbox #1951 in mossy-hare), so the U-turn on the way back to the route is the
  player's; the crosswalk's bubble staying down while she is off the route before the park is the
  orchestrator's reading of that "not the crosswalk", open to overturn. The design's
  picks, each open to the player's overturn in play, are: the park tree beside that arrow (the
  alternative is the arrow alone, or a straight arrow for a sideways step off the route); her heading
  deciding whether the bubble speaks, not on a tick she already walks the arrow's way (the alternative
  is a bubble that goes up regardless); the arrow running along the street she is on, whichever lane,
  the carriageway included (the alternative is the step to the nearer sidewalk first); the walk back
  knowing the day's closures and soft seals and no other body, so its first step can land on a tile a
  stall or another body stands on (the alternative is every standing body shut, the field swept again
  as bodies are drawn); that the four screen directions are the only ones; that a direction is read
  from the world and not from her heading; and that a bubble comes down when its arrow stops being
  true. The park's cloud on day 1 taking the arrow of the route's next step on every tick it stands, so the
  arrow turns with the route and is off where the route has no step, is the orchestrating session's pick
  (the alternative is the arrow coming off for good where the step turns, the tree alone after it). The remaining alternatives are the tree alone where no arrow is true and the opposite of her
  heading for the way back from a barrier.

- **Cross the street carries an arrow laid on the crosswalk**: the player named two options for
  crossing the street, an arrow on top of the street spelling out the move and a symbol for switching
  sides (inbox #1830 in jolly-llama); the arrow is the first, built as the orchestrator's pick and open
  to the player's overturn in play (inbox #1831 in dotted-raven), its direction read from the street
  on each of the four sidewalks and kept true where she has not left the street (a junction's corner
  square, the stripes). The alternative is the symbol for switching sides.

- **A thing to cross for carries the slim arrow beside it, or the U-turn arrow where the far sidewalk lies behind her walk**:
  the player asked that a thought about going a certain defined way use the arrow (inbox #2393 in jolly-otter), and the
  arrow in place of the sound lines is the option the player was shown, since a cloud holds one sign. That the U-turn arrow
  is the sign where the far sidewalk is the one she has just left is the plan's reading of inbox #1830 in jolly-llama, which
  asks the reversing arrow on the barrier and wrong-way bubbles, and that it shows only where her heading is turned 45 degrees or more from the street's line, away from the far sidewalk, narrowing the plan's "a part against" to the mirror of `FarSidewalk.is_headed_across()`'s rule (the orchestrator's decision), is the plan's pick; that the seat is as wide as the sign laid in it, so the dog
  shrinks by up to a seventh, is the plan's pick. Open to the player's overturn; the alternatives are the slim arrow there,
  no arrow there, a second 14 px arrow so the picture never shrinks, and the sound lines with the arrow.

- **The crosswalk's glyph, and one picture on every street**: the player said the zebra does not
  make a good glyph and asked whether there is a better way, naming none (inbox #1952 in
  woolly-plover). The orchestrator's picks, built and open to the player's overturn in play
  (brisk-squirrel): the pram she pushes standing on a short band of bold stripes for using the
  crosswalk (the alternatives are the pedestrian-crossing road sign, whose blue would read as a third
  arrow, and a bolder zebra alone); cross the street's arrow on the bare stripes (the alternative is
  the arrow laid over the pram); one picture on every street, a signalled crossing on the main road
  included (the alternative is the main road's own dotted crossing in its bubble); and the stripes
  laid the way the street runs on the screen (the alternative is one layout on every street).

- **The bubbles as street signs, drawn and not yet in the game** (the entry leafy-chipmunk): street signs are the style and
  their rules hold, a red rim for danger and what to avoid, blue for what is good, and an arrow is an arrow sign of its own
  beside the thing's (inbox #3056 in mossy-elk); brown is a place of interest, as the US manual of road signs has it. A figure's symbol (which it is, its stance, how it is
  simplified) is looked up in the table of German signs, https://de.wikipedia.org/wiki/Bildtafel_der_Verkehrszeichen_in_der_Bundesrepublik_Deutschland_seit_2017,
  or of US ones, https://en.wikipedia.org/wiki/Road_signs_in_the_United_States, and **its real outline is taken over from a file marked public
  domain, never drawn by eye or from memory** (inbox #3062; `take_over.py` beside `draw.py` does it); only what the size or a rule of the set needs is changed, and the
  README there says what and why, and which symbols have no reference. The style and the colors stay the set's own, since the player's references are meant for
  the symbols (inbox #3062). **An action is blue, a place is brown, a danger has the red rim, and all signs share the same colors and line
  widths** (inbox #3062), which stand at the top of `draw.py` in `docs/evidence/leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28/`:
  **inside a sign there are two widths, the finer for details** (a leash, a bark, an arc of sound), since a line that is too thick spoils a good
  picture (inbox #3062); that the finer one is 2 world px, the thinnest that keeps its darkness on the smallest phone, is the builder's (`measure.py` there);
  a good place to go to (the park, home, the crosswalk, an open door) is a blue square. **Straight sound strokes say that somebody or
  something shouts or barks, a clear source; arcs say general noise** (inbox #3062). **At the screen's edge a yellow warning sign with an exclamation mark
  is to say that something is coming**, on the street and in no cloud, or the badge as it is today, and either way what is coming is a pictogram and not the
  game's own picture (inbox #3062). Which of the versions it is, in lines, solid or today's badge, is
  open, and so is that the mark over her keeps its own meaning, *the clock on you has started*, beside it. The new wording proposed for "A bubble never holds a danger cue", which holds as it stands until the
  drawings are installed: *no "!", no caret and no ring in a bubble; the cloud is one and paper-white, and the signs in it
  carry the color: red says keep away or shut, blue says what to do or where it is good to go, brown says a place worth a look.
  No sound stroke stands up over a head, which reads as anger. A sign in the cloud is never drawn over a thing
  in the street, and no cue over a thing takes a sign's shape.* The number of "A small picture is judged small and blurred"
  (3 world px for a shape or a gap, 2 for a line) and that a plain light and a plain dark ground are looked at are the builder's.

- **The explosion's badge is asked as a kind of thing, not as one row**: the code gives a badge to
  anything warned first that stands where it comes (`EventDef.comes_all_at_once()`), and the
  explosion is the one row that does. The player asked for the explosion's warning sign
  (minty-lemur #785) and named no class; a second row that came all at once would be badged by
  this without being asked about. The plainer alternative is a setting the explosion's row
  states.

- **Whether the three symbols drawn in code stay drawn in code or become pictures is not decided**:
  the caret above an entity (`Sprites.draw_caret()`), the arrow that points home or to the day's
  task (`HomeArrow._draw_chevron()`) and the pointer on the screen-edge badge
  (`DangerEdge._draw_chevron()`). The player's rule names no exemption (PLAYTEST-29 3). A new symbol
  is a picture.

- **How a bubble leaves, and what "she already does it" is per hint**: the player asked that no bubble
  show while she does the right thing and that an obsolete one go "after like a second", not
  abruptly (inbox #2042 and #2043 in dappled-hawk). The picks, built and open to the player's overturn
  (the plan's section 12, 8 to 10): the obsolete second is 1.0 s; she has the time back if she stops doing
  it before the fade begins (the alternative is an obsolete bubble that always goes); the fade is 0.4 s on
  every bubble, timed out ones included (the alternative is a fade on obsolete ones only); an untrue arrow
  comes off at once while an arrow she is following stays to the end (the alternative is the arrow staying
  for the second); the per-hint tests, each hint owning its own (the alternative is one general "she moved
  the arrow's way" test, which fits the arrow bubbles and not the others); and the junction's corner square
  counting as crossing for cross the street's bubble only headed across, as does a side street's stripes laid
  across her band, so walking straight on along her street through the junction leaves the bubble standing the whole way
  (the plan names only the carriageway, the stripes and stepping toward it; the alternative is the corner square
  always counting, so the bubble goes a second after she steps onto it whether or not she then crosses, which
  striped-llama picked and the orchestrator narrowed on sunny-tapir's fourth review).
