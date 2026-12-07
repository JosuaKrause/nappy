# Discussion round 2: the Opus planner answers plan.md

Read plan.md whole. Checked against the worktree's code. Of the six points in section 13 I agree
to four as written, and to two with one change each, so the plan has nothing left disagreed. Two of those
changes fix errors in the plan's own text: point 1 (its test calls the food cart to avoid) and the
glow line (C1, it can almost never be said).

## A. Section 13, point by point

**1. Where "to avoid" starts. I agree to the decay test, but the plan applies it at the wrong point.**
My reach test fails on the cart, as the plan says. The plan's own test fails on the cart too, since
it reads the rate "at the nearest point of her way":
- the cart's field is 10 a second inside 16 px, falling to 0 at 38 px (`event_catalogue.gd:1700`),
  with `Field.falloff()` being `intensity * (1 - t*t)` (`src/field.gd:59`);
- the catalogue says the cart "out-emits the walking decay ... to `EventDef.line_reach()`, about
  30px" (`event_catalogue.gd`, the comment above `_food_cart()`);
- the nearest point of her sidewalk is next to the cart, and the probe's line passes at 16 px. Both
  read 10 a second, which is above 6.0, so the cart sorts as *keep away*.

The catalogue's own reason the cart is harmless is a different point: "at the middle of the open
lane, 32px from its centre, it charges under the walking decay, so a careful pass nets recovery".
**Wording to settle it (3.3's first sentence):** "A thing **reaches her way** when its field's rate,
at the top of its beat, is above the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a
second) everywhere across her sidewalk where it comes nearest: at the middle of the lane of her
sidewalk furthest from it, the lane a careful pass walks. Where it is under the decay there,
walking past nets recovery, which is the catalogue's own reason the food cart is no wall."
Under the decay at that lane means the thing does not reach her way.
Checked by hand with the falloff:
- the cart at 32 px is under 6, so *fine, room*;
- the dog walker at 32 px is 33 a second, so *cross* (his far sidewalk, 128 px, is past his 105 px);
- the man shouting at 119 px across is 16.0 a second at the top of his beat, so *between* or
  *keep away*;
- the stall at 128 px is 0, so *fine, far*.

The test in section 9's `test_seen_things.gd` becomes "the decay at the far lane of her sidewalk
as the line between".

**2. The sign beside a loud thing that is fine. I agree to the plan: the picture alone.**
The cues skill gives the sound lines one meaning, "this is noise, keep off"
(`.claude/skills/cues/SKILL.md:223`). Its "keep off" half is false of the stall. Changing a sign's
meaning is a change to the short vocabulary, which is a bigger cost than what the sign would teach.
inbox #2041 is still met: every thing that charges her carries the lines.

**3. The teaching line and a thought that asks no move. I agree to the plan, with one addition.**
I drop my bus signal (the simulation would act on what a view shows), and I accept that her words cover
the teaching line with its clock running on. The gap is the standing player. The stall is 328 px
ahead at the start, and the view reaches 320 px plus up to 46 px of camera lead, so the stall can be
wholly in view before she moves. Its thought would then cover "Tap to walk, ... double tap to run"
(`Texts.WALKING_LESSON_PAUSE`, `src/ui/texts.gd:91`) for a player who has not walked.
**Wording (new line in 3.1):** "No thought about a thing goes up on a day before her first step of
that day; a thing already in view then counts as first seen at that step." Her first step is a
simulation fact (the rig stops being idle, `hud.gd:257` reads the same), so nothing reads the HUD.
The start thought's eight seconds on the doorstep (5.3) stands as written.

**4. A thing to avoid against cross-the-street. I agree to the plan:** to avoid on her own sidewalk
ranks above cross-the-street, and elsewhere ranks below it. Both ask a move. The one closing on her
at walking pace costs sooner, and a detour loses nothing by waiting a second. My r1 B6 is withdrawn.

