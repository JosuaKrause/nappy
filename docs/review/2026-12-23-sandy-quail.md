# sandy-quail — Is the dog walker's lesson clear now, and what about streets that run up? · 2026-12-23

After the turn on day 1 the man with the dog comes walking toward her down the sidewalk she took. She thinks "That dog is about to bark. I'll cross the street." as soon as all of him is in the picture. The dog is quiet at first; it barks in front of her if she walks on. Crossing within a second costs nothing, and so does stopping to read and then crossing.

Play it: `tools/run.sh --seed 2 --day 1` (his street runs up) and `tools/run.sh --seed 1 --day 1` (it runs down).

1. Is it clear what to do, and is there time to do it?
2. You said up or down shouldn't matter. It still does a little: walking up, she has 1.2 seconds from seeing him to standing beside him, walking down 1.6. If she walks on for 1.5 seconds before crossing, that costs nothing on the way down and 10 points on the way up, where walking past him costs 17 either way. Slowing him down or having the dog bark later did not mend it. What would you like?
   - **The picture shows a bit more of what is ahead when she walks up** (42 pixels, about one person's height). Then up is the same as down, measured. She stands that much lower in the picture whenever she walks up, on every street and every day. *The pick.*
   - **The first walk always goes down.** Nothing else changes, but every second first city is a new one.
   - **Leave it.** Once she walks faster (pull request #2615), a street running up then leaves less than a second.
