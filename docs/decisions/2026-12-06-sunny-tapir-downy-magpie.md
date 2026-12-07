# sunny-tapir — One line at a time, and the glow line says a glow is noise · 2026-12-07

Build 3 of the tutorial's design (the plan `docs/evidence/sunny-tapir-glow-plans-2026-12-07/plan-final.md`, made by the two planners, the record `2026-12-06-curly-puffin`, and amended on the glow's line, the record `2026-12-06-sunny-tapir-feathery-panda`). It is the entry's last item; its folder is gone, the plan is kept as evidence and its open forks (14.2 to 14.5) are listed in it.

## The player's words

- The words beside the thought bubbles stay, but the player must not be showered with information and alert fatigue is to be avoided; what matters is ranked (inbox #2040 in dappled-hawk). **Read as:** one line of text at a time, and a covered line comes back when time is left.
- The tutorial must teach that a halo marks a source of noise, and that noise is the reason to cross the street; the player must *learn* it (inbox #2041 in dappled-hawk).
- The thought and the routing decision come when an obstacle is seen, not after the failure (inbox #2045 in teal-gecko).

## What was built

- **`HudLines`** (new, view layer): which of her words and the teaching line stands, never two texts in one frame. The order, highest first: the run lesson, the glow's line, her words, the teaching line. A covered line's clock runs on; a teaching line asked for while a thought stands (the pause lesson) waits.
- **The glow's line**, "A glow means its noise is reaching her." and, for a thing to cross for, "That's why we cross." (both drafts): said once a run and counted in the run's hint ledger under `glow_line` (refunded if it stood under 1.0 s, given back by a lost attempt), when the thing of a standing cross, between or keep-away thought has a rim drawn at any strength and her words have stood 2.0 s or the thought is obsolete. It stands 3.0 s unless a thought that asks a move takes the line; the cloud stays and the rim is not lifted under it.
- **Two bus signals**: `rim_drawn(thing, drawn)` from `ExcitementHalo` and `thought_obsolete()` from `HintWatch`.
- **The start thought** ("A park will get her to sleep.") goes up only if she is still on her doorstep 8 s into having control. **Where the 8 s comes from:** the plan's section 5.3 and pick 13 (the planners'): the walking lesson's seven seconds and a beat, so the thought does not stand beside the lesson, and walking the route's way shows nothing (inbox #2043 in dappled-hawk). It is the planners' pick, open to overturn.
- The Thought label stands in the teaching label's place, so there is one place to read.
- The probe `tests/probes/sunny_tapir_sight_two.gd` walks day 1 three ways a seed (the route's line, the crossing walk, the crossing walk with a pass of the man shouting on the far side) with the real `HudLines` and the halo's own selection.

## The probe against the amendment's predictions

Six seeds, bare and with the crowd (the same numbers); never two texts in one frame in all 48 walks.

| Walk | Said at | About | Words stood | Rim under it | Predicted |
|---|---|---|---|---|---|
| Route's line, 6 of 6 | 6.3 s (4400, 4431, 71808) or 6.9 s | the dog walker, cross text | 2.0 s | 1.8 s, at its floor (0.20) | 6.4 or 7.0 s, 1.7 s |
| Crossing walk, 6 of 6 | 21.6 to 24.7 s | the man shouting (keep away; between on 4431) | 2.0 s; 1.7 s and 1.3 s where his thought was obsolete first (5152, 71808) | 2.0 to 3.0 s | 17.9 to 19.4 s |
| Far-side pass, 5 of 6 | 24.0 to 24.7 s | the man shouting | 2.0 s, or 1.0 s (5152, obsolete) | 2.5 to 3.0 s, rim up to full strength | six of six |

- **Why the crossing walk is later than predicted.** The plan estimated the crossing walk's seconds from the route's timeline. The probe's walk goes to the junction's crosswalk, across, along the far sidewalk and back onto the line, which is three to five seconds slower; the thing, the case, the text and the two seconds of words agree.
- **The far-side miss on 71808.** She steps onto the carriageway at 20.3 s, the crosswalk thought goes up 0.6 s later and replaces the man shouting's thought within 0.5 s, and the glow's line, which needs his thought standing, never finds it. The order of plan 5.1 working as written; the held check "six of six" misses on this one walk.
- **The dog walker on the crossing walk.** His rim is drawn for 2.0 s (0.7 s of it on the crosswalk) but his thought is already down (8.4 or 9.0 s) before his rim is first drawn (9.7 or 10.3 s), so the line is not said at him there; the plan's table had allowed for it either way.
- **Wanting the line while it stands.** A *not that way* leaf blower (5165, 4431) and the way to the park (4431) wait for the line to end; no thought that asks a move arrived. The gap from the line's end to the way-to-the-park thought is 11.8 to 13.2 s on the route's line and 1.3 to 3.5 s on the crossing walks. The longest unbroken stretch of text is 9.2 to 9.8 s on the route's line and 8.3 to 8.9 s on the crossing walks. Day 2: never said.
- In the game, the line is on screen at the dog walker (seed 5152) and at the man shouting (seed 4400); the stills are before-the-halo-fix pictures in `docs/evidence/sunny-tapir-glow-line-2026-12-07/`. On seed 4400 the game says the line at the man shouting before the dog walker's thought comes up.

## Picks open to the player's overturn

Section 12 of the plan, in particular 11 to 14 and 18 to 21 (one order across all channels; one line of text, her words covering the teaching line whose clock runs on; the start thought after eight seconds on the doorstep; the glow's line raised by any drawn rim on the thing of the standing thought, only for a cross, a between or a keep-away, after two seconds of her words or an obsolete thought, with two texts counted in the ledger). And the builder's picks where the plan was silent:

- the resistance brief and escape lines are plain teaching lines, covered by her words and by the glow's line, their clocks running on; only the pause lesson waits, and only the run lesson takes the line from the glow's line;
- her words' two seconds count only the time the words are on the line;
- a thought's obsolete flag, once set, stays set until the thought changes, even if it is cancelled;
- "asks a move" is turn back, back to the route, the crosswalk, cross the street, and walk wide in its cross, between and keep-away cases;
- the doorstep is the position of her first control tick, left after one tile.

## What was rejected

- A rim at half strength as the trigger (the plan's first version): it speaks after the cost, on three seeds of six, and the better she walks the fainter the glow. Replaced by any drawn rim (the record `2026-12-06-sunny-tapir-feathery-panda`).
- A flag in the HUD for "said once": it is not saved with the run and needs its own give-back and refund; the ledger has them.
- Lifting the rim under the line: the cloud, the rim and the line name one thing, and the rim is the halo's.
- Keeping her words and the teaching line in two labels, one above the other: the player asked for less shown at once.

## What waits

The by-eye check of the rim under the line, once the halo counts the decay the bar took (the entry bouncy-walrus, pull request #2056): before it the rim under the line sits at its floor at the dog walker. The stills are retaken with that pull request.
