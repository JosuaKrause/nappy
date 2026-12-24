# The pigeons

**Step 12 of the order.** 

**What the player gets:** the pigeons of a flock, standing, pecking and flying up, are rendered from a model.

**In no other entry.**

## What the player said of it

- 2026-08-29: "they start the flying animation but then freeze. Turn them into individual entities and let each fly and make them dangerous." (the record `docs/decisions/2026-08-29-M38-things-that-shipped-and-did-not-work.md`). Met on main; the model is one bird, and each of a flock flies on its own.
- *Playtest 7 and 8:* "birds just disappear if I get close and do nothing" (PLAYTEST-07 9), "pigeons are also completely ineffective" (PLAYTEST-08 2). Met on main: they fly up and it costs her. What they are for, 2026-09-20: "they fly away. the strategy is to wait them out at no cost" · "not following the procedure should be costly" (PLAYTEST-117 25). So one has to see from the model whether they still peck or are about to go.
- 2026-09-12: "you will get a freeze frame of their position as halo while they keep flying" (PLAYTEST-66). Met on main; the halo follows the modelled birds too.
- 2026-09-13: "pigeons pop in on screen -- they should exist before they are visible." (PLAYTEST-69). Met on main, and stays.
- 2026-09-20: "birds are also very late to start. they shouldn't prematurely start but they should basically start fluttering when I touch them not after" (PLAYTEST-116 10). Met on main; the first picture of the flutter comes at the touch.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model, sizes, whoever stands, sits or works in one place, what a walker does at a thing that stands.
