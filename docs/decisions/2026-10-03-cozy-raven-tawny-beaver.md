# cozy-raven — The robber chased by a policeman runs down her sidewalk on day 3 · 2026-12-02

The player listed "a robber being chased by the police (not lethal; should only happen in the first
act; probably later in the act; is used to establish law enforcement as helpers which is then
overturned in the next act)" among the events they wanted (minty-hedgehog #450). The design for the
entry's six (its section 3, written by Fable) made it a story beat with a small price: a man running
at her down her own sidewalk with a policeman after him, on day 3, ensured once. That is what is built
here, by Opus. Two of the entry's events remain: the food cart and the repair van.

## What was built

**A row, `street_chase`, RECURRING, day 3 alone**, sited by the director down her line
(`TOWARD_PLAYER`) on the sidewalk and squares. A mover, so bodiless: the alley robber's footprint of a
point, 9px, walked through and going on. Field: intensity 20, inner radius 26, outer 110, centred on
the robber; the policeman adds nothing of his own. It runs at 150px/s, faster than her walk and than
the men who chase her later (130), slower than her run. **Not lethal and not a pursuer.** Its warning
is `Tuning.WARNING_ALONE_MAX`, unannounced, as the loose dog's is: no badge, and it is created at once
just out of sight. Weight 0.5 in day 3's route bag, at most one a day. It does not telegraph its coming
(`docs/EVENTS.md`, "What telegraphs"): fast and toward her, but a pass is far under the heavy-hit
line.

