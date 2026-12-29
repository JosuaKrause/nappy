# sandy-bunny — Gate 2 of the move to Rust is passed for speed · 2026-12-28

Step 2 of the plan of the move to Rust (`docs/todo/2026-12-29-leafy-quail/plan.md`) gives the new game the city
with its people, cars and traffic lights. Its gate asks for 50 pictures a second with them on the player's phone,
beside the old game on the same street.

**The player's words**, about 8:01 am ET on 2026-12-27: "Uploaded figures and logs. Can comes up quick and runs
smoothly" (amber-kestrel, "The new page on the phone"). **Read as** (the assistant's reading, not the player's
words): "Can" is "Game", and gate 2 is passed for speed. The gate's other figures are not measured.

## On the player's phone

The figures are those the page saved there, and no words of the player's. The build is v0.29.3-727-g0363118,
day 5 with 150 people and 26 cars.

| What | Measured |
|---|---|
| pictures a second, over 154 s | 82.2 |
| time between two pictures | 8.4 ms in the middle, 16.8 ms the worst of a hundred |
| pictures over 50 ms | 2 of 12,667 |
| the longest picture | 341 ms, once, its work 333 ms |
| until she can walk | 2.1 s |
| work of a picture | 0.8 ms in the middle, 2.9 ms the worst of a hundred |
| picture sheets held | 15, 43 MB |

The old game made 22 to 33 pictures a second there. The goal was 50.

## The one hang

Right after, the player said "I ran into a car once" (amber-kestrel, "A car"). **Read as** (the assistant's
reading): the 341 ms is very likely the day beginning again, since the page made the whole next dawn within one
step. Wanted was that a dawn is made while the loss or the summary stands or the picture is black, never in a
picture she moves in. The page with day 1 and the screens makes the next day's dawn in pieces behind the
evening's screen, and what is left of it at once when the player goes on before it is done (#3004, with the
pieces of #3014).
