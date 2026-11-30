# breezy-owl — A rig holds a key through a capture · 2026-11-30

Filed from PR #412, which needed a still of her walking by keyboard and could not take one; the player: "no need for proof there" · "I will see it in game", so it was filed `later` and is built now because the player asked for every open item to be continued so the game can be judged once it is stable (inbox #1869 in misty-chipmunk).

**Three causes, three fixes** in `AutoScreenshot` (`src/dev/auto_screenshot.gd`):

- `--press key:<name>` built an `InputEventKey` with `keycode` only, and every move binding in `project.godot` is `physical_keycode`-only, so `key:d` never pressed `move_right`. A key now sets `physical_keycode` as well.
- `_tap()` sent a press and its release in the same frame, which moves nobody. A movement action, `run`, or a bare key bound to one (`key:w a s d`, the arrows, `key:shift`) is now held: the action is pressed, a bare key's event is sent beside it (tagged like a tap's so a locked-out rig hears it), and it stays down.
- The game lets go of movement of its own accord: the touch controls release every direction whenever the tree pauses (a section's brief pauses it). A direction pressed once would be gone, so `_physics_process()` presses a held `--walk` direction and every held `--press` again each tick.
- `_process()` released `--walk`'s and `--flee`'s direction before awaiting the captured frame. Nothing is let go there now; `_release_inputs()` runs once the frame has been read, on the headless refusal, and when the rig leaves the tree.

**Picks, open to overturn.** (1) What counts as held is the movement actions, `run` and the keys bound to them; every other word stays a tap, since a held `pause` or `key:r` would repeat what a person's one press does. (2) A held press is down from its time until the capture is read, not for a duration: `--press key:d 0.5` means "from 0.5 s", the capture ends it. (3) Holds are released in `_exit_tree`, so a rig that is freed holds nothing, which also lets the test reach the release through the rig leaving the tree rather than a private call.

**Held by** `tests/test_auto_screenshot.gd`: a child process asks `Input` what is down at the capture's `before_capture` (`--walk east` and a held `key:w` both are), `key:d` presses `move_right` and stays down frames later and is let go when the rig is freed, and a tapped key carries both codes. Evidence: `docs/evidence/breezy-owl-held-key-and-escape-brief-2026-11-30/`.

