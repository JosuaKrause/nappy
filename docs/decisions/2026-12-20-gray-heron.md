# gray-heron — The world stays grey behind the lost day's screen · 2026-12-21

gray-heron's one item, pull request #2519, on top of #2510 (Esc does nothing on a death screen). The player: "also, can we keep the game screen black and white after the death screen starts showing." (inbox #2484 in tall-goose). The lost day's beat drew the world grey and let the grey go just before the screen came up, so the colors returned behind it.

**Built:** the grey is up for exactly as long as a screen that tells of a loss is (`DaySummary.shows_a_loss()`): a lost day, a lost escape section, hard mode's `GAME OVER`. It goes up in the same call the beat ends in, so no frame in color comes between. The next day, a retry, a won ending and a restart give the colors back. It is the beat's own grey (`LossDrain`), kept by `main.gd`; the beat itself is unchanged.

**What it extends:** tawny-trout and frosty-lark decided the grey for the beat; nothing they state is overturned.

**Read from the player's words, and open to their overturn:**
- The cause is grey behind the screen too. Its own color and the dark edge belong to the beat.
- The screen's words and buttons, the meters and the clock keep their color, as they do through the beat.
- The badges at the edge of the screen stay down, since they are drawn above the grey.
- A `GAME OVER` that no beat led to stands over grey as well.

**The screen of a loss is lighter than that of a won day**, since the grey was hardly seen under the darkness all screens had. The player, shown it and asked whether it should be lighter: "yeah lighten it" (inbox #2521). It darkens the world by 72 % where a won day's screen darkens it by 86 %. 72 is the builder's pick, between the 75 and the 65 of the four strengths that were compared (86, 75, 65 and 55), open to the player's overturn: the world is plainly seen, and the smallest words keep a contrast of 4.7 to 1 even over pure white. The red `GAME OVER` is a lighter red with a black outline, so that it stands off the lighter ground.

**What it looks like:** `docs/evidence/gray-heron-grey-behind-the-screen-2026-12-21/`, before and after by day and at dusk, the four steps side by side, and `GAME OVER`.
