# feathery-sparrow — The plan for the arrow in her thoughts and the man who stops to look · 2026-12-08

The player said, on 2026-12-19, that a thought about going a certain defined way should use the arrow ("whenever the player has a thought about going a certain (defined) way we should use the arrow", inbox #2393 in jolly-otter), and that the dog walker's stop is fine "but then it'll have to look good", kept to the tutorial and to the first dog walker (inbox #2392 in jolly-otter). A Fable designer drew one design for both, an Opus critic read it against the code (18 points, 4 of them blocking, `docs/evidence/feathery-sparrow-arrows-2026-12-19/critique-of-fable-by-opus.md`), and a second Fable designer ran what the critique asked for and revised it. The result is the entry's `docs/todo/2026-12-08-feathery-sparrow/plan.md`, in four steps A to D; the runs are in the evidence folder. Nothing is built. The proposals are the designers' and the orchestrating session's, open to the player's overturn where it is said.

**Decided.**
- **One rule for the arrow.** A thought shows an arrow where its words say she goes one way that the world defines as a single screen step, and nowhere else: the slim arrow for a way she walks on, the U-turn arrow for a way back. Of her sixteen thoughts, "I'll cross the street" about a loud thing gets the slim arrow beside the thing in place of the sound lines, pointing over the street the thing is on to its far sidewalk; the blocked sidewalk, turning back and the wrong way keep the arrows they have; the park's thought gets the slim arrow on day 1 only (the player's, inbox #2417 in golden-raven); the crosswalk, the hut, keeping away, not that way and the three fine ones have none.
- **A thought's way is one value.** `ThoughtWay` (none, a way walked, a way back, with its one of four directions) is what a watcher states once; the sign follows from it, so no list of hints stands in two places. The step across the street a crosswalk picture shows is its own method, since `direction()` had two meanings.
- **The cross arrow is kept true by three facts of the street**, asked by `SeenThings`: the thing has not left that street or gone over to the far side, its noise still reaches her side, crossing still answers. Her heading and her facing are never asked again, so on a day with no route an arrow does not leave as she begins to obey it. It does not re-point.
- **Where the far sidewalk lies behind her walk** (3 of 60 day-1 cities: seeds 22, 37, 59), the arrow is the U-turn arrow: the way is true and it is a way back.
- **The wrong-way arrow stays while she follows it back onto the route**, which the **cues** rule says and `HintWatch` did not do; step A says so, shows the cloud before and after and writes the test from the rule first.
- **The cloud's seat is as wide as the sign laid in it**, never under 14 px; a picture wider than six to five of its box shrinks by up to a seventh (the dog, the ice cream van).
- **The dog walker stands whole in her view**, from the first tick the whole of his drawn box is in her view (not a third of it), and is sent one tile earlier where his way runs up the screen (eight tiles of the stall's street, seven where it runs down). Seeds 1 to 150 and the six once sent late, both readers: 0 walks over the walking decay, his noise on her 0.0, the whole of him in view 2.5 s of 2.5 on every walk, the stall's thought the same tenth of a second as on main on every seed. Touch on 1 to 30: 0 over the decay.
- **What is drawn while he stands**: five new pictures of the man (feet flat, weight back against the lead, the lead arm out) and ten of the dog (it strains and barks, two pictures that alternate every quarter second; it does not sit), drawn as vector drawings with no comic transfer, sent to the player as a sheet before any code. He is drawn facing her while he stands; the model does not turn him, since his heading stretches his noise.
- **The pose is a value** (`DogWalkerPose`) that answers a number for the picture's redraw key, and the walk saves three facts (seconds stood, whether the stand is over, how far along his route he was when he walked on).
- **The steps**, A first, then A2 and B, C beside them, D last: A, a thought's way is one value (waits for nothing); B, "I'll cross the street" shows which way across (waits for A; changes **cues**); A2, the park's thought points the way on day 1 (waits for A, beside B); C, he stands and his dog barks (the drawings first; waits only for whoever holds `assets/atlases/membership.json`, not for B, so its drawings are made beside A and B); D, he stands whole and is sent earlier (waits for B merged and for C). A, B and D edit the by-seed probe, so D does not start before B is merged.
- **The park's thought has the slim arrow on day 1 and none on day 2, decided by the player** ("the first day's park thought can have an arrow if on the second day it doesn't have an arrow", "that way the player is weaned gradually", inbox #2417 in golden-raven): the route's next step, at both of its moments (eight seconds at her door, the park coming into view); day 1 helps, day 2 no longer does, later days have no such thought. It replaces for day 1 the record `speckled-egret-silver-kestrel`'s "The way to the park carries no arrow", which stays for day 2; step A2 builds it. Before the answer the designers' pick was no arrow at either moment, read from inbox #1841 in merry-wombat, whose words name no arrow, while the newer "whenever" of inbox #2393 in jolly-otter and the narrowing in inbox #2392 spoke against it. The orchestrating session had ruled the question not asked.
- **The crosswalk's thought: no arrow, asked on the board, blocking nothing** (`crosswalk-arrow`): the step builds the pick. The stripes lie within ten tiles of every road tile, 322 px at most and on the screen from 99.4 percent, so the crosswalk the thought means is nearly always one she can see, and the way to it is two moves.

**Proposed, not asked for** (the designers', open to the player's overturn): the U-turn arrow beside a thing to cross for whose far sidewalk is behind her, a reading of inbox #1830 in jolly-llama, which speaks of the barrier and wrong-way bubbles; the chalk mark's question mark and no arrow (inbox #1771 in spry-wombat was a question to the player); how he looks while he stands: the whole-box rule, the send a tile earlier from below, and the straining, barking dog on a taut lead, which answer inbox #2392 in jolly-otter and are not its words. Also: that "names a way" is read narrowly (the crosswalk, the hut, not that way are readings); that a cloud with no arrow shows the sign it has today (the filer's proposal, kept); that the bark is a drawing beside painted walks, named at the sheet; that the arrow over bare road (15 of 71 cross arrows on a day with no route) is accepted, since the second thought refines the first.

**What the critique changed** (the critic's 18 points, each answered in the revision; a bare number in brackets is a section of the plan):

1. **The arrow back the way she came**: adopted, as a sign and not a silence. Where the far sidewalk lies
   behind her walk the way is a way back and takes the U-turn arrow; the gate lists each and holds that no
   slim arrow points against her walk (2.1, 6.3).
2. **The crosswalk's distances**: adopted. The false sentence is gone, the stripes were measured (up to
   322 px away, off the screen from 0.6% of road tiles) and the pick is made again on that: still no
   arrow, now put as the narrower reading of the player's rule (plan, section 8).
3. **The frozen pose**: adopted. The pose answers a number for the redraw key and
   `tests/test_event_redraw.gd` holds it (5.5, 6.4).
4. **Half the cities**: adopted, and solved by a measured rule in place of a question: whole in view both
   ways, sent a tile earlier from below (5.2).
5. **Turning him turns his noise**: adopted. The model keeps his heading; the look draws him toward her
   (5.3).
6. **The margins**: adopted. Reach ahead is 112 px, he is let go at 105, and his noise on her is printed
   beside the distance (5.2, 6.1).
7. **The pose's state**: adopted. Three saved facts; the dog's place does not follow the view (5.3, 5.4).
8. **`sorted_now()`**: adopted by removing it. The arrow's truth is three facts of the street, asked by
   `SeenThings`, and the test the critic names is kept (2.1, 4.2, 6.3).
9. **The arrow onto bare road**: stated as accepted, with the reason, the count and a still (2.3).
10. **Step A changes the wrong-way cloud**: adopted. Step A says so and shows it (2.2, 7).
11. **The home and task arrows**: adopted. The false sentence is gone; a still shows both (2.3, 6.5).
12. **The after-landing case**: adopted. It stays open, and step D runs the game on seed 6 before and
    after (6.2).
13. **`park-arrow`**: adopted, and corrected. Two questions, the newest words cited, the arrow's end
    counted in its cost. The October words are the player's own (a bubble "can be a direction to a park
    (on day 1)", inbox #819 in curly-moose), and what the first design and the critique both missed is
    that this cloud's arrow was designed and not built after inbox #1841 in merry-wombat; so the pick is
    no arrow at both moments (plan, section 8).
14. **Step C alone**: adopted by turning the order. The pose lands first, where he stands second (7).
15. **The HUD and the edge**: set aside as a margin, adopted as a check. Every pixel inside the edge is a
    pixel of the line follower's seven (4 px measured silent, 8 px not), so the rule keeps the bare box
    and the burst judges the edge and the clock (5.2).
16. **The drawn bark**: adopted. The sheet comes before the code, and the transfers are named (5.3).
17. **`is_the_same_as()`**: adopted. It is gone, and nothing compares two ways.
18. **The ice cream van**: adopted. Every picture wider than six to five shrinks (4.3).

**Weighed and set aside.**
- **A stand on any dog walker, or none**: the stop is for the tutorial's first dog walker (inbox #2392 in jolly-otter).
- **The head in view** (the first design's rule for where he stands): from the bottom the line follower is over the decay on 77 of 77 at every distance tried, which is today's rule with a head at the edge in half the cities.
- **A margin inside the edge**: 4 px silent, 8 px puts 2.0 a second on her, 16 px lets him go and fails from the top; every pixel is a pixel of the 7 left. The burst judges the edge and the clock.
- **Sending him two tiles earlier**: a mark of nine is the whole junction box before the stall's street; he is sent at 2.0 s and the stall's thought is cut to 3.5 s. One tile is the most the stall's thought allows and all he needs.
- **Moving the camera**: the queue entry leafy-moose's, and a view that moves changes where things are created.
- **Turning the man in the model**: it points the long side of his noise at her for the whole stand.
- **A sitting dog**: a sitting dog says calm, and her thought says "That dog is barking."
- **A second, 14 px arrow in the seat**, so the picture is never shrunk: a short vocabulary gets long.
- **A silence where the far sidewalk lies behind her**: it narrows "whenever".
- **Sound lines and an arrow in one cloud**: the cloud holds one sign (**cues**); "this is noise" is carried by her words, the thing's picture, the rim and, while he stands, his barking dog; the general answer is the queue entry spry-osprey's.
- **The arrow in the crosswalk's cloud**: see above. **No arrow in the park's cloud on day 1**: the player decided otherwise (inbox #2417 in golden-raven).

**Not measured.** The other 294 seeds of the gate, touch past seed 30, the crowd, day 2 for the stand and the game in a window; the probe walks bare streets. No picture of the new drawings exists. The after-landing case (a follower who crossed as told on seed 6 meets him at 15 px after landing) stays open: step D runs the game's own burst of that walk before and after and reports it. With the touch controls the market stall's thought stands only 2.1 to 2.5 s where he comes down the screen, on main too; that is a line of the entry's open work.
