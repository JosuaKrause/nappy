# pebbly-newt — The intro rests two seconds once the park has come up whole · 2026-12-22

pebbly-newt's one item, in one pull request with tall-penguin (the speed), round-llama (the people) and dotted-koala (the way).

**The rest was too short because it ran under the fade.** `OpeningShot.REST_SECONDS` was 1.0, counted from the shot's first frame, and the picture alone takes 1.2 s to come up (`MorningFadeClock.IN_SECONDS`): the camera moved before the park was whole. The player asked whether the rest was measured from the end of the fade (inbox #2566 in fluffy-koala); it was not.

**Now it is 2 seconds, counted from when the picture is whole.** `OpeningShot.begin()` is handed the seconds until then (`whole_in`): the fade's under the morning fade, 0 on a resumed day, whose shot is cut to with no fade. Everything that reads the shot's length (the ground kept free of cars, the door) asks the shot, which adds the fade, the rest and the way once.

**Chosen, open to the player's overturn:** the 2 seconds, the orchestrator's pick. The player saw them in the clips of inbox #2588 in tiny-pelican and asked for no other rest.
