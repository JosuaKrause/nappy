# freckled-ferret — The zoom flag widens her camera where she waits at her door · 2026-12-15 · not from an entry

**Nobody asked for this**: an agent taking captures met it, and the orchestrator filed it as a fault in a tool. `tools/shot.sh --zoom 0.25` took a picture no wider than without the flag on a day that waits at her door, while its own comment promises one four times as wide each way.

**The cause.** The flag was written to her camera, and the viewport kept drawing at the zoom she plays at. Her camera smooths its place under physics interpolation, and once it is settled on a spot it hands the viewport a new zoom only when something moves it. With her standing behind the door nothing does, for as long as she stands. A capture that walks moves the camera, so there the flag always worked, which is why the fault hid.

**Built** (#2378), in `DevRig.apply_zoom()` (`src/dev/dev_rig.gd`): after the zoom is written, the camera's interpolation is reset and its scroll updated. Either alone is not enough: the scroll's update left the viewport at the old zoom, and the reset arrived a tick late. A scene recipe's own `camera.zoom` goes through the same function and gets it too. Evidence: `docs/evidence/zoom-flag-2026-12-15/`.

**Not checked:** it was reproduced on day 3 at one seed; that every day which opens at her door had it is read from the cause.
