priority: next

# brisk-marmot — The abduction van drives up, someone grabs the person, the van drives off; a look-alike van comes for her · filed 2026-12-04

**Needs a design before a build.** A stronger model writes the design (with enough context to build and to review
it), another model builds it, Opus reviews it, and the drawing is Opus's (**svg-art**). A pick inside the design
that the player's words do not settle is the designer's, named in the design as open to the player's overturn.

**Where it comes from.** The player's note, their answer, and a third statement (#2016), in the playtest [downy-owl](../../playtests/2026-12-04-downy-owl.md):

> "I never understood the abduction vans. the driver is walking to it and gets in? how is that scary?"

The orchestrator proposed a pick in conversation (a masked man steps out of the parked van, pulls a passer-by in,
the door slams); the player answered:

> "wouldn't the abduction van come driving to a person and then someone getting out grabbing the person and taking them in and then the van driving off?"

The third statement, filed as the note #2016 because #2013 was already closed:

> "so also the question is who the van is abducting? if it's a random person then it shouldn't be obvious from the getgo that that person is about to be taken. also it would only make sense if there are other people around. the escape makes that not work. then there should be another van that attempts to grab the player with no normal person getting grabbed. they should be indistinguishable from each to other to imply the same risk even if one of them is not a danger to player"

**Read as:** the take does not read as an abduction, because the one figure that walks alone to the van and
vanishes into it looks like the van's own driver getting in. The ask is the whole sequence: the van **drives up to
a person**, **someone gets out**, **grabs the person and takes them in**, and **the van drives off**. This replaces
the orchestrator's pick, which is not built. The third statement, with the player's later correction that the look-alike van takes her and nobody else (it does not take nobody at all), adds, as read: (a) the person taken is a passer-by like any other until the grab, not a figure marked from the start; (b) a take needs other people around, so it does not work in the escape, which has none; (c) there is a **second van, a look-alike of the first, that comes for her and, if it catches her, takes her and nobody else**, and the two cannot be told apart, so every van carries the same risk even though the one that takes a passer-by is no danger to her. Where each appears (the taking one only where there is a crowd; the escape and empty streets only the one that comes for her), which is which, and what the harmless one does to her route are the design's to settle. The band `next` is the filer's proposal: the player named none.

