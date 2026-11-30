# breezy-owl and M204: a held key, and the escape's brief pressed for a rig

Claim: with the change, a `--press key:d` held through a capture has her walking on the drawn frame, and a `--start-escape --walk west` still shows her walking in the building, past the brief, with the section's clock running. Limit: one still each, one seed each, no comparison frame from before the change (the tests that fail without it are the proof of the cause; these are the picture). Dated runtime evidence, not an approved reference.

Source revision: the head of feature-shot-capture-fixes after merging main (the commit that adds this folder; the first still of an earlier head showed speed 0.0 and a stopped clock and was replaced). Windowed, `--no-save`, one run at a time, no other windowed Godot.

- `held-key-east.png`: `tools/shot.sh held-key-east.png 4 --seed 4242 --spawn arterial --no-save --invincible --press key:d 0.5`. The readout shows speed 92 on the frame drawn, she walks east with the stroller.
- `escape-walk.png`: `tools/shot.sh escape-walk.png 4 --seed 4242 --start-escape --walk west --no-save` (no `--invincible`: an invincible clock stands still by design). The readout shows speed 92 and the tile moved from the start tile (7,1) to a stairwell tile; the clock reads 2:56.27 after the four seconds, so it ran; no brief is over the picture. She starts boxed in to the north, east and south, so west is the walk that shows her moving.
