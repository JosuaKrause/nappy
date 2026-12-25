# A thought when the baby first falls asleep

"we should have a thought bubble the first time the baby falls asleep along the lines of she's
asleep let's head back home" (inbox #2853 in spotted-squirrel).

**Skills before a file is touched:** **cues**, **designing-classes**, **godot**, **writing-tests**,
**verify**.

## What exists

- **The thought bubbles** are in `src/player/hints/`. `HintKind` names each hint. A `HintWatcher` is
  one hint's question, asked every physics tick. `HintWatch` asks all of them and puts up the first
  in its list that applies, has shows left and has a picture. A bubble stands 4 s; a higher one
  replaces it once it has stood 1 s, or at once if it corrects what she does now; it waits under the
  exclamation mark; a bubble that had stood under 1 s when it was replaced gives its show back. The
  list, which is the order they win in, is `SimulationBuilder._hint_watchers()`.
- **The picture** of a hint is `HintPictures.of()`'s (no picture, no bubble), the sign beside it
  `HintSigns`'.
- **The words** on the HUD are chosen by `HintWords` (`src/ui/hint_words.gd`) from the texts
  `Texts.THOUGHT_*`; `HudLines` shows one line of text at a time. `tests/test_hud.gd` holds that
  every thought fits its label on one line.
- **The count** is `HintLedger` (`src/run/hint_ledger.gd`): shows per run by id, saved with the run,
  and a lost attempt gives its shows back. A lesson shows `Tuning.HINT_SHOWS_PER_LESSON` times (3);
  a watcher can name its own number (`shows_a_run()`).
- **The baby:** she emits `EventBus.return_phase_started` when she falls asleep, again each time she
  falls asleep after waking, and `Baby.force_sleep()` emits it too; `Baby.is_asleep()` answers
  whether she is asleep now. The watchers are handed no baby: the frame they are asked with
  (`HintFrame`) carries her position, her heading, the tick's length, whether she steers herself and
  whether the game is leading her. A narrow reader handed to the
  watcher, as the chalk mark's watcher is handed one by `main`, is one way.
- **What shows the moment today:** the sleeping mark over the pram (`Stroller._draw_baby_cue()`) and
  the home arrow (`HomeArrow`, shown on a day whose goal is home while she is returning, with "home"
  beside it on screen and a distance off it). The status line "asleep - go home" is drawn in a
  debug build only.
- **What is said at that moment today on day 1:** nothing about it. The way to the park and the
  wrong way stop once she has stood in the tutorial park; the other thoughts (a thing she sees, the
  crosswalk, crossing the street, turning back) can come on the way home as at any other time.

## What is asked

A thought in the bubble, with her words beside it, the first time the baby falls asleep, along the
lines of "she's asleep let's head back home", their words.

## What is read into it, and what is picked

Each is the assistant's, open to the player's overturn.

- **Once in a run.** Not each day, and not again after she wakes and is put down again.
- **It never loses its one show to another thought.** It waits for its moment: the watcher asks on
  every tick while the baby sleeps and the thought has not been seen, and it counts only once it has
  been seen, which is the watch's own measure (a bubble that stood 1 s).
- **A day tried again shows it again only if she never saw it** (the note's reading). The ledger does
  the other thing for every lesson: a lost attempt gives its shows back, and the way home is where
  a day is often lost. So the count of this one has to stay through a lost day. The plainer
  alternative is the ledger as it is, where a replayed day says it again.
- **A walk that ends within the bubble's first second** (a car, a day won on arrival) takes the
  bubble down with no refund: `HintWatch` counts a show as the bubble goes up and gives it back only
  when it is replaced, becomes obsolete or does not return from under the exclamation mark. Once the
  count stays through a lost day, a bubble she never saw would stay counted, so this one is refunded
  or withheld there.
- **Its place in the order** (a proposal): below the thoughts that correct what she does now (turn
  back, back to the route, the crosswalk, turn here) and those about things on the street, above the
  way to the park, the chalk mark and the gatehouse; it replaces nothing at once.
- **The words:** "She's asleep. I should head back home." Their words, "she's asleep let's head
  back home", say "let's", and her thoughts are first person singular, to herself, with no "let's"
  or "we" (inbox #2079 in dappled-otter; the record azure-toad), which
  `tests/test_hint_words.gd` holds for every line. They gave the words as "along the lines of", so
  the pick keeps what the line says in her voice. The other way is their "let's" as a stated
  exception, with that suite, the comment in `src/ui/texts.gd` and `docs/EVENTS.md` changed for it.
- **The picture** is the game's own art, one picture: the pram with its sleeping mark, or her own
  house's door (the builder's pick). No arrow or sign in the cloud, since the home arrow names the
  way.

## Where it must not show, and what must hold

- **The escape:** she is asleep from the start there (`DaySpec.starts_with_the_baby_asleep()`, a
  `force_sleep()` at every section and retry), and its city streets have thought bubbles. No thought:
  a walk that started with her asleep asks nothing.
- **Asleep on the doorstep:** the day is won in the same tick
  (`DayController._on_baby_asleep()`). Nothing is shown and nothing is counted, so the next time
  is still the first.
- **She wakes while it stands:** the line is no longer true, so the bubble is obsolete and goes
  after its second; if it had stood under a second the show is given back.
- **She is already walking home:** it is said all the same, since it states what happened. This goes
  against an older word, that a thought is never put up for a move she is already making (below,
  inbox #2043 in dappled-hawk); their newer words, the first time the baby falls asleep, win here.
- **A game continued from a save:** the run is saved when a day is started and between days. A run
  continued after she saw it on an earlier day shows nothing. A game closed in the middle of a
  walk resumes at that day's start with the count of that start and is charged as a lost day, so it
  can show again: the one exception to "a day tried again" above.

## The player's older words on thoughts that hold for this one

- "the thoughts don't read as thoughts. they read like a conversation. use \"Hmm, I should cross the
  street\" for example." (inbox #2079 in dappled-otter).
- "use text *only* as verbalization of the thoughts" (inbox #2073 in striped-hare).
- "for *every possible* thought bubble think about what it would teach the player and how it would do
  that. if it doesn't or teaches a wrong lesson, the thought bubble should not appear or it should
  be altered to make sense" (inbox #2066 in velvet-kestrel).
- "make it so it only shows a few times for each new lesson. we don't want to clutter everything with
  constant thought bubbles." (inbox #819 in curly-moose).
- "we need to be careful to not shower the player with too much information." (inbox #2040 in
  dappled-hawk).
- "if a bubble shows when the player is doing the right thing we potentially tell them to correct in
  the wrong direction" (inbox #2043 in dappled-hawk).
- "once a thought ends (because the player does the right thing) it should stay up a little bit
  longer or there should be a minimum time." (inbox #2357 in woolly-elk).
- "the thought should only come if she has to take an action." (inbox #2578 in plush-magpie). Here
  the action is the walk home.
- "the graphics don't look like the in-game counterparts so that's very confusing" (inbox #1811 in
  speckled-elk), of the bubble's pictures.
- "no, the picture is small. adding more things will clutter it." (inbox #2086 in merry-bison).

## Done when

Suites hold: it shows once when she falls asleep, waits behind a higher thought and still shows,
is not counted when she could not see it, a walk that ends inside its first second included, stays
counted after a lost day, and is silent in the escape, on the doorstep and when she wakes.
`docs/EVENTS.md` names it in the list of thoughts ("Thought bubble over the player") and gives it a
row in "What each thought teaches". A still of the bubble in the running game goes in the pull
request.