**It comes by construction** (`EventDirector._rig_the_chase()`), the player's own tool for a guarantee
about her route, a rigged marble bag (inbox #561 in coral-bunny). On a day whose route rows hold the
row, which its own days make day 3, `rig_her_route()` puts its marble among the next `CHASE_WITHIN`
(4) handouts. Keyed on the row being among the day's route rows, never on the day's number, and not
rigged under `--force`. **The lesson stays first** (inbox #566 in feathery-stork): the chase's bag is
rigged before day 3's lesson, so the lesson's bag of one goes in front of it (`MarbleBag.rig()` puts
each rigged bag at the head of the queue). The lesson then moves 1 and the rig's size of what she is
owed to the head of the list (`_teach_the_run()`'s new `behind`), so nothing owed as itself comes
between the lesson and the chase's bag. A rig takes one of the events the bag already owes her route, so the day
is no denser for it, and **the chase's rig is only as large as what the day owes beyond the lesson's
marble**, `CHASE_WITHIN` at most: `rig_her_route()` tops the owed list up to a rig's size, which on
a day 3 owing fewer than five moments would add events, and on a day owing only the lesson would add
dogs to the teaching day that owes exactly one. A real day 3 owes far more than five moments once
started, so there the bag is the full four; a day 3 owing two to four has the chase among everything
owed after the lesson, and one owing only the lesson has no rig and no chase. **It never waits
behind another event**: the row is not sent ahead of her
(`EventDef.is_sent_ahead()`), so where she has no sidewalk ahead `EventDirector.due()` keeps its
marble at the head of the queue and asks again a second later, and nothing behind it is handed out
first. So the chase is one of the rig's handouts after the lesson, four on a real day 3, unless her
day ends first; what can
still be met after it is a row sent ahead of her, drawn before it, that waited for room
(`_sent_waiting`). The rig's other three marbles are taken at random out of the ordinary bag, which
may hold the chase's own marble too; one taken with them is skipped once the first is handed out
(`most_in_a_day()`), without spending a handout.

**One instance drawn as two figures** (`FigureLook._draw_street_chase()`): one field and one source
to the baby, so `docs/COSTS.md` prices it like any mover. The robber stands where the instance is, in
the view of its heading. The policeman stands `EventCatalogue.CHASE_TRAIL` (64px) back along the
ground the robber ran, read off the trail the schoolchildren's section added (`EventTrail`), so at a
turn he follows the path rather than a line through a building, and never swings round the robber in
one frame (olive-hedgehog #598); before the robber has run that far, he stands straight back along
the line the robber started on, further out of her sight. He faces the way he runs there, read along
the trail 24px either side of him (`CHASE_BEND`). Each strides by the ground covered, a frame every
18px (`CHASE_STEP`), the policeman half a stride out of step; each over his own shadow, painted back to
front. The halo traces the robber alone, where the field is. The look redraws every frame while the
pair runs (`_picture_never_settles()`). The pack's own placing reads through a new helper, `_way_back()`,
numerically what it read before.

**What trails along its heading now names the chase too** (`EventPictures.trails_along_its_heading()`),
so the footprint, the drawn rectangle and the trail behaviour treat the pair as they treat the pack:
everything the row can put on the screen grows by 64px on every side, and the row is out of her sight
only past `Tuning.OUT_OF_SIGHT` and 64px (`EventDef.out_of_sight_beyond()`), so the departure and the
retirement of a row she turned from wait for the policeman as well.

**Ten drawings**, `art/events/robber_fleeing{,_front,_back,_front_diagonal,_back_diagonal}{,_b}.svg`,
on the policeman's lunging canvas (34×44, ground anchor (17, 44)): the alley robber's figure running
upright with a snatched red handbag clamped under one arm, the hood glancing back. Frame a is a long
stride and frame b a passing stride, the body 1px up. The policeman is not drawn again: the look lays
the torn-poster policeman's own `policeman_lunging` set, so the figure she watches chase a thief on
day 3 is the figure that comes at her in act II.

**The story**, `docs/NARRATIVE.md`: one paragraph in act I (on day 3 a man runs past her with a
policeman after him; nobody is hurt, nothing is asked of her, and it is the one time in the run the
police are seen doing what police are for) and one sentence in act II (the policeman a torn poster
sends is the figure she watched chase a thief). The resistance's section is unchanged: that its
robbers are by then chased by nobody is left to the player (the narrative's first tone rule).

## Measured

All in `docs/evidence/cozy-raven-robber-chase-2026-12-02/`.

- **The pass**, `docs/COSTS.md` regenerated: 8.1 points awake on its line, 6.5 at 16px, 1.5 at 32
  and 0 at 64; 2.0 asleep. Inside the design's 6 to 10 at its starting intensity, which did not move.
  The loose dog's pass is 24.3, the schoolchildren's 14.0.
- **Met on every day 3 measured**: 24 of 24 cities, a whole day of walking down the arterial's
  sidewalk each (`tests/probes/cozy_raven_street_chase_met.gd`), handed out between 18.6 and 87.3
  walking seconds in (median 42.7) and met within a second of that; never more than one live or on
  screen; about 2.2 seconds on screen; none on days 2 and 4.
- **Fingerprints**, main against the branch: rows and looks equal but for the new row's own lines;
  every placed row equal on every day; nine of day 3's owed moments, which have no tile and no place,
  named differently on four of the probe's cities. **The design expected the unit draws equal**: the
  dawn names each owed moment by weight among the rows the director sites that day, which now
  include this one. **The design expected the director-placement probe to move**: it sends fixed rows
  and draws no marble, and is equal.
- **The route mix on day 3**: met once a day on all 12 seeds, 1st to 4th after the lesson's dog; met
  a day unchanged; the cat gives up the most (177 to 166 over the 12).
- **Day 3's dogs**: route events met a day unchanged at 11.4, but charging dogs met after the lesson
  fall from 1.39 a day to 1.18 over the same 120 cities, a paired difference of 0.21 a day with a
  standard error of 0.09. **The cause is the rig's own handout**: one of the about ten route handouts
  after the lesson is now the chase, which alone predicts about 1.39 × 9.4 / 10.4 ≈ 1.26, within one
  standard error of what was measured. The bag keeps its two dog marbles, and its marble of the chase
  changes nothing she meets: once the chase is met it is skipped without spending a handout
  (`_next_on_the_route()`). **Section 3 of the design was wrong to expect the dogs as they were**: its
  own rig takes one of the events the day already owes, and on day 3 about one in eight of those is a
  charging dog.
- **In play**: one windowed burst of seed 4242 on day 3, with the row forced, shows the robber
  running down her sidewalk at her in the front view, the halo on him, the policeman coming in at the
  top of her view a frame later, and the pair running through her and on behind her. A second burst,
  with the chases 8s apart, shows the policeman running out at the bottom of her view and, half a
  second later, a frame with neither of them on her screen. The frames are in the evidence folder.
- **Every new test fails under a mutation**, each listed in the evidence folder's README.

## Picks, each open to the player's overturn (inbox #1831 in dotted-raven)

The design's, read from the player's words (minty-hedgehog #450), none of which they overturn: not
lethal, act I only, late in it, the police read as helpers before act II.

1. **Day 3 only, ensured once.** "Probably later in the act" read as the act's last day, the day
   before the patrols appear. The alternative is days 2 and 3 at a weight with no guarantee, which
   some runs never see.
2. **Running at her and past**, not across the street in front of her: a crossing sited in her view
   would pop in at a building's edge or have the pair stand still first.
3. **About 8 points a pass.** The alternative is free, a decision the **balance** skill keeps for the
   player.
4. **The policeman in the torn-poster policeman's own pictures, the robber as the alley robber's
   figure.** The visual vocabulary's reason for one picture per row is that "two rows drawn as the
   same man are one row as far as any feedback is concerned" (`docs/EVENTS.md`, "The visual
   vocabulary", point 6). Here that sameness is the point, and the row's own look and badge silhouette
   (the fleeing robber with the handbag) are still its own, which is what the catalogue's test holds.
5. **One policeman on foot.** A patrol car in act I would spend the day-4 arrival of the patrols.

The builder's, where the design was silent:

- **The rig goes before the lesson, and the lesson makes room for it** (`_teach_the_run()`'s `behind`)
  rather than the chase's rig moving its marbles itself: the lesson's bag is the one that goes in
  front, so it is the one that knows how many draws stand behind it.
- **The rig is keyed on the row being in the day's route rows**, so moving the row's days moves the rig
  with it and no day number is written twice.
- **The ordinary bag keeps the row's own marble**, at the design's weight of 0.5. It ensures nothing
  and adds no meeting: on day 3 it is either skipped once the chase is met, which costs no handout,
  or taken into the rig's bag of four in place of a random marble, where one of the two chases is
  then skipped. It is kept because the weight is the design's; its one effect found is on the dawn,
  which names day 3's owed moments by weight among the rows the director sends that day (the nine
  renamed moments in the fingerprints).
- **The numbers of the drawing**: the policeman's facing read 24px either side of him, a running frame
  every 18px, the policeman half a stride out of step, a shadow under each.
- **The drawing itself**: the red handbag and its strap and clasp, the glance back, the two strides.
- **Where the never-red check lives**: in `tests/test_event_carets.gd`, beside the schoolchildren's,
  whose suite holds the mark a live event carries, rather than `tests/test_danger.gd`, which the
  design named.
- **The lethal and pursuit checks are `tests/test_events_catalogue.gd`'s**, with the row's days, and
  the row joins the loose dog's and the schoolchildren's in the does-not-telegraph check, rather than
  a check in `tests/test_events_costs.gd`, whose rule that nothing pursues before the lesson's day the
  row keeps by not pursuing at all.

## Left open

- **Day 3's charging dogs: the drop is accepted**, the orchestrator's pick, built and open to the
  player's overturn (inbox #1831 in dotted-raven). About 0.2 fewer are met a day after the lesson
  (1.39 to 1.18), because the chase takes one of the day's handouts. The three choices and what each
  costs:
  - **Accept the drop** (built): day 3 meets about 1.2 charging dogs after the lesson rather than
    1.4, the lesson still first.
  - **Raise the dogs' share of day 3's bag**: brings them back, and overturns the player's own count
    of dogs in the bag (`ROUTE_BAG_SHARE_OF`, inbox #566 in feathery-stork).
  - **Owe the chase on top of the day's moments**, as the sprinkled dog is owed: the dogs stay as
    they were, and day 3 is one event denser, against the design's "no denser for it".

  Leaving the chase's own marble out of the ordinary bag is not one of them: that marble is skipped
  without spending a handout, so the dogs would not come back.
- **The figures shared**: the robber's ten drawings are new but draw the alley robber's figure, and
  the policeman is drawn in exactly the pictures of the policeman a torn poster sends
  (`policeman_giving_chase`). Whether the player reads each pair as one man, which the story wants
  and the reason the visual vocabulary gives for one picture per row warns against, is a question for
  a run. No stated rule is broken: the row's look and badge silhouette are its own.

## Rejected

- **A one-shot set piece**: a one-shot is sited on a tile from her walk and may not move
  (`validate()` refuses one that does), and the chase is all motion (the design's own rejection).
- **The chase's rig moving `1 + 4` handouts to the head itself, after the lesson**: the lesson's
  `_bag_the_next(1)` would then be undone or doubled depending on the order, and the lesson would no
  longer be the bag in front.
- **A rig of `CHASE_WITHIN` whatever the day owes**, the first build: on a day 3 owing fewer than five
  moments it topped the day up, so a teaching day owing only its lesson owed five, and
  `tests/test_tutorial_dog.gd`'s "exactly its one guaranteed dog" failed on every seed in CI.
- **The policeman laid straight back behind the robber's current heading**: round a quarter turn he
  jumps 88.8px in a frame, 125.5px round a half turn (the views test's mutation).
