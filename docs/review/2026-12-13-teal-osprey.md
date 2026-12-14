# teal-osprey — Do the new pedestrians walk right, and do they belong beside the people still drawn? · 2026-12-14

Run `tools/run.sh --seed 4242 --spawn signal --invincible`, which puts her beside a traffic light at a busy crossing, and watch the people walk past, wait and cross. The question a run answers: do they walk right? They take two steps for every 54 pixels of ground, about one walking cycle a second, the rate picked for the mother. The price is that the foot on the ground slides a little, 10 pixels a step going sideways and 16 going up or down the screen. A foot that stays put needs one and a half times as many steps sideways and two and a half times as many up and down, which looks hurried.

While there, compare them with the people still drawn by hand: café guests, soldiers and guards, people sitting or standing in a park, and the passer-by a van's man drags off, who changes looks as they are grabbed. Does the mix bother you? If so, the park's people and the dragged passer-by are the next to be modelled; the soldiers and guards are asked for already, and the policeman on foot is modelled.

![The same crossing before and after](../evidence/teal-osprey-modelled-pedestrians-2026-12-13/street-walking.gif)

![From the left: the new pedestrian standing and walking, the old one, a person in a park, the held passer-by, the policeman as he was drawn by hand](../evidence/teal-osprey-modelled-pedestrians-2026-12-13/neighbors.png)
