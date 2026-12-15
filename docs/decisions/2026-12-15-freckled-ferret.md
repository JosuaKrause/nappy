# freckled-ferret — The zoom flag widens her camera where she stands still · 2026-12-15 · not from an entry

**Nobody asked for this**: an agent taking captures met it, and the orchestrator filed it as a fault in a tool. `tools/shot.sh --zoom 0.25` took a picture no wider than without the flag on a day she stands still through (a rig's day 3 on, with no `--walk`), while its own comment promises one four times as wide each way.

**The cause.** The flag was written to her camera, and the viewport kept drawing at the zoom she plays at. Her camera smooths its place under physics interpolation, and once it is settled on a spot it hands the viewport a new zoom only when something moves it. With her standing nothing does, for as long as she stands. Days 1 and 2 walk her down the tutorial route (`DaySpec.walks_the_tutorial()`), which moves the camera, so the flag worked there; a rig starts the day with no door opening, so day 3 on stands still, and a played day behind her door's opening is the same stillness, not run with the flag. A capture that walks moves the camera, so there the flag always worked, which is why the fault hid.

**Built** (#2378), in `DevRig.apply_zoom()` (`src/dev/dev_rig.gd`): after the zoom is written, the camera's interpolation is reset and its scroll updated. Either alone is not enough: with the scroll's update alone the old zoom is drawn on that frame and the new one is blended in over the next ticks (0.6677 two ticks on in the suite), and the reset alone arrives a tick late. A scene recipe's own `camera.zoom` goes through the same function and gets it too. Evidence: `docs/evidence/zoom-flag-2026-12-15/`.

**Not checked:** it was reproduced on days 3 and 4 at one seed; that a played day behind her door's opening has it is read from the cause, not run.
