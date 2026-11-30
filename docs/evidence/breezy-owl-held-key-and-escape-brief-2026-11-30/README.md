# breezy-owl and M204: a held key, and the escape's brief pressed for a rig

Claim: with the change, a `--press key:d` held through a capture has her walking on the drawn frame, and a `--start-escape --walk north` still shows the building with no brief standing. Limit: one still each, one seed each, no comparison frame from before the change (the tests that fail without it are the proof of the cause; these are the picture). Dated runtime evidence, not an approved reference.

Source revision: the head of feature-shot-capture-fixes after merging main (acc2a2746 and the commit that adds this folder). Windowed, `--no-save`, one run at a time, no other windowed Godot.

- `held-key-east.png`: `tools/shot.sh held-key-east.png 4 --seed 4242 --spawn arterial --no-save --invincible --press key:d 0.5`. The readout shows speed 92 on the frame drawn, she walks east with the stroller.
- `escape-walk.png`: `tools/shot.sh escape-walk.png 4 --start-escape --walk north --no-save --invincible`. She has walked north against the building's wall; the section's brief is not over the picture.
