# The park's people in the game, each with a small motion

The people of a park as the game draws them from their modelled parts, each moving by a clock of their own
(`src/city/park_person_clock.gd`), for the queue entry jolly-penguin, every person who stands in one place has some motion.

**Claim.** Everybody in a park moves a little; they are the same number, of the same kinds, in the same places and coats as
before; and on day 12 the children walk out of the park on their feet.

**Limits.** One desktop computer, in a window of 1280×720. No phone was measured. The clips are recorded frame by frame
and then thinned to 10 and 6 pictures a second, so a blink (0.17 seconds) is one picture or two.

Before is main at
`41f6959f577f8a1b83fa792c5d2e0834e575a8ca`; after is the branch's
`61a6b025b8438c26c597895434a549b102e17dda`, reachable through the pull request's `refs/pull/N/head`.

| File | What it shows |
|---|---|
| `park-before.png`, `park-after.png` | The same park on the same day before and after, seed 159380, day 3: 18 people in view; the fullest spot of the thirty cities below has 19 |
| `park-moving.gif` | Ten seconds of it |
| `leaving.gif`, `leaving.png` | Day 12, seed 4242: the swing is touched and the park's people get up, three children among them |
| `places-main.txt`, `places-branch.txt` | Thirty cities: how many sit, stand and play, and a hash of everybody's kind, place and coat. The two files are equal |
| `doubles.txt` | The same thirty cities: how far people who look alike stand from each other |
| `times.txt`, `park_times.py` | What a frame costs in that view, three runs each, and the script that reads the frame records. Taken at `23262642bc9dbfbe470488d0bd6b477240467f31`, before who somebody is was dealt by the places; the pictures and the motion are the same |

## Who looks like whom

There are four grown-ups and two children to be, so a park with more people has some who look alike. Who somebody is
is dealt after the places are found, and what holds is that **the person of their kind (the grown-ups, the children)
nearest to anybody is never their own double**, and that each of the four or the two is in a park once before any is
there twice. In the thirty cities none of 691 people has a double for their nearest, within their park or across the
street. Doubles further off are there: 42 of the 100 playgrounds have a third child, who looks like one of the other
two, as near as 38 px. Two grown-ups who look alike are at least 118 px apart, in the 15 cities that have such a pair in one park.

## What it costs

In that view, over the last 20 seconds of each run, means of three runs; the middle column is the branch with the
figures' clocks switched off by a line changed by hand.

| | main | the branch, nobody moving | the branch |
|---|---|---|---|
| Scenery drawn anew a second, the park's people included | 5 | 5 | 40 |
| The rest of the process step, where the clocks are asked | 1.18 ms | 1.17 ms | 1.22 ms |
| The engine's side of drawing (`draw`) | 0.39 ms | 0.40 ms | 0.41 ms |
| The renderer (`render`) | 6.13 ms | 6.16 ms | 6.12 ms |
| Draw calls | 327 | 327 | 327 |

The frame record does not count the park's people on main, and there they are drawn once and never again. The differences
in time are no larger than between two runs of one side. Each person is two canvas items, the figure and the shadow, as on main.

**Memory.** The pictures are on two atlas pages that are read once at startup and held from then on, as before. The page with the crowd goes
from 430×689 to 546×903 pixels (1.19 to 1.97 MB as held, 4 bytes a pixel), the page with the shadows from 1073×1510 to 1318×1242 (6.48
to 6.55 MB), and all twelve pages together from 24.55 to 25.41 MB. As files the two grow by 147 KB. Nothing is read while she walks.

**On a phone** it is not measured. The page as main has it opens the city and the day of the pictures:
`https://nappy.josuakrause.com/rc/?debug=1&framerecord=1&invincible=1&day=3&seed=159380`.
Two frame records on it, each half a minute and then `save frames`: one on the street in front of the home, where the day
starts and no park is in view, and one in the large park, about 1,600 px west and 1,700 px north of the home.
`park_times.py` reads both files. The cost of the people is the difference between the two, less what the street's own
crowd and cars cost, which the second record does not have; so it is a rough figure.

## Make it again

Main is `41f6959f577f8a1b83fa792c5d2e0834e575a8ca`. In a checkout of each, on a computer with a display:

```bash
tools/test.sh probes/park_people_places.gd        # the PARK_PEOPLE and PARK_DOUBLES lines; on main the probe asks figure.pose() for the kind
tools/run.sh --frame-record --after 34 --walk 5s5e1s --seed 159380 --day 3 --spawn zone --invincible \
    --no-title --no-focus-pause --no-save --steady-camera
uv run python park_times.py RECORD.json ...
tools/shot.sh park.png 22 --seed 159380 --day 3 --spawn zone --walk 5s5e1s --invincible --player-view --no-title --no-save
tools/record.sh --out park.mp4 -- --seed 159380 --day 3 --spawn zone --walk 5s5e1s --invincible --after 27
tools/record.sh --out leaving.mp4 -- --route mark,task,calm --seed 4242 --day 12 --invincible
```

The clips are seconds 15 to 25 of the first recording and 19.4 to 23 of the second, cut to the park.
