# gray-heron — The world stays grey behind the lost day's screen · 2026-12-21

gray-heron's one item, pull request #2519, on top of #2510 (Esc does nothing on a death screen). The player: "also, can we keep the game screen black and white after the death screen starts showing." (inbox #2484 in tall-goose). The lost day's beat drew the world grey and let the grey go just before the screen came up, so the colors returned behind it.

**Built:** the grey is up for exactly as long as a screen that tells of a loss is (`DaySummary.shows_a_loss()`): a lost day, a lost escape section, hard mode's `GAME OVER`. It goes up in the same call the beat ends in, so no frame in color comes between. The next day, a retry, a won ending and a restart give the colors back. It is the beat's own grey (`LossDrain`), kept by `main.gd`; the beat itself is unchanged.

**What it extends:** tawny-trout and frosty-lark decided the grey for the beat; nothing they state is overturned.

**Read from the player's words, and open to their overturn:**
- The cause is grey behind the screen too. Its own color and the dark edge belong to the beat.
- The screen's words and buttons, the meters and the clock keep their color, as they do through the beat.
- The badges at the edge of the screen stay down, since they are drawn above the grey.
- A `GAME OVER` that no beat led to stands over grey as well.

**What it looks like:** the screen darkens the world behind it by 86 %, so the difference is faint; it shows on her coat and the stroller (`docs/evidence/gray-heron-grey-behind-the-screen-2026-12-21/`).
