# sandy-bunny — The new game's run log takes no picture by itself and is trimmed · 2026-12-28

The run log is the trace of what happens in a run. In the game in Rust it is shorter than the old game's and
takes no picture by itself. It is built in the crate `the-run-log` (#3015). Nothing changes in play, and the old
game's log stays as it is.

**The player's words** (inbox #3020 in amber-kestrel), asked in the session on 2026-12-27:

- "Do we still need the auto screenshots? Are you using them?"
- To the answer that the session does not use the pictures the run log takes by itself (a chase, the red mark, a
  lost day; up to six a day), and whether to leave them out of the new game: "Yes leave them out also trim the
  logs of things you don't need"

**Read as** (the assistant's reading, not the player's words): the three automatic pictures are not carried over,
and neither are the kinds of lines that nobody reading a log back needs. The lines that stay are equal to the old
game's, so that the rewrite can be checked against it.

## What is left out

- The pictures taken by themselves, so the log makes no page download anything. The picture a person asks for by
  a key stays, and so do the picture tools.
- The day's map with its marks, which nobody reads in the new game.
- The lines `frame`, `spike`, `texture` and `turn`; `path` off and onto the corridor; `plan regions:`;
  `plan hint shows left:`; a thought bubble's `obsolete`, `seen` and given-back lines; and the second of two
  identical `nerve` lines that name the run's mode.

One list says which lines are left out, `base::run_trace::is_left_out_of_the_log`. The log drops them, and the
comparisons with the old game's logs leave them out of the old log by the same list.

**Which lines count as not needed is the builder's pick**, open to the player's overturn: the player named no
kind. A thought bubble's line as it goes up stays, being the one written for every thought, and `switched routes`
stays, being no line of stepping off or onto the corridor.
