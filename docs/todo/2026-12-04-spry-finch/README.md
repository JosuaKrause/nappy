priority: later
after: 2026-12-25-sandy-bunny

# spry-finch — A return patrol owed after she is let go can come later than its bag at a map end · filed 2026-12-04

**Where it comes from.** No words of the player's: the review of olive-newt, The return-patrol check named for
the rigged bag fails without the rig (#2006), found it, and the filer proposes the entry. **The band `later` is
the filer's proposal.**

**What was found.** The return patrols (`RETURN_PATROLS_PER_ACT`, owed by `EventDirector.owe_the_return()`) are
sent-ahead marbles (`EventDef.is_sent_ahead()`): when one is drawn where she stands near a map end, there is no
room to site it, so it is handed out as spent and waits (`_sent_waiting`) until a later turn of the clock finds
room (`_send_what_waited()`), after the marbles handed out meanwhile. A patrol owed after she is let go can
therefore come later than its rigged bag of `RETURN_PATROL_WITHIN_THE_NEXT` events. The rigged-bag check of
`tests/test_return_patrols.gd` keeps her away from the ends (`FAR_FROM_AN_END`) so that every marble finds room;
at an end it fails.

**The open point, for whoever builds it:** is the return patrol exempt from the late hand-out, or is the late
hand-out fine for it?

- **Exempt: the patrol comes within its bag at a map end too.** Rests on inbox #561 in coral-bunny, the words the
  rigged bag was built for ("they will need rigged bags", so that the return's patrols are not left behind the
  route's other events). **Read as:** a bag's worth of events is a promise with no exception for where she
  stands. No record exempts the return patrols from it.
- **Fine: the late hand-out stands for it.** Rests on the sent-ahead wait's own source: the `due()` comment in
  `EventDirector` (a marble of her route sent ahead of her that has no room never holds the route, its slot and
  marble are spent, and it waits for room) and the sent-ahead pace question, inbox #1460 in silky-lemur ("just spawn
  in the car just ahead of the player"), which made the police patrol, the dog walker and the military convoy sent-ahead rows at all.
  calm-pelican-6, A place marble that cannot be sited
  never blocks the route, is what that wait extends (a place marble waiting for its site), and the `due()`
  comment cites it only by analogy. **Read as:** the wait was designed for every sent-ahead row, and no
  record carves the return patrols out of it.

**What calm-pelican-6 says of the return patrols.** Its bug was a place marble stalling the route so that no
cat, cyclist, loose dog or return patrol came, and its test holds that every return patrol still comes. That
record's point is that the return patrols must not be held up by an unsited marble, which cuts toward
"Exempt" as much as toward "Fine".

Neither rests on the player's words about this case, so nothing here is settled. Whichever is chosen, the
rigged-bag check then holds it: either the end walk joins the check, or the check says why it keeps off the
ends.

**Item:** none yet; the first step is to ask the player which of the two is meant.
