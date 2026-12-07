priority: now
after: 2026-12-06-striped-llama

# sunny-tapir — The tutorial teaches that a halo is noise, and what is shown is ranked so it never floods · filed 2026-12-06

**Where it comes from.** After playing the tutorial the player said, in one message, that they like the words beside the thought bubbles but that too much shown at once becomes confusing, and that the tutorial never showed a bubble for the yeller or the dog walker. Both notes are in the playtest dappled-hawk. **The band `now` is a note from playing** (olive-koala 11).

**The player's words.**

- "I like the additional words in addition to the thought bubbles. but they also might become confusing so we need to be careful to not shower the player with too much information. we need to also judge (to some degree) which information is more important at any point. we want to avoid alert fatigue." (inbox #2040 in dappled-hawk). The "additional words" are the short line shown beside the thought bubble (the HUD thought line). **Read as:** keep the words; rank what is shown at once so the most important is up and the rest waits.
- "one thing I noticed while playing the tutorial is that I never saw a bubble for yeller or dog walker or any obstacle really. at the very least I would expect the game to tell me that those are sources of noise and they are the reason I should cross the street. the player needs to *learn* that a halo means that it's a source of noise. right now this is not being taught sufficciently" (inbox #2041 in dappled-hawk). The yeller is the man shouting on day 1's third street; the dog walker is the walker with the barking dog the director sends onto the same lesson's street. **Read as:** the tutorial teaches, in words, that a halo (the thin rim on a source while the meter climbs because of it) marks a source of noise, and that noise is a reason to cross the street.

**The facts** (the investigation, copied under `docs/evidence/striped-llama-hint-walk-probe-2026-12-06/`, with its probe; headless, three seeds, days 1 and 2):

- **The cross-the-street bubble can never fire for the yeller or the dog walker.** Both are walked-through bodies (`event_catalogue.gd:845`, `:896`), and `EventManager.bodies_on()` (`event_manager.gd:530-537`) counts only solid bodies. Only the delivery van and repair van close her sidewalk.
- **The walk-wide bubble ("That's loud. Let's keep our distance.") needs the amber caret on the source** (projected net of 40 points over 5 s, `tuning.gd:108`, `:116`). The yeller never reaches it on the tutorial walk (max caret 0 at 16 px); the dog walker reaches it (4 px, caret 1) and the bubble fired on 1 of the 2 walks that met one, and not on the other because the cross-the-street bubble was already up and a lower hint cannot replace a higher one. Rationing is not the cause: after a full walk walk-wide still had 2 to 3 of its 3 shows left.
- **Nothing on screen says in words that a halo is noise.** The halo rim carries no label; the walk-wide bubble's three amber sound lines and its words are the only place "noise" appears, and the tutorial's close sources do not reach it. Whether the yeller's halo is drawn on the walk was not measured. `EVENTS.md` says a discrete noise "reads only as the caret swelling".
- **Nothing ranks the channels against each other.** At once: one thought bubble and its HUD thought line, the teaching line (7 s), the header, clock and meters, the home and task arrows, the exclamation mark over her, carets, screen-edge badges and up to 8 halo rims. `HintWatch` ranks the eight hints among themselves and the exclamation mark wins over the bubble; the thought line and the teaching line stand together with no order between them.

**The design is made.** The two planners, Fable and Opus, planned, critiqued each other and discussed to one plan, which lives beside this file: [plan.md](plan.md), the record `2026-12-06-curly-puffin` says how it was made, and the plans, critiques and discussion are under `docs/evidence/curly-puffin-plans-2026-12-07/`. The plan answers this entry, striped-llama and quiet-bison; its section 11 gives the builds, strictly one after another because they share `hint_watch.gd`, `hud.gd`, `event_bus.gd` and `docs/EVENTS.md`. Every pick in it is open to the player's overturn by playing (its section 12). A measuring build that precedes build 2 runs on its own pull request and is the item measure-the-walks-first.

**Items:**

- [measure-the-walks-first.md](measure-the-walks-first.md): the measuring build that precedes the things-in-sight build (plan section 11, build 0), on its own pull request.
- [the-things-in-sight.md](the-things-in-sight.md): what a thought says about a thing in view, and when (plan section 3); the pull request also builds quiet-bison's item.
- [what-is-shown-at-once.md](what-is-shown-at-once.md): the order of what is shown at once, one line of text, and the glow's line (plan section 5).
- [send-the-dog-walker-earlier.md](send-the-dog-walker-earlier.md): the dog walker is sent so that he is in view from the junction box where the crosswalk is (plan section 14.1), built on the planners' recommendation.

**Open on the board, no item yet:** whether the thing wearing its glow is drawn inside the cloud (plan section 14.2).

**Related, a different entry:** striped-llama, the thought bubbles never show while she already does what they ask, changes when each bubble goes up or down; this entry decides what is taught and what is shown at once. A design of either must read the other. Two entries filed after it bear on this design: quiet-bison, the thought goes up when an obstacle comes into view (it overturns the amber-caret gate this entry's facts describe; its build is the things-in-sight item here), and the plan of the two planners, Fable and Opus, whose record is `2026-12-06-curly-puffin` (the tutorial is planned by two planners).
