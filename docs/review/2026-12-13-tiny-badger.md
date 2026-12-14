# tiny-badger — Do the Blender cars belong on one street with the drawn vans and police cars? · 2026-12-13

Run `tools/run.sh --seed 4242 --day 4 --spawn event:delivery_van --invincible` and look at the crowd's cars beside the drawn delivery vans, then walk along the street and watch cars drive past and stop at the zebra crossings. The question a run answers: do the two kinds of vehicle read as one street while the vans, the police car and the others are still drawn by hand, or does the difference bother you? The new cars have the drawn ones' line and flat paint. What differs is where they are seen from: the side view looks down on the car, so its roof takes the upper two fifths of the picture and the doors and windows get less room, while a van is drawn from level, with no roof showing. The two crashed cars that sometimes close a street are also still the old drawn ones. If it bothers you, the vehicles still drawn are modelled next, ahead of the people.

To see a car wait at a traffic light, run `tools/run.sh --seed 4242 --spawn signal --invincible`, which puts her beside one.

![The delivery vans among the new cars](../evidence/tiny-badger-blender-car-parts-2026-12-13/captures/delivery-vans-after.png)

![The same street with the drawn cars](../evidence/tiny-badger-blender-car-parts-2026-12-13/captures/delivery-vans-before.png)
