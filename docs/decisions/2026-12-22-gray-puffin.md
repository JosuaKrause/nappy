# gray-puffin — Her door shuts as soon as she is out · 2026-12-22 · not from an entry


**The player's words.** After a clip of the riot van's door, which stands open behind its two men (inbox #2673): "in general doors should close immediately after the person appeared". Of her own door before (inbox #2081 in dappled-otter): "the door should open, then the player should spawn, and the door should close again". "In general" is read as covering her own street door.

## What is built

- **Her door shuts on the tick she steps out** (`DoorOpening._step_out()`): it swings shut and says `stepped_out`, so the first picture with her in it has the shut door. The half second it stands open before she appears stays (`OPEN_SECONDS`). It holds for every day's start and for day 1's opening shot, whose hand-back is that moment.
- **The sequence has one beat and one signal.** The 0.6 second close beat, its stage and the `closed` signals of `DoorOpening` and `OpeningShot` are gone: the shot is over at its hand-back, the doorstep's walkers are let back as she is out, and nothing is switched to pause with the game afterwards, since the sequence runs nothing then.
- **A skip** of the shot shows her before the shut door, with no open door seen.
- **No sound** is involved: the game plays none.
- **She does not stand clear of the opening as drawn.** Her head and shoulders are before the doorway, and she is drawn over the door (her feet are south of its foot), so the shut leaf is behind her and nothing shuts across her. Where she is put down is unchanged.
- `tests/probes/misty_llama_door_burst.gd` saves every picture from the door's opening to a second after it, one to a physics tick, for any day and with the sealed door.

Days 1, 3 and 11 with the sealed door were captured, every tick (`docs/evidence/door-shuts-as-she-appears-2026-12-22/`).

## Picks open to the player's overturn

- **No picture shows her in the open doorway.** A vehicle's door is seen open in the first picture its man is in and shut in the next (record minty-squirrel). Hers shuts one picture sooner, which leaves the sequence one beat long; the alternative is one tick of her before the open door, a sixtieth of a second.
- **A skip shows no open door.** The alternative is a skip that waits out the open beat.
- **The doorstep's walkers are let back as she is out**, as soon as the door is shut, which is the moment the crowd was kept off it until.

## Rejected

- **A close beat of zero seconds**, keeping the stage and the signal: a setting that nothing reads for its value and a stage that never lasts.
