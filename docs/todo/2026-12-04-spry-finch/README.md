priority: later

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
- **Fine: the late hand-out stands for it.** Rests on calm-pelican-6, A place marble that cannot be sited
  never blocks the route: a marble sent ahead that has no room never holds the route and waits for room, which
  was designed for every sent-ahead row, so that a marble the map cannot place costs her nothing she would
  feel. **Read as:** the record does not mention the return patrols, and a patrol that waited still comes.

Neither rests on the player's words about this case, so nothing here is settled. Whichever is chosen, the
rigged-bag check then holds it: either the end walk joins the check, or the check says why it keeps off the
ends.

**Item:** none yet; the first step is to ask the player which of the two is meant.
