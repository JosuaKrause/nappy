# snowy-koala — A man out of a vehicle is there whole and gone whole, and looks at the one he is after · 2026-12-14 · not from an entry

**The player's words.** On the clips of the unmarked van's scene (the record brisk-toad-azure-hare), direct quote: "the growing out of a car looks odd. it works for the fire fighters because they are hidden by the car. for in front of the car let's try popping them in and out" (inbox #2329 in pebbly-otter).

**Where the growing was.** In no version of the game. It was drawn by the exchange of brisk-toad-azure-hare alone, the script that puts the modelled van and its door into a checkout for the recording: a man at the door pressed shorter and darkened for 0.35 seconds, and a passer-by likewise. In the game every man a vehicle lets out, and the passer-by one brings back, is there whole from one frame to the next and gone the same way: the unmarked van's one, the patrol car's one, and the raid's two.

**Changed.** The rim round a man who is in at the door was still traced for the frame before he is freed, an outline of nobody; it goes on his frame (`EventLook.draw_body()`).

**The player's further words**, on the same clips, direct quote: "also the police officer should look at its victim. right they raise their hand and then go the other way to drag the bystander" (inbox #2329 in pebbly-otter).

**How it was.** Every man was turned to her on each tick of his raised hand by the pursuit (`EventPursuit`), the one who takes a passer-by too, and that one chose whom he takes only when the hand came down (`EventGrab`). On the single frame between being put down and his first tick every man faced east.

**Now.** The man who takes a passer-by chooses as he gets out, the nearest in her view and in his reach as before, keeps to that one, and looks at them until he runs; the man who comes for her looks at her; both from the frame they are put down. With nobody in reach he looks out from the van's door.

**What it replaces.** "they should be indistinguishable from each to other to imply the same risk even if one of them is not a danger to player" (inbox #2016 in downy-owl) held until the man ran; it now holds until he is out. From the way he looks she can tell whom he is after a second before he runs. The mark over her head and the doubled caret stay withheld while the hand is up, for both men.

**"Not obvious from the getgo".** The same note says "if it's a random person then it shouldn't be obvious from the getgo that that person is about to be taken" (inbox #2016 in downy-owl). Read now: "from the getgo" is the van's arrival and its stop, which still single nobody out, since the van stops wherever a passer-by is within its reach of the door, as the other kind would. From the frame he is out his eyes pick the person out, a second before he runs, as the player's newer words ask.

**Measured by the review** (pull request #2341), with the probe `tests/probes/brisk_marmot_passers_by.gd` on day 8, the policeman's van that takes a passer-by, in the cities 4242, 1 and 77, 42 passes, the same on main and on this change. The stops are the same, 18. Main takes somebody at 18 of 18 stops, this change at 17 of 18: in the pass 4242/8/11 he keeps to the walker he chose as he got out and runs his 7 seconds without reaching them, written "none reached in time", where the choice at the hand coming down reached one. A take whole in her view with her standing still from the stop is 16 of 18 on main and 15 of 17 here. One in 18 is under what the probe itself reports (more than two passes of "none reached in time"), so nothing was tuned; days 10 to 14 were not run.

**Who else raises a hand.** The men of the patrol car and of the raid, the roadblock's guard and day 13's guard look at her, whom they are after. The guards at the checkpoint huts and the alley posts raise it facing the viewer, wherever she is, and were left: their hand is a warning at a crossing, they go for nobody, and the one who comes is another man.

**Rejected.** Looking at her when nobody is in reach: it would say he is after her. Choosing again at the moment he runs: he would look at one and run at another, what the player saw.

**Shown.** The three scenes of brisk-toad-azure-hare again, old beside new, with the modelled van and its door: the door slides open, he is there with his hand up, and back, he is gone and the door shuts. The exchange lost its growing for it. Evidence: `docs/evidence/snowy-koala-men-pop-out-of-vehicles-2026-12-14/`.

**Picks, open to the player's overturn.** He is there when the door is open and not while it slides, with his hand already up. The passer-by and he go on the same frame, and not one after the other. The glow round him comes up over its 0.3 seconds as every glow does, though he does not.

**Left to the entry olive-raven: the far side.** A man who gets out on the side away from the viewer is drawn under the vehicle already, but he is put down 23 pixels from its middle, on the screen the roof's far edge, so he stands on the roof. Coming out from behind it, as the firefighters do, needs a cut of his picture, his rim and his shadow at the vehicle's body for as long as he is near it, which no look of a man has.

**In the game of 2026-12-26.** The men are drawn from their models there, and nothing of the change had to be built another way: he looks, chooses and is gone by the same calls, and the test that he is whole on every frame reads his pictures from his model. Main has one rule for the doors of vehicles (`VehicleDoor`, the record brisk-toad-leafy-hedgehog) and draws no door, so he is there as the van stops. The van is still the old drawing. Both scenes were filmed in the running game, with nothing exchanged: `docs/evidence/snowy-koala-men-out-of-the-van-in-todays-game-2026-12-26/`.

**Measured again there**, with the same probe on the same 42 passes of day 8. The taking van stops 22 times on both. Main takes somebody at 20 of 22 stops and finds nobody in reach at the other two (4242/8/5 and 77/8/2), where it chooses only as the hand comes down; this change takes somebody at 22 of 22, those two included. A take whole in her view with her standing still from the stop is 17 of 22 on main and 16 of 22 here. The difference is one pass, 4242/8/4: there he keeps to the walker he chose, who is outside her picture by the time he has them. That is the price of keeping to one walker. Nothing was tuned; days 10 to 14 were not run.

**What the player said later.** "can we transition somehow when people come out of or go in to a car?" (inbox #2350 in woolly-elk) and "Yeah the person can simply appear (no growing or fading) if the door is open" (inbox #2614 in merry-alpaca) ask for more than a bare appearing. Neither is built here: the opening door is the entry pebbly-egret's, and coming out from behind the vehicle is the entry olive-raven's.
