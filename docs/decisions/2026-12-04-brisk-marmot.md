# brisk-marmot — An unmarked van drives up, its man takes a passer-by, and it drives off; a look-alike van comes for her · 2026-12-06

brisk-marmot's `design-the-take.md`. The player, in downy-owl (inbox #2013 in downy-owl): "I never understood the
abduction vans. the driver is walking to it and gets in? how is that scary?", and, answering the orchestrator's
first pick (a masked man stepping out of the parked van): "wouldn't the abduction van come driving to a person and
then someone getting out grabbing the person and taking them in and then the van driving off?" Then (inbox #2016 in
downy-owl): who is taken "shouldn't be obvious from the getgo", a take "would only make sense if there are other
people around", the escape "makes that not work", and "there should be another van that attempts to grab the player
with no normal person getting grabbed. they should be indistinguishable from each to other to imply the same risk
even if one of them is not a danger to player"; corrected later to: the look-alike van takes her and nobody else.

**Built, in ten pull requests.** The design is Fable's (`.claude/briefs/designs/brisk-marmot-the-take.md`, kept
outside the repository with its probes), reviewed by Opus, built by Sonnet.
- **The man a vehicle lets out is chosen from its live hunt** (#2021): `EventCatalogue.man_out_of()` replaces the
  yes-or-no `out_of_the_car()`.
- **The least gap** (#2023): a van is sited no nearer her than 120 px along her street, priced for the house's 0.6 s
  reaction from the man's lunge.
- **The van drives up** (#2024): the van is no longer a place the dawn stands; the director sends it ahead of her in
  her lane, it stops, a man gets out, raises his hand, turns, walks back and gets in, and the van drives off.
  `TakeSpec`, `PursuitSpec.after_a_passer_by()`, `EventGrab`. The scripted take (`AbductionSpec`,
  `EventAbduction`, the `van_victim` figure walking alone into the van) is removed and its art archived.
- **The raised hand warns alone** (#2025): neither man raises the mark over her head or the doubled caret while his
  hand is up; the man who comes for her raises both when he charges.
- **The pictures** (#2026), the held passer-by and the man gripping one, in every view (#2028), drawn from where the
  walker stood and eased to the view's place by ground covered.
- **The loss is the van's** (#2027): a catch by the van's man shows the van's line and counts as the van's
  (`EventDef.loss_named_as()`); the van running her over is its own traffic loss, `unmarked_van`.
- **The take** (#2029): the taking van stops by the other kind's own rule, on the same tick, and only where a
  passer-by on a sidewalk or crossing stands whole in her view within 240 px of its door; its man runs at them at
  148 px/s for at most 7.0 s, keeps the walker he chose within 320 px and across a road tile, grabs, and walks back at
  the on-foot man's departure pace (100 px/s).
- **One van in two** (#2035): from progress 4 a bag of two marbles gives each pair of vans, in draw order, one that
  comes for her and one that takes a passer-by, which first drawn; below progress 4 every van takes a passer-by, and
  in the escape every van comes for her.
- **Measured** (#2036) against #2023's merge, the tree before the vans; `VAN_PEAK` tuned 12.0 to 9.5; the dev
  walker `RouteRig` runs along the street from a raised hand.
- **The sweep** (#2038): the sentences the steps left untrue in `NARRATIVE.md`, `DESIGN.md`, `EVENTS.md`,
  `MECHANICS.md`, `TELEMETRY.md` and three code comments; no skill sentence was wrong.

**Measured** (evidence in `docs/evidence/brisk-marmot-measure-2026-12-06/` and
`docs/evidence/brisk-marmot-the-take-in-play-2026-12-05/`):
- The taking van stops on 86 of the other kind's 97 stops (before the stop-share amendment, 20), 85 on the same tick,
  2 with nobody taken; 79 of 86 takes whole in her view while she stands (the bar nine in ten); what the man's own
  source lands on her within 20.6 points nine takes in ten (the bar 25); the costliest take 48.4 points, 5 of 86
  over 25.
- Walking off when the hand goes up she is never caught at a reaction of 0.6 s or less (the house's reaction), where
  the nearest he comes is 89 px against his 38 px lunge; at a 1.0 s reaction he comes to 25 px and catches her 5
  times. Running costs at most 19.2 points.
- About one van met a day from day 8 (1.0, 1.4, 1.1, 1.0 on days 8, 10, 12, 14), never more than two.
- A drive-by costs her no more than twice a patrol car's pass on the net reading `docs/COSTS.md` prices, after
  `VAN_PEAK` 9.5 (at 12.0 it netted 4.97 against 2.01 at 80 px).
- Under the director's own pacing, never more than one van stopped or one man out at once on days 8 to 14.
- The escape, matched on main's tree with and without the escape's vans, 96 seeds, both exits: the rig wins the same
  9 of 192 walks either way, so the bar (no fewer walks won for any cause but the van's man) is met there. The drop
  from 18 of 48 before the vans to 2 of 48 on main goes with striped-puffin (the fuller escape), whose difficulty is
  the player's to judge on the Review tab (escape-bag-difficulty).
- What the late days lose (a consequence of the player's words, stated on the board): the share of the city's
  placements that end the day or pursue her falls from 15.8% to 8.0% in act III and 15.4% to 6.9% in act IV; on her
  route it stays under half a percent.
- The worst street tick roughly doubled on van days; the director's owed-row step was cut in #2037, and its lane
  search on a refused van turn is a separate perf fix.

**Picks open to the player's overturn.** Each pull request's description lists its own; the ones a player meets:
- From the design (its picks 7, 8 and 14 and section 8): the passer-by may be on either sidewalk, and the door stays
  on her side for both kinds, so no door tells them apart; one passer-by in reach is enough "other people around".
- From #2029: the man runs at 148 px/s for at most 7.0 s and keeps the walker he chose within 320 px.
- From #2026: in the front view the held passer-by stands at (-10, -6.6) from the man's feet; the figure nearer the
  viewer is drawn over the other. From #2028: the held passer-by eases 0.3 px for each pixel the man walks.
- From #2027: the van running her over is its own traffic loss, `unmarked_van`, with a car's line.
- From #2025: the mark over her head is withheld for both men while the hand is up (the orchestrator's pick 9).
- 240 px round the door, not 80 px (the orchestrator's reading of inbox #2013 against inbox #2016, both in
  downy-owl): 80 px would stop the van beside the person and mark them before the grab.
- Exactly one of each kind per two vans (a bag of two), not a coin a van.
- The man walks back at the on-foot man's departure pace, not the pursuit's.
- A van the director forces is handed as it is; a van that waits for room keeps the kind its marble drew.
- From the design: the van that takes a passer-by costs her the same route detour as the one that comes for her.

**Rejected or not built.**
- The orchestrator's first pick, a masked man stepping out of a parked van: the player's answer replaced it.
- The take on her sidewalk alone: about one van in three took anybody (section 11.1 of the design).
- A floor of 15 points on the watched take: the stop-share amendment's bar alone governs.
- A matched escape run on the tree without striped-puffin: stopped; main's tree is the one that ships.
