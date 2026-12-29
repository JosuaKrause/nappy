# Drawing a look, and what it leaves out

Read this before touching what an event's look (`game/crates/event-looks`) or the crowd's
(`game/crates/figures`) draws or leaves out, or anything that asks whether a thing is in the picture.

A look is handed the value of what is to be seen and writes on the draw list; it holds no state of
the thing, and the list is written anew each picture (`game/crates/paint/src/looks.rs`, `Look`), so
a term the drawing reads is read every time it draws. One thing is specific to the cues' own drawing:

**A look that draws nothing outside the picture has to ask about every pixel its drawing can reach**
(`DrawList::shows()`), not about the picture at its own point: a street fire burns along the whole
front of its building, hundreds of pixels from where it stands, and a box of its point alone loses
it, its caret included, while it is in view. What a thing trails behind it widens the box
(`LookSpec::trails_behind()`).

**A test reads the list and makes no pixels**: what it holds is what was written, not how it looks —
see the **verify** skill, "What each one cannot see".