**What is true now.** The row is `abduction` (`EventCatalogue._abduction()`, from day 8): an unmarked van that is
placed already parked on the sidewalk or crossing, with a solid body (`BodySpec.solid(...).walked_round().parked()`,
22px, comfortably inside the lethal reach, so the metal is metal). Its idling is its telegraph
(`WarningSpec.lasting(4.6)`, sized so that a player who starts walking away the instant it is visible clears the
250px outer radius before the 54px core, which ends the day, can reach her; `Tuning.validate_event()` holds that on
load). It lasts 34s (`row.lasts(34.0)`). The first time she comes within the 250px outer radius, `EventAbduction`
starts the take, and `EventVehicleLook._draw_abduction()` draws one figure (`EventPictures.VAN_VICTIM_BY_VIEW`,
stepping frames `VAN_VICTIM_BY_VIEW_B`) walking alone from `AbductionSpec.standing_offset()` (32px aside) to the van
over `AbductionSpec.taken_over()` (2.5s) and vanishing into it. Nobody steps out, nothing grabs or struggles, and
the van never moves. The take is drawing and telemetry only (`AbductionSpec`'s header): nothing in it changes the van's
field, its body or what it charges her, and it stops the moment a hunting copy notices her. `docs/NARRATIVE.md`
says of the abductions: "Masked men, unmarked vans."

**What the ask collides with.** Each is a fact of the code or a skill's rule, for the designer to resolve.

- **A van that arrives while she watches is a moving lethal body.** Today the van is parked from the moment it is
  placed and its 54px core is a fixed ground. The events skill's rule is that nothing appears in her view and nothing
  vanishes while she is looking at it (the one exception is a figure going in at a door, `go_in_at()`), and
  `tests/test_no_pop_in.gd` holds it: a van that drives up must come from off screen or from a street end she can
  see, never be created in view. Its telegraph fairness contract (`EventDef.validate()`, `Tuning.validate_event()`) is
  stated over where it is when she first sees it and how fast she gets clear, and a moving row is checked by walking,
  not by a flat idling time; a pursuit-like approach is held to the pursuit contract as well, and the day-3-style
  notice floors exist so that a thing coming at her is warned first. A driving van is also the one body that
  moves: `VehicleSpec` (the patrol car, the fire engine) is the only moving body, never moves into her, keeps
  `obstructs_within()` at zero and is lethal only as a strike area ahead of its nose, on the carriageway
  (`references/event-cars.md` in the events skill). An unmarked van that parks on a sidewalk is not that, so
  whether it drives on the carriageway and stops at the kerb, and when its lethal body begins, is the design's.
- **The idling is the telegraph.** The 4.6s idle before the core can end the day is the warning. A van that has
  just driven up has no idle to spend unless the take's stop beside the person is the idle, and the design has to
  say when the 54px core is live: from arrival, from the stop, or only once the van stands.
- **A van that drives off ends the event early, and opens what it closed.** Today the event lasts 34s and its body
  stands for all of it. The body is a route cost (`walked_round()`: ground she walks round while it stands, and the
  sidewalk tiles it shuts); a van that leaves hands those tiles back mid-event, a route effect, so the day's
  closures and the route-redundancy guarantee (**city**) have to hold with the van both standing and gone, and
  `EventDef.lasts()` has to say how long it stays (a tail after it has gone, or none).
- **The take starts when she comes within 250px.** The sequence runs for her, not for nobody: the take today
  starts on her arrival at the outer radius, so a van that drives up must time its arrival so that she sees it
  come (the person it takes stands where she can watch), without making it a pursuit of her (it is not set on her).
  The person is the event's own scripted figure, never a `CrowdAgent` (the crowd is recycled as she moves), so the
  grab and the hold are drawn on the event's canvas, not in the crowd.
- **The hunting copy** (`EventDef.HEAT_HUNTS_LEVEL` and above, `HuntSpec.letting_out(2)`) stays parked, solid and
  lethal, and lets two men out at its door (`EventCatalogue.out_of_the_car()`, a policeman through day 8 and a
  guardsman from day 9), whose catch ends the day. A cold van whose take shows someone getting out and a van that
  leaves is the hunting van's own gesture: the design says how a cold take differs from a hunt, and whether the
  hunting copy still stands (it reads as a different van doing a different thing) or also drives up.
- **The escape.** `abduction` is one of the four rows of the escape's city bag (`DaySpec`, "the masked men in a
  van"), and the director sites every body of the walk for her route and its spacing (`SpawnSiting`, `Offscreen`): a
  van that drives and leaves moves that siting.
- **The current van ends the day for everyone.** Its 54px core is lethal for every van of the row, taking a victim or not; a van that is no danger to her has no lethal core at all, while one that comes for her has one, and the two have to look and warn the same.
- **The taker's victim is the van's own scripted figure, not a crowd pedestrian.** `EventAbduction` draws a figure that belongs to the event because the crowd is recycled as she moves and a taken pedestrian could never be a lasting fact of the world (`EventCatalogue._abduction()`'s header). A passer-by who looks like any other until the grab is drawn from the crowd's own pictures, and the design has to say how the event takes one without reaching into the crowd (`AbductionSpec` is drawing and telemetry only) and what it does with the crowd's real walkers around it.
- **A take needs a crowd, and the escape has none.** The escape's city bag (`DaySpec.ESCAPE_BAGS`) draws the `abduction` row three times in its bag with nobody to take; only the van that comes for her works there. The design says where the taking van may be placed (the day's streets with a crowd) and that the escape and empty streets get only the other.
- **The hunting copy already comes for her.** At `EventDef.HEAT_HUNTS_LEVEL` and above (day 8 on, at heat) the van stays parked and lets two men out at its door once she is within 225px along a clear line (`HuntSpec.letting_out(2)`); the look-alike that comes for her is that gesture or a successor to it, and the design says which, and how a cold taking van is told from a hunting one by nothing she can see.
- **Fairness with no tell.** The cues skill asks for one picture per row and no tell that is not a danger cue; the two vans are one row's look by the player's words, so no cue separates them. The van that grabs her needs a telegraph she can read (`EventDef.validate()`, `Tuning.validate_event()`, and the pursuit contract for its men), and it has to be the same telegraph the harmless van shows. The harmless van therefore costs her the same route detour as the dangerous one; whether that is the design's pick or needs a cost of its own is open.
- **The cues vocabulary.** One picture per row and no two looks share a silhouette (**cues**; **events**: "A new row
  owes a drawing of its own"): whoever gets out and the grabbed person are drawn for this row's look and
  checked against the other masked figures (`masked_pursuer`, the roadblock's guard, the hunting men). No new
  danger cue is added.

**What it costs.** New figure pictures in every view the take is drawn in (front, back, side and the two diagonals,
with stepping frames), authored under **svg-art** by Opus, and a van that is drawn driving and parking in them
(the van already has the eight views, `_draw_eight_view`); a first picture comes back early for the player to judge
by eye. The take's timings (`AbductionSpec`) are reshaped for arrival, getting out, the grab, getting in and
leaving. The change is judged by the player in play.

**Proposed, not asked for:** none of the above names a mechanism the player did not state; every mechanism choice
(where the van comes from, whether it drives on the carriageway, when its core is live, whether a person the van
takes is always a passer-by, who gets out and how many (the narrative says "Masked men", the player said "someone"), whether they are masked) is the
designer's, open to the player's overturn, and is stated in the design with the words it rests on.
