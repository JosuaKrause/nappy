# Round 1: the Fable planner on the Opus plan

Read whole: `plan-opus.md` and `probe-opus/` (the three patches, `tally.js`, the E1 to E3 outputs). New
runs for this round are in `fable-probes/r1/` (`queue.log` lists them; `joint-build.patch` is the joint
build measured below). All on `tests/probes/dotted_hare_glow_cross.gd`, day 1, bare. Names of mine: the
*reading walker* walks on along her line for a set time after his thought goes up and only then crosses
(the probe setting `GLOW_REACT`); the *his-street walker* crosses the street the dog walker walks.

## The root point: which test is the lesson's

**Which crossing: I concede half.** Under 2a the dog walker walks the street she is on when his thought goes
up, so the probe's crossing walker and my his-street walker are the same walk (29 of 29), and Opus's table is
a true count of what follows the crossing on that build. My "wrong crossing" holds only for main and the guard
alone, where his thought goes up on the stall's street: there the sorting vouches for *his* street's far
sidewalk, and the probe's walker takes the crosswalk behind her onto the stall's. I overstated it as the
probe's error. It is a walk a player can make, because the thought names no crosswalk, so it stays a gate.
The lesson's test is **every crosswalk a player could take for that thought**. Under my send both are
measured: 0 stall asks, 0 thoughts back, his noise 0.0 on 29 of 29, for each walker.

**Which timing: I hold, and Opus's own outputs show it.** In E3's committed 450 seeds the walker is at the
stripes 0.3 to 0.4 s after his thought goes up on 434 of 441 crossings (the `REACH` lines), and his thought
stands 1.9 to 2.0 s on 434 of 445. That walker acts before the game itself counts a thought as seen:
`HintWatch.COUNTED_AFTER_SECONDS` is 1.0 s, and Opus's finding 2 is that her obeying inside that second is
what refunds the show. So the gate "his noise on her at the stripes, 0 of 441" is passed by a player who
crosses before she can have read the line. I ran **E3 exactly** (Opus's patch, nothing of mine but the probe
additions), Opus's own crossing walker, seeds 1 to 30:

