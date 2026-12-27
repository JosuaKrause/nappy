# The phone after the engine's change, and the walking people's trial on it

**Why it is here:** the player measured on their phone ("Out it in the web version and I can measure", inbox #2864 in gentle-lynx). The
frame records back what the record sunny-ibis-azure-heron says of the changed engine, and the trial's runs are what the player
saw on the trial's page.

## The frame records, before and after

Day 1, seed 968680073, one Android phone with Chrome 159, 1008x1824 drawn. A walk begins with 200 people and the 34 cars join later.

- **Before:** `/rc/` at v0.29.3-704, commit `7d9a421b923a4aaecca0ffff32380e433c2a46b4`, three records of 2026-12-25 (local time).
  The first after loading is slower than the other two, so the other two are the "before".
- **After:** `/rc/` at v0.29.3-711, commit `ec738662ab0ad2e0a9f9a8a2a4a2474c2b59a734`, three records of 2026-12-26. Between the two
  builds lie the engine's change (#2862), what she means to a car worked out once (#2868), the car crash and the large heaps.

With the 34 cars, as the notes that came with the records give it (`notes-before.txt`, `notes-after.txt`):

| | before (two runs) | after (three runs) |
|---|---|---|
| pictures a second | 14.7, 14.8 | 30.3, 32.7, 22.1 |
| speed of the game, in 100 | 86, 86 | 97, 97, 96 |
| crowd a step, median ms | 18.0, 18.6 | 12.6, 11.0, 14.4 |
| other work a step, ms | 8.5, 8.2 | 6.7, 6.7, 7.2 |
| a picture, ms | 19.7, 19.1 | 12.9, 12.9, 15.5 |
| the renderer a picture, ms | 6.1, 6.0 | 4.9, 5.1, 5.4 |

Without the cars: 43.7 and 40.9 pictures a second before, 52.5, 55.3 and 43.7 after (the after note says 44.7 for the third,
which the record does not give); the crowd 6.9 and 7.0 ms a step before, 5.9, 5.8 and 6.9 after.

**The limits.** The engine's own drawing work, which the change does not touch, is faster after too, so part of the gain is the
phone running faster. The crowd set against the renderer is 3.0 before and 2.6, 2.2 and 2.7 after: about 18 in 100 cheaper of
itself.

**The spread between runs of one build is wide.** The first record after loading is the slow one: it and the second record of
the build before differ by about 8 in 100 with cars and much more without, while the second and third agree within 3 in 100. The
three "after" records read 30.3, 32.7 and 22.1 pictures a second with cars, the third well below the other two, so "after" is no
single number. No record tells the engine's change apart from the other changes between the two builds.

`python3 read.py` prints the pictures a second, the speed, the crowd and the renderer from the records themselves; with the cars
they agree with the table within 0.5. The notes do not say how "other work" and "a picture" are summed, and the script does not print them.

## The trial's four runs

`nappy-trial-4-runs-2026-12-26-05-06-25.json.gz`, the file the trial's page hands over (page stamp 8c5cc34317, built from the
tree of `ec738662ab0ad2e0a9f9a8a2a4a2474c2b59a734`), all four cold, finished, at 60 pictures a second. The times are the
page's own, in the order the runs were made; `read.py` prints them.

| | Rust | TypeScript |
|---|---|---|
| one step of 200 / 400 / 800 people, ms | 0.035 / 0.066 / 0.132 | 0.067 / 0.103 / 0.196 |
| first thing seen after, ms | 458, 464, 556, 315 | 328, 406, 344, 351 |
| the people there after, ms | 658, 679, 737, 416 | 443, 589, 445, 484 |

A step's time is the mean of the four runs' median figures. **It is a slice of the game:** people walking alone, with no city,
cars, events, sound, text or saves, and these four runs have no time of Godot's, so it says nothing of a whole game in either language.

## The trial's six runs, two of them with Godot

`nappy-trial-6-runs-2026-12-26-15-07-41.json.gz` is the file the trial's page hands over later the same day. Its first
four runs are the four above, unchanged. Its last two (page stamp 182f3bfe30) have a third page, Godot's, which loads
the whole game at `/rc/`, v0.29.3-722-g13f860b. The pages of Rust and TypeScript are at 60 pictures a second.
`read.py` prints all six.

| One step, ms | Rust | TypeScript | Godot |
|---|---|---|---|
| 200 people | 0.036 | 0.067 | 4.4 to 4.6 |
| 400 people | 0.066 | 0.103 | 8.4 to 8.5 |
| 800 people | 0.132 | 0.196 | 16.2 to 16.5 |

Rust and TypeScript are the mean of the six runs' median figures, Godot the median of each of its two runs.

Godot loads the whole game before the walking starts, so its start is the whole game's. From the page's opening, in
seconds:

| Godot's page | run 5 | run 6 |
|---|---|---|
| the engine and the game's file downloaded | 1.6 | 1.3 |
| the engine ready | 2.6 | 2.3 |
| the city there | 8.8 | 8.5 |
| the title seen | 18.7 | 16.4 |

Run 5 is cold, everything from the network. In run 6 the page's picture and script come from the browser's cache, while
the engine and the game's file come from the network again. **A step of 800 people in Godot takes about 120 times
Rust's time**, and like the other figures it is of the walking people alone, not of a whole game.

