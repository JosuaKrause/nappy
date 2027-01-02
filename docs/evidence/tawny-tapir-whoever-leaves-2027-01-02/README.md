# Whoever leaves goes out of her sight, or in at a door

**What it shows:** the same walk in the game before and after the change, beside each other. Each walk is one in which the test
`no_pop_in.rs` found somebody gone in the picture.

- `dog.clip.webp`: day 3 of city 4242. The dog of the lesson in running has given up and trots off up the sidewalk. Before, it is
  gone in the middle of the sidewalk, six seconds after it gave up; now it trots on for as long as she walks behind it.
- `guard.clip.webp`: day 9 of city 7. She has gone under a checkpoint's raised boom and run from the guard who came out of his hut.
  Before, he is gone where he stands as he gives up; now he walks back to his hut, its door opens and he is in.
  He comes to it from behind, on the side he came out of, so the hut hides his last steps.

**What they do not show:** how often it happens. That is counted over 50 cities, all fourteen days of each, in the pull request.

- **Where:** before, commit `d6ae2f394bafd2c818d0be6c50c36c36badb4dca` of `main`; new, commit `4731c5896a77dbd51e13119127f521805135f2f5` of the branch. Both pages are built with no channel.
- **How:** `game/crates/the-game/page/look.mjs --game-time --bare --size 640x360 --rate 12`, in a headless Chrome that draws by
  software, with `--invincible` in the address and the keys of the test's walk. The dog: `seed=4242&day=3`, east 2 s, southeast
  3 s, south 5 s, running southwest 2 s, west 2 s and northwest 1 s, north 4 s. The guard: `seed=7&day=9`, east 2 s, southeast
  3 s, south 4 s, running southwest 1 s, west 2 s and northwest 3 s, north 5 s, northeast 5 s, east 2 s, running southeast 2 s,
  south 1 s and southwest 2 s.
- **What is kept:** the same cut of both bursts side by side, at the game's own pace: the dog twelve pictures a second, the guard
  six.