| She reads for | His noise on her at the stripes (the plan's own line; its limit is 10 of 450) | His loudest on her over the walking decay (6.0 a second) |
|---|---|---|
| 0 s (E3 as committed) | 0 of 29 | 0 of 29 |
| 0.5 s | 14 of 29 | 29 of 29 (8.3 on 15, 30.9 on 14) |
| 1.0 s | 14 of 29 | 29 of 29 (32.4 to 33.0) |

When E3's thought goes up she has already turned onto his sidewalk (her tile (99, 90) or (61, 84)), he is
136 or 187 px straight ahead, and the stripes are behind her: 66 to 76 px behind after half a second, 112 to
121 px after one. The thought asks her to turn round while she walks at him. That is the cues rule's
"she cannot act on it in the time it gives" (inbox #2066 in velvet-kestrel, as the skill reads it), and it is
also a bubble that comes up while what she is doing is the wrong thing with no time to stop (inbox #2043 in
dappled-hawk). The player plays by reading the line, so **the reading walker is the lesson's test, and the
instant walker is its lower bound**, kept for the sequence counts.

## Where the Opus plan is wrong

1. **(a), 2a itself.** It cures the stall by moving his thought to the one place where obeying means turning
   back. Its own test wording ("when he can be sent a crosswalk lies ahead") is true of the send and false of
   the thought: by then the stripes are 12 to 21 px behind or beside her (E3's `REACH` lines).
2. **Finding 6 is the same fault seen from the line walk.** "His thought now comes at the bend" is why (e) is
   needed at all (*not that way* under 0.5 s after his: main 3, 2a 52). With his thought up before the corner
   the bend's thoughts are not next to it.
3. **"A different trigger for his thought" is rejected for one variant only.** The send point was never swept
   against a reader. Swept (my first-round runs, one-second reader): from her door 29 of 29 fail, two tiles
   past the stall 29 of 29, seven tiles short of the end of the stall's street 4 of 29, with his thought up
   96 to 128 px short of the corner and the crosswalk straight ahead.
4. **The man shouting is reported and left.** E3's own outputs: on the walks that crossed for the dog walker
   he is "That's loud. Let's keep our distance." on 315 of 450 and "Loud in bursts. Let's pass between them."
   on 81; on line walks 97 and 311. His lesson is the timing (gentle-owl #1253), and which line she gets
   depends on where in his beat he stands when first sorted. The brief names him.

## What it misses

- **Why his thought is late under any later send:** a thing is ahead only within about 72 degrees of her
  facing (`SeenThings.AHEAD_COSINE`), so a dog walker round the corner is not offered until she turns at him.
- **The 3 walks in 30 (5 in 148) that still fail a reader on the joint build:** a *not that way* about a thing
  beyond a seal *takes the stall's thought's place* at 5.0 to 5.9 s and holds the line 1.1 s before his. (e)
  does not reach it: it rests a *not that way* after another thought has come down, not one that replaces a
  standing thought.

## Where mine is wrong in its light

1. **(c) is the better cure for *keep away* straight after *cross*.** My rule S (sort a thing against the
   sidewalk she stands on) is not needed here: the joint build has 0 of 90 without it. S goes back to the
   olive-yak plan's step 3(a). My fork 4 (leave the give-back) is withdrawn.
2. **(d) is my rule F, better stated:** cut only where the line turns onto a crossing street, no cut where it
   changes side, the line from `SeenThings.route_way()`, the cut a `HerWay` method, and the third test that
   keeps lesson (4). I take (d) as written.
3. **(e) is worth having:** with (c), (d) and (e) in place of my S and F, line-walk thoughts go from 140 to 136
   on 30 seeds and one of my four failing readers is cured.
4. **My "his noise is on her 1.1 s after the thought" is a probe artifact** (the line starts counting when the
   crossing begins). With a half-second reader it is on her at 0.6 to 0.7 s, so the time 2a gives is under
   half a second. Corrected in my file.
5. **My note that lesson (4)'s own thought never shows is the probe's limit, not the game's:** Opus is right
   that the probe's delivery van drives. Withdrawn from my file.
6. **My send leaves no pause between (2) and (3) on some walks:** his thought follows the stall's by 0.0 to
   0.1 s on 12 of 29, 0.5 s on 9, about a second on 6, where E3 leaves 1.6 to 2.2 s. One text stands at a time
   and the stall's stands 3.8 to 4.0 s on 27 of 29, but against inbox #2040 in dappled-hawk this is the price
   of an actionable thought. Six tiles short gives 0.4 to 0.8 s and still passes 25 of 29 readers; the
   builder's sweep records the gap, and the player judges it.
7. **My counts are on 30 to 150 seeds; Opus's are on 450.** The gate run is owed.

## The joint build, measured (my send at seven tiles, rules A and Y; Opus's (b), (c), (d), (e); no rule S)

| | E3 (Opus's gate build) | Joint build |
|---|---|---|
| Reader, 1.0 s: his loudest on her over the decay | 29 of 29 | 3 of 29; seeds 31 to 150: 2 of 119 |
| Reader, 1.0 s: his noise on her at the stripes | 14 of 29 | 2 of 29 |
| Instant walkers: his noise on her | 0 of 29 | 0 of 29, both crosswalks |
| *Keep away* straight after his *cross*; sidewalk-is-blocked before his | 0; 0 | 0; 0 (of 90 walks) |
| Stall asks after the crossing; thought back | 0; 0 | 0; 0 |
| His *cross*; the stall's "Loud, but across the street. We're fine." | 29; 29 of 30 | 29; 29 of 30 |
| The man shouting: *between* / *keep away* | 8 / 18 after a reader's crossing | 26, 25, 26 / 0 on the three walkers |
| Thoughts on 30 line walks; frames with two texts | 132; 0 | 136; 0 |

## What I hold for the joint plan

Step 2 is Opus's (b), (c), (d) and (e), with (a) replaced by the send seven tiles short of the end of the
stall's street (swept 6 to 8 at 450 seeds), plus two rules in `SeenThings`: a thing on the sidewalk her
route's line leads to is ahead before she turns, and a thing that paces a beat and beats is *between*
wherever in its beat it stands. The probe gains the reading walker and the his-street walker beside Opus's
`DOGWALKERSUMMARY`. Opus's table is the gate, with one row added: the one-second reader, his loudest on her
over the decay, at most 5 of 450. For that row either step 3(b) merges first or (e) is widened so a *not that
way* never takes a standing harmless thought's place (untested). Nothing here goes to the board.
