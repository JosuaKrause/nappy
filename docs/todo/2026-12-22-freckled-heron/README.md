priority: next
after: 2026-12-25-sandy-bunny

# freckled-heron — A marble that finds no place does not hold back what is behind it on her route · filed 2026-12-22

**Where it comes from.** No words of the player's: found by the review of the cyclist's badge (pull request #2627), on `main` as much as there.

**Context.** What she meets on her route is handed out from a queue, one marble at a time (`EventDirector.due()`). A row that is not sent ahead of her and finds no place it may start from (the loose dog, the cyclist, the cat) keeps the head of that queue and is asked again a second later, and nothing behind it in the queue is handed out. A row from the bag that is sent ahead of her (`EventDef.is_sent_ahead()`, the dog walker for one) gives up its slot and waits apart (`_sent_waiting`), and those that wait so are still sent meanwhile. On one walk through day 14 the loose dog held the head for about 100 asks, a second apart. How often that happens is not measured.

**One comparison** (the review of pull request #2627, https://github.com/JosuaKrause/nappy/pull/2627#pullrequestreview-6472358569;
56 whole days, nothing forced, its branch at 74434d260 against `main`): where the search for the cyclist's and the loose dog's
place asks more of it, a row waits longer (538 refused asks for the cyclist against 385 on `main`, 566 for the loose dog
against 286) and what stands behind it waits too (15 days sent less than on `main`, 4 more, 37 the same). The longest
wait, 129 s for a loose dog on day 13's main road, was not the search's: it had a place nearly every time, and the check
of doors and placed plans refused it.

**What is decided about it.** The record calm-pelican, "A place marble that cannot be sited never blocks the route", mended the same for what stands at a place (day 6's man shouting, day 11's second mast): such a marble spends its slot when it is drawn. It set the other way aside: "letting a failed siting step aside, would have needed a second retry mechanism and reordered the bag". For day 3's chase holding the head is meant (`docs/EVENTS.md`: "it never waits behind another event"), and that stays.

**Item.** [what-finds-no-place-steps-aside.md](what-finds-no-place-steps-aside.md).

**The band `next`** is the filer's proposal.
