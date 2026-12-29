# Nappy — Telemetry

What a run writes down, why each line is there, and how to read one.

The short version: **a run log is a chronological plain-text file that records what the code
cannot recompute.** It exists because most open questions about the balance are questions about
what actually happens to a person playing, and nobody should have to have an opinion about those.

---

## The page counts visits

**The published page counts with GoatCounter on one site, `nappy.goatcounter.com`, and that is
separate from the run log.** *(2026-09-26: "would it simplify things if all telemetry only went to
nappy?" · "okay, I can turn session back on and you opt out for everything except
/nappy.josuakrause.com/".)* Where the page is built as the release (`NAPPY_CHANNEL=release`),
`tools/page-files.py` puts GoatCounter's `count.js`, with that site as its endpoint, into its
`index.html`, and the one script carries both kinds of hit. The address itself serves the release
`tools/root-release.txt` names, built from that release's own commit, so what it counts is what that
release's code says.

- **The page visit keeps the site's sessions**, so a person reloading the page within
  GoatCounter's session window is one visitor. `count.js` counts it on load, once the tab is
  visible, under the path the script's path function gives it: the page's host and path alone,
  `nappy.josuakrause.com/`, the same path the visits on `josuakrause.goatcounter.com` carry;
  GoatCounter stores a page's path with one leading slash and none trailing, so it is listed as
  `/nappy.josuakrause.com`. On the counter a path starting `/nappy` is a visit to the site and a name
  starting `nappy-` is a game metric *(2026-09-26: "`/nappy` is for site access `nappy-` is for
  metrics")*. The
  hit also carries the page title, the referrer, the screen width and the query string, from which
  GoatCounter reads campaign parameters such as `ref` and `utm_source`.
- **Every game event opts out of the sessions**, so it counts every time it is sent: a day lost
  three times in an evening is three `lost-*`, where a session would have counted it once
  (PLAYTEST-143: "no, even current run wouldn't work if the player dies multiple times on the same
  day"). Every event goes with `no_session: true` (`count_fields()` in
  `game/crates/shell/src/sent_home.rs`), which `count.js` sends as the hit's `ns` parameter; each
  event names its own path, so the path function never touches one.

`josuakrause.goatcounter.com` holds only the page visits and events from before the page counted
everything on the game's own site.

The server sees the browser's user agent and derives a country from the address, as any request
does. GoatCounter sets no cookie and stores nothing on the device, which is why the page shows no
consent banner, and a visitor is never followed across days or sites. **A page carrying
`?debug=1` loads none of it**, so neither its visit nor anything played on it is counted
(PLAYTEST-132: "anything with debug doesn't get tracked"). **Nor is anything counted on the release
candidate**, the build of `main` served at `/rc/` beside the release at the root, **or on the game
made with Godot served at `/old/`**, built from the tag `last-godot` as a candidate
(`.claude/skills/committing/references/releasing.md`). The deploy hands the channel to the action that
builds each. A page built as the candidate, or with no channel, gets no counter script, and the
candidate's own gate sends nothing besides (`game/crates/saves-and-counts/src/gate.rs`). The build at
`/old/` has the channel baked into it, so its page has no script, not even for the visit, and its own
gate refuses its events: that build served anywhere counts nothing.
`count.js` itself ignores `localhost`,
private network addresses, `file:`, a page inside a frame, a prerendered page and a browser that
has opted out through GoatCounter's own `#toggle-goatcounter` (`skipgc` in its local storage), and
flags a browser driven by WebDriver as a bot, which GoatCounter does not count, so a page served on
this machine or to a phone on the same Wi-Fi counts nothing. `--no-telemetry` does not reach
it: it switches off the run log, and the counter writes none.

`tools/goatcounter.sh` reads the site back with its read-only API key in `GOATCOUNTER_TOKEN`: the
events as a funnel, and the page visit among every path under `--raw`. `--by-release` splits the
funnel (or `--encounters`) into one window per release the site's root served, from when it went
out there: each commit on `main`'s first-parent history that changed the release
`tools/root-release.txt` names opens a window for that release, since a tag no longer moves the
root, and before that file existed each release tag's date did (one of the `vX.Y.Z-rc.N` candidate
tags cut before `/rc/` served `main` opens no window, since a candidate counts nothing, and `/rc/`
itself counts nothing). A day with several releases is one mixed window. Its `--site` option and the
old site's key read that site's history.

**The game counts how far a run gets, as anonymous GoatCounter events.**
`VisitCounter` (`game/crates/saves-and-counts/src/counter.rs`) is kept for as long as the page is
open, and it only listens — it is handed each thing the play tells has happened (`ports::Told`),
decides nothing, and changes nothing about play, the same "telemetry must not touch gameplay"
invariant the run log keeps. The page calls its own
`window.goatcounter.count({path, title, event: true})` (see
[GoatCounter's own docs](https://www.goatcounter.com/help/events)), one call per event and one
event every time its moment happens, each name starting `nappy-`, the prefix
`tools/goatcounter.sh` reads by, and short, lowercase and hyphenated — `nappy-day-6-lost-crying-crowd`,
PLAYTEST-132's own request for "how a day is lost" folded into one name with its cause. Counts
only: no seed, no position, no time, nothing that could tell one visitor from another or from
their own next visit.

The events:

- `nappy-run-fresh` / `nappy-run-resumed-day-N` — a run begun fresh, or resumed from the save, and
  on which day.
- `nappy-mode-hard` / `nappy-mode-normal` — a fresh run's mode, the Hard Mode checkbox's answer, sent
  once as its title is dismissed, beside that run's `nappy-run-fresh`.
  A resumed run sends neither: its mode was counted when it began.
- `nappy-day-N-began` — each day begun. A nerve-bought retry begins it again for the day it repeats.
  **A hard run also sends `nappy-day-N-began-hard`** beside it, so `began` stays every run's
  unbroken series and a normal run's count is the total less the hard one *(gentle-osprey, the
  player: "so we know how far people get in each mode", answered "Add a hard-only copy")*. A fresh
  run's first day has begun behind its title before the mode is known, so a hard run sends that
  day's copy with `nappy-mode-hard`. **Nothing else splits by mode** — *"hard mode doesn't affect
  gameplay -- only restart pacing"*.
- `nappy-checkpoint-N-from-day-M` — a normal run that spent its last nerve on day M and went back to
  checkpoint N: 1 (day 1 of the same city), 4, 8 or 12 (from `RunState::finish_day()`). Sent after
  day M's own `lost-*`.
- `nappy-day-N-won` / `nappy-day-N-lost-timeout` — a day's end that names nothing further: a win
  needs no cause and a timeout's own name already says everything about a clock that ran out.
- `nappy-day-N-lost-crying-<source>` / `nappy-day-N-lost-hard-fail-<what>` — a lost day's own name,
  one event folding in what actually did it rather than a second event beside it. The cause rides
  on the day's one end (`Told::DayEnded`, from `finish_day()` in `game/crates/day-flow/src/end.rs`,
  the cause named by `LossCause::of()` in `game/crates/facts/src/run/day_end.rs`), and `VisitCounter`
  folds it onto the loss kind; the run log's `lost` line names the same cause off the
  same value. A hard fail names the row that struck her — `car` for the
  one that is not an event row (`car_strike`, the crowd's), otherwise the id of the row whose own
  reach ended the day, hyphenated the same way every other name here is — a
  caught `charging_dog` is `lost-hard-fail-charging-dog`, the day-3 lesson's dog
  `lost-hard-fail-charging-dog-tutorial` and day 13's task guard `lost-hard-fail-task-guard` or,
  sent at her, `lost-hard-fail-task-guard-sent`; a catch by a man the unmarked van let out is
  `lost-hard-fail-abduction`, the van's (its hunt says `naming_its_mens_catch()`), which is also
  what selects the van's loss line, while the raid's men are caught under their own rows, and the unmarked van running her over as a car that drives is `lost-hard-fail-unmarked-van`, with a car's line and not the van door's — and a pelican is `pelican` rather than
  its row's `cyclist`. A crying loss names whichever source
  landed the most on her over every source's own window (`LANDED_WINDOW`, 5s) at the moment she
  cried: the logged name of the event that landed it — a catalogue row's, or one of the three rows met on one occasion that
  sit outside the catalogue's list, so a day cried away mostly under day 13's task guard is
  `lost-crying-task-guard`, never `lost-crying-alley-robbery`, and the lesson's dog and the task
  guard sent at her are `lost-crying-charging-dog-tutorial` and `lost-crying-task-guard-sent` —
  again `pelican` for a pelican, `crowd` for
  walkers or `traffic` for cars, or `self` for her own running and
  standing in an alley (what she put on the meter herself over the same window). Ties, and a window
  with nothing landed in it at all, pick the alphabetically first group
  present, falling back to `self` when there is none (`LossCause::of()`). A
  `LOST_CRYING`/`LOST_HARD_FAIL` day ended with no cause still sends the bare `lost-crying` /
  `lost-hard-fail` rather than nothing.
- `nappy-day-3-seen-fire` — the first frame in which she has met the burning building, whether or not the
  warning for the fire engine it summons can be put up yet
  (`game/crates/the-event-manager/src/manager/summons.rs`): a third of its wall inside what she can
  see (`InView::share_seen()`), or its place on the street with 32px of the ground
  floor over it, so not while it is only under a covered corner in the joystick scheme.
- `nappy-day-3-fire-unmet` — a won day 3 on which she never saw the fire: it burns where it was lit for her, or is lit off
  her path at dusk (`light_what_she_never_met()`).
- `nappy-day-14-blackout` — the city goes dark, whether or not a mast was silenced
  (`game/crates/the-event-manager/src/manager/blackout.rs`; `Told::CityWentQuiet` is told only when
  there was one to silence). The escape's city, dark from its first step, sends
  `nappy-day-16-blackout` as it begins.
- `nappy-escape-city` — the building is behind her and the city section begins
  (as the building's day is won). Once per won attempt at the
  *building* section; a retry of the city section alone never repeats it.
- **Every charger's own charging counter**, counted on its own whatever the day does *(inbox #764 in minty-lemur,
  the player: "Dog-chased implies charge"; "Ending a day and a charging counter are not the same
  thing"; "Charging is independent of an ended day")* — `nappy-day-N-<charger>-warned`, `-chased`,
  and then exactly one of `-caught`, `-shaken`, `-outlasted` and `-ended`, for every charger
  (`charger()` in `counter.rs` names it, and `counts_a_charge()` of `an-event`'s event says which):
  - `-warned` — its warning goes up, the level below the charge: a
    charger that waited for her noticing her (the dog that waits past the teaching day, the alley
    robber and the guards drawn from him, the hunting roadblock's guard), the masked man on the escape's
    stairs on the tick he comes, with his charge, since his badge was his warning, and the raised hand of the man a vehicle lets out
    and of day 13's guard set on her in her view — each once per instance — and the checkpoint
    guard's, `door-guard-warned`, each time the guard at a hut raises his hand
    from her crossing of the door's line (`game/crates/the-event-manager/src/manager/doors.rs`).
  - `-chased` — its charge, never its warning: a waiting charger when
    its warning has run with her still inside its radius; a vehicle's man and day 13's guard in her
    view when their raised hand has been up its second; the masked man from his first tick; the
    checkpoint guard from his first frame, once the crossing's warning has run with her still
    across, at a boom or an alley's door alike; the day-3 dog, whose approach is its telegraph, and
    every charger sent from off screen, from their first frame.
  - then exactly one of `-caught`:
    its charge reached her, a catch that ends the day — which also sends that day's own
    `lost-hard-fail-<row>` — or a patrol car's man stopping her, which does not; `-shaken`, she ran
    it off; `-outlasted`, its own clock ran out, its way to her was shut, or the masked man's run ended without a catch;
    or `-ended`, the day or the escape's
    section ended some other way while it was still charging — the meter at its cap, another
    thing's catch, home (`end_the_charges_still_running()`, which `finish_day()` asks of the city's or
    the building's events before the day's or
    the section's own end is told). A charger's own charge record
    (`game/crates/an-event/src/the_event/charge_record.rs`) is the one owner
    of that rule: every ending asks it, and the first to ask is the only one sent.

  `<charger>` is the row's own id hyphenated, as the encounter events are (`alley-robbery`,
  `roadblock`, `door-guard`, `masked-pursuer`, `robber-giving-chase`, `van-guard-giving-chase`),
  except that `charging_dog` keeps its `dog-*` names, so `dog-chased`, `dog-shaken` and
  `dog-outlasted` count what they always counted, and **day 13's task guard counts as
  `task-guard`**, waiting at his roadblock or sent from out of her view: his own rows,
  `task_guard` and `task_guard_sent`, whose charges count as his
  (`charges_counted_as()`), apart from every other alley robber and sent robber. A man out of a
  patrol car or the raid's hunting van counts under his row, `policeman-giving-chase` or
  `guardsman-giving-chase`, as the one a torn poster sends does. **The unmarked van's two kinds of man
  are counted apart** (`counting_its_men_as()`): the man who comes for her
  counts as `van-hunter` (`-warned`, `-chased` and one of `-caught`, `-shaken`, `-outlasted`, `-ended`) and the man
  who takes a passer-by as `van-taker` (`-warned`). Neither counts under `policeman-giving-chase` or
  `guardsman-giving-chase`, so those names count the torn poster's pursuer, the patrol car's man and the raid's men.
  **The day-3 lesson's dog has its own set**, `nappy-day-3-dog-tutorial-chased`, `-caught`,
  `-shaken`, `-outlasted` and `-ended` *(PLAYTEST-141: "we need to record like dog tutorial")*, and
  does not also send the dog's: `charging_dog`'s `max_per_day` of 3 holds on day 3 for the dogs the
  director hands out, so day 3 can send up to three, and the lesson is
  the first of them, the one the run tip is shown for: a row of its own, `charging_dog_tutorial`
  (`EventCatalogue::lesson_of()`), which the director's `teach_the_run()` hands out in place of
  that first dog. A dog forced with `--force charging_dog` is not the lesson. It never waits, so it
  has no `-warned`.
- `nappy-day-N-pelican-spawned` / `nappy-day-N-pelican-seen` / `nappy-day-N-pelican-excited` /
  `nappy-day-N-pelican-hit` — the one cyclist in four hundred drawn as a pelican from the run's one shared bag (a run meets at most one), as its own
  entry *(inbox #527 in [azure-tapir](playtests/2026-10-04-azure-tapir.md), the player: "when the pelican spawns, when it's on screen, and when it's
  hitting the player. it must appear as its own entry and it needs to be more granular than
  standard event telemetry")*, each once per pelican: created where its warning pointed
  (`game/crates/the-event-manager/src/manager/living.rs`); its first frame properly on screen
  (`report_the_pelicans_in_view()`, the same test as an encounter's `seen` below:
  80% of its drawn box visible to her, `InView::share_seen()`); the first share of her meter its field lands, inside its 90px
  (`landed_on_her()`); and its lethal reach, 33px, covering her
  (`hard_fails()`). The cyclist's contact does those two different things to
  her — its field fills the meter, its reach ends the day — so each is an event of its own. A
  `pelican-hit` is sent just ahead of the day's own `lost-hard-fail-pelican`.
- `nappy-day-N-seen-<event>` / `nappy-day-N-influenced-<event>` /
  `nappy-day-N-influenced-unseen-<event>` — her encounters with the day's events, counted per
  instance, so the reading influenced ÷ seen says how often each event appears and whether players
  avoid it or ignore it *([misty-newt](playtests/2026-10-04-misty-newt.md), the player: "mostly I'm
  interested in the ratio of interacted/seen")*. `<event>` is a catalogue row's id hyphenated
  (`charging-dog`), or `pelican` for a pelican, never `cyclist`; ordinary walkers and cars send
  none. The rows met on one occasion are their own events, in all three names: the day-3 lesson's
  dog is `seen-`, `influenced-` and `influenced-unseen-charging-dog-tutorial`, never
  `-charging-dog`, and day 13's task guard is `-task-guard` waiting and `-task-guard-sent` sent at
  her, never the alley robber's or the robber giving chase's (an encounter is named
  by the event's logged name, the row's id). `the-event-manager`'s encounters
  (`game/crates/the-event-manager/src/sent_to_her/encounters.rs`) are looked at once a step while a
  day or either section of the escape is played, and not behind the title, and decide
  each:
  - **What she can see** is `InView::share_seen()` (`game/crates/ports/src/in_view.rs`): the share of
    a world rectangle inside the camera's view, `tuning::VIEW_HALF_EXTENT` about its centre, less, in
    the joystick scheme, the two bottom corners its controls cover — each from the screen's side to
    the far edge of its focal disc, and from its painted top down. A ring and Run share the same
    footprint, so the steering side the title chooses does not move these corners *(inbox #581, the player:
    "remove the area at the bottom left and right up to the top of the joystick circle and
    horizontal extent of the speed button ... for the other mode those rectangles *do* count")*.
    `pelican-seen` asks it too, and so does everything gameplay decides by what she can see: the
    screen-edge badge, where a thing from off screen is placed, the fire's sighting, a chalk mark's
    notice and the poster crews ("yes, everything should follow this").
  - **An encounter** is one instance's time on screen: it opens the first frame any of what is
    drawn for it is visible (its drawn box, its own picture stretched over the run a
    spread covers) or it lands something on her from off screen, and it is over once the instance has been neither for
    `ENCOUNTER_GAP` (5s). Coming back sooner is the same encounter; a different instance is
    always another.
  - **`seen`**, at most once per encounter: the first frame `tuning::ENCOUNTER_SEEN_SHARE` (80%) of
    the instance's drawn box is visible, so a sliver at the edge, a thing under the joystick's
    controls, its halo or its badge does not count. A row that draws nothing of its own (`playground`, `curfew_announce`) is never seen.
  - **`influenced`**, at most once per encounter, the first frame it is meaningful, the same for
    every row: `ENCOUNTER_INFLUENCE_POINTS` (10% of a full meter) landed on her within the
    encounter, or it chasing her, or it
    catching her or beginning a hold of her *(inbox #577, the player: "let's count chases and catches
    as influenced always")*. A catch and a hold are the game's own tests, called and not copied
    *(inbox #586 in [olive-hedgehog](playtests/2026-10-05-olive-hedgehog.md), the player: "use the real catch code")*: `ends_her_day_at()`, so a cyclist
    or lorry still only warned or waiting, a finished row, or a pursuer within reach through a wall
    is no catch; and `would_hold_her()`, so a hold counts the frame it would
    start and only for the one instance that would take her in. Both only read. A pursuer is
    chasing from the moment it comes for her, which is before she is
    within its reach, and a chase counts, so a guard with a wall between them still counts as
    influenced — through the chase, not the catch. A catch that ends the day after that step's
    look is told to the encounters by the hard-fail check
    (`caught_by()`), so the day ending on it still sends `influenced`. A static row that
    can do none of these — a fallen tree, a skip — still sends `seen` ("the static things question was meant for telemetry. we need to record seen for
    them") and is never influenced.
  - **`influenced-unseen`** is a meaningful encounter she never saw: an influence before the
    encounter is seen waits, goes out as `influenced` the moment the instance is seen, and as
    `influenced-unseen` once the encounter is over without it (or the next day starts, under the day
    it happened on), so influenced ÷ seen counts only what she could see.
  `tools/goatcounter.sh --encounters` prints the three per event type with the ratio, overall and by
  day. `seen-fire` and `pelican-seen` above stay as they are beside these.
- `nappy-day-N-ran` — a bout of her running, sent as it begins: she runs (faster than walking pace)
  after `RUN_BOUT_GAP` (10s) or more without running, or
  for the first time in the day. *(misty-newt: "we can count the number of running
  excluding gaps smaller than 10s".)*
- `nappy-day-N-mark-seen` / `nappy-day-N-mark-read` / `nappy-day-N-mark-missed` — a chalk mark
  actually noticed (`game/crates/resistance/src/tasks/mark.rs`: within `SEEN_WITHIN` (150px) and
  in sight — `InView::sees()`, so not under a covered corner — for `SEEN_AFTER` (1s)), touched, or untouched when the day it belongs to ends. The
  mark/task split reads a step's `is_pickup` off the resistance's steps.
- `nappy-day-N-task-done` / `nappy-day-N-task-skipped` — each perform step done, and each a day
  ended without: a perform step reached but not finished. A chalk mark sends `mark-*` above
  instead.
- `nappy-day-N-poster-torn` / `nappy-day-N-chat` / `nappy-day-N-checkpoint` — every poster torn,
  every mother who stops her to chat, and every time a checkpoint holds
  her (once per catch).
- `nappy-day-N-van-took-a-passer-by` — each time the man an unmarked van lets out grabs a passer-by and
  walks back with them (once per take, beside the run log's `taken` line); a man who walks back
  with nobody sends nothing.
- `nappy-day-N-poster-pursuit` — a tear whose marble sends a pursuer on foot after her, beside that
  tear's own `poster-torn`, the moment his warning goes up
  (`game/crates/the-event-manager/src/sent_to_her/poster_pursuer.rs`): one
  per pursuer sent. A marble drawn while one is still on his way or after her sends nobody and
  nothing here, and nothing is sent during the escape.
- `nappy-day-1-first-obstacle` / `nappy-day-1-first-crossing` / `nappy-day-1-park-reached` /
  `nappy-day-1-asleep` — day one's milestones, so `tools/goatcounter.sh` shows where a new player
  stops: the first event she has left behind (`Told::EncounterPassed`: an encounter she had
  **seen**, above, that is over while the day goes on, because the instance has been out of sight
  for `ENCOUNTER_GAP` or is gone; the day ending on it is not a pass, and she may
  have turned back, so it reads "saw an event and moved on", not "got past it"), the first step onto a
  road or crossing (`Told::RoadEntered`), the first onto calm ground of any kind, park, forest,
  square, courtyard or alley (`Told::CalmGroundEntered`), and the baby put to sleep
  (`Told::ReturnBegan`). The day's `tick()` (`game/crates/day-flow/src/day.rs`) tells the two ground
  ones as she
  steps onto the ground. Each is sent **once per attempt at day 1** — a fresh day 1, a retry after a lost day
  and a return to checkpoint day 1 each begin one (`Told::DayStarted`) — and on no other day. The last
  milestone, home, is the existing `nappy-day-1-won`. *(striped-marten, the player: "agree with the
  goat measuring", curly-moose #819.)*
- `nappy-day-2-old-park-reached` / `nappy-day-2-old-park-entered` / `nappy-day-2-dead-end` /
  `nappy-day-2-park-reached` / `nappy-day-2-asleep` — day two's milestones, the same shape as day one's,
  so `tools/goatcounter.sh` shows where a player stops on the tutorial route she walks again: she stands
  in the box of the junction where day 1 arrived at its park (`old-park-reached`, the box her way on to
  the second park starts in), on that park's ground (`old-park-entered`), in the box at the far end of
  that park's street, where the remembered way overshoots into a dead end (`dead-end`), in the second
  park (`park-reached`), and the baby is put to sleep (`asleep`, `Told::ReturnBegan`, as day
  1's). The day's `tick()` tells the four places as she steps into each
  (`Told::TutorialPlaceEntered`, naming a `WalkPlace`), and only on a day whose dawn
  handed the day a route: a day 2 that is an ordinary day (she settled in the second park on day 1)
  sends its `asleep` and none of the four. The calm ground she steps onto on day 2 is no day-1
  `park-reached`. Each is sent **once per attempt at day 2** — a fresh day 2 (a run playing on from
  checkpoint day 1 included) and a retry after a lost day each begin one — and on no other day. `old-park-reached`
  and `old-park-entered` count day 1's park whether or not she settled in it on day 1 (the route is the same
  and the park is clean if she settled elsewhere), so an `old-park-entered` is not always a walk into a
  spoiled park. The last milestone, home, is
  the existing `nappy-day-2-won`. *(Proposed, not asked for: the player agreed to the measuring for day
  1, curly-moose #819; extending it to day 2 is the day-2 design's, record merry-lark-grassy-lynx.)*
- `nappy-day-N-restarted` — a held restart, on the day it abandoned. Not fired for the ordinary
  return to the title after an ending already reported through `nappy-ending-*`.
- `nappy-ending-bad` / `nappy-ending-neutral` / `nappy-ending-good` — the ending reached. `bad` is a
  hard run's alone: a normal run out of nerves sends `nappy-checkpoint-N-from-day-M` instead.
- `nappy-escape-begun` / `nappy-escape-lost` / `nappy-escape-out` — the escape: the fresh handover
  from a won day 14, either section lost on any attempt, or the tunnel or the bridge reached.
- **The escape's two sections are counted as days of their own, day 15 the building and day 16 the
  city** (`BUILDING_DAY`, `CITY_DAY` in `rows`' day spec), beside the escape's own names above
  *(minty-lemur #785: "telemetry should work the same also in escape both apartment and city")*:
  every `nappy-day-N-*` name in this list that can happen in a section is sent for it under its
  own number — `nappy-day-15-began` for every attempt, a retry included, and `-began-hard` beside
  it for a hard run; `nappy-day-15-won` as she walks out of the building's service exit and
  `nappy-day-16-won` as she gets out of the city; a lost section's `lost-timeout`,
  `lost-crying-<source>` or `lost-hard-fail-<what>` (`nappy-day-15-lost-hard-fail-masked-pursuer`);
  the charging counters (`nappy-day-15-masked-pursuer-warned`, `-chased`, and `-ended` for a
  charge still running when the section ends); both sections' encounters and runs, the
  building's events being run as the city's are; the city's holds;
  and `nappy-day-16-blackout` as the escape's city begins dark. The calendar
  stays on day 14 for the whole escape, so `VisitCounter` names what it counts by the day of the
  walk last begun (`Told::DayStarted`) rather than by the calendar.
- `nappy-controls-joystick` / `nappy-controls-tap` / `nappy-controls-keys` — which button began
  the run on the title screen, or `keys` when a key did (`space` or a walking key, which begins the
  run in tap mode; the name comes from the input that began it, not the mode it falls back to),
  cheap to answer and its own small piece of "how far people get".

Every value the play tells purely for this page (`game/crates/ports/src/told.rs` has them all) is
listen-only: it rolls no RNG and changes nothing gameplay reads. A part only adds to the list of what
is told and no listener is called inline: the root reads the list afterwards and hands each value to
the page's counter (`game/crates/the-game/src/kept_run.rs`).

**The gate is stricter than the page load's own.** An event is sent only when every one of five
things holds: the game is running in a browser, it is not a debug build (every page that is not
published is one), its channel is not the release candidate's, the page was not asked for `?debug=1`,
and `window.goatcounter.count` actually exists as a callable —
`count.js` can fail to load or be blocked by the visitor's own browser, and `?debug=1` already
keeps `count.js` off the page entirely (see above), so this is belt and braces rather than a second
independent switch. `Gate::of()` (`game/crates/saves-and-counts/src/gate.rs`) decides the four that
never change, and the `Outbox` beside it keeps the names asked for while the page has no counter yet
and sends them, in order, ahead of the next name that finds one. The suite
`game/crates/saves-and-counts/src/gate/tests.rs` drives both. A missing or failing
`window.goatcounter` never raises: the function is looked up first, and a call that fails is dropped
(`game/crates/shell/src/browser.rs`).

**On a page that has the counter, a game that stops is counted**, under one of these
names:

| Count | When |
|---|---|
| `nappy-fault-<crate>-<file>-<line>` | A panic, named by where it stopped in the source and by nothing of the machine that built the page |
| `nappy-fault-trap` | The game stops with no panic |
| `nappy-fault-surface` | The browser takes the drawing surface away and does not give it back, which no place in the source is to blame for by name |

**So is what goes wrong with what the browser keeps**, each once for as long as the page is open. The
game goes on, with a new run where no run could be read. A published page takes up a run the game made
with Godot saved, so that game's save is among what can go wrong:

| Count | When |
|---|---|
| `nappy-fault-save-not-kept` | The browser did not keep a write or a deletion of the save, which the save's symbol shows too |
| `nappy-fault-save-broken` | The page's own save is there and is no save, or holds a number no game writes |
| `nappy-fault-old-save-did-not-come` | The page looked for a run of the Godot game's and the browser did not say whether there is one: it has no database for the page, one of another shape, or gave no answer within five seconds |
| `nappy-fault-old-save-broken` | The Godot game's file is there and is no save, or holds a number no game writes |

No save of the Godot game's in the browser is no fault, nor is a save of another format, which is left
where it is and counted nowhere.

**No fault is counted for a page that did not load, and its visit is**: `count.js` counts the visit on load, whatever
the program does after, so a visit is no sign that the game loaded. A panic and a lost surface are counted once the
game's first picture was asked for, and a trap once the program's start has returned, so a browser without WebGL, a
program that never ran and a surface lost before that picture count no fault.

## Where the logs are

**A run log stays in the page that wrote it. Nothing is ever sent anywhere.** A page keeps its runs in
the browser's store, and its link "Save the log", on the title and in the pause, hands them over as the
file `nappy-log.txt`: every kept run, oldest first.

```sh
tools/stats.sh FILE_OR_FOLDER...   # saved logs, or folders of them: runs, days won and lost, loss causes, the most-met events
```

**What is kept is bounded.** The logs take at most 500,000 characters of the browser's store
(`game/crates/the-run-log/src/keeping.rs`), since the save shares that store and a full one refuses the
next write whoever makes it. The oldest run goes first, whole, and a run that alone is longer keeps its
beginning and says how many lines were left out. Each run is kept on its own and every line as it is
written, so that a page that is closed or breaks has lost none; a page that can keep nothing still has
this run's log in memory for the link.

**One sitting is often several runs, and that is correct.** A held restart or a new run begins a log of
its own, while a run sent back to its checkpoint or handed to the escape keeps the one it has.

**Which page logs** (`keeps_a_log()`, `game/crates/the-run-log/src/gate.rs`):

- **The release candidate's page, and one built with no channel, log without being asked**, since they
  are there to be tried. A trace behind a flag is a trace the person playtesting has to remember to
  turn on, which means the interesting run is the one that was not recorded.
- **The release's page logs nobody.** The gate would let a debug build of it ask by `?telemetry=1`, and
  a published page is no debug build.
- `--no-telemetry` (`?no-telemetry` in the address) switches the log off on any of them.

The candidate's page and one built with no channel show "Save the log" over the picture's lower left;
the release's has the link only under `?debug=1`, where it hands over only what the page itself noted.
Where the game has stopped on a fault there is no link, and the log is had on the title after going on.

**A log says whether anybody was playing**: its first line says `run` or `rig`. Every log of the page
says `run`, a walk a script drove by keys included; `rig` heads the log `runner-and-comparer` writes
when it plays a recorded walk again.

## What one looks like

```
nappy run log  2026-08-26T22:39:25  version v0.0.0-49-gab12cd3-dirty

day 6  act 2  run seed 4242  city seed 4242  length 180.0s
   0.0  contact  step 1 on offer at (79,94)
   0.0  plan     closed: cordoned off h(2,5), cordoned off h(4,7)
   0.0  plan     calm: 2 forest, 2 park, 3 courtyard
   0.0  plan     events: cat_dash x3, dog_walker x3, homeless_yeller, playground x2, ...
   0.0  start    doorstep (24,84), facing 180°
   0.7  cross    stepped into the road at (24,86), mid-block
  14.6  near     dog_walker at (23,99), 129px, exc 25, in 12.0/s (crowd 0.0, events 0.0), sleep 5
  15.3  near     dog_walker at (23,99), 19px, exc 33, in 15.1/s (crowd 0.0, events 6.1), sleep 5
  15.4  freeze   sleep stopped filling | exc 35, in 15.4/s (...), sleep 5 | near: dog_walker 15px
  18.1  run      ran 6.0s, exc 0 -> 66, nearest when it started: dog_walker 545px (out of range)
  35.4  lost     lost_crying after 35.4s to poster_crew — She started crying. ... | near: poster_crew 1370px
  35.4  nerve    spent a nerve on day 6 (act 2); 2 left
```

Three columns: seconds since dawn, the kind of entry, and a sentence. The columns are fixed
width so the file can be scanned down one of them — every `near`, or everything that happened
around 0:15 — with nothing but a pager.

### The first line

`version v0.0.0-49-gab12cd3-dirty` is what the build was handed as its version (`NAPPY_BUILD`), a
name in the form `git describe --tags --always` gives: the nearest
version tag, how many commits since, and the abbreviated hash the run was played on, with `-dirty`
appended if the working tree was not clean. Without it a trace cannot be checked against anything:
"day one was brutal" is only a finding if the code that produced it can be got back, and naming the
tag as well as the hash says which release this is close to without a `git log` to find out. A
dirty tree is marked rather than hidden, because it means the log describes something that no
commit reproduces — the reading is still useful, it just cannot be replayed by checking a commit
out. A build that was handed no version says `unknown`. A run started on other settings than the
game's own names them in a second line, `settings`.

### The day header

`run seed` is what the player asked for; `city seed` is what the generator settled on.
`city_making::generate()` tries the seeds after it, in order, when a layout fails its guarantees, so
the run seed alone does **not** reproduce a city and both have to be written down.

### The escape's header

Each of the escape's two sections — the run's own ending, and `--start-escape` — is a day of its
own and heads its section the way a day does, under its own day number (15 the building, 16 the
city) with its own words where a day has its act and its city seed:
`Book::begin_section()` writes `day 15 Escape the building  run seed N  length Ns`, appending
`invincible` on the same terms the day header does. Every attempt opens its own, a retry included,
and counts an attempt the way a day's does, so a retried section's lines are timed from its own
start and its pictures carry its attempt. **It has to open a section or the log cannot say when
anything happened**: the timestamp column only moves while one is open.

A run that reaches the escape from its own day 14 keeps writing the log it already has, rather
than opening a second one for one run. A run that starts straight in a section — `?escape=1`, or a
game closed in one and opened again — has no log yet and opens one.

The log's clock is set by the same `Observer` a day has, off the day's own clock — the one
the HUD draws, so a log entry and the screen never disagree.

### The escape's log

*("The escape shouldn't behave any different than the rest of the game.")* Both sections are
watched by the observer a day has, so what a day writes about the walk the escape writes too:

```
day 15 Escape the building  run seed 7351  length 180.0s
   0.0  start    entered the building at (7,1), facing 0°
   9.6  cue      edge badge: masked_pursuer at 1686px, closing 176px/s
  10.0  cue      edge badge gone: masked_pursuer after 0.4s, now 229px away
  10.2  near     masked_pursuer at (196,5), 182px, exc 0, in 0.0/s (crowd 0.0, events 0.8), sleep 100
  11.2  lost     lost_hard_fail in the building after 11.2s to masked-pursuer — He caught me on the stairs. | exc 7, ... | near: masked_pursuer 19px

day 15 Escape the building  run seed 7351  length 180.0s
   0.0  start    restarted the building at (7,1), facing 0°
```

A section is watched exactly as a day is: the root asks `the-run-log` the same way
(`game/crates/the-game/src/run_log.rs`), its `start` line
is written once the walk is placed, and a
section ends as a day does. So these read a section exactly as they read a
day: `start`, `near`, `chase`, `cue` (the mark over her head and the screen-edge badges), `freeze` /
`thaw`, `asleep` / `woke`, `run`, `idle`, `blocked`, and in the city
section `cross`, `road` and `calm` / `left` as well — the calm ground a chain passes through is
where she settles the baby again. A place on a line in the building is the building's own tile
grid, which is not the city's.

**A lost section is the line a lost day writes**, with the section in it: the result, the section,
how far into its clock, `to <cause>`, the reason, the meter breakdown and what was nearest. The
retry then opens its own section under the same day's header, and its `start` line says
`restarted`, stamped `0.0` because the retry has a fresh clock. Walking out of the building is a
`home` line, `out of the building, 42.1s to spare` with the meter breakdown behind it, and getting out
of the city one with the way out, `escaped by the tunnel, 42.1s to spare`, written before the run's
own `ending` line.

**What a day writes and the escape does not, and why:**

- `path` — the escape has no route tree and so no corridor to be on or off; its two chains are
  grown by `FinalePlanner`, not a `RouteTree`.
- `cross`, `road`, `calm` / `left` in the building — it has no streets to cross and no calm
  ground; the city section writes them.
- `closure` — the finale city's walls are events (burnt-out cars, barricades) rather than road
  closures, so she meets them as `near` lines instead.
- `contact` — the escape has no resistance subquest and no chalk mark.
- `crowd` — neither section has a crowd: *"no regular cars or regular people on the street"*.
- `quiet` — the sabotage is already done. `nerve` only in a hard run, whose lost sections spend
  one.

### `--invincible`

`--invincible` (or the page's own `?invincible=1`, which also reaches a release page behind
`?debug=1` — docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags") is
a developer flag (`rows`' `DevFlags`), listed in README.md's "Dev flags" table. Under it, the day
(`game/crates/day-flow/src/day.rs`) lets none of the three losing results — crying, a hard fail, the
clock reaching zero — end it; a won day still ends normally. **It also stands the day clock
and the excitement meter still**, rather than letting the day run its noisy, darkening course with
nothing able to end it: the clock is not run, so the time left — and the light it drives — stays
wherever the day started, and the baby never adds to the meter, though decay may still run it down.
*(2026-09-11,
overturning the flag's own first build the same evening, [PLAYTEST-57](playtests/PLAYTEST-57.md):
"when invincible the timer should never go down and excitement should never go up. this is just
noisy flashing of alarms and the day gets dark.")* The day header notes the flag itself the same
way it notes the seed, appended once when the day opens rather than as a per-step entry —
`day 6  act 2  run seed 4242  city seed 4242  length 180.0s  invincible, clock stands still (every line
reads 0.0)` — so a log from an invincible day is recognisable without reading a single `lost` or
`nerve` line that never comes. **The time column of such a log reads 0.0 on every line**: the log's
clock is a mirror of the day's,
there is one clock in the game, and under the flag it never moves, so the column carries no time and
the order of the lines is all there is.
The HUD's own debug header appends `INVINCIBLE` for the same
reason, so no capture from such a run is mistaken for one where a loss meant anything.

### `--no-focus-pause`

The game pauses itself, the same way the pause button does, when its tab is hidden or its window
loses the keys — a window losing focus, a browser tab backgrounding, or a phone sending the app away.

`--no-focus-pause` (or `?nofocuspause=1`, a debug build only) turns that off —
a developer flag, listed in README.md's "Dev flags" table.

### `--no-save`

The run is saved implicitly when a day starts being played and when the day brief or the
end-of-day message comes up — see `docs/MECHANICS.md`, "Saving and resuming". `uses_save()`
(`game/crates/saves-and-counts/src/keeper.rs`) is the one gate every read and write goes through, and
it refuses a game with no browser window, a debug build whose address holds any developer word, and a
release page whose address used a flag `?debug=1` opens, so that trying a day out never costs the day
a player reached.

`--no-save` (or `?nosave=1`, a debug build only) says the same thing by itself —
a developer flag, listed in README.md's "Dev flags" table.

---

## What is recorded, and what is not

**A run is deterministic from a seed, so most of what the game decides is already
recomputable and recording it would be noise.** The line is drawn at what the code cannot get
back.

| Record | Do not record |
| --- | --- |
| The seed the generator actually used, and the version it ran on | The city layout, block purposes, building rects — recomputable from that seed |
| **Random outcomes that branch the run**: a one-shot that was owed her walk and the day it fired; which block arc advanced and what caused it; the alley trap roll; the scar an event left | Falloff curves, meter rates, event intensities and radii — they are in `base::tuning` and the catalogue |
| What the player did, in order: where they went, when they turned back, when they ran, when they crossed a road | Derived aggregates — the circling ratio, total distance. Computable when reading, and a reading aid at best |
| What the world did to them: what came within range and how close, when sleep froze and what was near, which closure they saw | Which tiles are calm, which streets exist — recomputable |
| The outcome and its cause: result, elapsed, margin, what was nearby at the moment of a loss, which nerve went and on which day | — |

**Spoiling is the one place a rule was tempted to read this file, and it does not.** The city
remembers which calm block the baby actually went to sleep in and spoils it the next day — which is
exactly what the `calm` entries say. Reading them back is the smaller change and it breaks the
invariant in the loudest possible way: the game would play differently with `--no-telemetry`. So
the run keeps its own record of where she settled
(`remember_where_she_settled()` in `game/crates/facts/src/run/calendar.rs`), written at the moment she
settles, and the log merely *also* mentions it. **Where a trace and a rule want the same fact, the
rule keeps its own copy.**

Random outcomes are the important half, and the reason is specific to this project: rolls
that depend on **run history** — a one-shot already consumed, a fire that only burns a block
because something burned there, a scar that exists because of what the player did — are not
recomputable from a seed at all without replaying the whole run with identical input. They
are the story of the run and they have to be written down as they happen.

## The entry kinds

**Each one answers a question somebody actually asked about a run.** A new kind has to be able to
name the question it answers, or it is a metric and does not belong.

**A line names an event by its row's id, and the pelican as `pelican`** — the one cyclist in about
four hundred drawn as a pelican (its logged name), from the badge its warning puts up
(`cue`), through the line it is created on (`ahead`), to every `near`, `cue` and `lost` line after
*(inbox #527 in [azure-tapir](playtests/2026-10-04-azure-tapir.md), the player: "logs should be correctly identifying it from the beginning")*. Its roll
is made as the warning goes up, so the first line already knows.

| Kind | Written by | Answers |
| --- | --- | --- |
| `plan` | `the-run-log` (`session`), `the-game`, `dawn-phases`, `closures-and-regions`, `facts` | What today is: what is shut, where the calm is, what the dawn placed (a unit draws as she comes near it, and on a walk that draws every unit before she sets off a line says how many), where a house may burn and which streets are kept open for its engine, how the dawn's own phases came out (a roadblock beside the routes, the tutorial's slots, a lesson added), whether the calm area she used stays open or is shut, and on the escape's city its two ways out, the open streets and the placements (`finale:`). A `--force` that names no row is told here too |
| `roll` | `dawn-phases`, `resistance`, `the-event-manager` | Which way a run-branching roll went, with the number and the threshold — and, for a one-shot, that the day owes it her walk (none is rolled for). A torn poster's marble is one: which marble the tear drew and how many are left in the bag, and, on a pursuit marble, who was sent after her, from where and whether with a clear run at her as he was created (that no start has an open way at her yet, so he is owed, is an `ahead` line). So is the bag day 6's, day 7's or day 11's mark rigs her route with: which marbles the next events on it are drawn from |
| `arc` | `facts` | Which block became something else, and what caused it |
| `scar` | `the-event-manager`, `the-game` | Where the city stopped being recomputable — a scar an event left, a crew starting and finishing a wall, a poster she tore down — and, at each dawn that stands any, how many of the resistance's tags stand on the walls, which follows the tasks she did |
| `ahead` | `the-event-manager`, `ports`, `resistance` | Where the director put something from her own walk and where she was standing: a run across her line, a row down her line at the moment its warning is over and it is created, a dog walker or a patrol the director sends ahead of her as it is created, a convoy it sends down the road beside her at the moment its warning is over and it is created, from ahead of her, and how far up the road, day 3's fire lit or lit anew on the way she is going, and what of the day went for it, a place a marble from her route's bag put on it (the mast after day 11's mark, laid past the streaming band; the man shouting after day 6's mark and the van after day 7's, laid just ahead of her), and how far ahead of her, a sent pursuer with no open way at her from out of her sight, once, as he is first owed, a warning withdrawn with nowhere out of sight to put its thing, the men a vehicle let out where it stopped for her — the investigating patrol's one, the unmarked van's one or a hunting van's two, where it stood, how far from her, and who got out (ending ` for a passer-by` where his catch is not hers to end the day by, ` for her` where it ends the day) — or — on a day she won without ever seeing it — where it was lit at dusk instead, or burns unseen, a line that ends with what her walk waited on (`her walk waited on reason xN; ...`, or "nothing"); and a unit drawn on a step beyond the stream radius with its draw not ready: its name, whether its draw was not begun, under way, or worked out and stale, and how far from her, so that a slow picture in a frame record says which unit it was and why it was not ready. The only record of a placement no seed reproduces, since it depends on the route she took |
| `taken` | `an-event` | What the man an unmarked van lets out did with his errand, one line each: `'abduction' takes a passer-by at <tile>, <n>px from her` when the crowd gave a walker up to him, or `'abduction' takes nobody at <tile>: <why>` when none was in reach when his raised-hand second ended or none was reached in time. The first kind is also counted (`nappy-day-N-van-took-a-passer-by`). Written by the man himself through the trace he is lent, so a test reads it with no city behind it |
| `chat` | `the-event-manager` | A detention conversation started — which one, where, and how long it holds her. Written for every hold as it begins, not only for `chatting_mother`, so a redetaining door's own toll is on this line too; what it costs the meter is on the line as well, since a sleeping baby pays nothing and an awake one pays `tuning::CHAT_EXCITEMENT` |
| `checkpoint` | `the-event-manager` | A region door's toll paid — where she was held, how long, and which side she came out on. Written on release rather than on capture, since "released on the north side" is the fact a reader wants and the teleport is what makes it true. **And a door she walked through instead** — which body's line she crossed on foot, heading where, and whether the boom was up: a crossing under a raised boom that skipped the toll, detected rather than guessed (docs/EVENTS.md, "Checkpoints"), so a trace can say whether the player took the dash and a rig run can be held to never taking it. The guard's warning at a crossing, and its calling off, are lines too |
| `contact` | `resistance`, `the-cordon`, `houses`, observer | Did the player ever find the difficulty dial, and did an unseen pickup mark have to move to stay findable — where it was, and where it went; and what the day's task and the story beside it put in the street |
| `start` | observer | Where the day began — or, in the escape, which section she entered and where, and whether it was a retry after a loss |
| `route` | `rigs` | **Whether a route rig's own day fits its clock.** The rig walks her to named targets in that crate's tests; the page starts none. A target reached — elapsed day time and distance walked, and for a mark or a task the moment it is done — a re-plan when the way ahead closed or a mark moved, a target given up on as unavailable, unreachable or physically stuck (naming the tile she stood on and what held her), the calm ground she was settling on gone from under her and a calm area looked for again, and the day ending before a target was reached |
| `cross` | observer | Did the player have to cross the street, and at a zebra? |
| `road` | observer | Did they *walk down* the road rather than across it? Only written when a stretch outlasts a crossing, so the entry existing is the answer |
| `path` | observer | **Was she on the day's corridor?** A line when she leaves one strand of it for another that shares no branch (`switched routes`), and one at dusk with the share of her street time she spent on it. It is what makes *"going off the paths lets me skip events and is safer than going on the path"* a measurement rather than an argument. Time in a park or an alley is counted separately from "off it": the corridor is made of streets and the destination is not one, so folding them together would credit every won day with a long safe stretch off the paths |
| `crowd` | observer | Contact with the street: somebody she walked into, of the crowd or walking in the events, or a car that had to sound its horn at her standing in the road, with a timestamp on it |
| `calm` / `left` | observer, `facts` (the run's calendar) | Same park every day? It also says which block she settled in, so the log shows what tomorrow's plan is reacting to |
| `near` | observer | How many entities were nearby, which, and how close — the cost table as what happened to a person. And the pelican's own two: the first frame it is on screen, which may be far outside its 90px, and its lethal reach covering her, which under `--invincible` is the only line that says so |
| `closure` | observer | Are the closures a decision or scenery? |
| `run` | observer | Did running help? Against everything you route around the answer is "it made things worse", by design — but there is one kind of thing running is the *only* answer to, so a `run` immediately after a `charging_dog` telegraph is the lesson landing rather than a mistake |
| `chase` | observer | **The one encounter with a right answer, and whether she played it** — two lines per pursuit: it came for her, and how it ended. How close it actually got, how long of it she spent running, and which way it ended: it gave up, it stopped chasing, or — the man an investigating patrol car let out, whose catch is a cost rather than the end of the day — it reached her and stopped her. **A warning is not a chase** (inbox #764 in minty-lemur): a pursuer that waited for her warns for as long as she is inside its radius, and its warning is two lines of its own — it warned her, and its warning ended after so long and how close it came, in its charge, with her out of its radius, or without a charge — so the chase's two lines start at the charge. **A man a van lets out for a passer-by is not a chase**: he never comes for her, so he writes no `chase` line and his `taken` line is what he did. The page's charging counters ("The page counts visits") count a warning and a charge apart for the same reason. Without it a trace has an event being sited, four distances and a death, all of them about the **world**, when the question is about the **exchange** |
| `idle` | observer | **Standing still, and what it bought** — how long, on what ground, and what the two meters did across it. Written when the stand ends, like `cue`, because the duration is the point. Standing still emits nothing, so without this entry it shows up in a trace as a *gap between two lines* |
| `blocked` | observer | **Is she stuck, or standing on purpose?** Movement input held for about a second while she goes nowhere — the direction, how long, and where. `idle` already covers the legitimate stand-still, no direction held; without this one an immobile rig's log reads exactly like a run, and a person pressing into a blocker the game never stopped them at has no trace of having done it |
| `cue` | observer; `hints` for a thought bubble | **What was she warned about, and for how long** — the mark over her head and the screen-edge badges, each written when the span ends so the duration is on the line. A thought bubble is a `cue` line too, written as it goes up: `thought bubble: <hint> (show N)`, or `thought bubble: <hint>/<row> (show N), case <case>` for a thing she has seen (the hint and the thing's row; the case is `cross` or `keep_away`). The walk home's thought (`head_home`) is counted only once seen, so it goes up as `thought bubble: head_home (counted once seen)`. A cue is a claim about a moment, and a complaint about a cue's *timing* is invisible to a trace that writes only what was marked |
| `freeze` / `thaw` | observer | Was the day lost to noise or to the clock? Freezing is the invisible failure |
| `asleep` / `woke` | observer | How long the walk actually took, and what woke her |
| `quiet` | observer | The blackout came and the masts went off with the power — once she was far enough from the station after the sabotage, not at its door |
| `home` / `lost` | observer | The outcome, the margin, and what was around when it happened. A crying or hard-fail day's `lost` line names what ended it as `to <cause>`, the cause the page's counter folds into its loss event (`LossCause::of()`). In the escape a `lost` line also names the section and a `home` line the way out — see "The escape's log" |
| `nerve` | `facts` (the run's calendar) | Where the nerves went — which day, which act, and in a hard run's escape; the run's mode once it is chosen; the dawn a normal run keeps as its checkpoint; and the checkpoint it went back to when its last nerve was spent, from which day |
| `ending` | `facts` (the run's calendar) | How the run finished, and how long the world was actually moving to get there — the run's play ticks as a time, `m:ss.mmm` |
| `save` | `saves-and-counts`, `the-game` | When the run was written to the browser's store, and whether a day or a section was under way or it stood between days — the only record of the one thing a trace cannot otherwise see, since a closed window and a reopened one are two different runs of the game and not two lines in the same log. Followed by whether the browser kept it ("the browser kept the save", or "the browser did not keep the save" with its reason). **Deleting the save writes the same kind** — "deleted the save", then "the browser dropped the deleted save" or "the browser did not drop the deleted save"; a deletion with no save to delete writes nothing. So do a save that cannot be read and what became of a run the game made with Godot saved |
| `shot` | `frame-figures`, `the-run-log` | **A person requested a screenshot or animation burst** — where she was, what the meters read, which screen was up, and capture start/completion/refusal context. This entry records somebody observing the game |
| `page` | `the-game` (`run_log.rs`) | What did the player's browser meet that no rule of play says? A picture that did not load, one no sheet has, what the first picture is drawn from, and the fault that stopped the page before |
| `fault` | `city-making`, `the-event-manager` | Did something go wrong that the game played on after? A city no seed near the run's satisfies, a second pedestrian street that found no place, a row that calls in one nobody knows |

### Reading the meter breakdown

Several kinds carry the same readout:

```
exc 35, in 15.4/s (crowd 0.0, events 6.1), sleep 5
```

`in` is the baby's **whole** incoming rate; `crowd` and `events` are the two spatial sources.
Whatever `in` exceeds them by came from the player — running, or standing in an alley. **Printing
only the two sources is the trap**: a meter climbing on an empty street then reads as `crowd 0.0,
events 0.0`, which is true and hides that the player was doing it to themselves with the run button.
The three numbers are printed together so they always add up.

The crowd cannot be named one agent at a time. Which of the two is holding the meter up is the whole
question, and it is one subtraction.

## Raw frame traces

`?frame-trace=1` (`--frame-trace`), on a debug build, adds a recorder of its own, kept apart from the
run log and working under `--no-telemetry` too (`game/crates/frame-figures/src/trace.rs`). It samples
the pictures while she walks, after five seconds of initial play, with no RNG, gameplay changes,
per-picture printing or file writes. The page's link "Save the frames" hands it over as one JSON file,
`nappy-frame-trace-seed<seed>-<time>.json`. It is held in memory alone, so a page closed or broken
before that loses the capture. The run log's write-on-every-line policy does not apply to this
explicitly requested diagnostic file.

The clock is the page's own, read once the picture is on the card: **a CPU timestamp after the picture
is handed over, not physical display presentation/scanout or GPU time**.

**A trace needs its page seen.** A browser asks a tab nobody sees for no picture. Keep the page in view
for the whole measured interval, and read `summary.intervals` before anything else in the file.

Schema version 2 has `columns` naming the positional fields of every `samples` row, plus
`environment` and `summary`. An interval ends at its row's timestamp;
its start is the preceding row's timestamp. A zero interval anchors each new segment. Pauses,
screens and ended days break the segment, so idle time is not a hitch. Rows include the picture's
number, the run's play steps, the calls to the card, live event count, crowd count,
player position in thousandths of
a pixel, day, and the readout/graph/telemetry states. These describe coincident work; an unchanged
counter does not establish a cause or rule out unobserved work.

The buffer retains the **first 36,000 samples**. Once full it preserves those samples and increments
`dropped_after_capacity`; it does not overwrite the hitch or grow. Summaries cover retained
positive intervals only: nearest-rank p50, p95, p99 and max in milliseconds, plus counts strictly
above the 60 Hz and 30 Hz budgets. These are budget-exceeding
intervals, not a count of physically dropped display frames. A browser does not say its refresh rate,
so the refresh budget and its count are zero. `environment` holds the build, the run's seed, the size
drawn and when the file was saved.

A measure is walked by hand on a served page, `tools/game.sh serve --frame-trace --seed 4242`: `shot`
and `burst` step the page and do not time it. For a controlled trial, keep the seed, the walk and the
duration fixed; record without bursts or `--invincible`. Compare layer `4` off/on, layer `6` off/on and
telemetry off/on separately. Inspect the recorded positions to verify the walk moved. A pacing trial
does not choose shipping settings.

## Per-system frame records

`--frame-record`, or `?framerecord=1` (on a release page behind `?debug=1`), keeps **every frame's time
by system for the last few minutes of play, slow frames marked**, so a stutter on a phone can say
what it was. *(2026-10-03, inbox #510: "let's focus on recording what cause spillover in the
regular 2ms ... it seems that stuttering happens with a lot of objects on screen so influence
calculation, pathing, drawing, etc. can all be the culprit"; asked which frames, "Every frame,
slow ones marked"; asked how it gets off the phone, "Download plus readout line".)* It is its own
file, like a raw frame trace, and never part of the run log.

**A frame runs from one call of the page to the next, and every microsecond of it is
charged to exactly one bucket**, so a row's buckets add up to its `frame_usec` exactly.
The ledger (`game/crates/frame-figures/src/ledger.rs`) keeps the account. The root does the timing: it
charges the time round each part's call to that part's bucket through the `FrameTiming` the part is
handed (`game/crates/base/src/frame_timing.rs`), and no part reads a clock. Whatever was being
charged pauses while a timed system runs, so a timed system inside another is charged to itself alone.

What each bucket holds:

| Bucket | What it holds |
|---|---|
| scenery | the shades and fronts of the city laid out ahead of the picture, a piece at a time |
| crowd | the crowd's step, with the cars that make way and what the crowd orders of her |
| influence | the baby's sweep over everything that stirs it near her, and the meter's arithmetic |
| events | the events' step, the units drawn as she comes near them among it |
| unit_draw | stays 0: the units drawn as she comes near them are part of the events' step |
| cues | the choice of what gets a rim, and the badges' measuring; what lands on her is reckoned as the list is made (`draw`) |
| draw | making the list of what is drawn |
| render | laying the list out for the card and handing it over. GPU time is no part of it, and a phone's browser offers no way to measure it |
| resistance | the resistance's step, the touch of a mark and what it leads to |
| rig | a route rig's own work; 0 on the page |
| physics_tail | stays 0 |
| physics_rest | what a step did that nothing else claims: her walk, the hints, the posters, the day |
| process_rest | what a picture took outside the step that nothing else claims: the HUD, the clock, the readout |
| wait | from the end of one picture to the start of the next: not a cost. The GPU, the compositor or the browser holding the next frame back all look like idle time here |

The two rests are the remainder: what the named systems do not account for.

**A slow frame is one that ran into the next refresh: longer than one and a half display
budgets.** On a display that waits for the refresh a frame lasts one budget or two, so the half
budget of slack keeps ordinary jitter out while catching every frame that missed. A browser does
not say the screen's refresh, so the page assumes 60Hz. **A slow frame whose work took less than one
budget was held up outside it**, and is counted under `outside_callbacks` rather than under whichever
small bucket was largest.

**A page's clock is coarse.** Without cross-origin isolation the browser's clock is reduced in
precision, about 100µs in Chrome and about 1ms in Safari and Firefox, so every value in a page's
record is quantized to that step: a system's few microseconds read as 0 or as a whole step.

Each row also counts, for its frame, the physics steps, the timed entry points (`timer_calls`),
the pieces of the city laid out ahead (`jobs_scenery`), whether the frame was drawn, the calls to the
card (`draw_calls`), the crowd and live-event counts, her position, the day, the page's number of the
picture (`process_frame`), whether it is the
opening shot's (`opening_shot`), and how many of the harbor's small pictures are on the list
(`water_pictures`).

**What `draw` holds is counted, not timed.** *(2026-10-04, jolly-trout, #541: "Can we get more
granular mobile measurements or would that break up things that are currently drawn together into
separate draws? We wouldn't want that I guess"; then "Yes and let's start work on it".)* The count
adds counters and never a draw call, so `draw_calls` on the same seed reads the same with it as
without. The row counts what is put on the picture's list by kind:
`draws_crowd`, `draws_events`, `draws_halos` (the rims), `draws_scenery`, `draws_badges`
(the screen-edge badges), `draws_player` (her stroller) and `draws_other`.

**Only play, the morning and day 1's opening shot are kept**: a frame under a screen that stops the
game is timed, so the phases stay in step, but not stored. A row's `opening_shot` is 1 in a
frame of the shot (inbox #2808: "The intro camera movement is very laggy on the phone now") and 0
in play; the summary reads both together, her position in the shot's rows is where
she waits behind her door, and the row's place on the camera's way is its time from the first of them. The storage is a preallocated ring of `CAPACITY`
rows (about five minutes at 60 frames a second) that keeps the
most recent frames and counts what it overwrote; it survives a held restart, so a recording that
caught a stutter is not lost to the restart after it.

**Getting it off the device.** The page's link "Save the frames", on the title and in the pause, saves
the record through the browser's own download — a page element over the picture rather than a game
control, so a tap on it never steers her. The file is `nappy-frames-seed<seed>-<time>.json`, and the
frame in which it is made is not kept, since making it is the slowest thing in it.

The file is JSON: `columns`, `rows` (oldest first), `environment` (build, run seed, the display, scenery
and unit draw budgets, **the pixels the page draws** and when it was saved), and a `summary`. The
summary has frame
percentiles, **each again with the `rig` bucket taken out of every frame** (`frame_without_rig_p50_ms`
to `frame_without_rig_max_ms`, and `frames_over_budget` beside `frames_over_budget_without_rig`, the
frames longer than the display budget), which are equal in play. It
also has the mean of every bucket over all frames and over the slow ones, how often each
bucket was the largest cost in a slow frame, and, over every frame, how many spent more on
`unit_draw` than the unit draw budget (`unit_draw_frames_over_budget`) and the most one spent
(`unit_draw_max_ms`) — all of it again for **the slow frames in which pieces of the city were laid out
ahead and those in which none was**.

**The pixels are in the file** so a frame's cost can be read against what it drew:
`drawn_width`/`drawn_height`, the size the picture is drawn at. Under `?dpr=<x>` (a debug build or a
page with `?debug=1`) the device pixel ratio is capped to `min(the browser's ratio, x)`, and the drawn
size follows it.

**Off, nothing is recorded**: with no record asked for, what a part is handed counts nothing and reads
no clock.

**The readout carries one line for it**, beneath the frame block: the last slow frame's length and
what its work took, as `frame/work`, then its largest costs under short names (`phys` and
`proc` for the rests, `infl` for the sweep), largest first, `wait` never among them —
`slow 41.2/39.0 ms  crowd 12.3  draw 9.8  proc 6.1` — or `outside callbacks` in their place. Three
costs are shown when they fit the readout's width at its font, fewer when they do not.

**The readout's text is made anew four times a second**, not every
frame: laying about thirty lines of text each frame would be a cost in every record taken under
`?debug=1`, which the record would then measure as the game's. A slow frame is not lost to
it: the ledger keeps the last slow frame and the readout names the latest one at each refresh, the
record keeps every one, and the spike view is fed every frame.

---

## The page's start, in seconds

A page opened with `?starttimes=1` shows one line at its top with the seconds its start took, and a
button that saves them as a file. The line belongs to the page's first start and goes when that start
is over, so that it lies over no button and no meter of the day: with her first step, or at a held
restart or an ending's continue before one. It never comes again. A touch on
it anywhere but the button reaches the game under it. It is a
player's reading of their own phone: the figures are not sent or counted anywhere (the visit is
counted as any other), and nothing is kept. It needs no `?debug=1`, which would draw the readout and
change what is measured. Without the word nothing is shown and no clock is read
(`game/crates/shell/src/start_times.rs`).

Both figures are seconds of the browser's own clock since it began to open the page, not from the
game's first line, since most of the wait comes before it. The game made with Godot at `/old/` shows the
same two, so the two pages can be laid side by side:

- **The city stands**: the run's city is generated and built, and the day is not yet
  planned. It need not be in a picture yet. The figure of `/old/` holds the download of its whole
  file, pictures included; this page fetches pictures as it needs them and says in its file what was
  still to come.
- **She could walk**: the first picture drawn after which a press starts her walk with no more
  loading. The player's time on the title is not counted, nor day 1's opening shot, which starts at
  their press.

The two are measured in a private tab each, so that both start at day 1: a page that finds a save
plans the saved day, and the file does not say so.

A start that builds no city (an escape resumed in its building) shows the second figure alone. The
figures are the first start's of a page: a restart reads no clock.

The title stands before all pictures of the day are there, and they come behind it. The second
figure is the first picture from which nothing is waited for any more: all that can show up on the day is there,
or nothing has arrived for 20 s and the day begins without what is still missing. Its line comes with that
picture, and one who presses before it does not see it.

The file, `nappy-start-times-<time>.json`, holds the build, the two figures, under `still_to_come` which
sheets of pictures had not come when the city stood, what the browser says of
the download (the bytes the page's files came as, the seconds until the last
of them had arrived, and whether any came from its cache; each null where the browser does not say),
the screen's and the window's size, and the browser's own name (its user agent). Nothing about the
player or their run.

## Three constraints on the implementation

All three are non-negotiable, and the first is an invariant in the **telemetry** skill.

**It must not touch gameplay.** No RNG, no `day_rng()` stream, nothing that changes a
placement or a roll. Where a system logs a random outcome it hoists the *existing* roll into
a variable to print it; it never adds one. That hoist is a one-line edit with a way to be
catastrophically wrong — consume one extra value from a day's RNG and every event placed
after it moves — so `game/crates/the-game/src/run_log/tests.rs` walks a stretch of a day with the log
open and again without, and requires every step of the two to be the same. No test does so over a
whole day.

**It must be readable without a tool.** It is for a human deciding whether day one is too
hard. If reading it needs a script that does not exist yet, it will not get read. Hence fixed
columns, whole sentences, and no ids that have to be looked up somewhere else.

**Order is the record.** One line per thing that happened, timestamped, in the order it
happened. An aggregate can always be computed from an ordered log; the order can never be
recovered from an aggregate. A page of aggregates says a day was hard; a log says the closure
sent them north, the convoy came through at 0:48, they ran, and the park was already spoiled
when they got there. Only the second one explains anything.

Every line is written to the browser's store as it is taken from the log, after every step, because a
run that ends in a crash or a closed tab is exactly the run worth reading and a buffered log of it
would be empty.

## Who writes it

**The run log is an observer: nothing that decides anything calls it, and nothing fetches it.** The
log itself is a `Book` (`game/crates/the-run-log/src/book.rs`): the lines, the day's clock and the
attempts at each day. The root keeps it (`game/crates/the-game/src/run_log.rs`) and hands its lines to
the page and to the browser's store. Three hands write into it:

- **`session`** (`game/crates/the-run-log/src/session.rs`) writes what heads a walk, what stands there
  once it is planned, and how it ended. The root calls it as the run flow gets there, the same way for
  every walk: as a world stands it opens the walk's section (a day's or an escape section's), once all
  is placed it writes the plan lines and her `start` line, and as the day ends it writes the outcome and
  closes the section.
- **`Observer`** (`game/crates/the-run-log/src/observer.rs`) watches the walk step by step and writes
  everything that has no single point of decision. It is lent shared borrows alone.
- **Game logic writes its own account through a `RunTrace`** (`game/crates/base/src/run_trace.rs`): a
  list of lines that a part adds to and the root takes into the book. The city's making, the day's
  planners, the events, the resistance, the posters, the run's calendar, the hints and the save each
  write theirs. A caller with no log drops the list, so a test builds the part it wants and reads what
  it noted. These are the lines a decision writes at the
  point of its roll — why a placement went where it did, which way a roll fell, what a director set
  in motion — built from what is in scope there; the facts other listeners need (a nerve, a
  checkpoint, a step completed, a detention) are told as `ports::Told` values of their own, which the
  trace's lines sit beside.

---

## Adding an entry

1. Find the question it answers. If there is not one, stop — see the constraint above.
2. `trace.note("kind", text)` at the point where the thing happens, on the `RunTrace` the
   part was handed; a line about the walk itself
   goes in the `Observer`, and one about a day's or a section's start or end in `session`.
   Reuse a kind from the table above rather than inventing a synonym for one.
3. Format positions with `tile()`, directions with `compass()` and
   block purposes with `purpose()`, all of `game/crates/base/src/run_trace.rs`. Two spellings of a
   position in one log is
   two things to grep for. `compass()` writes the exact bearing in whole degrees rather than a
   word — a press sets an arbitrary unit vector, so most headings are diagonal and a four- or
   eight-word vocabulary would lose the difference between two headings a player can tell
   apart. **+y is south**, so the bearing runs clockwise from north (-y) at 0°, through east
   (+x) at 90°, south (+y) at 180° and west (-x) at 270°, the same way a real compass reads.
   `nowhere` stays for a genuinely zero vector — the absence of a direction, not a rounded one.
4. If it is a random outcome, hoist the roll — never add one — and print the roll *and* the
   threshold. `0.42 >= 0.33` is checkable; "did not fire" is not.
5. Add a row to the table above.

Anything that needs a check at every step belongs in the `Observer` and not in the gameplay
part. It exists so the invariant is easy to keep: the telemetry is not in the files
that decide things. It is asked only while a log is open, so with
telemetry off no watch runs at all.

## Snapshots

A trace says what happened; a screenshot says what it **looked like**, and the second question is
the one this project keeps having to answer with a rig. The defects no log can see are the ordinary
kind here: birds that freeze in the air, a cat drawn running backwards, a zzz a body's width off the
pram, a caret over the wrong things.

**A run takes no picture by itself**, by the player's decision of a short log. A person asks for one.

### And one a person asks for

`P` (or `F9`) hands the browser the picture as a download, where the debug view's keys are answered ("The debug view" below),
`<N><attempt suffix>-asked.png` — `001-attempt1-asked.png` — with
a `shot` entry beside it in the log. `N` is a counter rather than the day clock: under `--invincible`
the clock never moves at all, so a clock-named picture would name itself identically to every other one
taken that same day; even off that flag, two pictures inside one in-game second collided the same
way. *(2026-09-11,
playtest 56: "phot capture must use real time not game time otherwise at the end of the day all
pictures get overwritten", then "actually why not just count up the screenshot numbers?".)* It counts
from 1 for the life of the run and never resets, not even across a
retried attempt at the same day, so the counter itself cannot repeat a number. The attempt is named
on every one, including the first. **Nothing it does touches gameplay**: a capture draws nothing,
changes no state and takes no RNG.

There is no allowance and no spacing: **somebody pressing a key has
already decided this frame is worth keeping**. A cap that silently swallows the seventh press is a
tool that lies about having worked.

Two things about it that are not obvious. It works on the pause and title
screens too — the frames worth photographing by hand are disproportionately the ones where
something looks wrong and the player has just stopped the game to look at it. And the context
string is assembled by the root (`game/crates/the-game/src/debug_view.rs`) rather than by the log, for
the reason everything in this file takes what it needs as an argument: **the
telemetry asks the world no questions, so it can never be the thing that changed one.**

### Animation bursts

`B`, answered where `P` is, starts one bounded
three-second capture (`game/crates/frame-figures/src/burst.rs`). It hands the browser
`burst-<time>-001-frame-0001.png` and on, at most 36 of them,
and `burst-<time>-001-burst.json` once it is over. A browser saves no
folder, so what would be the folder's name stands before each file's. The JSON has `schema_version` 1,
`target_fps` 12, the supplied `context`, `status`, `reason`, actual `duration_seconds`, and a
`frames` array whose `elapsed_seconds` values are measured as each picture is kept. A second request
is refused while one is active; a run or day ending
the capture leaves metadata with `status: "cancelled"`. The target is not a promise
that every machine reaches 12 fps; inspect the timestamps for the achieved timing. Where nothing can
be drawn a burst is refused without fabricating images. `./tools/clip.sh <folder>` converts a burst
into `<folder>.clip.webp` beside it (`--mp4`
for an MP4 to watch), without deleting its PNGs: put the downloads in one folder and take the burst's
part off their names.

**`tools/game.sh burst FOLDER [seconds]`** takes one from a headless browser, with `--rate` and `--from`. It writes the same files, and
`burst.json` names beside each picture's `elapsed_seconds` the `step` of the game it shows. The page is stepped and not
timed (`game/README.md`), so the times are exact and no picture is late.

## The debug view

A trace and a snapshot both answer "what happened"; this answers "what does the game currently
think is true about this spot" — a field's own falloff boundary, the ground a shadow is drawn
over, and a collision body's own outline, all drawn in world space over the running game rather
than read back from a log afterwards. The layers (`game/crates/frame-figures`, joined to the page by
`game/crates/the-game/src/debug_view.rs`) ask the live
events, the crowd, the solid things and her each picture and draw
outlines from what they answer; nothing about how any of them draws itself changes. The day's routes,
the fifth layer below, answers a different question — not what the
game currently thinks is true this frame, but what it planned at the start of the day — and reads
today's tree rather than querying anything live.
The frame graph, the sixth layer below, answers a third question again — not
the ground truth and not the day's plan, but what the last 240 pictures actually cost — and is fed
each picture's length rather than querying the world at all.
The event routes, the seventh layer below, answer a fourth — where
each live event's own route runs — and ask each live event for it every picture
they are on.

Seven layers, each a number key, and the day's map on `M` ("The city grid" below), read from the raw
key. **The keys are answered by a debug build, and by the page at `/rc/` asked with `?debug=1`**: `1` to `7`, `M`, and
`P`, `F9` and `B` for pictures. Nothing else of a debug build comes with it there: the page keeps its run but for a word
that `?debug=1` opens (`layers` is one), it counts nobody (the candidate never does), and `at`, `tile`, `force`,
`pelican` and `frame-trace` stay a debug build's own. The released page answers none, whatever it is asked, and `/rc/`
asked with nothing is a player's page. A key with Control, Alt or Command is the browser's and turns
nothing; Shift alone is how she runs, so a key pressed meanwhile counts.

- **`1` fields** — every emitter's actual falloff boundary, inner and outer level, for events,
  walkers and cars alike, from the outlines `GroundShape` gives the falloff itself: a capsule
  about a stationary body's own spine, an ellipse (the emitter at one focus) about a moving one, a
  plain circle at zero speed — so its shapes are the meter's, and each is cut wherever a wall keeps
  the field from that point (`wall_between()` from where the emitter stands), asked along the outline
  in pieces of at most 8px, so
  nothing longer than a piece is drawn behind a building where the meter receives nothing.
  Only what is on screen is drawn. A flock
  draws one pair per bird, at its own position and its own velocity, rather than one for the whole
  event. Amber (`palette::MARK_COSTLY`) for a merely costly field, deep red (`palette::MARK_LETHAL`)
  for a lethal event's — the same two colours the caret already uses, so this view speaks the
  vocabulary the game already has. A car's own noise field is always amber; its strike box, which
  is what actually ends the day, is in the bounding-box layer instead.
- **`2` shadows** — the ground the shadows of the street's things, the events, the crowd, her and the
  pram are cast over. Buildings' shadows are not traced.
  The lines are traced from the list of what is drawn, and her own and the pram's from their ground
  shapes, so the layer and the shadow cannot disagree. A shadow drawn from a picture is outlined by
  that picture's box, and an oval one by its ellipse.
- **`3` bounding boxes** — every solid thing her slide is handed, so the layer cannot differ from what
  stops her: an event's obstruction, a building's
  footprint, what stands on the street, her own circle and the pram's own body. A moving car's strike
  box is drawn here too, in the lethal
  colour, because it is not a body but is exactly what ends the day on contact. Walkers and cars
  have no body of their own, and none is invented for them.
- **`4` the readout** — the seed, the meter breakdown and what the picture cost, drawn top right
  and toggled by its key as the others are: off, the text is not
  made at all. **A page opens on what a player sees**, a debug build's too: the readout comes by
  its key, by `?debug=1`
  or by `4` among the layers (`?layers=1,4,map`). **A release page carries it too when
  its address holds `?debug=1`.** The geometry layers (`1`-`3`, `5`, `7`) are gated the same way, so a
  release page's own `?debug=1&layers=1,3,5` has somewhere
  to draw (docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags") — only the
  key presses that toggle one by hand are not the released page's. Whenever `?debug=1`
  holds, a fixed "DEBUG MODE ON" note is drawn for
  the whole session and answers to nothing that would take it off again — not the `4` key, not a
  press, not the title screen — so a page reached with the flag on is
  never mistaken for the ordinary release page everyone else gets. The note carries the build
  stamp after its words and the readout's first line repeats it — the version and the commit the build
  was handed, so a screenshot of either
  says which code it is of.
  The same gate lets the page choose what the seed line itself reads: `?seed=N`
  regenerates the city from a positive integer the way
  `--seed` does, refusing `0`, a negative number, an empty value or anything else that
  is not a positive integer and drawing a fresh seed instead — a release page honours it
  only under `?debug=1`, so one nobody asked that of
  never takes a seed either.
  **`?debug=1` also opens a second, smaller
  bundle on a release page beside the readout** — `?day=`, `?invincible=1`, `?layers=`,
  `?controls=`, `?escape=1`, `?meters=`, `?chargers=`, `?daylength=`, `?blackout=1`,
  `?escapebag=`, `?buildingflashgap=`, `?framerecord=1`, `?steprate=`, `?dpr=` and the settings a run is started on
  (`?block=`, `?tile=`, `?streets-up=`, `?streets-across=`, `?house-rows=`, `?archways=`, `?roof-reach=`, `?up-the-screen=`) — so the
  snapshot key and everything that drives input, takes a picture or writes a file are the only
  things a visitor of the released page still cannot reach, except the frame record's own file, which
  reaches the visitor only through the browser's download when they tap the page's link for it
  (docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags"). The save is refused
  the moment the address actually used one of those parameters.
  A run started on other settings than the game's own names those in `set` lines beneath the seed line, and the run log in
  its second header line, `settings`.
  Directly beneath the seed line, a `skip` line names what `--skip`/`?skip=` turned off: `events` or
  `crowd`, comma-separated, any order. Each leaves that part out of the picture — it goes on being
  played — so that a screenshot taken under the flag says
  what it measured; the line is absent when nothing is skipped, and the word is honoured only under
  `?debug=1`. The frame block holds `fps`, `draws` (calls to the card), `objects` (lines on the list of
  what is drawn), `primitives` (triangles), `process` and `physics`, each a figure of the last whole
  second, then `window` (which reads `unknown`: the game is told the px its picture is drawn with and no
  others) and `drawn`. **`process` and `physics` each carry one labelled column, `worst`**: the longest
  work of one picture beside its steps, and the longest single step, neither of them a mean. Under a
  frame record a `slow`
  line follows, the last slow frame's largest costs (see "Per-system frame records"
  above).
- **`5` the day's routes** — one purple polyline per route the day's `RouteTree` offers, doorstep
  to calm area, over the centres of the cells the tree actually grew on
  (`RouteCells`, docs/DECISIONS.md M69) rather than individual tiles — the tree keeps no
  record of which tile of a multi-tile cell a route crossed. The plan it
  draws does not change until the next one is grown. Where branches share a trunk the lines
  overlap, which is the picture rather than a defect in it: sharing is what the tree is for. It is the
  same purple the day's map draws the corridor in, so the two agree on what "the corridor"
  looks like.
- **`6` the spike view** — a rolling bar graph of the last 240 pictures' own lengths
  (`game/crates/frame-figures/src/graph.rs`),
  sat directly under the readout's own block: what `process` and
  `physics` above cannot show, since both are one figure a second
  and cannot say *which* picture in that second was the long one, or what the ordinary
  pictures around it looked like. One
  bar per picture, one design pixel wide, newest at the right, in a 240 by 48 design-pixel box: height
  scaled so a 33.3ms (30fps) frame reaches the top and anything longer clips, with two thin
  reference lines at 16.7ms (labelled `60`) and 33.3ms (labelled `30`) and a third, unlabelled
  thin line at the window's own mean. A bar longer than 16.7ms is amber (`palette::MARK_COSTLY`),
  longer than 33.3ms is deep red (`palette::MARK_LETHAL`) — against the two drawn lines and never
  against the mean, so a second in which every frame is slow shows every bar as slow — the same two
  colours the caret, the badge and the `1` fields layer above already use, so this reads as the
  vocabulary the game already has rather than a third meaning for the same two colours — and every
  other bar is the readout's own text colour at half alpha. **Its own debug layer, independent of
  `4`** — *(2026-09-15, the player: "spike view should be independent of debug layer 4 it should
  be its own debug layer and turned off by default unless --spikes is set".)* It is under the
  readout's own gate, since it sits on the readout's
  layer and takes its text colour — but shown only while its own switch is on:
  off by default, on at the start when `--spikes` was given or
  `--layers` names `6`, and flipped by the `6` key from there, whatever `4` does to the readout
  beside it. **Fed only while its own layer is shown, and emptied the moment it is switched off**
  — *(2026-09-15, the player:
  "spike recording should only be on while the layer is on. that means toggling the layer twice
  will lead to a blank frame array".)* — so `6` twice leaves a blank graph that fills again only
  from that moment rather than a window that silently skipped the time it spent off.
- **`7` event routes** — every live event that has a route, drawn as one hot-pink
  polyline from where it starts to where it ends, a dot at the
  start and a square at the end, read from the event on the picture it is drawn: a dog
  walker's block, a police patrol's street, a convoy's way, the beat a pacing row folds over. An
  event that stands, or is gone, draws nothing. It answers where each event's own route runs, as
  layer `5` answers where *her* day's routes run, so a change to how a row's route is cut shows
  as a different picture. Gated as the others are,
  off by default, `--layers 7` (or `?layers=7`) starts it on, and the `7` key toggles it.

With no `--layers` flag and no
`--spikes`, a page opens with every layer off. `--layers 1,3,5,6,7` (or the page's own
`?layers=1,3,5,6,7`) sets which layers start on, so a rig screenshot
of a particular disagreement is reproducible without a keypress; a malformed entry is dropped
rather than failing the whole flag. `--spikes` starts `6` on the same way, whether or not `--layers`
also names it.

## The city grid

**A trace says where she was and cannot say what she was walking around.** Most questions asked of
a log turn out to be questions about the layout — how far the nearest calm area is, whether a
closure cut anything, which street the spine is, why a park was never reached — and answering one
from a list of tile coordinates is a thing nobody does twice.

So the debug view has the day's map, on the `M` key (`game/crates/frame-figures/src/map.rs`): one
square per tile over the screen, coloured by tile type, with the home, the calm areas, the main road,
today's closed streets, the day's routes, every event the day placed, what was built over, the way she
has walked and run since the dawn, and where she is with the way she faces, a line of words for each
colour beside it. It is as large as the screen holds, upright too, and the game goes on under it. `M`
again takes it away, and so does a tap on the map; in a menu the key does nothing. A debug build
has it, and so does the page at `/rc/` asked with `?debug=1`; the released page has none, whatever it is asked.
`--layers map` (or `?layers=map` on the page, for a phone: `/rc/?debug=1&layers=map`) starts it on, beside any of the numbers. What does not move is drawn once and kept until the
day's records, the calm areas or a placed thing's place or role change. **A run writes no map to a
file.**

- **It is the grid, not the rendered city**, so it says what the generator and the day decided rather
  than what the renderer drew.
- **Of the day, not of the run.** The lattice is fixed for a run and **what a block is is not**: an arc
  requisitions a park, a fire leaves a shell, and today's closures are down. A single map taken at
  dawn on day 1 would be a lie by day 12.
- **A mark covers as little of the ground it describes as it can** — the commonest way a debug overlay
  lies is by covering the thing that was going to
  answer the question. The calm areas are outlines and the main road two lines. What is filled is
  bounded rather than argued: the home,
  because it is a point rather than an area; a hard blocker, because there the ground *is* the mark;
  a lethal event, at nine tiles on the handful of rows a day that end it; a closed street's mouths;
  and the corridor, which is see-through. A closed tile's ground is darkened.
- It has **its own** building colour, since a building is no colour of the game's ground.
- **A precinct has no mark, and that is a correction rather than an omission.** A pedestrianised
  corridor is laid `Sidewalk` all the way across, so the map draws it as an unbroken pale
  band where every other street has a stripe of asphalt down its middle. An overlay on top of that
  repeats what the picture already says, which is the one kind of mark that can go out of date
  without anybody noticing.

### The corridor

The map also carries the day's **corridor** — `RouteTree`, the branch from the doorstep to
every calm area still worth reaching — as a **translucent violet** fill over every cell the tree
touches.

It is the one mark in the picture that is a **plan rather than a fact about the ground**, so a walk
with no routes draws none: a picture that invented
a plan when it was given none would be worse than a picture without one. It
draws the tree the city grew at dawn and grows
none of its own; the escape's city has none, since its walk is two chains and not a tree.

**Cells rather than a stroke down the middle of every street.** `RouteTree` grows on
cells (`RouteCells`), so a strand can cut a corner over a square and end at one cell of a park — a tree
made of whole streets could only ever be drawn as one, and drawing cells instead is what lets the
picture show exactly the ground a branch actually uses rather than the street it happens to run
beside.

**Every cell on the tree is drawn the same, and the fill is see-through.** Drawing a bundled street
solid white and two tiles wide puts a third of the map under a
colour that hides everything beneath it, and makes the shared trunk read as the subject of the
picture rather than as a property of it.

What that costs is a diagnostic, recorded here rather than argued away: *a picture in which nothing
is shared is a tree that has quietly become a star* is not readable at a glance from this picture.
It is asserted directly instead, by `the_ways_of_different_parks_share_ground()` in
`game/crates/routes/src/growing/tests.rs`, which is
the stronger place for it — but it is not something a person notices without looking for it.

### The hard blockers

Every street a hard blocker took has it drawn in **teal**, filled — the wall at the end of a dead
end, and the whole street a big building was built over. The two read differently by shape rather
than by colour: a dead end is a stub at one end of a street, and a landmark is a street's whole
width with solid block either side of it. That is a fill where the calm areas get an outline,
and it is not a slip: a mark that covers
the ground stops the picture answering the question it was opened for, and here the ground *is*
the mark — the tiles under it were built over, and an outline round a wall leaves the middle of it
reading as the street it used to be.

It earns a colour rather than being left to show through as building, which is invisible: a two-tile
slab of dark building inside a dark street is exactly the thing nobody spots, and **a hard blocker
nobody can find in the one picture built to check placements might as well not have been placed.**

### What the day placed

Every **sited** event is drawn where the day put it, carrying two of the things `docs/CITY.md`,
"The words for it", says about a placement:

| channel | says | values |
|---|---|---|
| colour | **role** — what it was placed *for* | wall (yellow), friction (blue), set piece (magenta), none (grey) |
| shape | **effect** — what it does to a route | lethal fills its three tiles, costly is a cross |

- **The role gets the colour because the role is the question.** A wall drawn *on* the corridor
  instead of beside it is the central defect a placement pass can have, and it is one glance to see
  here and invisible in every other tool. Reading it off a log means joining a `plan` line to a
  `near` line by hand, which is the thing nobody does twice.
- **`NONE` is deliberately the dullest thing in the picture.** It is not a fourth kind of
  placement, it is everything the day put down for a reason that is not about the route — an
  ambient playground, a scar the run left, a cat the director will site in front of her later.
- **An unplaced plan is not drawn**, and that is the honest answer rather than a gap. An
  `AheadOfPlayer` row has no position at dawn, so drawing it anywhere would be the picture
  claiming a placement nothing made.
- A **routed** event also gets a faint band along the ground it covers. It is much fainter than
  the mark, and that number was set by looking: at the mark's own strength the routes were the
  loudest thing in the picture and read as *corridor* — thin coloured lines down the middle of
  streets, which is exactly what the violet is.

### The trail

The map also carries **where she actually went**: one blended tile per sample, in a
warm colour where she was walking and a hot red where she was running.

**Sampled by distance, not by frame** — one point roughly every tile — so a fast machine and a slow one
keep the same trail and a day is a few
hundred points rather than growing with how long a frame took. It is kept since the dawn whether or not
the map shows, on a page that has one, and each try at a day begins it anew: a rewound day was not walked.
Nothing is written to the log for it: the trail is drawn, never logged, the same as the corridor.

**It has to be read *against* the corridor the day planned for her**, which is the entire value of
the picture existing — where she actually went, held next to where the day expected her to. The
trail is see-through for the same reason the corridor is: a trail solid
enough to hide the corridor underneath it would answer only half the question.

## What it deliberately does not do

- **No aggregates, no summary at the end of a run.** Both are computable from the log when
  reading it, and neither can be un-computed back into an order.
- **No per-agent crowd entries, except on contact.** A few hundred agents would bury everything
  else, so the crowd is otherwise only its share of the meter. The exception is the one thing about
  it worth a line each: a contact is something the game *decides* rather than a state to be noticed,
  so the crowd tells it (`ports::Told`) and the observer writes it down. That split is deliberate —
  the rate limiting belongs with the rest of what keeps the log readable, and the telemetry stays
  out of the file that decides things.

  Bumps are rate-limited to one line every 1.5s, and the **dropped count is printed rather
  than swallowed** — "she bumped somebody at 0:14" and "she ploughed through fourteen people
  between 0:12 and 0:14" are very different days and without the number they are the same
  line. **Horns are never dropped**: whether the carriageway is a decision or a place people
  wander into is the question the traffic exists to pose, and the horn is the last entry before a
  `lost` line when the answer is the second one.
- **No sampling of the player's position on a timer, in the log.** Where they were is
  reconstructable from the entries, and a position every half second would be a metrics dump
  wearing a log's clothes. The map's trail (see "The trail" above) is not an exception to
  this: it is sampled by distance rather than by timer, it is never written to the log, and it
  lives only in memory for the length of one day.
- **No line that only says again what something else says**, by the player's decision of a short log:
  none for what a frame cost (the page's own files hold it), for her doubling back, or for stepping off
  and onto the day's corridor (the day's share and `switched routes` stay); no `plan regions:`, which
  seed and day make again; of a thought bubble's lines only the one as it goes up; and a second
  identical `nerve` line naming the run's mode is dropped. The list is `is_left_out_of_the_log()` in
  `game/crates/base/src/run_trace.rs`.
