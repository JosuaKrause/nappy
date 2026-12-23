# gray-puffin — Her door shuts as soon as she is out · 2026-12-22 · not from an entry


**The player's words.** After a clip of the riot van's door, which stands open behind its two men (inbox #2673): "in general doors should close immediately after the person appeared". Of her own door before (inbox #2081 in dappled-otter): "the door should open, then the player should spawn, and the door should close again". "In general" is read as covering her own street door.

## What is built

- **Her door shuts by the rule of every door somebody comes out of** (the vehicles' is `VehicleDoor.passage()`, record minty-squirrel): in the first picture she is in it still stands open behind her, and in the very next it is shut. A door already shut in her first picture reads as her coming through a closed door, which the vehicle doors' review turned down for the police car. The half second it stands open before she appears stays (`OPEN_SECONDS`). It holds for every day's start, for day 1's opening shot and for a skip of it.
- **A picture is counted as a process frame** (`DoorOpening._process()`): the door shuts on the first frame after the one she stepped out in. That holds at any tick rate and frame rate, for the beat's own end, which falls on a tick, and for a press between two. `tests/test_door_opening.gd` reads it picture by picture at 30 and 60 ticks a second, with many pictures to a tick and several ticks to a picture.
- **The sequence has one length and one signal.** The 0.6 second close beat, its stage and the `closed` signals of `DoorOpening` and `OpeningShot` are gone: the opening shot is over at its hand-back, the doorstep's walkers are let back as she is out, and the door opening keeps running while the tree is paused, so that a pause opening as she steps out does not hold the door open.
- **No sound** is involved: the game plays none.
- **She does not stand clear of the opening as drawn.** Her head and shoulders are before the doorway, and she is drawn over the door (her feet are south of its foot), so the shut leaf is behind her and nothing shuts across her. On the ground she stands half a tile out from the sill and the leaf swings inward. Where she is put down is unchanged.
- `tests/probes/misty_llama_door_burst.gd` saves every picture from the door's opening to a second after the open beat, for any day and with the sealed door.

Days 1, 3 and 11 with the sealed door were captured, every picture (`docs/evidence/door-shuts-as-she-appears-2026-12-22/`).

## Picks open to the player's overturn

- **The doorstep's walkers are let back as she is out**, one picture before the door is shut, which is the hand-back of the opening shot.

## Rejected

- **The door shut in the first picture she is in**: she reads as having come through a closed door.
- **A close beat counted in seconds or ticks**: a slow frame covers several ticks, so a door shut a tick after she steps out can be shut before she is ever drawn, and a screen that draws several pictures to a tick keeps it open for more than one.
