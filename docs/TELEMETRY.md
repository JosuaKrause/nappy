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
/nappy.josuakrause.com/".)* The export's `<head>` (`html/head_include` in `export_presets.cfg`)
loads GoatCounter's `count.js` with that site as its endpoint, and the one script carries both
kinds of hit:

- **The page visit keeps the site's sessions**, so a person reloading the page within
  GoatCounter's session window is one visitor. `count.js` counts it on load, once the tab is
  visible, under the path the head's path function gives it: the page's host and path alone,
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
  day"). `VisitCounter` passes `no_session: true` on every `count()` call, which `count.js` sends
  as the hit's `ns` parameter; each event names its own path, so the path function never touches
  one.

`josuakrause.goatcounter.com` holds only the page visits and events from before the page counted
everything on the game's own site.

The server sees the browser's user agent and derives a country from the address, as any request
does. GoatCounter sets no cookie and stores nothing on the device, which is why the page shows no
consent banner, and a visitor is never followed across days or sites. **A page carrying
`?debug=1` loads none of it**, so neither its visit nor anything played on it is counted
(PLAYTEST-132: "anything with debug doesn't get tracked"). **Nor does a build made with the channel
`rc`**: the build of `main` served at `/rc/` beside the release at the root, and the old game in Godot
served at `/old/` (`.claude/skills/committing/references/releasing.md`). The deploy hands the channel
to the action that builds each. In the game in Godot `tools/export-web.sh` takes `CHANNEL=rc`, which
takes the `count.js` script off its page, so not even its visit is counted, and bakes the channel into
the build, so the game's own gate refuses its events as well (below) and that build served anywhere
counts nothing. The page of the game in Rust is told the channel as `NAPPY_CHANNEL`, and its gate
(`game/crates/saves-and-counts/src/gate.rs`) sends nothing on a release candidate.
`count.js` itself ignores `localhost`,
private network addresses, `file:`, a page inside a frame, a prerendered page and a browser that
has opted out through GoatCounter's own `#toggle-goatcounter` (`skipgc` in its local storage), and
flags a browser driven by WebDriver as a bot, which GoatCounter does not count, so
`tools/serve-web.sh` and a phone on the same Wi-Fi count nothing. `--no-telemetry` does not reach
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
`VisitCounter` (`src/autoload/visit_counter.gd`) is a node `main` keeps under the sitting, handed
the game's `EventBus` and the page's outbox, and it only listens — every method
answers an `EventBus` signal, decides nothing, and changes nothing about play, the same "telemetry
must not touch gameplay" invariant the run log keeps. It calls the page's own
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
  once as its title is dismissed (`EventBus.run_mode_chosen`), beside that run's `nappy-run-fresh`.
  A resumed run sends neither: its mode was counted when it began.
- `nappy-day-N-began` — each day begun. A nerve-bought retry begins it again for the day it repeats.
  **A hard run also sends `nappy-day-N-began-hard`** beside it, so `began` stays every run's
  unbroken series and a normal run's count is the total less the hard one *(gentle-osprey, the
  player: "so we know how far people get in each mode", answered "Add a hard-only copy")*. A fresh
  run's first day has begun behind its title before the mode is known, so a hard run sends that
  day's copy with `nappy-mode-hard`. **Nothing else splits by mode** — *"hard mode doesn't affect
  gameplay -- only restart pacing"*.
- `nappy-checkpoint-N-from-day-M` — a normal run that spent its last nerve on day M and went back to
  checkpoint N: 1 (day 1 of the same city), 4, 8 or 12 (`EventBus.went_back_to_a_checkpoint`, from
  `RunCalendar.finish_day()`). Sent after day M's own `lost-*`.
- `nappy-day-N-won` / `nappy-day-N-lost-timeout` — a day's end that names nothing further: a win
  needs no cause and a timeout's own name already says everything about a clock that ran out.