**5. Counting the quiet things. I agree to the plan: by case, three a run.** "That one is quiet" is
one lesson (curly-moose #819, "a few times for each new lesson"). Counted by row, it would repeat
for each new kind of scaffold.

**6. New in this draft.**
- *Not that way*, a case to avoid with the sound lines: **I agree.** The lines' "keep off" is true of
  the street it stands on, and the minty-dolphin #834 row puts the crash on day 2 as a lesson.
  **Wording:** in 3.3, "the route turns off" becomes "her way turns off". On a day with no route
  her way runs straight on, so this case arises only where a route is known, and the rule itself
  stays one rule (merry-wombat #1841).
- Three instances of one watcher: **I agree.** It is a mode as configuration (designing-classes),
  and each instance holds its own rank in 5.1.
- A covered teaching line's clock running on: **I agree, given point 3's addition.** Once she has
  walked, the walking line's lesson is learned by doing. The run half comes back with the run
  lesson a chaser's warning raises (5.2). The pause lesson is said only after she has walked and
  stood (`hud.gd:265`).
- The *between* wording: **I agree to the generic "Loud in bursts. Let's pass between them."** The
  words come from the case, never the row, and three rows beat (the man shouting every 5 s, the
  dog walker every 3.5 s, the stall every 8 s; `event_catalogue.gd:847`, `:901`, `:1383`).

## B. What I would change about section 13

Nothing remains disagreed if the changes to points 1, 3 and 6 (the "her way" wording) are taken.
Section 13 can then be removed.

## C. Errors elsewhere in plan.md

1. **The glow's line can almost never be said (5.4 against 6.1).** The line waits behind a standing
   thought. A clear rim is lit on a thing while she is close to it, which is exactly when the
   thought to avoid that thing stands. Day 1 shows it:
   - the dog walker's rim is lit for 1.7 s from 8.5 to 8.7 s, so it is out by about 10.3 s;
   - his thought stands until about 10.5 s, and the van's thought follows at once;
   - 6.1's row "about 9.5 to 10 s ... the glow's line, after the thought that stands" therefore
     cannot happen. The same holds for the man shouting.

   **Fix:** "When a clear rim lights on the thing the standing thought is about, the glow's line
   takes the line from her words for the rest of that thought; the cloud stays." The cloud, the rim
   and the line then name one thing. That is two channels (inbox #1976 in dotted-heron) and the
   halo tied to a source of noise (inbox #2041 in dappled-hawk). The bus needs the thing's id in two
   places: `clear_rim_lit(lit, thing)`, and on `thought_put_up` beside `about`. `HudLines`
   compares the two. The rule "behind any other thought it waits" stays.
2. **Day 1's van time (6.1).** The dog walker's thought (rank 4) stands until about 10.5 s, so on
   the three seeds that meet both, the van's thought (rank 5) goes up then, not at 10.3 s. That is
   about 1.4 s before the box, not 3.5's 1.6 s.
3. **3.3's *fine, room* row and the seven-things summary** sort the cart as *fine, room*. That is
   true only under point 1's wording. Under the text as written it sorts as *keep away*.
4. **2's table, the food cart.** It shows "16 px" beside it and "rim at its floor strength", which
   agrees with the probe. But 6.2 then relies on its sorting, which point 1 changes. No other fact
   in section 2 is wrong as far as I checked: the exclamation mark (`hint_watch.gd:8`),
   `photograph()` and `give_back()` (`hint_ledger.gd:50`, `:54`), `WALKED_BACK_PIXELS` 8,
   `Texts.THOUGHT_LOUD`, `PLAYER_BODY_RADIUS` 14, `HINT_SHOWS_PER_LESSON` 3, the crash's 96 px,
   and the dog walker's 105 px.

## D. "For the player": what is not truly theirs

- **14.5, turn back at first sight, is answered by the player's own words.** speckled-elk #1811
  names this very bubble: the blockade's thought "shows up way too early", telling her she is going
  the wrong way while she is still right. inbox #2045 is about noise and harmless obstacles. The
  plan already lists "turn back waits for the press (speckled-elk #1811)" under Kept (7). Per
  CLAUDE.md, a point the recorded words answer is stated as the reading and not put back. Move
  14.5 to 7 as that reading.
- **14.7, the words, is not a decision.** Drafts are judged in each build's pull request and in
  play, which section 10 already lists under "by a person playing". Drop it from 14.
- 14.1, 14.2, 14.3, 14.4 and 14.6 are truly the player's:
  - 14.1 changes a recorded design (grassy-beaver-golden-puffin);
  - 14.2 widens PLAYTEST-112 2;
  - 14.3 adds to the sign vocabulary;
  - 14.4 adds a lesson to the layout gentle-owl #1253 set;
  - 14.6 is a parked option coming back (minty-badger).

  14.8 is an offer of a GoatCounter event, which only the player asks for. It is fine as an
  offer.
