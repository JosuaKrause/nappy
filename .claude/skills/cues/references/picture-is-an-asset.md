# A picture is an asset, never code: the rule in full

Read this before drawing in code anything a person would call an image, and before
painting a button, an icon or a glyph in code.

**Anything that is a *picture* — a glyph, an icon, a silhouette, a symbol — is authored as an image
file under `art/` and drawn from its sheet (`Shape::Picture`), never assembled at runtime out of the draw
list's filled shapes and lines (`Shape::Filled`, `Shape::Outline`, `Shape::Line`, `game/crates/paint`)**
(PLAYTEST-29 3).

**Three symbols are drawn in code today**, each a filled polygon with an outline
(`Shape::Outline` and `Shape::Line`): the caret above an entity
(`paint::looks::caret()`); the arrow that points the way home and, from a second instance, to the
day's resistance task (`HomeArrow`, `game/crates/screens/src/way.rs`); and the pointer on the screen-edge badge
(`DangerEdge`, which calls the same `chevron()`), whose backing disc and rim are a filled disc and a
line round it. The player's rule names none of them as an exemption (PLAYTEST-29 3), and whether
they stay drawn in code or become pictures is not decided (the skill's closing list). A new symbol
is an image file.

**SVG or PNG, and which one is the asset's own question rather than this rule's.** SVG is the
default for a glyph or a flat symbol, because it stays hand-editable; a painted or generated sheet
is a PNG, and both satisfy the rule for the same reason — a file a person can open.

**An icon or a symbol on a control is not "graphics" in the sense anything else in this project uses
the word** (PLAYTEST-29 3). So no argument about where drawing work sits in the queue is ever cover
for painting a button in code.

**The reason is the feedback loop, and it is decisive** (woolly-finch 3): An SVG can be opened and
looked at — by a person, or by an agent reading the file — and judged on its own. A picture
assembled in code can only be judged by playing the game and taking a screenshot, and **the
same test run that proves the code correct proves nothing about whether it looks like anything
at all.** And an asset is **replaceable without touching code**: a consumer holds the region name
`ui/joystick`, which is whatever `art/ui/joystick.svg` was baked from, so a better drawing is a
drop-in.

**What this does not cover.** A shape that is *layout* rather than a picture — `MeterBar`'s fill, a
scrim, a debug overlay, a pressed button's fill, a knob whose position is live state. The line is
whether a person would call the result an *image*: a joystick, a hand and a fence are.
