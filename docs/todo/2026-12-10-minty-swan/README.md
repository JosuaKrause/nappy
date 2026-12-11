priority: now

# minty-swan — A morning fade from the title screen to the park, and the veil goes · filed 2026-12-10

**The player's words** (inbox #2098 in tiny-swan; the playtest file is `docs/playtests/2026-12-10-tiny-swan.md`), direct quote: "the cross fade was for going from the title screen to the park". It answers the orchestrator's explanation of the warm tint the player saw before she appeared, and corrects how the entry misty-hawk read their earlier note, inbox #2088 in freckled-owl: "can we have a cross-fade or morning fade to the game start camera. right now it's abrupt. this is only needed for the first day because of the camera pan".

**Read as** (the filer's reading): the fade is a cross-fade at the cut from the title screen to the opening shot's first picture of the park. The warm veil before she appears is not what they asked for, and it goes.

**Second note, how a morning fade runs** (inbox #2102 in tiny-swan, direct quote): "if you want a morning fade then first fade to black then over morning colors to normal".

**Read as** (the filer's reading of #2102): at the title-to-park cut a morning fade is allowed, and if there is one it runs in this order: the title fades to black, then the park comes up from black through warm morning colours to its normal colours. No tint is ever laid over a picture that is already showing normally, which is what the veil did.

**What exists today** (searched: `tools/decisions.sh --in all fade`, the records cozy-toad and misty-hawk, `src/main.gd`, `src/day/opening_shot.gd`, `src/day/opening_veil.gd`, `src/ui/title_screen.gd`).
- The title's press is a hard cut: `Main._on_title_start()` calls `TitleScreen.close()`, which only sets `visible = false`, then `_begin_the_day()` starts the shot (`_play_the_opening_shot()`) whose first picture is the park. Nothing fades between the two. On a resumed day 1 the shot plays behind the resume brief and begins when the brief's continue is pressed (`_on_summary_continued()` reaches `_begin_the_day()`), also a cut.
- The record misty-hawk (`docs/decisions/2026-12-09-misty-hawk.md`) read #2088's "game start camera" as the hand-over from the pan to her own camera and built `OpeningVeil` (`src/day/opening_veil.gd`): "A warm veil (colour 1.0, 0.9, 0.7) on a layer-0 canvas layer rises to `PEAK` 0.4 over `RISE_SECONDS` 0.8 up to the hand-over, then falls to nothing over the door's closing time." It lists "The morning veil chosen over a cross-fade" among its picks left open to overturn. `Main._play_the_opening_shot()` makes it and `_on_opening_shot_finished()` pauses it with the game; `docs/MECHANICS.md` ("A morning fade eases the pan into play") and `docs/ARCHITECTURE.md` describe it; `tests/test_opening_veil.gd` and `tests/test_main.gd` test it.
- No other record or playtest holds a title-to-park fade. The record cozy-toad ended the pan on her own settled view so the hand-over has no jump; that stays.

**The item.** `title-to-park-cross-fade.md`: this entry replaces misty-hawk's veil (its rise over the pan's last 0.8 s and its fall as the door shuts) with a fade at the cut from the title to the shot's first picture, and removes the veil and its code.

**Proposed, not asked for** (the orchestrator's pick, open to the player's overturn): build the morning fade rather than the plain cross-fade, since #2088 offered either ("a cross-fade or morning fade") and #2102 says how the morning one runs. Lengths: about 0.4 s for the title to fade to black, then about 1.2 s from black through the morning colours to normal, as the pan begins. A skip lands on the normal picture with no pop. **The named alternative** is the plain cross-fade of the two pictures with no tint, about 0.6 s, which replaces the pick if the player prefers it. Whether the resumed day 1's cut from its brief to the shot also fades is not in the player's words; the filer reads "wherever else the title hands to that shot" as including it, and the builder may take the smaller pick and say so.
