# A child swings, and the other one pushes

The playground's western swing with a child on it and another child behind it who pushes, for the queue entry pebbly-raven
(`a-child-swings.md`), on the player's words "the kids in the playground are just staying." (inbox #2847). Rendered from the
approved child (`docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19/`) and the approved swings
(`docs/evidence/minty-ibis-the-playground-floor-2026-12-23/`) by `swinging.py`.

## The parts, and what each does

| Part | What it does | So it is |
|---|---|---|
| Beam | carries both swings | still; everything that moves turns about it |
| Chains | hold the seat, bend and never push | straight and taut, from the beam to the seat's two ends, turning with it |
| Seat | carries the child, bends under it | square to the chains at every moment, under the thighs |
| Hands | hold on, so that the child does not slide off | on the chains at the height of the breast, all the way |
| Trunk and legs | move the child's weight, which keeps a swing going | leaning back with the legs stretched on the way ahead, upright with the legs folded on the way back |
| Head | looks ahead | upright; it blinks and turns as every child's here |
| The one behind | gives back what the swing loses | behind the farthest point of the seat, both hands on the back there and a step's lean after it, arms down for the rest |

The length is the model's, 1.7 m from the beam to the seat, and so is the pace: a pendulum of that length takes 2.6 seconds
there and back. It is slow at both ends and fastest in the middle, 25 degrees to either side.

## The clips

**Claim.** In the running game one child swings and the other pushes it, at the small playground and at the large one, by day
and at dusk. **Limits.** Three cities on day 4, each 5.2 seconds, cut to the playground; no phone was measured.

| Clip | What to watch |
|---|---|
| `small-playground.clip.webp` | the small playground: whether it reads as a child on a swing and one who pushes it |
| `large-playground.clip.webp` | the large one, whose swings stood empty: the same two, and the children in the sand |
| `large-playground-at-dusk.clip.webp` | its swings in another city at dusk |

They are cut by `cut.py` from recordings of the game at 60 pictures a second, every third shown for 50 ms, so a second of the
clip is a second of the game. Taken at 17c96237a5f860e7a96c61f08ff2cc969fdb3625 with
`tools/record.sh -- --spawn playground --invincible --day 4 --after 17` and what the table adds, from second 11.5 on:

| Clip | Added | Cut (`--crop`) |
|---|---|---|
| small | `--seed 15 --walk 1.1w0.5s0.1e` | `530,98,270,310` |
| large | `--seed 30 --walk 0.5w1s0.4e` | `540,76,582,392` |
| dusk | `--seed 23 --walk 1.3s0.6e --daylight 0.15` | `372,20,234,200` |

**The empty seat.** `the-child-steps-off.clip.webp` is day 12, once the ground round the swings has been touched: the one who
pushed gets up, the one who swung sits on until the seat hangs straight down and steps off, and the seat goes on without
them. **Limits.** One city; she walks away, so that the seat leaves the picture before it hangs still, which
`tests/test_park_swing.gd` holds. Watch the child's step off the seat, then the left seat and its shadow. Taken at
b1d09c14780832d0f7e5367fd3e0ae48446c7c7b with
`tools/record.sh -- --route mark,task,spawn:playground --seed 4242 --day 12 --invincible --after 34`, cut from second 19.9 for
1.9 at `200,240,500,480`.

## What it costs

Frame records of 34 seconds on day 4, of the last twenty of which these are the means, three runs a side by turns, on a desktop
shared with other work (load 5 to 13). Main is a89b2f8049f0aa587641a124f22f8b4f9702d414, the branch a322e6f7ffc0c9114fb6e743f4d456c847b499f5.

| | small playground: main | the branch | large one: main | the branch | the doorstep, no park in view: main | the branch |
|---|---|---|---|---|---|---|
| Scenery drawn anew a second | 11.2 | 25.3 | 24.3 | 40.1 | 4.9 | 4.9 |
| The rest of the process step, where the clocks are asked, ms | 1.81 | 1.76 | 1.70 | 1.69 | 1.74 | 1.65 |
| The engine's side of drawing (`draw`), ms | 0.55 | 0.55 | 0.30 | 0.31 | 0.54 | 0.55 |
| The renderer (`render`), ms | 7.2 | 6.8 | 6.4 | 6.5 | 6.5 | 6.3 |
| Draw calls | 98 | 98 | 83 | 87 | 88 | 88 |

The differences in time are no larger than between two runs of one side. No phone was measured.

    tools/run.sh --frame-record --after 34 --invincible --no-title --no-focus-pause --no-save --steady-camera --day 4 \
        --seed 15 --spawn playground --walk 1.1w0.5s0.1e     # small; large: --seed 30 --walk 0.5w1s0.4e; doorstep: --seed 15 --walk 0.1s

## Make them again

`tools/render-models.sh park-swings` renders and installs the game's pictures.
