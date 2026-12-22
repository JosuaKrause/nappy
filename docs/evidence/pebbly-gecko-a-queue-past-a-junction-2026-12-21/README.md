# A queue past a junction

**The claim.** The last car of a queue on the main road no longer stands in the junction behind the queue, the side
street gets its green, and the traffic stands less for it, not more.

**The revisions.** Before is 4ba02cee68f2f3c2dedd15b63e722a4d921f5bfe. Here is
d0155ac692e5e8b0c7bb005722a3fe22dbd41dd7 for the scene and 22626af44 for the counts, which has the first review's
two fixes as well (the right of way, and where a car is put back in). All are on the branch of the pull request that
adds this folder (`fix-pebbly-gecko-a-queue-leaves-the-junction-free`, `refs/pull/2551/head`).

## The scene

`recipe.json`: day 1, the main road on corridor 5. Four cars stand southbound at a red light, a fifth comes up behind
them through the junction before it, whose light is green, and a car waits on each side of the side street. Recorded on
each revision with

    tools/record.sh --out queue.mp4 -- --recipe recipe.json --recipe-mode scripted --invincible

`before.png` and `here.png` are each recording at 2, 5, 7, 8 and 9 seconds, cropped to the junction.

- **Before**, the brown car drives through on its green and stops with its tail in the junction. The side street's
  light turns green and both its cars stay where they are.
- **Here** the brown car waits at the line, and both side cars cross on their green.

A scene is one case made by hand; how often it happens is the counts' to say.

## The counts

    tools/test.sh probes/pebbly_gecko_cars_in_a_box.gd

`crowds-before.txt` and `crowds-here.txt` are its `BOXES` lines on each revision, a crowd a line and all eight in the
last; the probe's header says what each number is. Three minutes a crowd after ten seconds' warm-up. The crowds are
the crowd alone on generated streets, with no events and no closed streets, so a car standing for an event is not in
them.

## Eight more cities

The same probe with its `CROWDS` set to the seeds and days each line opens with, for the first review's findings:

- `more-crowds-nearest-car-first.txt`, on 9e3aa0942: right of way goes to the nearest car, whether or not it has room
  beyond the junction. City 7102 has the stand of 36.7 s this makes at an empty junction.
- `more-crowds-here.txt`, on 22626af44: it goes to the nearest car that can go.
- `more-crowds-turns-asked.txt`: that, and a car that turns asked for room in the lane it turns into as well, tried
  and not kept. City 7102 has a turning car that waits 48.6 s at its line.
