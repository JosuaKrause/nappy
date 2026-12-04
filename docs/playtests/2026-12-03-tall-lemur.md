# Playtest tall-lemur — A lost day closes in on its cause before the next-day screen, every time

2026-12-03.

## #1974

1. **The note.**

   > when I lose it immediately goes to the next day screen -- what happened to the zoom in that we did

2. **Context** (the assistant's):

   Said in the chat on 2026-12-04. The loss beat (#1958, merged 2026-12-03, and #1797 before it; src/day/loss_hold.gd LossHold): a lost day flashes white, goes grey, and the camera eases in (up to 1.25 times her zoom) on what caused it for about 2.5 s before the summary. main.gd's _show_the_day_over() runs it only when DayEnd.shows_its_cause(), which DayDirector marks for LOST_HARD_FAIL and LOST_CRYING only (a timeout skips it); a day ending a section or continuing into the escape raises its screen directly; and LossHold says "a tap or a key skips it".

3. **Read as:** (the assistant's interpretation, not the player's words)

   Every lost day plays the beat that closes in on what caused it before the day-over screen; the player is seeing the screen at once. Find which path skips it on the player's losses (a press already held when the day ends skipping it, a timeout, the escape's sections, or a build without it) and make the beat play on every loss.

4. **The player's words.**

   > A tap or key press skips the beat. -- you don't see the problem with this?

5. **Context** (the assistant's):

   Said in the chat on 2026-12-04, quoting the orchestrator's message that LossHold's skip on a tap or key press was the main suspect, and that the fix would keep a skip for a press starting after the beat began.

6. **Read as:** (the assistant's interpretation, not the player's words)

   The loss beat cannot be skipped at all: the player is tapping to walk the whole day, so any skip input ends the beat they are meant to see. The beat (about 2.5 s) always plays out in full before the day-over screen.

7. **The player's words.**

   > also show the loss message during the scene

8. **Context** (the assistant's):

   Said in the chat on 2026-12-04, right after the loss beat was made unskippable. The day-over screen (SummaryModel.day_over, src/ui/day_summary.gd) states why the day was lost (minty-lemur #785: a loss states its reason); today that reason appears only once the beat has ended and the screen is up.

9. **Read as:** (the assistant's interpretation, not the player's words)

   While the loss beat plays (flash, grey, the camera closing in on the cause), the reason the day was lost is on screen: the same words the day-over screen gives as the reason, shown over the beat, so the player reads why while seeing what. The orchestrator's picks, open to overturn: the line comes up with the grey and stays through the hold, in the screen's colour (not grey), placed clear of her and the cause; the day-over screen still states it.

10. **The player's words.**

    > so ambiguous scenes are still explained

11. **Context** (the assistant's):

    Said in the chat on 2026-12-04, right after "also show the loss message during the scene": the reason for the request.

12. **The player's words.**

    > the text at the top is better -- that way it doesn't jump around when switching to the "next day" screen

13. **Context** (the assistant's):

    Said in the chat on 2026-12-03 (local), about the loss's reason shown in words during the loss beat (this note's earlier ask); the orchestrator's pick had placed it in the darkened band, bottom or top centre.

14. **Read as:** (the assistant's interpretation, not the player's words)

    The reason line during the loss beat stands at the top of the screen, where the day-over screen puts the same words, so when the screen comes up the text stays where it was instead of jumping.

## #1983

1. **The note.**

   > the text of the loss scene and the day street should just be the same

2. **Context** (the assistant's):

   Said in the chat on 2026-12-03 (local), about PR #1982: the loss beat shows the day-over screen's title at the title's place; the orchestrator had just asked the builder for a plain sentence per cause group for crying days with no single cause. "day street" is read as "day screen" (the day-over screen that follows the beat).

3. **Read as:** (the assistant's interpretation, not the player's words)

   The words on screen during the loss beat are exactly the day-over screen's words for that loss (the same text, from the same source, at the same place), so nothing changes when the screen comes up; any new reason sentence goes into both at once.

## #1984

1. **The note.**

   > also, the ..too many people around her is too long and has an additional line break

2. **Context** (the assistant's):

   Said in the chat on 2026-12-03 (local), right after asking that the loss scene and the day-over screen show the same text (inbox #1983). The line is new on this pull request's branch: the crowd reason in src/ui/texts.gd, written for the no-single-cause crying days.

3. **Read as:** (the assistant's interpretation, not the player's words)

   The loss reason that ends "...too many people around her" is too long and breaks onto an extra line: it is shortened so it fits on the title's lines with no extra break, on the day-over screen and in the loss beat alike.
