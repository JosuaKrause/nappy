priority: next

# curly-trout — The glow line runs under the pause: a paused second counts as shown · filed 2026-12-07

**The player's words it serves.** The player must *learn* that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk).

**What is true now.** The HUD is never paused: `main` adds it under `Main`, which processes always, and does not call `_pauses_with_the_game()` on it, so `HUD._process()` steps `HudLines` (`HudLines.step()` in `src/ui/hud_lines.gd`) while the tree is paused; nothing records whether that is deliberate. So the glow line's three seconds (`GLOW_LINE_SECONDS`) run under the pause screen and the day summary too. A line that goes up just before the player pauses runs out under the pause screen or the summary and counts as shown, so the run never says it again.

**The question.** Whether a paused second counts as shown. Two readings, neither proposed: (1) a paused second counts, as the line's clock runs today, so a line the pause covers is spent; (2) a paused second does not count, so the line's clock and its shown seconds stand still while the game is paused and the line is there when play returns.

Nothing about how often this happens has been measured.
