# frosty-lark — A lost day's beat cannot be skipped, plays on every loss and states its reason · 2026-12-03 · not from an entry

Inbox #1974 (the player, chat 2026-12-04), #1976, #1983 and #1984. It follows the record of the lost-day beat
(tawny-trout, "A lost day zooms in on what caused it"), whose beat it changes in three ways: nothing
skips it, every lost day plays it, and the loss's own sentence is on screen through it.

## What the player said

- "when I lose it immediately goes to the next day screen -- what happened to the zoom in that we did"
- On a plan to keep a skip for a fresh press: "A tap or key press skips the beat. -- you don't see the
  problem with this?"
- "also show the loss message during the scene", for the reason: "so ambiguous scenes are still
  explained".
- "the text at the top is better -- that way it doesn't jump around when switching to the \"next day\"
  screen".
- Inbox #1976: "we always want multiple channels to convery information to the user". The sentence
  beside the picture is a case of it.

## The cause found

The beat's own skip. `LossHold` ended on any non-repeat press of a key, a mouse button, a touch or a
joypad button, from its first frame. She is walked by taps and by keys, and a player steering to the
last instant has a press landing as the day ends (the touch controls read presses in `_input` and
mark none handled, so the beat's `_unhandled_input` sees them too): the beat ended in its first frame
and the summary came up at once, which reads as "it goes straight to the next day screen". Found by
reading the input path and the beat's timing. It was not reproduced on a player's own run of the old
build (no input script drives a held tap across a loss), so it is the likely cause, not a proven one;
a second cause stands beside it:

- **A day lost to the clock had no beat at all** (`DayDirector.finish_day()` marked only a hard fail
  and a crying day). A clock loss is the commonest loss of a day that is walked slowly, so the player
  meets it often.

The escape's sections already played the beat for a hard fail and a crying day (`_finish_the_section()`
reaches `_show_the_day_over()`); the same timeout gap held there. A scripted recipe's lost attempt
retries without any screen, a dev path the player does not have.

## What was built

- **Nothing skips the beat.** `LossHold` has no input handling. A tap, a key, a touch, a held key's
  repeats and a release leave it running to its end (`STILL_SECONDS` + `EASE_SECONDS` +
  `HOLD_SECONDS`). **Esc is one more way out that is closed**: `Main._unhandled_input()` took Esc as
  the pause and, with the beat no longer taking it first, would have opened the pause over it and
  unpaused the world behind it; it now takes Esc and does nothing while the beat runs. The window
  losing focus already opened no pause over it (`Main._pause_on_focus_lost()`). A grace period for
  presses in the first moment was built first and dropped on the player's words above: a skip of any
  kind is what he objects to.
- **Every lost day plays it**: `DayDirector.finish_day()` marks every loss, so a timeout plays it on
  her (`hold_on_her`: grey, zoomed in on her, nothing marked). A win does not.
- **The loss's sentence is on screen through it** (`LossReason`): the day-over screen's own title
  (`SummaryModel.day_over()`'s, so one source), up once the flash has faded and kept through the hold,
  freed with the beat. It is built by the summary screen (`DaySummary.echo_the_title()`) from its own
  layout: the title label's size, colour, line breaks and the place its centred column puts it for this
  model's lines, so that when the screen comes up the words do not move (measured in a burst: the same
  pixels to within a pixel; `tests/test_main.gd` holds it within 1.5 px for a hard fail, a crying day
  and a timeout). It keeps its colour as the HUD does and carries a dark outline the screen does not
  need. It replaces the orchestrator's picks of a bottom or top centre, the player having named the top
  and the reason (no jump).
- Tests: `test_loss_hold.gd` (no kind of press ends the beat, a key held across the loss and its
  release included; the reason layer's timing), `test_main.gd` (for a hard fail, a crying day and a
  timeout: the beat runs, taps, a key and Esc leave it running with the summary down and no pause,
  the sentence is the screen's own words and stands where the screen's does), `test_day_director.gd`
  (every lost result shows the beat, a win does not), and the escape's lost section in `finale_rig.gd`.
  Suites that lose a day and read the screen call `Boot.wait_out_the_loss_beat()`, which waits the
  beat out on real frames, in place of the old helper that pressed a key.

## What the reasons say, kind by kind

The sentence is only as clear as the words the day-over screen gives each loss:

- **A hard fail** names what struck her or caught her, in a sentence of its own per row
  (`Texts.HARD_FAIL_TEXT`): clear. A hard fail with no row's text says "It went wrong."
  (`DAY_LOST_DEFAULT`), which explains nothing; only a row added without its line meets it.
- **The clock running out** says "Dusk. You are still out.": it says what happened, not that the day's
  time ran out; readable, plain.
- **A crying day** said "She started crying after 0:03. There is no settling her now." whatever
  caused it, which does not say which of the crowd, the traffic as a whole or her own running did:
  the vague one, and the loss the beat has least to show. It now has a sentence per no-single-cause
  group (`LossCause`: `crowd`, `traffic`, `self`), `Texts.CRYING_BY_GROUP`, worded by the builder and
  open to the player's overturn ("She started crying. Too many people crowded around her.", "She started crying. The
  traffic noise was too much for her." and "She started crying. All the rushing around upset her."), picked in `DayDirector.finish_day()` from the cause, so the beat and the screen carry the
  same words. A crying day lost to one thing in the world keeps the general sentence, the picture
  showing the cause. Each is shorter than the title's column so it breaks nowhere of its own
  (inbox #1984: "also, the ..too many people around her is too long and has an additional line
  break"; `tests/test_sentence_lines_render.gd` holds it); inbox #1983: "the text of the loss scene
  and the day street should just be the same" (read as the day screen): one source, the beat's label
  is the screen's own title laid out with its wrapping.

## Review round 1

The sentence stands in the 1280x720 design box and its layer is turned with the screens' while the view
is rotated (it lay sideways and jumped at the hand-off in portrait); the three crying sentences were
reworded in American English and for what they say ("wore her out" read as the tiring that helps her
sleep); the day-over model is built once in `Main._show_the_day_over()` and handed to the beat and the
screen; `DayController`'s crying reason is the general `Texts.crying_reason("")`, the one function that
works the sentence out.

## Open to the player's overturn

The sentence's place (the summary's own, in the upper half): for a loss no one thing caused the beat frames
her below the sentence's band, so her thought bubble stays visible and the sentence covers nothing of her
(`LossHold.hold_on_her()`, the orchestrator's pick from the player's "the text at the top", chosen over
letting the sentence cover the bubble); a cause standing near the middle of the upper half in a beat that
frames a cause can still stand under the words; the dark outline; that the sentence is
the day-over title with its clock ("After 0:05.") rather than the reason alone; that a clock loss is
framed on her.

## Evidence

`docs/evidence/loss-beat-no-skip-2026-12-04/`: a car strike and a crying day with no one cause, each
across the hand-off to the screen.