- `nappy-day-N-lost-crying-<source>` / `nappy-day-N-lost-hard-fail-<what>` — a lost day's own name,
  one event folding in what actually did it rather than a second event beside it. The cause rides
  on the day's one end event, `EventBus.day_ended(day, result, cause, elapsed)`, which
  `DayDirector.finish_day()` emits, and `VisitCounter` folds it onto the loss kind
  (`VisitCounter`'s day-ended handler); the run log's `lost` line names the same cause off the
  same event. A hard fail names the row that struck her — `car` for the
  one that is not an event row (`EventBus.hard_fail_triggered("car_strike")`,
  `Crowd._strike()`), otherwise the row id off whichever row's own `is_lethal_at()` fired
  (`EventManager.check_hard_fails()`), hyphenated the same way every other name here is — a
  caught `charging_dog` is `lost-hard-fail-charging-dog`, the day-3 lesson's dog
  `lost-hard-fail-charging-dog-tutorial` and day 13's task guard `lost-hard-fail-task-guard` or,
  sent at her, `lost-hard-fail-task-guard-sent`; a catch by a man the unmarked van let out is
  `lost-hard-fail-abduction`, the van's (`HuntSpec.naming_its_mens_catch()`, `EventInstance.loss_cause()`), which is also
  what selects the van's loss line, while the raid's men are caught under their own rows, and the unmarked van running her over as a car that drives is `lost-hard-fail-unmarked-van`, with a car's line and not the van door's — and a pelican is `pelican` rather than
  its row's `cyclist` (`EventManager.what_struck_her()`). A crying loss names whichever source
  landed the most on her over every source's own window (`ExcitementSource.WINDOW`, 5s) at the moment she
  cried: the row id of the event that landed it (`ExcitementSource.landed()` on the event's source, grouped by
  `EventInstance.logged_name()` in `DayDirector._landed_by_group()`) — a catalogue row's, or one of the three rows met on one occasion that
  sit outside the catalogue's list, so a day cried away mostly under day 13's task guard is
  `lost-crying-task-guard`, never `lost-crying-alley-robbery`, and the lesson's dog and the task
  guard sent at her are `lost-crying-charging-dog-tutorial` and `lost-crying-task-guard-sent` —
  again `pelican` for a pelican, `crowd` for
  walkers or `traffic` for cars (`ExcitementSource.landed()` on the body's source, told apart by `CrowdAgent.is_car()`), or `self`
  for her own running and
  standing in an alley (`Baby.self_landed()`, tracked the same way with no source object of its
  own). Ties, and a window with nothing landed in it at all, pick the alphabetically first group
  present, falling back to `self` when there is none (`LossCause.of()`). A
  `LOST_CRYING`/`LOST_HARD_FAIL` day ended with no cause still sends the bare `lost-crying` /
  `lost-hard-fail` rather than nothing.
- `nappy-day-3-seen-fire` — the first frame the burning building is in sight, whether or not the
  warning for the fire engine it summons can be put up yet
  (`EventSpawner.summon_what_has_been_sighted()`): the point it stands at inside what she can see
  (`VisibleView.sees()`), so not while it is only under a covered corner in the joystick scheme.
- `nappy-day-3-fire-unmet` — a won day 3 on which the fire was never met and was lit off her path
  at dusk (`EventManager.light_what_she_never_met()`).
- `nappy-day-14-blackout` — the city goes dark, whether or not a mast was silenced
  (`Blackout._go_dark()`; `city_went_quiet` fires only when there was one to silence). The escape's
  city, dark from its first frame, sends `nappy-day-16-blackout` as it is built.
- `nappy-escape-city` — the building is behind her and the city section begins
  (`main._finish_the_section()`, as the building's day is won). Once per won attempt at the
  *building* section; a retry of the city section alone never repeats it.
- **Every charger's own charging counter**, counted on its own whatever the day does *(inbox #764 in minty-lemur,
  the player: "Dog-chased implies charge"; "Ending a day and a charging counter are not the same
  thing"; "Charging is independent of an ended day")* — `nappy-day-N-<charger>-warned`, `-chased`,
  and then exactly one of `-caught`, `-shaken`, `-outlasted` and `-ended`, for every charger
  (`VisitCounter._charger_counter_name()` names it, `EventInstance.counts_a_charge()` says which):
  - `-warned` — its warning goes up (`EventBus.pursuit_warned`), the level below the charge: a
    charger that waited for her noticing her (the dog that waits past the teaching day, the alley
    robber and the guards drawn from him, the hunting roadblock's guard), the masked man on the escape's
    stairs on the tick he comes, with his charge, since his badge was his warning, and the raised hand of the man a vehicle lets out
    and of day 13's guard set on her in her view — each once per instance — and the checkpoint
    guard's, `door-guard-warned`, each time the guard at a hut raises his hand
    from her crossing of the door's line (`CheckpointController.warn_at_the_doors()`).
  - `-chased` — its charge (`EventBus.pursuit_began`), never its warning: a waiting charger when
    its warning has run with her still inside its radius; a vehicle's man and day 13's guard in her
    view when their raised hand has been up its second; the masked man from his first tick; the
    checkpoint guard from his first frame, once the crossing's warning has run with her still
    across, at a boom or an alley's door alike; the day-3 dog, whose approach is its telegraph, and
    every charger sent from off screen, from their first frame.
  - then exactly one of `-caught` (`EventBus.pursuit_caught`, `EventInstance.report_the_catch()`):
    its charge reached her, a catch that ends the day — which also sends that day's own
    `lost-hard-fail-<row>` — or a patrol car's man stopping her, which does not; `-shaken`, she ran
    it off; `-outlasted`, its own clock ran out, its way to her was shut, or the masked man's run ended without a catch
    (`EventInstance._be_done()`, `EventInstance.has_given_up()`); or `-ended`, the day or the escape's
    section ended some other way while it was still charging — the meter at its cap, another
    thing's catch, home (`EventBus.pursuit_cut_short`, `EventManager.end_the_charges_still_running()`,
    which `DayDirector.finish_day()` asks of the city's or the building's events before the day's or
    the section's own end is sent). A charger's own `ChargeRecord` (`src/events/simulation/charge_record.gd`) is the one owner
    of that rule: every ending asks it, and the first to ask is the only one sent.

  `<charger>` is the row's own id hyphenated, as the encounter events are (`alley-robbery`,
  `roadblock`, `door-guard`, `masked-pursuer`, `robber-giving-chase`, `van-guard-giving-chase`),
  except that `charging_dog` keeps its `dog-*` names, so `dog-chased`, `dog-shaken` and
  `dog-outlasted` count what they always counted, and **day 13's task guard counts as
  `task-guard`**, waiting at his roadblock or sent from out of her view: his own rows,
  `task_guard` (`EventCatalogue.task_guard()`) and `task_guard_sent`, whose charges count as his
  (`EventDef.charges_counted_as()`), apart from every other alley robber and sent robber. A man out of a
  patrol car or the raid's hunting van counts under his row, `policeman-giving-chase` or
  `guardsman-giving-chase`, as the one a torn poster sends does. **The unmarked van's two kinds of man
  are counted apart** (`HuntSpec.counting_its_men_as()`, `EventDef.charges_counted_as()`): the man who comes for her
  counts as `van-hunter` (`-warned`, `-chased` and one of `-caught`, `-shaken`, `-outlasted`, `-ended`) and the man
  who takes a passer-by as `van-taker` (`-warned`). Neither counts under `policeman-giving-chase` or
  `guardsman-giving-chase`, so those names count the torn poster's pursuer, the patrol car's man and the raid's men.
  **The day-3 lesson's dog has its own set**, `nappy-day-3-dog-tutorial-chased`, `-caught`,
  `-shaken`, `-outlasted` and `-ended` *(PLAYTEST-141: "we need to record like dog tutorial")*, and
  does not also send the dog's: `charging_dog`'s `max_per_day` of 3 holds on day 3 for the dogs the
  director hands out (`EventDirector._met_today`), so day 3 can send up to three, and the lesson is
  the first of them, the one the run tip is shown for: a row of its own, `charging_dog_tutorial`
  (`EventCatalogue.lesson_of()`), which `EventDirector._teach_the_run()` hands out in place of
  that first dog. A dog forced with `--force charging_dog` is not the lesson. It never waits, so it
  has no `-warned`.
- `nappy-day-N-pelican-spawned` / `nappy-day-N-pelican-seen` / `nappy-day-N-pelican-excited` /
  `nappy-day-N-pelican-hit` — the one cyclist in four hundred drawn as a pelican from the run's one shared bag (a run meets at most one), as its own
  entry *(inbox #527 in [azure-tapir](playtests/2026-10-04-azure-tapir.md), the player: "when the pelican spawns, when it's on screen, and when it's
  hitting the player. it must appear as its own entry and it needs to be more granular than
  standard event telemetry")*, each once per pelican: created where its warning pointed
  (`EventManager.spawn_warned()`); its first frame properly on screen
  (`EventSpawner.report_the_pelicans_in_view()`, the same test as an encounter's `seen` below:
  80% of its drawn box visible to her, `VisibleView`); the first share of her meter its field lands, inside its 90px
  (its source's first-landing callback, `EventSpawner._ride_as_a_pelican()`); and its lethal reach, 33px, covering her
  (`EventManager.check_hard_fails()`). The cyclist's contact does those two different things to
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
  her, never the alley robber's or the robber giving chase's (`EncounterWatch` names an encounter
  by `EventInstance.logged_name()`, the row's id). `EncounterWatch` (`src/events/simulation/encounter_watch.gd`), asked once a physics frame by
  `EventManager` while a day is played — the escape's city included, as day 16, but not behind
  the title, and not in the escape's building, whose events are not an `EventManager`'s — decides
  each:
  - **What she can see** is `VisibleView.visible_share()` (`src/world/visible_view.gd`): the share of
    a world rectangle inside the camera's view, `Tuning.VIEW_HALF_EXTENT` about its centre, less, in
    the joystick scheme, the two bottom corners its controls cover — each from the screen's side to
    the far edge of its focal disc, and from its painted top down. A ring and Run share the same
    footprint, so the steering side the title chooses does not move these corners *(inbox #581, the player:
    "remove the area at the bottom left and right up to the top of the joystick circle and
    horizontal extent of the speed button ... for the other mode those rectangles *do* count")*.
    `pelican-seen` asks it too, and so does everything gameplay decides by what she can see: the
    screen-edge badge, where a thing from off screen is placed, the fire's sighting, a chalk mark's
    notice and the poster crews ("yes, everything should follow this").
  - **An encounter** is one instance's time on screen: it opens the first frame any of what is
    drawn for it is visible (`EventInstance.drawn_box()`, its own picture stretched over the run a
    spread covers) or it lands something on her from off screen, and it is over once the instance has been neither for
    `EncounterWatch.ENCOUNTER_GAP` (5s). Coming back sooner is the same encounter; a different instance is
    always another.
  - **`seen`**, at most once per encounter: the first frame `Tuning.ENCOUNTER_SEEN_SHARE` (80%) of
    the instance's drawn box is visible, so a sliver at the edge, a thing under the joystick's
    controls, its halo or its badge does not count. A row that draws nothing of its own (`playground`, `curfew_announce`) is never seen.
  - **`influenced`**, at most once per encounter, the first frame it is meaningful, the same for
    every row: `EncounterWatch.ENCOUNTER_INFLUENCE_POINTS` (10% of a full meter) landed on her within the
    encounter (its source's `ExcitementSource.landed_ever`), or it chasing her (`EventInstance.is_chasing()`), or it
    catching her or beginning a hold of her *(inbox #577, the player: "let's count chases and catches
    as influenced always")*. A catch and a hold are the game's own tests, called and not copied
    *(inbox #586 in [olive-hedgehog](playtests/2026-10-05-olive-hedgehog.md), the player: "use the real catch code")*: `EventInstance.is_lethal_at()`, so a cyclist
    or lorry still only warned or waiting, a finished row, or a pursuer within reach through a wall
    is no catch; and `CheckpointController.hold_that_would_begin()`, so a hold counts the frame it would
    start and only for the one instance that would take her in. Both are pure reads. A pursuer is
    chasing from the moment it comes for her (`EventBus.pursuit_began`), which is before she is
    within its reach, and a chase counts, so a guard with a wall between them still counts as
    influenced — through the chase, not the catch. A catch on the frame a door's release sets her
    down within reach, after that frame's watch, is told to the watch by the hard-fail check
    (`EncounterWatch.caught_by()`), so the day ending on it still sends `influenced`. A static row that
    can do none of these — a fallen tree, a skip — still sends `seen` ("the static things question was meant for telemetry. we need to record seen for
    them") and is never influenced.
  - **`influenced-unseen`** is a meaningful encounter she never saw: an influence before the
    encounter is seen waits, goes out as `influenced` the moment the instance is seen, and as
    `influenced-unseen` once the encounter is over without it (or the next day starts, under the day
    it happened on), so influenced ÷ seen counts only what she could see.
  `tools/goatcounter.sh --encounters` prints the three per event type with the ratio, overall and by
  day. `seen-fire` and `pelican-seen` above stay as they are beside these.
- `nappy-day-N-ran` — a bout of her running, sent as it begins: she runs (`Stroller.run_excess_ratio()`
  above 0, faster than walking pace) after `EncounterWatch.RUN_BOUT_GAP` (10s) or more without running, or
  for the first time in the day (`EncounterWatch`). *(misty-newt: "we can count the number of running
  excluding gaps smaller than 10s".)*
- `nappy-day-N-mark-seen` / `nappy-day-N-mark-read` / `nappy-day-N-mark-missed` — a chalk mark
  actually noticed (`ResistanceDirector._track_sight_and_reposition()`, within `SEEN_DISTANCE` and
  in sight — `VisibleView.sees()`, so not under a covered corner — for `SEEN_DWELL_SECONDS`), touched, or untouched when the day it belongs to ends. The
  mark/task split reads `ResistanceSteps.Step.is_pickup` off the resistance's own data.
- `nappy-day-N-task-done` / `nappy-day-N-task-skipped` — each perform step done, and each a day
  ended without: a perform step reached but not finished. A chalk mark sends `mark-*` above
  instead.
- `nappy-day-N-poster-torn` / `nappy-day-N-chat` / `nappy-day-N-checkpoint` — every poster torn
  (`PosterWalls._tear()`), every mother who stops her to chat, and every time a checkpoint holds
  her (`CheckpointController.check_detentions()`, once per catch).
- `nappy-day-N-van-took-a-passer-by` — each time the man an unmarked van lets out grabs a passer-by and
  walks back with them (`EventGrab`, once per take, beside the run log's `taken` line); a man who walks back
  with nobody sends nothing.
- `nappy-day-N-poster-pursuit` — a tear whose marble sends a pursuer on foot after her, beside that
  tear's own `poster-torn`, the moment his warning goes up (`EventManager.send_a_pursuer()`): one
  per pursuer sent. A marble drawn while one is still on his way or after her sends nobody and
  nothing here, and nothing is sent during the escape.
- `nappy-day-1-first-obstacle` / `nappy-day-1-first-crossing` / `nappy-day-1-park-reached` /
  `nappy-day-1-asleep` — day one's milestones, so `tools/goatcounter.sh` shows where a new player
  stops: the first event she has left behind (`EventBus.encounter_passed`: an encounter she had
  **seen**, above, that is over while the day goes on, because the instance has been out of sight
  for `EncounterWatch.ENCOUNTER_GAP` or is gone; the day ending on it is not a pass, and she may
  have turned back, so it reads "saw an event and moved on", not "got past it"), the first step onto a
  road or crossing (`EventBus.road_entered`), the first onto calm ground of any kind, park, forest,
  square, courtyard or alley (`EventBus.calm_ground_entered`), and the baby put to sleep
  (`EventBus.return_phase_started`). `DayController.tick()` emits the two ground ones as she
  steps onto the ground. Each is sent **once per attempt at day 1** — a fresh day 1, a retry after a lost day
  and a return to checkpoint day 1 each begin one (the run flow's `day_started`) — and on no other day. The last
  milestone, home, is the existing `nappy-day-1-won`. *(striped-marten, the player: "agree with the
  goat measuring", curly-moose #819.)*
- `nappy-day-2-old-park-reached` / `nappy-day-2-old-park-entered` / `nappy-day-2-dead-end` /
  `nappy-day-2-park-reached` / `nappy-day-2-asleep` — day two's milestones, the same shape as day one's,
  so `tools/goatcounter.sh` shows where a player stops on the tutorial route she walks again: she stands
  in the box of the junction where day 1 arrived at its park (`old-park-reached`, the box her way on to
  the second park starts in), on that park's ground (`old-park-entered`), in the box at the far end of
  that park's street, where the remembered way overshoots into a dead end (`dead-end`), in the second
  park (`park-reached`), and the baby is put to sleep (`asleep`, `EventBus.return_phase_started`, as day
  1's). `DayController.tick()` emits the four places as she steps into each
  (`EventBus.tutorial_place_entered`, naming a `TutorialRoute.Place`), and only on a day whose dawn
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
  city** (`DaySpec.BUILDING_DAY`, `DaySpec.CITY_DAY`), beside the escape's own names above
  *(minty-lemur #785: "telemetry should work the same also in escape both apartment and city")*:
  every `nappy-day-N-*` name in this list that can happen in a section is sent for it under its
  own number — `nappy-day-15-began` for every attempt, a retry included, and `-began-hard` beside
  it for a hard run; `nappy-day-15-won` as she walks out of the building's service exit and
  `nappy-day-16-won` as she gets out of the city; a lost section's `lost-timeout`,
  `lost-crying-<source>` or `lost-hard-fail-<what>` (`nappy-day-15-lost-hard-fail-masked-pursuer`);
  the charging counters (`nappy-day-15-masked-pursuer-warned`, `-chased`, and `-ended` for a
  charge still running when the section ends); both sections' encounters and runs, the
  building's events being the day's own `EventManager` as the city's are; the city's holds;
  and `nappy-day-16-blackout` as the escape's city is built dark. `run.header().day()`, the calendar,
  stays on day 14 for the whole escape, so `VisitCounter` names what it counts by the day of the
  walk last begun (`RunFlow.day_started`, off its spec) rather than by the calendar.
- `nappy-controls-joystick` / `nappy-controls-tap` / `nappy-controls-keys` — which button began
  the run on the title screen, or `keys` when a key did (`space` or a walking key, which begins the
  run in tap mode; the name comes from the input that began it, not the mode it falls back to),
  cheap to answer and its own small piece of "how far people get".

Every signal named above that exists purely for this page — `event_sighted`,
`event_lit_unmet`, `city_gone_dark`, `escape_city_entered`, `pursuit_warned`, `pursuit_began`,
`pursuit_caught`, `pursuit_cut_short`, `pursuit_ended`,
`resistance_mark_seen`, `player_detained`, `poster_torn`, `poster_pursuit_sent`, `passer_by_taken`, `run_mode_chosen`,
`went_back_to_a_checkpoint`, `pelican_spawned`,
`pelican_sighted`, `pelican_excited_her`, `pelican_struck_her`, `encounter_seen`,
`encounter_influenced`, `encounter_passed`, `road_entered`, `calm_ground_entered`, `tutorial_place_entered`, `run_bout_began` — is listen-only: it rolls no RNG and
changes nothing gameplay reads, and carries a doc comment on `EventBus` saying so. The day's and
the escape's own events are the run flow's facts, each emitted where it happens, and no listener is
called inline. A walk begins on the run flow (`RunFlow`), the same way for a day, an authored
scene's day and each section of the escape, each signal carrying the walk's spec: `day_started`
once the dawn is photographed and before its world stands, `world_stood` with the world as it
stands, and `day_planned` with the world once it is placed. Its end is `day_ended` on `EventBus`.
The page hears the flow's `day_started` and, on the bus, `run_begun`, `day_ended`, `escape_begun`,
`escape_city_entered`, `escape_lost` and `escape_out`, and is the only listener of `run_begun`,
`escape_begun`, `escape_city_entered`, `escape_lost` and `escape_out`. The run log (`RunSession`)
hears the flow's `world_stood` and `day_planned` and the bus's `day_ended`. The HUD hears the
flow's `day_started` alone.

**The gate is stricter than the page load's own.** An event is sent only when every one of five
things holds: the build is running on the web (the engine's `OS.get_name() == "Web"`, given
through `GoatCounterPlatform.is_on_the_web()`), it is not a debug build
(`GoatCounterPlatform.is_a_debug_build()`, in the game the engine's `OS.is_debug_build()`), its
channel is not the release candidate's (`GoatCounterPlatform.build_channel()`, in the game
`BuildInfo.exported_channel()`, the channel the export baked, read by
`BuildInfo.is_the_release_candidate()`: exactly
`rc`, which the deploy bakes into the old game it serves at `/old/`), the page was not asked for `?debug=1`
(`RunConfig.asks_for_the_readout()`, from the run's configuration `main` hands the counter at
boot — nothing is sent before then), and `window.goatcounter.count` actually exists as a callable —
`count.js` can fail to load or be blocked by the visitor's own browser, and `?debug=1` already
keeps `count.js` off the page entirely (see above), so this is belt and braces rather than a second
independent switch. The counter asks all but the `?debug=1` one of the machine through
the `GoatCounterPlatform` it is handed (`main` hands `GoatCounterPlatform.of_the_engine()`, the
engine's own answers; a suite hands a released web page's), and that one of the configuration.
`GoatCounterOutbox.may_ever_send()` decides the four that never change, and
`GoatCounterOutbox.send()` takes the last as its `present` argument, and
`tests/test_visit_counter.gd` drives the truth table through both. The same `GoatCounterOutbox` holds
the events asked for before `count.js` has loaded and counts them in order once it has, and is
handed the evaluator of the page's script; the counter is handed its outbox and its platform with
`send_through()` (`main` hands it the page's), so a test hands an outbox with a recorder and the
platform of the page it stands for, and reads the script each event sends, or that a refused event
never reached it. A missing or failing
`window.goatcounter` never raises or prints an engine error: the existence check comes first, and
the call itself sits inside the page's own `try`/`catch`.

**The new game's page (`game/`) counts on the same site, with the same names and paths**, so the numbers go on in one
line: `VisitCounter` in `saves-and-counts` sends every name above with the same fields, and its own suite holds the
names to the old game's answers. What differs is where it is switched on and one thing it adds:

- **The counter's script** is the old page's own, the same path function and the same silence under `?debug=1`.
  `tools/page-files.py` puts it into a page only where the page is built as the release (`NAPPY_CHANNEL=release`).
  The release candidate's page and one built with no channel load nothing, so neither their visit nor anything played
  on them is counted.
- **The gate of the events** is the old one's: not under `?debug=1`, not on the release candidate, not on a developer's
  build, which every page is that is not published.
- **On a page that has the counter, a game that stops is counted**, which the old game does not do, under one of these
  names:

| Count | When |
|---|---|
| `nappy-fault-<crate>-<file>-<line>` | A panic, named by where it stopped in the source and by nothing of the machine that built the page |
| `nappy-fault-trap` | The game stops with no panic |
| `nappy-fault-surface` | The browser takes the drawing surface away and does not give it back, which no place in the source is to blame for by name |

- **So is what goes wrong with what the browser keeps**, each once for as long as the page is open. The game goes on, with
  a new run where no run could be read:

| Count | When |
|---|---|
| `nappy-fault-save-not-kept` | The browser did not keep a write or a deletion of the save, which the save's symbol shows too |
| `nappy-fault-save-broken` | The page's own save is there and is no save, or holds a number no game writes |
| `nappy-fault-old-save-did-not-come` | The page looked for a run of the old game's and the browser did not say whether there is one: it has no database for the page, one of another shape, or gave no answer within five seconds |
| `nappy-fault-old-save-broken` | The old game's file is there and is no save, or holds a number no game writes |

  No old game in the browser is no fault, nor is a save of another format, which the old game drops without a word too.

**No fault is counted for a page that did not load, and its visit is**: `count.js` counts the visit on load, whatever
the program does after, so a visit is no sign that the game loaded. A panic and a lost surface are counted once the
game's first picture was asked for, and a trap once the program's start has returned, so a browser without WebGL, a
program that never ran and a surface lost before that picture count no fault.

## Where the logs are

```sh
./tools/telemetry.sh          # print the newest run
./tools/telemetry.sh -f       # follow the run happening right now
./tools/telemetry.sh -l       # list them, newest first, with size and kind
./tools/telemetry.sh -p       # say what is stale; `-p yes` deletes it
./tools/telemetry.sh 3        # print the third-newest
./tools/stats.sh              # aggregate playtest runs: days won/lost, loss causes, most-met events
```

Underneath, one folder per run in `user://telemetry/`:

```
~/Library/Application Support/Godot/app_userdata/Nappy/telemetry/   (macOS)
~/.local/share/godot/app_userdata/Nappy/telemetry/                  (Linux)
```

That is the player's folder, which the main checkout uses. A worktree made by `tools/agent-setup.sh`
has a folder of its own, `Nappy-agent-<worktree name>` directly under `~/Library/Application Support/`
(`~/.local/share/` on Linux), so `tools/telemetry.sh` and `tools/stats.sh` show that agent's runs there
and the player's from the main checkout.

The absolute path of the run's own folder is also printed to stdout at the start of every run.
Both the script and the print exist for the same reason: a trace nobody can find is a trace
nobody reads, and on macOS the directory is inside `~/Library`, which Finder hides by default.

**A run is a folder, `<day>/<run>/`, and the date and run are independently removable.**
For example:

```
user://telemetry/2026-09-03/run-205437-seed2102613802-v0.0.0-49-gdb09693-dirty/
├── run.log
├── maps/
│   ├── day01-attempt1.png
│   ├── day01-attempt1-dusk.png
│   ├── day06-attempt1.png
│   ├── day06-attempt2.png
│   └── day06-attempt2-dusk.png
├── auto/
│   └── 003-attempt1-lost_crying.png
└── asked/
    └── 004-attempt1-asked.png
```

- **`<day>`** is the calendar date the run was played (not the in-game day the log talks about),
  so a bad week of testing can be cleared with one `rm -rf` of its date folders.
- **`<run>`** is the individual run, and its name carries what a level per commit used to split
  across two folders: `run-` when a person was at the controls, `rig-` for a headless boot or
  anything driven by `--screenshot`, `--walk`, `--flee`, `--press` or `--route`; the full `HHMMSS`
  time of day the run started; the seed; and last `git describe --tags --always`'s own form — the
  nearest version tag, commits since, and the abbreviated hash the run was played on
  (`v0.0.0-49-gab12cd3`), with `-dirty` appended if the tree was not clean, the same mark as the
  log's own first line. `tools/telemetry.sh -p` compares that tail against the same `git describe`,
  by path alone, to say what is stale. The full time of day in the run's own name is the only clock
  anywhere in the path — the parent folder carries the calendar date and nothing finer — and it is
  what lets a run folder still identify itself once copied out on its own, into `docs/evidence/` or
  pasted into a message. The version goes **last**, so sorting the run folders within one `<day>`
  by name still sorts them by age, because the time leads the name.
- **`run.log` sits directly in the run's folder**, not in a subfolder of its own — it is the one
  artefact every run has, so it needs nothing to distinguish it from a sibling of its own kind.
- **The picture kinds each get their own subfolder**, so a directory listing separates them without
  anybody having to read a filename to tell which is which: `maps/` for the day pictures
  (`Telemetry.write_map`, see "The city grid" below), `auto/` for the heuristic's own screenshots
  (`Telemetry.snapshot`, see "Snapshots" below), `asked/` for a picture a person pressed a key for
  (`Telemetry.snapshot_now`), and `still/` for the one picture `--quit-when-still` ever takes
  (`StillWatch`, `src/dev/still_watch.gd`) — always named `quit-when-still.png`, since the flag
  quits the game the instant it writes it and a run can therefore never write a second one. A
  subfolder is only created the first time something is actually written into it, so a run that
  never triggers the heuristic — most of them — has no empty `auto/` sitting in it.

**The game never deletes anything under `user://telemetry/`.** *(2026-09-03: "no automatic cleanup
anymore", "the folder structure allows for easily deleting old days/commits".)* The directory grows
without bound on purpose: `<day>/<run>/` is a hierarchy built to be cut into by hand, and
clearing it — a day, one run, or everything — is a decision for whoever is looking at
the directory, not one the game makes behind them. `tools/telemetry.sh -p` (`-p yes` to actually
delete) is the one thing that still removes anything, and it does that because a person ran it.

**The version sits in the run's own folder name rather than in a folder level of its own**, because
a level per commit split a day's runs across as many folders as builds were played on it, and
listing a day did not list its runs. `-p` is what still needs to answer *which of these describes
the build in front of me*, and it does that by path alone, matching the tail of a run's own folder
name against `git describe --tags --always`, computed once at the top of the script: it treats a
run on another version, or one too short to have been a run, as stale, never touches the newest,
and prints what it would delete unless told `yes`.

**One sitting is often several runs, and that is correct.** Both `R` on the pause screen and a
finished run restart the game, which reloads the scene and opens a new run folder — so a folder is
one *run*, not one session.

**It is on by default.** `-- --no-telemetry` turns it off. A trace behind a flag is a trace
the person playtesting has to remember to turn on, which means the interesting run is the one
that was not recorded.

**`--spikes` is off by default, unlike the log itself.** *(2026-09-14, the player, on the log's
own `spike` line: "spike line sounds good"; "make that toggleable separately though since it can
be quite noisy".)* A slow machine can turn one line a second into a permanent fixture of the log,
so it stays behind its own dev flag rather than being folded into telemetry's own default — see
"What a frame cost" below.

**It is off by default on a web export**, and the page's own `?telemetry=1` query parameter is the
one way to turn it on there — but only in a **debug** web export. `_web_override_requested()` is
gated behind the debug build (`RunConfig.is_debug_build()`) like every other developer flag, and reads
the query the run read at boot (`RunConfig.page_query_string()`): a
release build — the one `.github/workflows/deploy.yml` publishes — answers nothing here regardless
of the query string, and a debug build — the one `tools/serve-web.sh` exports and serves locally —
answers immediately. `user://` on the web is still a stranger's browser storage rather than a
developer's disk, so the override is for watching what a run does while sitting at that browser,
not for collecting anything back afterwards — there is still no `tools/telemetry.sh` to point at
it. `Telemetry.begin_run()` checks `OS.has_feature("web")` and the query parameter itself and does
nothing on that platform without it — the one caller cannot forget the check because there is only
one place it is made.

## The new game's log

The game in Rust (`game/`) writes its log line for line as described here, with less in it, by the player's
decision. A sentence elsewhere in this document about one of these is about the old game alone.

- **No picture is taken by itself**: none at a chase, at the red mark or at a lost day, so there is no
  allowance and no spacing. The picture a person asks for by key stays.
- **No day map** is drawn.
- **These lines are not written**: `frame` and `spike` (the page's own figures file holds what a frame cost),
  `texture`, `turn`, the two `path` lines of stepping off and onto the corridor (the day's share and
  `switched routes` stay), `plan regions:`, `plan hint shows left:`, a thought bubble's `obsolete`, `seen` and
  `taken down`, `replaced` or `withheld` lines (the line as it goes up stays), and the second of two
  identical `nerve` lines that name the run's mode.
- **Two kinds of line are its own, `page` and `fault`** (their rows stand under "The entry kinds"): what the page alone
  knows, and what the old game printed as an engine error or warning and played on after.
- **A page keeps the runs in the browser's store**, at most 500,000 characters, the oldest run going first.
- **The release candidate's page, and one built with no channel, logs without being asked**, since it is there to be
  tried, and its link "Save the log", on the title and in the pause, hands the log over as a file; where the game has
  stopped on a fault there is no link, and the log is had on the title after going on. The release's page logs nobody.

The list of lines left out is `is_left_out_of_the_log()` in `game/crates/base/src/run_trace.rs`.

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
   3.5  turn     doubled back 46°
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

`version v0.0.0-49-gab12cd3-dirty` is `git describe --tags --always`, run at startup: the nearest
version tag, how many commits since, and the abbreviated hash the run was played on, with `-dirty`
appended if the working tree was not clean. Without it a trace cannot be checked against anything:
"day one was brutal" is only a finding if the code that produced it can be got back, and naming the
tag as well as the hash says which release this is close to without a `git log` to find out. A
dirty tree is marked rather than hidden, because it means the log describes something that no
commit reproduces — the reading is still useful, it just cannot be replayed by checking a commit
out. Asked of `git` at runtime; an exported build has no repository to ask and records `unknown`.

### The day header

`run seed` is what the player asked for; `city seed` is what the generator settled on.
`CityGenerator.generate()` retries with `seed + 1` when a layout fails its guarantees, so the
run seed alone does **not** reproduce a city and both have to be written down.

### The escape's header

Each of the escape's two sections — the run's own ending, and `--start-escape` — is a day of its
own and heads its section the way a day does, under its own day number (15 the building, 16 the
city) with its own words where a day has its act and its city seed:
`Telemetry.begin_section()` writes `day 15 Escape the building  run seed N  length Ns`, appending
`invincible` on the same terms the day header does. Every attempt opens its own, a retry included,
and counts an attempt the way a day's does, so a retried section's lines are timed from its own
start and its pictures carry its attempt. **It has to open a section or the log cannot say when
anything happened**: the timestamp column only moves while one is open.

A run that reaches the escape from its own day 14 keeps writing the log it already has, rather
than opening a second directory for one run: the handover passes through a scene reload and
`Telemetry` lives under the sitting, which `main` parks at the tree's root, so the log outlives it.
A cold launch straight into a section — the flag, or a game closed in one and opened again — has
no log yet and opens one.

The clock is pushed by the same `TelemetryObserver` a day has, off the day's own clock — the one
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

A section is watched exactly as a day is: `TelemetryObserver.setup()` hands it the day's own
`DayController` once a boot, `RunSession` hands it each walk's world as it stands
(`TelemetryObserver.watch()`, off `RunFlow.world_stood`, which carries the world), its `start` line
is written once the walk is placed (`TelemetryObserver.start()`, off `RunFlow.day_planned`), and a
section ends on `day_ended`, as a day does. The events are read from
an `EventManager` either way, the building's in the
building and the city's outside it, so these read a section exactly as they read a
day: `start`, `near`, `chase`, `cue` (the mark over her head and the screen-edge badges), `freeze` /
`thaw`, `asleep` / `woke`, `run`, `idle`, `blocked`, `turn`, `frame` and `spike`, and in the city
section `cross`, `road` and `calm` / `left` as well — the calm ground a chain passes through is
where she settles the baby again. A place on a line in the building is the building's own tile
grid, which is not the city's.

**A lost section is the line a lost day writes**, with the section in it: the result, the section,
how far into its clock, `to <cause>`, the reason, the meter breakdown and what was nearest. The
retry then opens its own section under the same day's header, and its `start` line says
`restarted`, stamped `0.0` because the retry has a fresh clock. The automatic-snapshot schedule
(`TelemetryShots.PER_DAY`, `TelemetryShots.SPACING` — see "Snapshots" below) restarts with that section, the
same clean slate a day's own retry gets, so a retried section is not left with its whole allowance
already spent by the attempt that was lost. Walking out of the building is a `home` line, `out of
the building, 42.1s to spare`, and getting out of the city one with the way out, `escaped by the
tunnel, 42.1s to spare`, written before the run's own `ending` line.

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
- The dawn and dusk maps in the building — it has no city map to draw them on, so the observer
  keeps no trail and no met events there. The city section writes both, `day16-attempt1.png` and
  its `-dusk` twin, with no corridor, since its walk is two chains and not a day's tree.

### `--invincible`

`--invincible` (or the page's own `?invincible=1`, which also reaches a release page behind
`?debug=1` — docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags") is
`DevFlags`' own developer flag, gated behind `DevFlags.live_debug_requested()` rather than
`enabled()` alone, and listed in README.md's "Dev flags" table. Under it, `DayController._ignores_loss()` is the one
predicate all three losing results — crying, a hard fail, the clock reaching zero — consult before
ending the day, so none of them do; a won day still ends normally. **It also stands the day clock
and the excitement meter still**, rather than letting the day run its noisy, darkening course with
nothing able to end it: `DayController.tick()` skips the countdown outright, so
`fraction_remaining()` — and the light it drives — stays wherever the day started, and `Baby.
_update_excitement()` never adds to the meter, though decay may still run it down. *(2026-09-11,
overturning the flag's own first build the same evening, [PLAYTEST-57](playtests/PLAYTEST-57.md):
"when invincible the timer should never go down and excitement should never go up. this is just
noisy flashing of alarms and the day gets dark.")* The day header notes the flag itself the same
way it notes the seed, appended once when the day opens rather than as a per-frame entry —
`day 6  act 2  run seed 4242  city seed 4242  length 180.0s  invincible, clock stands still (every line
reads 0.0)` — so a log from an invincible day is recognisable without reading a single `lost` or
`nerve` line that never comes. **The time column of such a log reads 0.0 on every line, a `--route` walk's
included**: the log's clock is a mirror of the day's (`Telemetry.set_clock()`, fed by `TelemetryObserver`),
there is one clock in the game, and under the flag it never moves, so the column carries no time and
the order of the lines is all there is. A `route` line's own `(day time)` figure is the rig's clock and
does move (`RouteRig._elapsed()`).
The HUD's own debug header (`hud.gd`'s `_refresh_header()`) appends `INVINCIBLE` for the same
reason, so no capture from such a run is mistaken for one where a loss meant anything.

### `--no-focus-pause`

The game pauses itself, the same way the `pause` action does, the moment
`NOTIFICATION_APPLICATION_FOCUS_OUT` or `NOTIFICATION_APPLICATION_PAUSED` reaches the game
(`ReturnWindow`, `src/ui/return_window.gd`, which hands it to `main`'s pause) — the
window losing focus, a browser tab backgrounding, or a phone sending the app away. A rig's window
usually opens with no focus to lose in the first place, so left alone this would hand every rig a
picture of the pause screen rather than the day it was sent to capture.

`--no-focus-pause` (or the page's own `?nofocuspause=1`, a debug web build only) turns that off —
`DevFlags`' own developer flag, gated behind `DevFlags.enabled()` like every other one, listed in
README.md's "Dev flags" table. **`--screenshot` implies it without being told to**, so
`tools/shot.sh` and every existing capture command keep working unchanged; the flag by itself is
what a `tools/run.sh` session with no screenshot needs, since that rig has the same unfocused
window and nothing else here would cover it.

### `--no-save`

The run is saved implicitly when a day starts being played and when the day brief or the
end-of-day message comes up — see `docs/MECHANICS.md`, "Saving and resuming". `GameSave._uses_save()` is the one gate every read and
write goes through, and it already refuses a headless run and any run carrying a dev flag, since
the main checkout and any worktree not made by `tools/agent-setup.sh` use the player's `user://`,
and none of those runs may land in or overwrite the player's own save (an agent's worktree has a
`user://` of its own).

`--no-save` (or the page's own `?nosave=1`, a debug web build only) says the same thing for a
flagless `tools/run.sh` session, which carries no other flag for `_uses_save()` to refuse on —
`DevFlags`' own developer flag, gated behind `DevFlags.enabled()` like every other one, listed in
README.md's "Dev flags" table.

---

## What is recorded, and what is not

**A run is deterministic from a seed, so most of what the game decides is already
recomputable and recording it would be noise.** The line is drawn at what the code cannot get
back.

| Record | Do not record |
| --- | --- |
| The seed the generator actually used, and the version it ran on | The city layout, block purposes, building rects — recomputable from that seed |
| **Random outcomes that branch the run**: a one-shot that was owed her walk and the day it fired; which block arc advanced and what caused it; the alley trap roll; the scar an event left | Falloff curves, meter rates, event intensities and radii — they are in `Tuning` and the catalogue |
| What the player did, in order: where they went, when they turned back, when they ran, when they crossed a road | Derived aggregates — the circling ratio, total distance. Computable when reading, and a reading aid at best |
| What the world did to them: what came within range and how close, when sleep froze and what was near, which closure they saw | Which tiles are calm, which streets exist — recomputable |
| The outcome and its cause: result, elapsed, margin, what was nearby at the moment of a loss, which nerve went and on which day | — |

**Spoiling is the one place a rule was tempted to read this file, and it does not.** The city
remembers which calm block the baby actually went to sleep in and spoils it the next day — which is
exactly what the `calm` entries say. Reading them back is the smaller change and it breaks the
invariant in the loudest possible way: the game would play differently with `--no-telemetry`. So
the run's `SettledState` is its own run-scoped record, written by `DayController` at the moment she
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
four hundred drawn as a pelican (`EventInstance.logged_name()`), from the badge its warning puts up
(`cue`), through the line it is created on (`ahead`), to every `near`, `cue` and `lost` line after
*(inbox #527 in [azure-tapir](playtests/2026-10-04-azure-tapir.md), the player: "logs should be correctly identifying it from the beginning")*. Its roll
is made as the warning goes up, so the first line already knows.

| Kind | Written by | Answers |
| --- | --- | --- |
| `plan` | `RunSession`, `main.gd`, `City`, `ClosurePlanner`, `EventScheduler`, the dawn's phases (`DawnPhase`), `HintWatch` | What today is: what is shut, where the calm is, what the dawn placed and the units drawn as the day starts (each unit draws as she comes near it, so the dusk map shows what the walk drew), and the region wall's own shape — how many boundary segments, walls and doors, and which regions hold calm; and, on the escape's city, how many marbles its bag drew for how many rows; and, as every city walk starts (the escape's building writes none), how many shows each thought-bubble hint has left (`hint shows left: turn_back 3, back_to_route every time, use_zebra 3, ...`, `HintWatch.begin_walk()`, in the order the hints rank: a count for a hint that shows a few times a run, `every time` for the wrong-way hint, and for a thing seen the rows and cases already shown, `walk_wide spent dog_walker 1, ...` or `spent none`), so a day 2 whose bubble stayed down is read against what day 1 spent |
| `roll` | the dawn's phases (`DawnPhase`), `ResistanceDirector`, `PosterWalls`, `EventManager` | Which way a run-branching roll went, with the number and the threshold — and, for a one-shot, that the day owes it her walk (none is rolled for). A torn poster's marble is one: which marble the tear drew and how many are left in the bag, and, on a pursuit marble, who was sent after her, from where and whether with a clear run at her as he was created (that no start has an open way at her yet, so he is owed, is an `ahead` line). So is the bag day 6's, day 7's or day 11's mark rigs her route with: which marbles the next events on it are drawn from |
| `arc` | `CityState` | Which block became something else, and what caused it |
| `scar` | `EventManager`, `PosterWalls` | Where the city stopped being recomputable — a scar an event left, a crew starting and finishing a wall, a poster she tore down — and, at each dawn that stands any, how many of the resistance's tags stand on the walls, which follows the tasks she did |
| `ahead` | `EventManager` | Where the director put something from her own walk and where she was standing: a run across her line, a row down her line at the moment its warning is over and it is created, a dog walker or a patrol the director sends ahead of her as it is created, a convoy it sends down the road beside her at the moment its warning is over and it is created, from ahead of her, and how far up the road, day 3's fire sited or moved on the branch she is walking, a place a marble from her route's bag put on it (the mast after day 11's mark, laid past the streaming band; the man shouting after day 6's mark and the van after day 7's, laid just ahead of her), and how far ahead of her, a sent pursuer with no open way at her from out of her sight, once, as he is first owed, the men a vehicle let out where it stopped for her — the investigating patrol's one, the unmarked van's one or a hunting van's two, where it stood, how far from her, and who got out (ending ` for a passer-by` where his catch is not hers to end the day by, ` for her` where it ends the day) (`EventsAhead.let_the_officers_out()`) — or — on a day she won without it ever entering the world — where it was lit at dusk instead, a line that ends with what her walk waited on (`reason xN; ...`, the reasons `WalkSiting.waits()` counts, or "nothing"); and a unit drawn on a tick of the clock beyond the stream radius with its draw not ready (`EventsAhead.draw_what_comes_near()`): its name, whether its draw was under way, not begun, or worked out and stale, and how far from her, so a walk's frame record of a whole draw in the `unit_draw` bucket says which unit it was and why it was not ready. The only record of a placement no seed reproduces, since it depends on the route she took |
| `taken` | `EventGrab` | What the man an unmarked van lets out did with his errand, one line each: `'abduction' takes a passer-by at <tile>, <n>px from her` when the crowd gave a walker up to him, or `'abduction' takes nobody at <tile>: <why>` when none was in reach when his raised-hand second ended or none was reached in time. The first kind is also counted (`nappy-day-N-van-took-a-passer-by`). Written by the man himself through the run's trace (`EventSurroundings.trace()`), so a data-level rig reads it with no city behind it |
| `chat` | `EventManager` | A detention conversation started — which one, where, and how long it holds her. Written whenever `detains_for()` fires, not only for `chatting_mother`, so a redetaining door's own toll is on this line too; what it costs the meter is on the line as well, since a sleeping baby pays nothing and an awake one pays `Tuning.CHAT_EXCITEMENT` |
| `checkpoint` | `EventManager` | A region door's toll paid — where she was held, how long, and which side she came out on. Written on release rather than on capture, since "released on the north side" is the fact a reader wants and the teleport is what makes it true. **And a door she walked through instead** — which body's line she crossed on foot, heading where, and whether the boom was up: a crossing under a raised boom that skipped the toll, detected rather than guessed (docs/EVENTS.md, "Checkpoints"), so a trace can say whether the player took the dash and a rig run can be held to never taking it |
| `contact` | `ResistanceDirector`, observer | Did the player ever find the difficulty dial, and did an unseen pickup mark have to move to stay findable — where it was, and where it went |
| `start` | observer | Where the day began — or, in the escape, which section she entered and where, and whether it was a retry after a loss |
| `route` | `RouteRig`, `BuildingWalker` | **Under `--route` only: whether the rig's own day fits its clock.** The building's walk out (`BuildingWalker`): how many legs the way out has, or that there is none, and how the section ended. A target reached — elapsed day time and distance walked, and for a mark or a task the moment the director records it done — a re-plan when the way ahead closed or a mark moved, a target given up on as unavailable, unreachable or physically stuck (an unreachable one met mid-leg names the tile she stood on; a stuck one names that tile and what held her: an event row, a wall's tile type, a closure, a hold, or nothing solid, which is the crowd), the calm ground she was settling on gone from under her and a calm area looked for again, and the day ending before a target was reached — under `--invincible`, which stands the day's clock still, that is the rig's own clock passing the day's length |
| `spawn` | `DevRig` | **`--spawn event:<id>` refusing a row the day's plan never holds a position for** — one sited from her walk instead (`cat_dash`, `cyclist`, `loose_dog`, a taught-day `charging_dog`, day 3's `burning_building`) — with the row's id and why, alongside the same refusal on `stderr` |
| `cross` | observer | Did the player have to cross the street, and at a zebra? |
| `road` | observer | Did they *walk down* the road rather than across it? Only written when a stretch outlasts a crossing, so the entry existing is the answer |
| `path` | observer | **Was she on the day's corridor?** A line each way as she crosses on or off it, and one at dusk with the share of her street time she spent on it. It is what makes *"going off the paths lets me skip events and is safer than going on the path"* a measurement rather than an argument. Time in a park or an alley is counted separately from "off it": the corridor is made of streets and the destination is not one, so folding them together would credit every won day with a long safe stretch off the paths |
| `crowd` | `Crowd`, `EventInstance` → observer | Contact with the street: somebody she walked into, of the crowd or walking in the events, or a car that had to sound its horn at her standing in the road, with a timestamp on it |
| `calm` / `left` | observer, the run's calendar (`RunCalendar`) | Same park every day? It also says which block she settled in, so the log shows what tomorrow's plan is reacting to |
| `near` | observer | How many entities were nearby, which, and how close — the cost table as what happened to a person. And the pelican's own two: the first frame it is on screen, which may be far outside its 90px, and its lethal reach covering her, which under `--invincible` is the only line that says so |
| `closure` | observer | Are the closures a decision or scenery? |
| `turn` | observer | Did the player double back — and was it because of a barrier they had just seen? **Watched once a physics tick, never once a drawn frame** (`TelemetryObserver._physics_process()`, after her step and the day's tick): the heading it reads, the hold and commit times it counts and the second it is stamped with are the ticks', so two runs of one day write the same `turn` lines whatever their frame rates, and a run log is compared line for line without filtering them out |
| `run` | observer | Did running help? Against everything you route around the answer is "it made things worse", by design — but there is one kind of thing running is the *only* answer to, so a `run` immediately after a `charging_dog` telegraph is the lesson landing rather than a mistake |
| `chase` | observer | **The one encounter with a right answer, and whether she played it** — two lines per pursuit: it came for her, and how it ended. How close it actually got, how long of it she spent running, and which way it ended: it gave up, it stopped chasing, or — the man an investigating patrol car let out, whose catch is a cost rather than the end of the day — it reached her and stopped her. **A warning is not a chase** (inbox #764 in minty-lemur): a pursuer that waited for her warns for as long as she is inside its radius (`EventInstance.warns_by_radius()`), and its warning is two lines of its own — it warned her, and its warning ended after so long and how close it came, in its charge, with her out of its radius, or without a charge — so the chase's two lines start at the charge. **A man a van lets out for a passer-by is not a chase**: he never comes for her, so he writes no `chase` line and his `taken` line is what he did. The page's charging counters ("The page counts visits") count a warning and a charge apart for the same reason. Without it a trace has an event being sited, four distances and a death, all of them about the **world**, when the question is about the **exchange** |
| `idle` | observer | **Standing still, and what it bought** — how long, on what ground, and what the two meters did across it. Written when the stand ends, like `cue`, because the duration is the point. Standing still emits nothing, so without this entry it shows up in a trace as a *gap between two lines* |
| `blocked` | observer | **Is she stuck, or standing on purpose?** Movement input held for about a second while she goes nowhere — the direction, how long, and where. `idle` already covers the legitimate stand-still, no direction held; without this one an immobile rig's log reads exactly like a run, and a person pressing into a blocker the engine never stopped them at has no trace of having done it |
| `cue` | observer; `HintWatch` for a thought bubble | **What was she warned about, and for how long** — the mark over her head and the screen-edge badges, each written when the span ends so the duration is on the line. A thought bubble going up (`HintWatch`, through the run's trace, written when it goes up) is a `cue` line too: `thought bubble: <hint> (show N)`, or `thought bubble: <hint>/<row> (show N), case <case>` for a thing she has seen (the hint and the thing's row; the case is `cross` or `keep_away`). A bubble that becomes obsolete (she already does what it asks, or its arrow is untrue) says so when its second begins: `thought bubble: <hint> obsolete after 1.84 s`, the seconds it had stood; it goes a second later and fades out over its last 0.4 s, which writes nothing. A bubble that had not stood long enough to read when a higher hint replaced it, or when it became obsolete (judged at that moment), gives its show back and says so in a `cue` line: `thought bubble: <hint> replaced after 0.07 s, its show given back` (or `taken down after`, or `withheld after` for one that waited under the exclamation mark and could no longer go up). The walk home's thought (`head_home`) is counted only once seen, so it writes three other forms: `thought bubble: head_home (counted once seen)` as it goes up, `thought bubble: head_home seen (show 1)` once it has stood a second, and, replaced, taken down or withheld before that, the lines above ending `, not counted` in place of `, its show given back`. A cue is a claim about a moment, and a complaint about a cue's *timing* is invisible to a trace that writes only what was marked |
| `frame` | observer | **What the frames cost on the device this was played on** — once a second, the frame rate, the worst single frame in that second, the draw calls, renderable objects and primitives the renderer was handed, and the milliseconds spent in `_process` and `_physics_process`. The one entry that is about the machine rather than about the day, and the only way a session played on a phone or on the web page can be read back at all. See "What a frame cost" below |
| `spike` | observer | **Under `--spikes` only: which frame in the second ran past twice the mean of the frames before it, and what the game did in it.** The frame's own length and that mean, in milliseconds, followed by what changed since the previous frame — her tile or the count of live event instances — or "nothing else changed that frame" when neither did. At most one line a second, the worst of that second if more than one frame qualified. See "What a frame cost" below |
| `texture` | `AtlasLibrary`, `GroundLayers` | **When a baked page arrived, when it went, and what each cost** — two lines per page, `atlas page 'ui' loaded in the startup: 1.4 ms, 262 x 392` when it is read from disk and `atlas page 'father' released after 31.7 s: 366 x 242` when the last reference drops it. The load line names the moment it happened in — `startup`, `day brief`, `escape`, or `OUTSIDE` for a read with no loading window open, which is also an engine error — and the release line says how long the page was resident. **One line each per page, not per call**: an `acquire()` of a page already resident reads nothing and a release above the last frees nothing, so neither writes. The ground's own sheet adds a third shape, `ground composed: …`, with how many sources it covers, how many distinct pictures those are, its pixel size and what the whole build cost. Together they are what say whether a picture was there before it was drawn rather than arriving in the frame that wanted it |
| `freeze` / `thaw` | observer | Was the day lost to noise or to the clock? Freezing is the invisible failure |
| `asleep` / `woke` | observer | How long the walk actually took, and what woke her |
| `quiet` | observer | The blackout came and the masts went off with the power — once she was far enough from the station after the sabotage, not at its door |
| `home` / `lost` | observer | The outcome, the margin, and what was around when it happened. A crying or hard-fail day's `lost` line names what ended it as `to <cause>`, the cause the page's counter folds into its loss event (`DayDirector.loss_cause()`, `LossCause.of()`). In the escape a `lost` line also names the section and a `home` line the way out — see "The escape's log" |
| `nerve` | the run's calendar (`RunCalendar`) | Where the nerves went — which day, which act, and in a hard run's escape; the run's mode once it is chosen; the dawn a normal run keeps as its checkpoint; and the checkpoint it went back to when its last nerve was spent, from which day |
| `ending` | the run's calendar (`RunCalendar`) | How the run finished, and how long the world was actually moving to get there — `run.header().play_seconds()`, the run's play ticks in seconds, formatted `%d:%02d.%03d` |
| `save` | `GameSave` | When the run was written to disk, and whether a day was under way at the time — the only record of the one thing a trace cannot otherwise see, since a closed window and a reopened one are two different runs of the game and not two lines in the same log. Followed by whether the save was kept: on the web, a line when the browser's IndexedDB copy is confirmed ("the browser kept the save") or not ("the browser did not keep the save", with the browser's own error or the timeout); anywhere, a line when the save could not be kept at all ("the save was not kept": the file could not be written, or the page's storage was refused at boot). **Deleting the save file writes the same kind** — "deleted the save" when the file was removed, then on the web "the browser dropped the deleted save" or "the browser did not drop the deleted save" (with the browser's own error or the timeout), and "the deletion was not kept" when the file could not be removed or the page's storage was refused at boot; a deletion with no file to delete writes nothing. A held restart logs its deletion's first line, because it deletes the save before the run log closes; a web deletion's later answer is logged only if a log is open when it arrives, so it may land in the next run's log after the reload |
| `shot` | `RunSession`, `Telemetry` | **A person requested a screenshot or animation burst** — where she was, what the meters read, which screen was up, and capture start/completion/refusal context. This entry records somebody observing the game |
| `still` | `StillWatch` | **`--quit-when-still` fired** — she moved once, then held within a few pixels of one spot for the given time. Excludes any frame she is detained (`Stroller.is_detained()`, every `detains_for()` row), a checkpoint hold that outlives the input lock (`CheckpointController.door_holding_her_at()`), or the signalled junction nearest her among those visible on screen showing her red on the main road's own light (`StillWatch.facing_a_red_light()`) — wherever on screen she herself is standing, since a mother who is really stuck is still stuck once the light turns green and the watch catches her then. A held frame restarts the count rather than freezing it, so it cannot fire the instant she is released. Her tile and the nearest live event or vehicle, so the picture that follows has a reason attached to it rather than only a place |
| `page` | the new game alone: the root's run log (`RunLog`, the-game) | What did the player's browser meet that no rule of play says? A picture that did not load, one no sheet has, what the first picture is drawn from, and the fault that stopped the page before |
| `fault` | the new game alone: the city's making (`city-making`), the event manager | Did something go wrong that the game played on after? What the old game printed as an engine error or warning: a city no seed near the run's satisfies, a second pedestrian street that found no place, a row that calls in one nobody knows |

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

### What a frame cost

The `frame` entry, once a second, written by the observer's `FrameWatch`
(`src/telemetry/frame_watch.gd`), which the observer hands each frame's real length, read
off the machine's clock since a frame's own delta leaves out the ticks a slow frame does not catch up
on (`docs/ARCHITECTURE.md`, "A device that falls behind"); a pause is no frame:

```
  12.0  frame    fps 118, worst frame 22.4ms, draws 342, objects 351, primitives 4120, process 4.21ms, physics 0.83ms
```

**It is the one entry about the device rather than about the day**, and it is there because the
device a run is played on is usually not the device it can be read on. *(2026-09-13: "I played a
few sessions on mobile. It is a bit laggy now.")* A phone has no readout anybody can photograph and
no profiler to attach, and neither does an ordinary web page — `?debug=1` puts one on the page
itself (see "The debug view" below), but nothing reaches a phone's own screenshot tooling, so a
phone session's numbers still only ever go on the line.

**A frame rate on its own cannot say where the frame went**, which is why the other six fields are
beside it. `draws` is the call count the renderer issued — the number an atlas moves, since only
consecutive draws sharing a texture are batched and a sprite drawn from its own texture is a call
of its own. `objects` is the renderable items submitted and `primitives` the triangles and lines
in them, and the pair separates *many small sprites* from *a few large fills*: a frame heavy in
primitives and light in pixels is a geometry problem, and the reverse is a fill-rate one — the
second being exactly the cost a desktop measurement cannot see on a phone's own screen. `process`
and `physics` are the two loop times, held apart rather than summed because they are fixed by
different things, and together they say how much of the frame never reached the renderer at all.
**Both are already the worst interval of the previous second, not a per-frame reading** — the
engine keeps the longest `_process` interval and the longest physics tick it saw across the
second and hands each over once a second, replacing the last (`docs/DECISIONS.md`, M138, what the
readout's `process` and `physics` lines measure); the `process` interval runs from the start of
`_process` through the rendering server's own `sync()` and `draw()`, so it carries the render
submit. `worst frame` (the observer's own longest time from one `_process` to the next over the same second) and
`process` (the engine's own worst interval, render submit included) are therefore two readings of
the same hitch from two sides, and read close together whenever the render submit is not where
the second's cost fell.

**The physics tick runs thirty times a second, so `physics`'s own reading is milliseconds per
tick**, not per frame — a frame drawn at thirty or more fps carries one tick, and a slower one can
carry two, so `physics` and `process` are not directly comparable the way two frame-rate figures
would be.

**`worst frame` is the longest single frame in that second, not an average of them.** "A bit
laggy" is a hitch, and a mean is the statistic a hitch hides in.

`FrameCost` (`src/telemetry/frame_cost.gd`) reads all of it off Godot's own `Performance` monitors
in one place, shared with the debug readout below so a number read off a phone's log and the same
number read off a desktop's screen cannot be assembled differently. **The render counters read
zero under `--headless`** — a null display server draws no frame to count — so measuring a frame
is a windowed `tools/shot.sh` run and never a suite; `tests/test_performance.gd` holds the shape
of the line and the agreement between the two places it is written from, which is all a headless
process can hold.

**It is timed off the frame clock rather than the day clock**, unlike every other per-second
thing here, because `--invincible` stands the day clock still on purpose and an interval measured
against it would write one line and then never advance — on exactly the runs a capture is most
likely to come from. The cost is that every line of such a run carries the same timestamp, which
is already true of every other entry there.

**And it is the one timed sample the log has**, which the last section of this file otherwise
rules out. The distinction is what a reader can recompute: where she was is reconstructable from
the entries around it, and what a frame cost on somebody else's phone is not recoverable from
anything at all.

### What a spike was

`frame` gives the engine's own per-second maximum, and the engine cannot say *when in the second*
that maximum fell or what the game was doing at the time. Under `--spikes`, the observer's frame
watch keeps the same second's running mean of its frame lengths — the mean of every frame already seen since
the last report, reusing `frame`'s own interval rather than a window of its own — and remembers
whichever frame ran past twice that mean, the worst one if more than one did:

```
  12.0  spike    38.4ms, mean 16.2ms — her tile changed to (44, 12)
```

**The mean is of the frames before the spike, not including it**, so a single long frame cannot
raise the bar it then has to clear. **At most one line a second**, the worst candidate — a slow
machine cannot fill the log with it, which is the whole reason it stays behind its own flag: a
`--spikes` run on a fast machine that never has a frame twice its neighbours writes none at all.

**What changed** is read off state the observer already holds for other entries — the tile
`_watch_the_ground` already looks up and the live event count `_watch_what_is_near` already scans
— never a new per-frame hook added to a gameplay class. A frame she walked out of one tile and
into the next reads:

```
  12.0  spike    38.4ms, mean 16.2ms — her tile changed to (34, 51)
```

`"nothing else changed that frame"` means only that the watched tile and live count did not
change. It cannot exclude other game work, or a retirement and spawn that leave the live count
unchanged. The length is real time; the counters on the once-a-second `frame` line
belong to the reporting frame. Use the raw trace below for temporal attribution. **A picture
arriving late is not among the answers because it cannot happen**: every page a day draws is held
from the boot's own loading window, and one read outside a window writes its own `texture` line
and raises an engine error.

## Raw frame traces

`--frame-trace` adds an independent debug observer, including under `--no-telemetry`. It observes
the ordinary city day and nothing else — the escape attaches no recorder and writes no trace —
after five seconds of initial active-play wall-clock warmup, with no RNG,
gameplay changes, per-frame printing or file writes. On scene exit (quit or restart), it exports
one JSON file under `user://frame-traces/` and prints its absolute path. A forced kill or crash
loses the in-memory capture. The ordered log's flush-on-entry policy does not apply to this
explicitly requested diagnostic file.

The clock is `Time.get_ticks_usec()` at `RenderingServer.frame_post_draw`: **a raw monotonic CPU
callback timestamp after render submission, not physical display presentation/scanout or GPU
time**. A threaded renderer can defer this callback; `main_thread_is_render_thread` records
whether the main thread owns rendering. If false, counters are callback-time observations and
same-render-frame attribution is not established. The project thread-model setting is also
recorded, but a startup override can supersede it. Draw, process and physics frame IDs identify
the engine state at the callback. Render counters are sampled at that callback, alongside the
world counters; `Performance.TIME_PROCESS` and `TIME_PHYSICS_PROCESS` are deliberately absent
because they are previous-second maxima, not costs of the sampled frame. The existing graph
continues to show simulation delta and the readout retains its separate labels.

**A trace needs its window drawn.** On macOS the main loop skips its draw step while the window is
hidden — covered by another app's opaque window, or minimized — and the game runs on underneath, so
the post-draw callback never fires: a trace taken while the window is covered records no frames at
all, and its file's summary shows 0 intervals. Unlike a still, a trace never draws a frame on
demand. Keep the window in view for the whole measured interval, and read `summary.intervals` before
anything else in the file.

Schema version 1 has `columns` naming the positional fields of every `samples` row, plus
`environment_start`, `environment_end` and `summary`. An interval ends at its row's timestamp;
its start is the preceding row's timestamp. A zero interval anchors each new segment. Pauses,
title screens and ended days break the segment, so idle time is not a hitch. Rows include render
draws/objects/primitives, live event count and instance-ID sum (a replacement can change the sum
without changing the count; it is not a collision-free identity record), crowd count,
object/node/orphan counts, player position in thousandths of
a pixel, day, and the readout/graph/telemetry states. These describe coincident work; an unchanged
counter does not establish a cause or rule out unobserved work.

The buffer retains the **first 36,000 samples** in preallocated integer storage (6,336,000 bytes
for the sample payload). Once full it preserves those samples and increments
`dropped_after_capacity`; it does not overwrite the hitch or grow. Summaries cover retained
positive intervals only: nearest-rank p50, p95, p99 and max in milliseconds, plus counts strictly
above the 60 Hz, 30 Hz and reported display-refresh budgets. These are budget-exceeding callback
intervals, not a count of physically dropped display frames. Unknown refresh is `-1` in metadata
and gives a zero refresh budget/count. Metadata records driver-reported VSync mode (Godot's enum;
`-1` headless), display server, rendering method/driver, viewport/window sizes, engine version,
FPS cap, seed and the arguments Godot exposes. `user_flags` preserves the complete dev argument
list; `engine_flags` can omit consumed startup switches, marked by `engine_flags_complete: false`.
Retain the launch command beside a trace: the effective VSync mode and FPS cap are recorded even
when their switches are absent from that array. The compositor can still pace independently of
the driver-reported VSync mode.

For a bounded capture-free walk, use `./tools/run.sh --frame-trace --after 20 --no-title
--seed 4242 --walk 3s17e`. With `--frame-trace` and `--after`, the input harness accepts walking
and timed key presses and quits without a screenshot; `--frame-trace` alone waits for your normal
quit. Engine flags for the pacing trials go before `--` in a direct Godot invocation.

For a controlled trial, keep the seed, walking script, duration and warmup fixed; record without
screenshots, bursts or `--invincible`. Compare layer `4` off/on, layer `6` off/on and telemetry
off/on separately. Then compare normal VSync, engine `--disable-vsync`, and engine `--max-fps 60`
as separate diagnostic trials, keeping the other controls fixed. Inspect the recorded positions
to verify the route moved, and reject a run with automatic telemetry captures during its measured
interval. Use a normal exit so the export runs. A pacing trial does not choose shipping settings.

## Per-system frame records

`--frame-record`, or `?framerecord=1` on a page behind `?debug=1`, keeps **every frame's time by
system for the last few minutes of play, slow frames marked**, so a stutter on a phone can say
what it was. *(2026-10-03, inbox #510: "let's focus on recording what cause spillover in the
regular 2ms ... it seems that stuttering happens with a lot of objects on screen so influence
calculation, pathing, drawing, etc. can all be the culprit"; asked which frames, "Every frame,
slow ones marked"; asked how it gets off the phone, "Download plus readout line".)* It is its own
file, like a raw frame trace, and never part of the run log.

**A frame runs from one frame's first callback to the next one's, and every microsecond of it is
charged to exactly one bucket**, so a row's buckets add up to its `frame_usec` exactly.
`FrameRecorder` (`src/telemetry/frame_recorder.gd`) marks the engine's phases: its own physics and
process callbacks run first in their step, a child's process callback runs last, and the
renderer's pre-draw callback ends the engine's side of drawing (`draw`) and its post-draw callback
ends the renderer's (`render`). A timed system calls `enter()` on the
way in and `leave()` on the way out of the `FrameTiming` it is handed (`src/frame_timing.gd`, the
null sink; `FrameRecord`, `src/telemetry/frame_record.gd`, is the one that keeps the ledger, made by
`main` when the run asks for a record and kept by the `Sitting` across a reload); whatever was being
charged pauses while it runs, so a timed system inside another is charged to itself alone.

What each bucket catches, and what it cannot:

| Bucket | What it holds | What it cannot catch |
|---|---|---|
| scenery | `SceneryResidency.update()`: the scenery queue under its 2ms budget, guard preparations included; and, in a deferred window around everything the update queues for the engine's flush, a new region's first `_draw()` and a newly shown building's, shadow chunk's or decal's first `_draw()` | the renderer's own work on the new pictures, which is `draw`'s; a first draw that was already queued before the update made the item resident |
| crowd | the crowd's tick, once a physics tick rather than once a drawn frame: `Crowd._physics_process()`, every agent's step inside it (`LaneMover.step()`: its motion, its clocks and its redraw gate), the traffic and the player half | the agents' drawing (`draw`), the engine's interpolation of them between ticks, and their halos' fades (`process_rest`) |
| influence | the baby's influence sweep: `Baby._physics_process()`, whose cost is `excitement_sources_at()` over every live event and walker near her | — |
| events | event updates: `EventManager._physics_process()`, every live event's step inside it (`EventInstance.step()`), and every `EventInstance._process()`, its look's redraw gate; not the units drawn as she comes near them (`unit_draw`) | the events' drawing (`draw`) |
| unit_draw | the day's units drawn as she comes near them and the draws worked out ahead of their turn: `EventsAhead.draw_what_comes_near()`, which the events' tick runs once a tick, each unit's placement among the day's plans (`UnitDraw`), then the draws of the units still to come, stepped for at most `environment.unit_draw_budget_usec` of the tick and of the first tick of a process frame only (`EventsAhead.WORK_AHEAD_BUDGET_USEC`), the step that ends past it included; a tick that draws a unit beyond the stream radius whose draw is not ready (not begun, under way, or worked out and found stale by a beat laid in or beside the unit, or a dawn plan her walk moved, or dropped for that before its turn; a big one: a park, a long street) is a frame of tens of milliseconds, and the run log's `ahead` line names it; units drawn at once within the stream radius are not named | units drawn anywhere else, each in the bucket of whoever asks: round a beat the director sites (`WalkSiting`), the ground drawn before the streaming looks at it at a walk's start and wherever she is put down (`EventManager.stream_around()`), the units round where a day starts out to the start's own reach (`EventManager.draw_round_her_start()`), a take-away's ground, the resistance's sends (`resistance`); and the streaming and siting beside the draw (`events`) |
| cues | the danger cues: `ExcitementHalo._process()` (which source charges her, and the carets' predictions) and `DangerEdge._process()` (the badges for what is coming off screen) | the halos' and badges' drawing (`draw`) and the per-body halo fades (`process_rest`) |
| draw | the engine's side of drawing before the renderer: from the last `_process()` to the renderer's pre-draw callback (`RenderingServer.frame_pre_draw`) — the deferred calls, the game's own `_draw()` callbacks (but the scenery queue's) and the engine's scene preparation | what each `_draw()` cost: they are counted per kind (below), never timed one by one, since the page's clock steps in 100µs and hundreds of reads a frame would slow the record |
| render | the renderer's own work: from its pre-draw callback to its post-draw callback — the canvas render, the submit, and any wait on the GPU. `draw` plus `render` is the whole CPU side of drawing | GPU time, which a phone's browser offers no way to measure; on a native window with VSync on, the buffer swap's wait lands here |
| resistance | the resistance's day: `ResistanceDirector.start_day()` (the dawn's placing of the first contact), `tick()` (the tick `main` gives it) and the touch of a mark (`_on_contact_completed()`, which places the task the mark unlocks and may draw the units round her) | the red arrow's and the contact's own `_draw()` (`draw`) |
| rig | the dev route rig's own work, `RouteRig._physics_process()`: planning and steering the walk of `--route`; zero in play; a `--route` walk's frames carry it, so the summary reads the frame figures again without it (below) | the rig's other callbacks (the walk plan's) |
| physics_tail | after the recorder's last physics callback of a step until the next callback of any kind: the deferred calls the physics callbacks queued, the `_draw()` callbacks they queued, and the physics server's step | the server's sync and query flush before a step's first callback: for a frame's first step they fall in the previous frame's `wait` (its `draw` in a headless run, which has no `wait`), for a catch-up step inside the previous step's `physics_tail` |
| physics_rest | the physics callbacks no named system claims: her movement (`Stroller`), the hint watchers, the walk's tick in `main`, the poster crews, the contacts' pulse, the blackout's check | — |
| process_rest | the rest of the process step: `main`, the HUD, the day clock, scenery animation, the debug readout | — |
| wait | from the post-draw callback to the next frame: idle time until the refresh, plus the engine's input and window events; not a cost | the GPU, the compositor or the browser holding the next frame back all look like idle time here |

The two rests are the remainder: what the named systems do not account for. A headless run has
no pre-draw or post-draw callback, so its whole span after the process step is `draw`, its
`render` is `0` and its `drawn` column is `0`. **The scenery queue's deferred window is what makes the ground modes comparable**: a region's first `_draw()`
runs in the engine's flush in every mode, so without the window the scenery cost would land in `draw`. Its share of a
frame's `scenery` is the row's `scenery_deferred_usec`.

**In the new game** the record is schema 3 (`game/crates/frame-figures/src/ledger.rs`), kept under `?framerecord=1` and
saved by the page's link "Save the frames". What it holds under a name differs in this: `unit_draw` and `physics_tail` stay
0, since the units drawn as she comes near are part of the events' step (`events`) and there is no engine to do anything
after a step; `resistance` is the resistance's step, the touch of a mark and what it leads to; `scenery` is the shades
and fronts laid out ahead of the picture, a piece at a time; `cues` is the rims' choice and the badges' measuring, and
what lands on her is reckoned as the list is made (`draw`); `render` is laying the list out for the card and handing it
over. A picture is kept while she walks, in the morning and in the opening shot, and under no screen.

**A slow frame is one that ran into the next refresh: longer than one and a half display
budgets.** On a display that waits for the refresh a frame lasts one budget or two, so the half
budget of slack keeps ordinary jitter out while catching every frame that missed. The budget is
the screen's reported refresh; a browser reports none, so the page assumes 60Hz and the file says
`refresh_assumed`. **A slow frame whose callbacks took less than one budget was held up outside
them**, and is counted under `outside_callbacks` rather than under whichever small bucket was
largest.

**A page's clock is coarse.** Without cross-origin isolation the browser's clock is reduced in
precision, about 100µs in Chrome and about 1ms in Safari and Firefox, so every value in a page's
record is quantized to that step: a live event's few microseconds of redraw gate read as 0 or as a
whole step, and a frame's `events` swings by the step's share of its intervals. The recorder
measures the step at setup and writes it as `timer_resolution_usec`.

Each row also counts, for its frame, the physics steps, the timed entry points (`timer_calls`),
the scenery queue's updates and how far past its budget they ran (`scenery_over_budget_usec`), the
jobs it ran by kind (`jobs_ground`, `jobs_building`, `jobs_prop` for every other registered item,
`jobs_shadow`, `jobs_decal`) with the guard's synchronous preparations apart
(`guard_preparations`), whether the frame was drawn, the renderer's draw calls, objects and
primitives, the crowd and live-event counts, her position, the day, the process frame, whether it is the
opening shot's (`opening_shot`), and how many of the harbor's small pictures the frame has the renderer draw (`water_pictures`: 0
while the view does not reach the water and on a frame between two of its moments, 2 on most others there, 4 on one that draws a whole moment; the
cost is in `render` and in the frame's length, so the harbor's is the difference between the rows round those with some, at `player_y` near the
southern edge, and the rows further north). A row's `physics_steps` is at most the project's
`physics/common/max_physics_steps_per_frame`; a run of rows at that number is a device on which the
world runs slower than real time.

**What `draw` holds is counted, not timed.** *(2026-10-04, jolly-trout, #541: "Can we get more
granular mobile measurements or would that break up things that are currently drawn together into
separate draws? We wouldn't want that I guess"; then "Yes and let's start work on it".)* Splitting
the record's own `draw` adds a timestamp and some counters, never a canvas item, a layer, a
material or a draw call, so `draw_calls` and `render_objects` on the same seed read the same with
the split as without. The row counts the game's own `_draw()` calls in the frame by kind:
`draws_crowd` (each `CrowdAgent`), `draws_events` (each `EventInstance`), `draws_halos` (each
`EntityHalo` rim re-trace), `draws_scenery` (buildings, their roof objects, station layers and
shadow chunks, decals, props, the park's people, the city's edges, water and ground layers), `draws_badges`
(`DangerEdge`), `draws_player` (her stroller) and `draws_other` (traffic lights, chalk, closure
and fence markers, the HUD's own drawing). Each but `draws_crowd` is counted by
`FrameRecorder` listening to the node's `draw` signal (below), so a call that returns early is still
a call; the crowd counts its agents through its own timing sink. The engine's own
measurement of the window's last render is `render_cpu_usec`
(`RenderingServer.viewport_get_measured_render_time_cpu`, switched on only while the record is on);
a row with 0 means the engine reported nothing, and `environment.render_cpu_reported` says whether
any row held a value, so a build that does not report it says so rather than looking like a fast
renderer.

**Only play and day 1's opening shot are kept**: a frame that is paused, on the title or on a
summary is timed, so the phases stay in step, but not stored. A row's `opening_shot` is 1 in a
frame of the shot (inbox #2808: "The intro camera movement is very laggy on the phone now") and 0
in play; the summary reads both together, her position in the shot's rows is where
she waits behind her door, and the row's place on the camera's way is its time from the first of them. The storage is a preallocated ring of `FrameLedger.CAPACITY`
rows (about five minutes at 60 frames a second, `src/telemetry/frame_ledger.gd`) that keeps the
most recent frames and counts what it overwrote; it survives a held restart, so a recording that
caught a stutter is not lost to the restart after it. Nothing in it allocates, prints or touches
the world per frame. **The timing runs only while a recorder is in the tree**: the escape builds
none, so the hand-over to it switches the timing off and hides the page's button.

**Getting it off the device.** On a page, a `save frames` button at the top of the page saves the
record through the browser's own download — a page element over the canvas rather than a game
control, so a tap on it never steers her, and the download starts inside the tap that asked for
it. The button answers the tap: its label reads `sent to your browser: <file name>` for six
seconds, in words that say the download was handed over and not that it finished, which the page
cannot observe. On the desktop it is written to the folder `main` hands the recorder (the game hands `user://frame-records/`) on every scene exit, the same file each
time across a restart, since the path is kept on the `Sitting` that outlives the reload, and the
path is printed. `--frame-record --after N` with `--walk` or `--press` is a timed
rig that quits without a screenshot, the same way `--frame-trace --after N` is, headless or not.

The file is JSON: `columns`, `rows` (oldest first), `environment` (build, seed, ground mode, the
scenery budget, the unit draw budget, display budget, clock step, renderer, **the pixels the page draws** and the
browser's user agent on a page), a note per bucket, and a `summary`. The summary has frame
percentiles, **each again with the `rig` bucket taken out of every frame** (`frame_without_rig_p50_ms`
to `frame_without_rig_max_ms`, and `frames_over_budget` beside `frames_over_budget_without_rig`, the
frames longer than the display budget): a `--route` walk's frames carry its walker's planning, so the
second reading is the game's own and the first is what the walk measured; they are equal in play. It
also has the mean of every bucket over all frames and over the slow ones, how often each
bucket was the largest cost in a slow frame, and, over every frame, how many spent more on
`unit_draw` than the unit draw budget (`unit_draw_frames_over_budget`) and the most one spent
(`unit_draw_max_ms`) — all of it again for **the slow frames in which the scenery queue ran a job and those in which it
did not**, which is the split the player's question about mode 2 needs: "my hypothesis is that
mode 2 allows more expensive things to take up time as it limits itself to a very short time
budget."

**The pixels are in the file** so a frame's cost can be read against what it drew:
`window_width`/`window_height` (the window the page has: CSS pixels on a page, pixels on the
desktop), `device_pixel_ratio` (device pixels per CSS pixel, from `window.devicePixelRatio` on a
page) and `drawn_width`/`drawn_height` (the size the engine actually draws, the canvas's backing
store on a page). They are read when the record is saved, so they describe the window as it was
then. A page that cannot say its window size or ratio writes `-1` for `window_width`,
`window_height` and `device_pixel_ratio` (and the readout says `window  unknown`) rather than the
desktop's answer. The readout shows the same two lines, `window` and `drawn`, in its frame block.
Under `?dpr=<x>` (`WebDisplay`, a debug build or a page with `?debug=1`) the ratio is the one the
page was capped to, `min(the browser's ratio, x)`, and the drawn size is the window times it.

**Its own cost is in the file.** At setup the recorder times `FrameRecorder.CALIBRATION_PAIRS`
enter/leave pairs on the device and records the mean as `timer_pair_usec`; a frame's
`timer_calls` times that is what the timing pairs spent in that frame, most of it one pair per
live event. **That product is a lower bound on the record's cost, not the whole of it**: the
recorder's own per-frame work — its phase callbacks, the counters it reads at the end of the
process step, the post-draw callback's renderer reads and the row's copy into the ring — is not
in it. On a desktop the whole cost, the record on against off, measured between about one and a
half and four times the product (`docs/evidence/m159-frame-record-2026-10-04/`), so a reader who
subtracts the product from a phone's frames subtracts too little.

**Off, the wrap is one member read, one `is_on()` call and one branch.** The live events are timed
once each a frame, so each holds the `FrameTiming` it is handed at setup (`EventSurroundings.timing()`, kept in its private `_timing`) and, off, pays
a member read and one `is_on()` call before its body, which stays in its own `_process()`: a static
read and a call into a second function there, on a couple of hundred timed bodies a frame, would
cost every player more than that one call. A crowd agent is not timed on its own: it steps
inside the crowd's tick, which is. The systems timed once a frame (the crowd's and the event
manager's physics steps, the scenery queue's update, the sweep, the halo and the edge) are handed
the sink when `main` builds them and ask its `is_on()` each frame (the crowd's through its
`CrowdTiming`). The measurement is under `docs/evidence/m159-frame-record-2026-10-04/`.

**The game's own `_draw()` overrides carry no counting code.** With the record on, `FrameRecorder`
connects the `draw` signal (emitted before each `_draw()`) of every node that is counted, at
`setup()` over the tree as it stands and then as nodes enter it, and the connected call adds 1 to a
per-kind count. A node is counted by its class where the recorder may name it (`FrameRecorder._draw_kind()`),
else by the kind it declares in its `FrameTiming.DRAW_KIND_META` (the view's nodes, which an
observer may not name, and the canvases that are no class of their own: a shadow chunk, a station's
yard layer). A crowd agent is counted through its `CrowdTiming`. With no recorder, nothing is
connected, so a draw pays nothing at all. The per-kind means and the frame medians with the record
off, against the base, are measured in [M159-7](decisions/2026-09-19-M159-7.md) and its evidence,
`docs/evidence/m159-draw-split-2026-10-04/`.

**The readout carries one line for it**, beneath the frame block: the last slow frame's length and
what its callbacks took, as `frame/work`, then its largest costs under short names (`phys` and
`proc` for the rests, `infl` for the sweep), largest first, `wait` never among them —
`slow 41.2/39.0 ms  crowd 12.3  draw 9.8  proc 6.1` — or `outside callbacks` in their place. Three
costs are shown when they fit the readout's width at its font, fewer when they do not.

**The readout's text is re-set four times a second** (`DebugReadout.READOUT_INTERVAL`), not every
frame: setting about thirty lines of text each frame added draw calls and drawing work to every record
taken under `?debug=1`, which the record then measured as the game's. A slow frame is not lost to
it: the ledger keeps the last slow frame and the readout names the latest one at each refresh, the
record keeps every one, and the spike view is fed every frame. Turning the readout on shows it at
once.

---

## The page's start, in seconds

A page opened with `?starttimes=1` shows one line at its top with the seconds its start took, and a
button that saves them as a file. The line belongs to the page's first start and goes when that start
is over, so that it lies over no button and no meter of the day: when play is asked for, or when the
game's scene is reloaded first (the held restart, the ending's continue). It never comes again. A page
that hands over to the walking trial (`?trial=walking`) shows none, and a
start that walks her with no screen in front of it (a rig's command-line flag) shows none. A touch on
it anywhere but the button reaches the game under it. It is a
player's reading of their own phone: the figures are not sent or counted anywhere (the visit is
counted as any other), and nothing is kept. It needs no `?debug=1`, which would draw the readout and
change what is measured. Without the word nothing is shown and the page is not asked for any of it (`StartTimes`,
`src/ui/start_times.gd`; `StartTimesPage` beside it is the browser).

Both figures are seconds of the browser's own clock since it began to open the page
(`performance.now()`, counted from `performance.timeOrigin`), not from the game's first line, since
most of the wait comes before it. The new game of the move to Rust shows the same two:

- **The city stands**: the run's city is generated and its scene built, and the day is not yet
  planned. It need not be in a picture yet. The old game's figure holds the download of its whole
  file, pictures included, and the loading of the pictures held for every day, which `main` does before
  it builds the city (a page only one day draws loads with that day's planning). A page that fetches pictures on demand counts this moment no earlier than the
  pictures its first view of the city needs are loaded, and says in its file what was still to come.
- **She could walk**: the first picture drawn after which a press starts her walk with no more
  loading. In the old game that is the first picture of the title (after an escape, of its title or
  brief), the day planned behind it; on a page with no title it is the first picture in which a press
  moves her. The player's time on the title is not counted, nor day 1's opening shot, which starts at
  their press.

Old and new are measured in a private tab each, so that both start at day 1: a page that finds a save
plans the saved day, and the file does not say so.

A start that builds no city (an escape resumed in its building) shows the second figure alone. The
figures are the first start's of a page: a reload of the game's scene reads no clock.

The new game's title stands before all pictures of the day are there, and they come behind it. Its second
figure is the first picture from which nothing is waited for any more: all that can show up on the day is there,
or nothing has arrived for 20 s and the day begins without what is still missing. Its line comes with that
picture, and one who presses before it does not see it.

The file, `nappy-start-times-<time>.json`, holds the build, the two figures, what the browser says of
the download (the bytes the page, the engine and the game's file came as, the seconds until the last
of them had arrived, and whether any came from its cache; each null where the browser does not say),
the screen's and the window's size, and the browser's own name (its user agent). The new game's has the
same names, counts its sheets of pictures among the page's files, and says under `still_to_come` which
sheets had not come when the city stood. Nothing about the player or their run.

## Three constraints on the implementation

All three are non-negotiable, and the first is an invariant in the **telemetry** skill.

**It must not touch gameplay.** No RNG, no `day_rng()` stream, nothing that changes a
placement or a roll. Where a system logs a random outcome it hoists the *existing* roll into
a variable to print it; it never adds one. That hoist is a one-line edit with a way to be
catastrophically wrong — consume one extra value from a day's RNG and every event placed
after it moves — so `tests/test_telemetry.gd` plans all fourteen days with the log off and
again with it on, and requires the plans to be identical event for event and pixel for pixel.

**It must be readable without a tool.** It is for a human deciding whether day one is too
hard. If reading it needs a script that does not exist yet, it will not get read. Hence fixed
columns, whole sentences, and no ids that have to be looked up somewhere else.

**Order is the record.** One line per thing that happened, timestamped, in the order it
happened. An aggregate can always be computed from an ordered log; the order can never be
recovered from an aggregate. A page of aggregates says a day was hard; a log says the closure
sent them north, the convoy came through at 0:48, they ran, and the park was already spoiled
when they got there. Only the second one explains anything.

Every line is flushed as it is written, because a run that ends in a crash, an Esc or a closed
window is exactly the run worth reading and a buffered log of it would be empty.

## Who writes it

**The run log is an observer: nothing that decides anything calls it, and nothing fetches it.** The
log itself (`Telemetry`, `src/autoload/telemetry.gd`) is a node `main` keeps under the sitting, made
on the sitting's first boot and found there after, so a run's log outlives the scene reloads it
makes; `main` hands it to `RunSession`, and a suite that reads what a boot logged hands it a
recording fake (`main.use_run_log()`, `tests/recording_log.gd`). Three hands write into it, each
through something it was handed:

- **`RunSession`** (`src/telemetry/run_session.gd`) owns the log for a boot: `main` builds it and
  calls only its `open()` (once per boot, keeping a log a reload carried over) and `close()` (the
  held restart and a quit; it hears the window's close request itself), and `watch()` once a boot
  with what no world holds (the day's clock, the resistance, the badges). It listens for the run
  flow's own facts, the same way for every spec — `RunFlow.world_stood` opens the walk's section
  (a day's, an authored scene's or an escape section's) and points the observer at the world it is
  walked in, `RunFlow.day_planned` writes the plan lines, the dawn map and her `start` line, and
  `EventBus.day_ended(day, result, cause, elapsed)` writes the outcome and the dusk map and closes
  the section — and holds the `TelemetryObserver` it builds when a log is open.
- **`TelemetryObserver`** watches the walk frame by frame and writes everything that has no single
  point of decision, into the log `RunSession` hands it as it makes it.
- **Game logic writes its own account through a `RunTrace`** (`src/run_trace.gd`): the one sink
  `RunSession` makes, which `main` hands to the run it takes from the sitting (`RunState`, and its `CityState`), to the `City` (and
  from there its posters, its `EventManager`, every instance it creates and the day's planners) and
  to the `ResistanceDirector`, and to the observers and rigs that write a line of their own: the save
  (`GameSave.use_trace()`), the atlas pages and the composed ground (`AtlasLibrary.use_trace_note()`,
  the trace's `note`), `--route`'s walkers and `--quit-when-still`. A component handed none writes nowhere, so a test builds the part it
  wants and hands it a trace that records into a list. These are the lines a decision writes at the
  point of its roll — why a placement went where it did, which way a roll fell, what a director set
  in motion — built from what is in scope there; the facts other observers need (a nerve, a
  checkpoint, a step completed, a detention) are bus events of their own, which the trace's lines
  sit beside.

---

## Adding an entry

1. Find the question it answers. If there is not one, stop — see the constraint above.
2. `trace.note("kind", "sentence")` at the point where the thing happens, on the `RunTrace` the
   component was handed (a static planner takes one as a parameter); a line about the walk itself
   goes in `TelemetryObserver`, and one about a day's or a section's start or end in `RunSession`.
   Reuse a kind from the table above rather than inventing a synonym for one.
3. Format positions with `RunTrace.tile()`, directions with `RunTrace.compass()` and
   block purposes with `RunTrace.purpose()`. Two spellings of a position in one log is
   two things to grep for. `compass()` writes the exact bearing in whole degrees rather than a
   word — a press sets an arbitrary unit vector, so most headings are diagonal and a four- or
   eight-word vocabulary would lose the difference between two headings a player can tell
   apart. **+y is south**, so the bearing runs clockwise from north (-y) at 0°, through east
   (+x) at 90°, south (+y) at 180° and west (-x) at 270°, the same way a real compass reads.
   `nowhere` stays for a genuinely zero vector — the absence of a direction, not a rounded one.
4. If it is a random outcome, hoist the roll — never add one — and print the roll *and* the
   threshold. `0.42 >= 0.33` is checkable; "did not fire" is not.
5. Add a row to the table above.

Anything that needs a per-frame check belongs in `TelemetryObserver` and not in the gameplay
class. That node exists so the invariant is easy to keep: the telemetry is not in the files
that decide things. It is only added to the tree when a run is being traced, so with
telemetry off there is no observer at all rather than one checking a flag sixty times a
second.

## Snapshots

A trace says what happened; a screenshot says what it **looked like**, and the second question is
the one this project keeps having to answer with a rig. The defects no log can see are the ordinary
kind here: birds that freeze in the air, a cat drawn running backwards, a zzz a body's width off the
pram, a caret over the wrong things.

So a run writes PNGs into its own `auto/` folder, named `<N><attempt suffix>-<what>.png` from a
counter — `003-attempt1-lost_crying.png` — rather than from the day clock: under `--invincible` the
clock never moves at all, so a clock-named picture would name itself identically to every other one
taken that same day; even off that flag, two pictures inside one in-game second collided the same
way. *(2026-09-11,
playtest 56: "phot capture must use real time not game time otherwise at the end of the day all
pictures get overwritten", then "actually why not just count up the screenshot numbers?".)* The
counter is the run's `TelemetryShots` (`src/telemetry/telemetry_shots.gd`), which `Telemetry` holds, shared with the person-requested pictures in `asked/` below so
a picture's own number says when in the run — relative to every picture the run took, from either
folder — it was taken; it counts from 1 for the life of the run and never resets, not even across a
retried attempt at the same day, so the counter itself cannot repeat a number. The attempt is named
on every one, including the first, the same rule "A day played twice" below states for the maps.
Three rules:

- **The heuristic is the log's own.** There is no interval. A shot is taken on the entries a reader
  already stops at, because those are exactly the lines that raise the question a picture answers:
  `lost` (what the street looked like as the day ended), `chase` starting (the one encounter with a
  right answer, and the open question is whether a dog that stops short *reads* as "go now"), and
  the doubled `NOW` mark going up (every complaint about that cue has been about **when**).
- **It stays small.** `TelemetryShots.PER_DAY` and `TelemetryShots.SPACING` — six a day, three seconds
  apart, so a condition that is true for two seconds is one picture rather than a hundred and
  twenty. A directory of near-identical frames is a directory nobody opens.
- **It does not touch gameplay**, which is the constraint the whole file is built on. A capture is
  an `await RenderingServer.frame_post_draw`, a readback of the viewport and a PNG written on a worker
  thread (`TelemetryPictureWriter`: the encode takes tens of milliseconds, which on the main thread is
  a frame of the walk): it draws nothing, changes no state
  and takes no RNG. The calls live in `TelemetryObserver`, not in the classes that decide things,
  and there is no capture at all under `--headless` — the suite must never start writing images.

### And one a person asks for

`P` (or `F9`) writes `<N><attempt suffix>-asked.png` — the same counter `snapshot()` uses, for the
same reason — into the run's own `asked/` folder, kept apart from the heuristic's `auto/` so a
directory listing already says which of the two asked for a picture — and
a `shot` entry beside it in `run.log`. `Telemetry.snapshot_now()` is the heuristic one with the two
limits taken off, and that is the
whole difference: `TelemetryShots.PER_DAY` and `TelemetryShots.SPACING` exist because a condition that stays true for
two seconds would otherwise write a hundred and twenty frames, and **somebody pressing a key has
already decided this frame is worth keeping**. A cap that silently swallows the seventh press is a
tool that lies about having worked.

Two things about it that are not obvious. It answers **before** the pause guard, in
`DebugReadout._unhandled_input()` (`src/dev/debug_readout.gd`), so it works on the pause and title
screens too — the frames worth photographing by hand are disproportionately the ones where
something looks wrong and the player has just stopped the game to look at it. And the context
string is assembled in `DebugReadout` rather than here, for the reason everything in this file takes what it needs as an argument: **the
telemetry asks the world no questions, so it can never be the thing that changed one.**

### Animation bursts

In a debug run, `B` (or the `snapshot_burst` action used by scripted rigs) starts one bounded
three-second capture in `asked/burst-<unique>/`. It writes `frame-0001.png` through at most
`frame-0036.png` and a `burst.json` beside them. The JSON has `schema_version` 1,
`target_fps` 12, the supplied `context`, `status`, `reason`, actual `duration_seconds`, and a
`frames` array whose `elapsed_seconds` values are measured at frame readback. PNG encoding happens
serially before the next frame is scheduled, so disk overhead appears in the timestamps and cannot
create an unbounded backlog. A second request is refused while one is active; a run or day ending
the capture leaves metadata with `status: "cancelled"` when possible. The target is not a promise
that every desktop reaches 12 fps; inspect the timestamps for the achieved timing. Headless and
unwritable runs are refused without fabricating images. The capture is `BurstRecorder`
(`src/telemetry/burst_recorder.gd`), which `main` builds for the log it makes and hands the screen it photographs
(`TelemetryScreen`, the game's viewport, which can draw nothing headless), the engine's clock and
the tree's timers, and the run's `asked/` folder at each start; `tests/test_burst_capture.gd` hands
it a screen whose frames it draws, a clock it moves and a scratch folder. Run `./tools/clip.sh` to scan the whole
telemetry folder and convert each burst that has no clip yet into `<burst>.clip.webp` beside it (`--mp4`
for an MP4 to watch), without deleting their PNGs.
The scan skips active captures and existing videos; ended partial sequences with frames are
eligible too. Pass a burst folder to select one sequence. If there is nothing to convert, the
command reports that and succeeds.

**A burst of the new game is `tools/game.sh burst FOLDER [seconds]`**, with `--rate` and `--from`. It writes the same files, and
`burst.json` names beside each picture's `elapsed_seconds` the `step` of the game it shows. The page is stepped and not
timed (`game/README.md`), so the times are exact and no picture is late.

## The debug view

A trace and a snapshot both answer "what happened"; this answers "what does the game currently
think is true about this spot" — a field's own falloff boundary, the ground a shadow is drawn
over, and a collision body's own outline, all drawn in world space over the running game rather
than read back from a log afterwards. `DebugLayers` (`src/dev/debug_layers.gd`) queries the live
`EventInstance`s, `CrowdAgent`s, `Building`s, `Prop`s and the `Stroller` each frame and draws
outlines from what they answer; nothing about how any of them draws itself changes. `RouteLines`
(`src/dev/route_lines.gd`), the fifth layer below, answers a different question — not what the
game currently thinks is true this frame, but what it planned at the start of the day — and reads
today's tree (`DayStreets.route_tree()`, `City.streets()`) once rather than querying anything live.
`FrameGraph` (`src/ui/frame_graph.gd`), the sixth layer below, answers a third question again — not
the ground truth and not the day's plan, but what the last 240 frames actually cost — and reads
`DebugReadout._process()`'s own `delta` each frame it is on rather than querying the world at all.
`EventRouteLines` (`src/dev/event_route_lines.gd`), the seventh layer below, answers a fourth — where
each live event's own route runs — and asks each live `EventInstance` for it (`walks()`) every frame
it is on.

Seven layers, each a number key, read as a raw keycode rather than an input-map action so a release
build has nothing in `project.godot` to reach:

- **`1` fields** — every emitter's actual falloff boundary, inner and outer level, for events,
  walkers and cars alike, since all three run `Field.falloff()` through the same
  `GroundShape.field_outline()`/`field_outline_at()` arithmetic the falloff itself uses: a capsule
  about a stationary body's own spine, an ellipse (the emitter at one focus) about a moving one, a
  plain circle at zero speed — so its shapes are the meter's, and each is cut wherever a wall keeps
  the field from that point (`CityMap.wall_between()` from the emitter's own node, asked of its own
  `wall_grid()`), asked along the outline in pieces of at most 8px (`DebugLayers.CUT_PIECE`), so
  nothing longer than a piece is drawn behind a building where the meter receives nothing.
  Only what is on screen is drawn, and a standing source's cut is reused while it stands. A flock
  draws one pair per bird, at its own position and its own velocity, rather than one for the whole
  event. Amber (`Palette.MARK_COSTLY`) for a merely costly field, deep red (`Palette.MARK_LETHAL`)
  for a lethal event's — the same two colours the caret already uses, so this view speaks the
  vocabulary the game already has. A car's own noise field is always amber; its strike box, which
  is what actually ends the day, is in the bounding-box layer instead.
- **`2` shadows** — the ground extent every `GroundShape` shadow is drawn over: events, crowd
  agents, props, her and the pram. Buildings draw no shadow, so none is drawn for one here either.
  Traced from `GroundShape.shadow_outline()`, the same polygon an object fills where its shadow is
  no oval, and for a shadow drawn from the shadow page the same ovals (`GroundShape.oval_outline()`),
  so the layer and the shadow cannot disagree. A long shadow rendered from a model is traced as the box of its
  picture (`GroundShadow.outlines()`).
- **`3` bounding boxes** — every enabled collision shape a body could touch, traced straight from
  the `CollisionShape2D`/`CollisionPolygon2D` nodes physics itself reads (`DebugLayers.
  collision_nodes_under()`), so the layer cannot omit one: an event's obstruction, a building's
  footprint, her own circle, the pram's own body, and a road closure's or the map boundary's own
  barrier. A moving car's strike box is drawn here too, in the lethal
  colour, because it is not a body but is exactly what ends the day on contact. Walkers and cars
  have no body of their own, and none is invented for them.
- **`4` the readout** — the seed, the meter breakdown and what the frame cost, drawn top right by
  `DebugReadout` (`src/dev/debug_readout.gd`) and toggleable like the other three in a debug build: off, the string is not
  assembled, not merely hidden behind an invisible label. **A release build carries it too when
  the page's own `?debug=1` (or the command line's `--debug`) holds** — `DevFlags.readout_requested()`,
  parsed straight off the page's query string and not gated behind `enabled()`. The readout builds
  the geometry layers (`1`-`3`, `5`, `7`, `DebugReadout.show_the_world()` and `draw_routes()`) under that
  same `_debug or _readout_requested` gate too, so a release page's own `?debug=1&layers=1,3,5` has somewhere
  to draw (docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags") — only the `1`/`2`/`3`
  key presses that toggle one by hand stay debug-build only, since a release page sends no such
  keypress on its own. Whenever `readout_requested()`
  holds, a fixed "DEBUG MODE ON" note (`DebugModeNote`, `src/dev/debug_mode_note.gd`) is drawn for
  the whole session and answers to nothing that would take it off again — not the `4` key, not a
  press, not the title screen hiding `_status` around it — so a page reached with the flag on is
  never mistaken for the ordinary release page everyone else gets. The note carries the build
  stamp after its words and the readout's first line repeats it — `BuildInfo.build_text()`,
  `git describe`'s form and the commit, `v0.10.3 (875609a5)` on a release — read from `git` on a
  working tree and from the two settings `tools/export-web.sh` bakes into an export,
  `application/config/version` and `application/config/source_commit`, so a screenshot of either
  says which code it is of.
  The same gate lets the page choose what the seed line itself reads: `?seed=N`
  (`DevFlags.seed_override()`) regenerates the city from a positive integer the way the command
  line's own `--seed` does, refusing `0`, a negative number, an empty value or anything else that
  is not a positive integer with a warning and falling back to a fresh seed instead — honoured
  only while `readout_requested()` already holds, so a release page nobody asked `?debug=1` of
  never takes a seed either. The command line's `--seed` takes precedence over the query form
  when both are present.
  **`readout_requested()` also gates `DevFlags.live_debug_requested()`**, the second, smaller
  bundle M193 opens on a release page beside the readout — `?day=`, `?invincible=1`, `?layers=`,
  `?controls=`, `?escape=1`, `?meters=`, `?daylength=`, `?ending=`/`?blackout=1`,
  `?escapebag=`, `?buildingflashgap=`, `?groundmode=`, `?framerecord=1`, `?polygonshadows=1`, `?trial=walking` and the settings a run is started on
  (`?block=`, `?tile=`, `?streets-up=`, `?streets-across=`, `?house-rows=`, `?archways=`, `?roof-reach=`, `?up-the-screen=`) — so the
  snapshot key and everything that drives input, takes a picture or writes a file are the only
  things still unreachable from a visitor's address bar, except the frame record's own file, which
  reaches the visitor only through the browser's download when they tap the page's button for it
  (docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags"). `GameSave._uses_save()` refuses the save the moment the query
  actually used one of those parameters.
  A run started on other settings than the game's own names those in `set` lines beneath the seed line, and the run log in
  its second header line, `settings`.
  Directly beneath the seed line, a `skip` line names what `--skip`/`?skip=` turned off — `events`,
  `crowd`, `shadows`, `motion`, comma-separated, any order (`DevFlags.skip_words()`) — turning the
  desktop's own per-frame draw probes (docs/DECISIONS.md, M124, "the desktop half", rows (e), (d)
  and (c)) into something a phone's own page can ask for, so a screenshot taken under the flag says
  what it measured; absent when nothing is skipped. `events`, `crowd` and `shadows` turn off a draw
  call each; `motion` (docs/DECISIONS.md, M140, "the crowd's scripts parked") turns off the crowd's
  own ticks instead — every agent's `_process` and `Crowd._physics_process` return before they run,
  so the street stands full of standing people and parked cars where the day placed them. Drawing,
  the events and the baby's own excitement read of the crowd are unchanged under `motion`, since
  that scan is the baby's and not the crowd's. Honoured only while `readout_requested()` already
  holds, the same gate as the rest of this bullet, so a release page nobody asked `?debug=1` of
  never skips anything either. The frame block is `FrameCost.readout_lines()` — `fps`, `draws`, `objects`,
  `primitives`, `process` and `physics`, the same six quantities and the same words the run log's
  own `frame` entry carries, assembled from the same readings so the screen and the log cannot
  disagree. See "What a frame cost" above for what each one says. Under a frame record a `slow`
  line follows it, the last slow frame's three largest costs (see "Per-system frame records"
  above).
  **`process` and `physics` each carry one labelled column, `worst`, over the log's own single
  reading** — both are `process_ms()`/`physics_ms()`, the same number `line()` writes, labelled
  here because it is already the engine's own worst interval of the previous second
  (`docs/DECISIONS.md`, M138, what the readout's `process` and `physics` lines measure) and a bare
  number reads as a per-frame mean, the misreading every phone report made before M143 — see "What
  a frame cost" above for what that interval covers. `line()` itself is unchanged: it already
  writes once a second, at the interval the reading covers, so it carries no label at all.
- **`5` the day's routes** — one purple polyline per route the day's `RouteTree` offers, doorstep
  to calm area, over the centres of the cells the tree actually grew on
  (`RouteCells`, docs/DECISIONS.md M69) rather than individual tiles — the tree keeps no
  record of which tile of a multi-tile cell a route crossed. Redrawn once at the start of a day
  (`RouteLines.refresh()`, once `RunFlow` announces the day planned), never per frame, because the plan it
  draws does not change until the next one is grown. Where branches share a trunk the lines
  overlap, which is the picture rather than a defect in it — see `RouteTree`'s own class doc on
  what sharing is for. The same purple `TelemetryMap` already draws the day's corridor in on the
  dusk map (`CORRIDOR_MARK`), so the live overlay and the dusk picture agree on what "the corridor"
  looks like.
- **`6` the spike view** — a rolling bar graph of the last 240 frames' own lengths (`FrameGraph`,
  `src/ui/frame_graph.gd`), sat directly under the readout's own block: what `process` and
  `physics` above cannot show, since both are the engine's own once-a-second worst (M138, above)
  and cannot say *which* frame in that second was the long one, or what the fourteen ordinary
  frames around it looked like. Fed from `DebugReadout._process()`'s own `delta`, not from
  `FrameCost` (that delta is the world's time, so past two ticks a frame a bar still clips and only the mean
  line reads low), because a number that already discarded 239 of the last 240 readings cannot be un-discarded. One
  bar per frame, one design pixel wide, newest at the right, in a 240 by 48 design-pixel box: height
  scaled so a 33.3ms (30fps) frame reaches the top and anything longer clips, with two thin
  reference lines at 16.7ms (labelled `60`) and 33.3ms (labelled `30`) and a third, unlabelled
  thin line at the window's own mean. A bar longer than 16.7ms is amber (`Palette.MARK_COSTLY`),
  longer than 33.3ms is deep red (`Palette.MARK_LETHAL`) — against the two drawn lines and never
  against the mean, so a second in which every frame is slow shows every bar as slow — the same two
  colours the caret, the badge and the `1` fields layer above already use, so this reads as the
  vocabulary the game already has rather than a third meaning for the same two colours — and every
  other bar is the readout's own text colour at half alpha. **Its own debug layer, independent of
  `4`** — *(2026-09-15, the player: "spike view should be independent of debug layer 4 it should
  be its own debug layer and turned off by default unless --spikes is set".)* Built only while
  `_debug or _readout_requested` holds, the readout's own gate, since it sits on the readout's
  layer and reads its text colour — but shown only while its own switch, `_layer_graph_on`, is on:
  off by default, `true` at boot when `--spikes` (`DevFlags.spikes_requested()`) was given or
  `--layers` names `6`, and flipped by the `6` key from there, whatever `4` does to the readout
  beside it. **Fed only while its own layer is on, and emptied the moment it goes off**
  (`FrameGraph.clear()`, called from `DebugReadout._toggle_debug_layer()`) — *(2026-09-15, the player:
  "spike recording should only be on while the layer is on. that means toggling the layer twice
  will lead to a blank frame array".)* — so `6` twice leaves a blank graph that fills again only
  from that moment rather than a window that silently skipped the time it spent off. The run log's
  own `spike` line (see "What a frame cost" above) stays on `--spikes` alone regardless of `6`: it
  is the log's own line, not this view's recording.
- **`7` event routes** — every live event that has a route, drawn as one hot-pink
  (`EventRouteLines.ROUTE_COLOUR`) polyline from where it starts to where it ends, a dot at the
  start and a square at the end, read from `EventInstance.walks()` on the frame it is drawn: a dog
  walker's block, a police patrol's street, a convoy's way, the beat a pacing row folds over. An
  event that stands, or is gone, draws nothing. It answers where each event's own route runs, as
  layer `5` answers where *her* day's routes run, so a change to how a row's route is cut shows
  as a different picture. Built under the same `_debug or _readout_requested` gate as the others,
  off by default, `--layers 7` (or `?layers=7`) starts it on, and the `7` key toggles it in a
  debug build.

**The new game in Rust has one layer more, the day's map, on the `M` key** (`game/crates/frame-figures`):
the grid over the screen with the main road, the day's routes, what the day placed by its role (a filled
square for what ends the day, a cross for what costs), what was built over, the calm areas, the closed
streets, home, the way she has walked and ran since the dawn, and where she is with the way she faces,
a line of words for each color beside it. It is as large as the screen holds, upright too, and the game
goes on under it. `M` again takes it away, and so does a tap on the map; in a menu the key does nothing.
A debug build has it, and so does the page at `/rc/` asked with `?debug=1`; the released page has none, whatever
it is asked. `--layers map` (or `?layers=map` on the page, for a phone: `/rc/?debug=1&layers=map`) starts it on, beside
any of the numbers. What does not move is drawn once and
kept until the day's records or what was placed change; her way is kept a tile apart whether or not the
map shows.

**What else is its own in the new game's debug view** (`game/crates/the-game/src/debug_view.rs` joins it to the page):

- **Its page opens on what a player sees**, a debug build's too: the readout comes by its key, by `?debug=1`
  or by `4` among the layers (`?layers=1,4,map`), and the note stands under `?debug=1` alone.
- **The page at `/rc/` asked with `?debug=1` answers every key a debug build does**: `1` to `7`, `M`, and `P`, `F9` and
  `B` for pictures. Nothing else of a debug build comes with it: the page keeps its run but for a word that
  `?debug=1` opens (`layers` is one), it counts nobody (the candidate never does), and `at`, `tile`, `force`,
  `pelican` and `frame-trace` stay a debug build's own. Asked with nothing it is a player's page.
- **A key with Control, Alt or Command is the browser's** and turns nothing. Shift alone is how she runs, so a key
  pressed meanwhile counts.
- **`P`, `F9` and `B` hand each picture to the browser as a download**: `001-attempt1-asked.png`, and for a burst
  `burst-<time>-001-frame-0001.png` and on, with `burst-<time>-001-burst.json` once it is over. A browser saves no
  folder, so what was the folder's name stands before each file's. `tools/clip.sh` reads a folder: put them in one
  and take that part of the names off.
- **The page's window reads `unknown`**: the game is told the px its picture is drawn with and no others.
- **A shadow drawn from a picture is outlined by that picture's box**, a passer-by's too, and a flock has a line for each
  bird's.

The mapping above is printed once on boot in a debug build. With no `--layers` flag and no
`--spikes`, a run opens with the readout on and the other six layers off, so an unflagged debug
run looks exactly as it did before this existed. `--layers 1,3,5,6,7` (or the page's own
`?layers=1,3,5,6,7`) sets which of the six non-readout layers start on instead, so a rig screenshot
of a particular disagreement is reproducible without a keypress; a malformed entry is dropped with
a printed note rather than failing the whole flag. `4` is not part of that list — it defaults on
already. `--spikes` starts `6` on the same way, whether or not `--layers` also names it.

## The city grid

**A trace says where she was and cannot say what she was walking around.** Most questions asked of
a log turn out to be questions about the layout — how far the nearest calm area is, whether a
closure cut anything, which street the spine is, why a park was never reached — and answering one
from a list of tile coordinates is a thing nobody does twice.

So a run writes `day<NN>-attempt<N>.png` into its own `maps/` folder: one four-pixel square per
tile, coloured by tile type, with the home, the calm areas, the main road, today's closures, the
day's corridor, every event the day placed and — at dusk — the trail she actually walked marked
over it. `TelemetryMap` does the drawing, on the tick the day starts or ends (it reads the day's live
plans and lists), and the PNG is encoded and written on a worker thread (`TelemetryPictureWriter`),
as the stills are.

**A day played twice writes two pictures.** A nerve retries a lost day without the calendar
advancing — `RunCalendar.finish_day()` spends the nerve and gives the resistance's day back — so
`Telemetry.begin_day()` is called again with the day it just failed at, and it counts how many
times that has happened. Every attempt names itself, including the first —
`day06-attempt1.png` / `day06-attempt1-dusk.png`, then `day06-attempt2.png`,
`day06-attempt2-dusk.png` — so the retry does not overwrite the picture of the day that went
wrong, which is the one worth keeping, and every filename in the folder has the same shape rather
than the first attempt reading differently from the rest.

- **It is not `--overview`.** That flag frames the *rendered* city — buildings, props, dusk, an
  act's colour cast — on a run somebody has to take deliberately. This is the grid, so it says what
  the generator decided rather than what the renderer drew, and it is written without being asked.
- **Per day, not per run.** The lattice is fixed for a run and **what a block is is not**: an arc
  requisitions a park, a fire leaves a shell, and today's closures are down. A single map taken at
  dawn on day 1 would be a lie by day 12. It is written twice a day — see "What the day placed".
- **Marks are outlines, lines and crosses, never fills**, so nothing can hide the ground it is
  describing — the commonest way a debug overlay lies is by covering the thing that was going to
  answer the question. Three things are filled and each is bounded rather than argued: the home,
  because it is a point rather than an area; a hard blocker, because there the ground *is* the mark;
  and a lethal event, at nine tiles of a street six or seven tiles wide on the handful of rows a day that end it.
  A crosshair reaching a
  block either way was built and taken back out: it is the only red in a picture with no other red
  in it, so it was already the first thing the eye lands on, and the reach was covering two streets
  to buy nothing.
- It has **its own** building colour rather than `Tile.ground_colour`'s `BUILDING` answer, whose
  `_:` arm returns `Palette.OUTLINE` under a comment saying the case only shows through bugs.
  Leaning on a fallback whose stated purpose is *this should never be seen* is how a contract
  quietly becomes untrue.
- **A precinct has no mark, and that is a correction rather than an omission.** A pedestrianised
  corridor is laid `SIDEWALK` all the way across, so the ground pass draws it as an unbroken pale
  band where every other street has a stripe of asphalt down its middle. An overlay on top of that
  repeats what the picture already says, which is the one kind of mark that can go out of date
  without anybody noticing. `tests/test_telemetry.gd` asserts the paving across the corridor, which
  is the fact rather than the overlay.

### The corridor

The picture also carries the day's **corridor** — `RouteTree`, the branch from the doorstep to
every calm area still worth reaching — as a **translucent violet** fill over every cell the tree
touches.

It is the one mark in the picture that is a **plan rather than a fact about the ground**, which is
why `render` takes it as an argument and draws nothing when there is none: a picture that invented
a plan when it was given none would be worse than a picture without one. `Telemetry.write_map`
draws the tree it is handed, the one the city grew at dawn (`DayStreets.route_tree()`), and grows
none of its own; the escape's city hands none, since its walk is two chains and not a tree.

**Cells rather than a stroke down the middle of every street.** `RouteTree` grows on
`ReachabilityGrid` cells, so a strand can cut a corner over a square and end at one cell of a park — a tree
made of whole streets could only ever be drawn as one, and drawing cells instead is what lets the
picture show exactly the ground a branch actually uses rather than the street it happens to run
beside.

**Every cell on the tree is drawn the same, and the fill is mixed into the ground rather than laid
over it.** Drawing a bundled street solid white and two tiles wide puts a third of the map under a
colour that hides everything beneath it, and makes the shared trunk read as the subject of the
picture rather than as a property of it. Transparency is a **mix** rather than an alpha, because
the image is `FORMAT_RGB8` — chosen so the file previews in a directory listing — and a colour with
an alpha component written into one is simply stored opaque.

What that costs is a diagnostic, recorded here rather than argued away: *a picture in which nothing
is shared is a tree that has quietly become a star* is not readable at a glance from this picture.
It is asserted directly instead, by `tests/test_route_tree.gd` (the cells that more than one branch
carries), which is
the stronger place for it — but it is not something a person notices without looking for it.

### The hard blockers

Every street a hard blocker took has it drawn in **teal**, filled — the wall at the end of a dead
end, and the whole street a big building was built over. The two read differently by shape rather
than by colour: a dead end is a stub at one end of a street, and a landmark is a street's whole
width with solid block either side of it. That is the one exception to
"outlines, never fills" above, and it is not a slip: the rule exists because a mark that covers
the ground stops the picture answering the question it was opened for, and here the ground *is*
the mark — the tiles under it were built over, and an outline round a wall leaves the middle of it
reading as the street it used to be.

It earns a colour rather than being left to show through as building, which is invisible: a two-tile
slab of dark building inside a dark street is exactly the thing nobody spots, and **a hard blocker
nobody can find in the one picture built to check placements might as well not have been placed.**

### What the day placed

Every **sited** event is drawn where the day put it, carrying the three things `docs/CITY.md`,
"The words for it", says about a placement:

| channel | says | values |
|---|---|---|
| colour | **role** — what it was placed *for* | wall (yellow), friction (blue), set piece (magenta), none (grey) |
| shape | **effect** — what it does to a route | lethal fills its three tiles, costly is a cross |
| a white pip in the middle | whether she **met** it | drawn only once she has come within outer radius — the field she can actually feel |

- **The role gets the colour because the role is the question.** A wall drawn *on* the corridor
  instead of beside it is the central defect a placement pass can have, and it is one glance to see
  here and invisible in every other tool. Reading it off a log means joining a `plan` line to a
  `near` line by hand, which is the thing nobody does twice.
- **`NONE` is deliberately the dullest thing in the picture.** It is not a fourth kind of
  placement, it is everything the day put down for a reason that is not about the route — an
  ambient playground, a scar the run left, a cat the director will site in front of her later.
- **An unplaced plan is not drawn**, and that is the honest answer rather than a gap. An
  `AHEAD_OF_PLAYER` row has no position at dawn, so drawing it anywhere would be the picture
  claiming a placement nothing made.
- A **routed** event also gets a faint band along the ground it covers. It is much fainter than
  the mark, and that number was set by looking: at the mark's own strength the routes were the
  loudest thing in the picture and read as *corridor* — thin coloured lines down the middle of
  streets, which is exactly what the violet is.

**And it is written twice a day, which is the only reason the pip means anything.**
`day<NN>.png` at dawn is purely *what the day intended*; `day<NN>-dusk.png` is the same picture
with the placements she actually walked up to burnt into it. Neither is derivable from the other
and neither is the more useful one — a wall in the wrong place is visible in the first, and *a
corridor with nothing on it ever met* is visible only in the second.

**The pip is a mark added rather than strength taken away.** Fading what she never reached is the
obvious design and it answers the wrong question: a wall in the far corner of a map she never walked
into is still a wall in the wrong place, and it is the placement no trace can report — so the
picture would whisper exactly the thing it exists to shout. Drawn instead, every mark stays at full
strength and the ones she met carry the pip on top of it.

**Met means she came within the event's own outer radius** — the field that actually reaches
her — not merely that `EventManager.stream_around` had loaded it into the world. Streaming happens
at `Tuning.EVENT_STREAM_RADIUS` (900px), more than twice the reach of a typical row, so a day where
she met eight of forty events and one where she was merely near forty are very different days, and
only the narrower question is the one worth answering. `TelemetryObserver._watch_met_events` keeps
the list; see "The trail" below for how it is carried to the picture.

### The trail

The dusk picture also carries **where she actually went**: one blended dot per sample, drawn in a
warm colour where she was walking and a hot red where she was running —
`Stroller.run_excess_ratio()`, read off the same sample rather than kept as a second trail.

`TelemetryObserver` accumulates the trail as a list in memory while the day runs and hands it to
`Telemetry.write_map` at dusk, the same way it already hands the day's corridor. **Sampled by
distance, not by frame** — one point roughly every tile (`TelemetryObserver.TRAIL_SAMPLE_DISTANCE`,
32px) — so a fast machine and a slow one produce the same trail and a 180-second day is a few
hundred points rather than growing with how long a frame took. Nothing is written to the log for
it: the trail is drawn, never logged, the same as the corridor.

**The dawn map keeps drawing no trail.** There is no walk yet, and a picture that invented one
would be worse than a picture without one — the same reasoning that keeps the corridor off a
picture given no tree. **A lost day restarts the trail**, in the same `TelemetryObserver.start()` reset that
clears everything else about yesterday: a rewound day was not walked.

**It has to be read *against* the corridor the day planned for her**, which is the entire value of
the picture existing — where she actually went, held next to where the day expected her to. Both
marks are blended into the ground rather than painted over it for the same reason: a trail solid
enough to hide the corridor underneath it would answer only half the question.

**`docs/evidence/archive/session-captures/2026-09-02/rig-2026-09-02T233549-seed4242-3c6d4b4-dirty-map-day01-dusk.png`** is the trail
reading rather than being argued for: day 1 of seed 4242, walked from the real doorstep with
`AutoScreenshot`'s `--walk 3s15e` — three seconds of south to clear the notch, then fifteen of east
along the pavement. The trail turns once, south into east, and runs continuously for about forty
tiles before the script lets go and she stands where it left her; every tile of it is verified
against that run's own dawn map, pixel for pixel, so what differs between the two pictures is the
trail and nothing else. It crosses two zebras and a signalled crossing cleanly, which a single held
direction never could show: a bare `--walk south` from the same doorstep meets this city's traffic
within the first half-dozen tiles and comes back a speck, which is what every dusk map taken before
the scripted walk existed showed. It carries no `MET_MARK` pip — the only thing she came close
enough to, `cat_dash`, was sited ahead of her by the director rather than placed at dawn, so it has
no dawn position for a glyph to sit on. The pip itself is proven against a plan placed by
construction, in `tests/test_telemetry.gd`'s `_check_a_glyph_says_what_it_is`.

## What it deliberately does not do

- **No aggregates, no summary at the end of a run.** Both are computable from the log when
  reading it, and neither can be un-computed back into an order.
- **No per-agent crowd entries, except on contact.** A few hundred agents would bury everything
  else, so the crowd is otherwise only its share of the meter. The exception is the one thing about
  it worth a line each: a contact is something the game *decides* rather than a state to be noticed,
  so `Crowd` reports it on `EventBus` and the observer writes it down. That split is deliberate —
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
  wearing a log's clothes. The dusk map's trail (see "The trail" above) is not an exception to
  this: it is sampled by distance rather than by timer, it is never written to the log, and it
  lives only in memory for the length of one day.

  **The `frame` entry is the one timed sample, and the test it passes is the same one.** What it
  records is not reconstructable from anything — not from the seed, not from the entries around
  it, not from a second run on another machine — because it is a fact about the device somebody
  was holding. A position is; a frame's cost on a stranger's phone is not.
