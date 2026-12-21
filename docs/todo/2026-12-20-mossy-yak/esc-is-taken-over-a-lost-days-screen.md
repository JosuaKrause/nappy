# Esc is taken over a lost day's screen and opens nothing

**What it is:** while the screen a lost day raises (and a lost escape section's outcome screen) shows, Esc is handled and does nothing, as it does during the lost day's beat (`_loss_hold.is_running()`). The pause screen does not open over it. The restart is on the screen.

**Where:**
- `src/main.gd`, `_unhandled_input()` and its doc comment: the guards today refuse Esc for the open pause, the title, the walk-in, the escape's brief and epilogue (`_flow.escape_screen_waits()`), the lost day's beat and the door's half second. The doc says Esc "opens over the summary too"; it is rewritten with the code to say it does not over a lost day's or a lost section's screen. Which screens count is asked of the screen (`_summary.is_showing()` and what it was raised for), not a flag in `main.gd` (**designing-classes**).
- Whether Esc reaches anything else on that screen (the summary's own keys) is read when this is built, and what it finds is said in the pull request; the black background the player saw is `PauseScreen`'s own.
- `_pause_on_focus_lost()`'s doc refers to this function's Esc rule and is read for what it says.
- Tests: the suite for `main.gd` (**writing-tests**) holds that Esc over a lost day's screen opens no pause and is handled, and over a lost escape section's screen the same; what Esc does on a normal day's summary is the builder's pick, open to the player's overturn, since the player's words name "the death screen" only.
