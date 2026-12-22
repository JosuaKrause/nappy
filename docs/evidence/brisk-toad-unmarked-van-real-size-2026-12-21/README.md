# The unmarked van at the mail truck's scale

For the queue entry brisk-toad: the plain dark van that drives up from day 8, stops and lets out the man who takes a passer-by, or
comes for her. The player, of the mail truck's size beside her: "I'm okay with sizes like the mail truck"; "a lot of the other ones
look too small"; "we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). They had said yes to the
smaller van: "the unmarked van looks fine" (inbox #2313 in bouncy-beaver). So it is modelled again at the size of the people, 25
pixels a metre. Nothing in the game changes.

**Claim.** It is 5.52 m long and 2.32 m high, lower than the mail truck; a man gets in and out of its side door with
his head bent; with its mirrors it stays inside its half of the road. What the yes was given to is kept: a body of its own with a
hood before the windshield, its dark paint, no window behind the cab, no writing, its door shut while it drives. **Limits.** The
pictures are put together from the art and not captured from a run. Daylight only. Its scene is not made again here.

| Picture | What it shows |
|---|---|
| `beside.png` | Her, the mail truck, the van before (at the 1.9 it was planned at) and now, heading east and north, four pixels for one of the game |
| `side.png` | The side view beside her and the mail truck, three times as large as on the screen, and as large as on it |
| `street.png` | Driving on both kinds of street, a mail truck parked, as large as on the screen. Two of them, only to show both headings |
| `door.png` | Heading east: the door shut; open; the man where the game puts him beside this van; he and a passer-by clear of the opening. Four pixels for one |
| `door-in-every-heading.png` | Each heading with the door shut and then open, three pixels for one |
| `eight-directions.png` | All eight directions with their long shadows, three pixels for one |

`models/1.00/unmarked_van/` has the game's pictures in the form the fire truck's have: for each direction the whole van, its body and
its wheels, the wheels in two further steps of their turn where they are seen turning, the long shadow in `shadow/`, and in
`report.json` where a shadow is laid. `models-open/right/` and `models-open/left/` are the whole van with that door open, in the five
headings each is seen in; from the front and from behind there is one for each side. `models/1.90/` is the van before.
`unmarked_van.blend` is the scene; rendered from that file it lacks the line round the whole van.

Footprint: 85 files, 1.7 MB.

## Its measures

Read off the model into `measures.json`, 25 pixels to a metre.

| | Now, pixels | Now, metres | Before, metres |
|---|---|---|---|
| Footprint: long over its bumpers, wide over its box (its tires stand under it) | 138 by 52 | 5.52 by 2.08 | 3.44 by 1.94 |
| Wide, over its mirrors | 60.8 | 2.43 | |
| High, to the roof | 58 | 2.32 | 1.56 |
| The sliding door, wide and high | 26 and 39 | 1.04 and 1.56 | 0.83 high |
| Its way in, over the floor | 26 and 37.6 | 1.04 and 1.50 | |
| The floor, over the ground | 14.4 | 0.58 | |
| The room inside, long, wide and high | 74.6, 44.8 and 39 | 2.98, 1.79 and 1.56 | 0.85 high |
| The cab's door, wide and high | 23 and 39 | 0.92 and 1.56 | |
| The two rear doors together, wide and high | 40.8 and 38.6 | 1.63 and 1.54 | |
| The hood, long, and its front edge over the ground | 24 and 31.4 | 0.96 and 1.26 | |
| A wheel, high | 19.2 | 0.77 | |

Heading east its picture is 140 by 76 pixels with its line. The mail truck's box is 70 pixels high, and the larger riot van of pull request #2532 is 69. **The length and
the height are the assistant's picks**, open to the player's overturn; a real van of this kind is 5.50 by 2.15 m. It is a little
higher than that, so that somebody of 1.75 m needs to bend by only about 0.25 m at the door.

Room beside it in its half of the road, in pixels on the screen, printed by `sheets.py`:

| | Its half | Beside its mirrors | Beside its box |
|---|---|---|---|
| Driving up or down | 64 | 1.6 | 6.0 |
| Driving across | 48 | 4.5 | 7.3 |

The open door stands out 3 pixels, which is within the mirrors.

## How it got longer

By its parts, each at a person's size, and nowhere by stretching:

- **The blank side behind the sliding door** is two pressed sheets with a joint between them, where there was one.
- **The sliding door** is as wide as a person needs, on either side, and has room to slide back the whole way.
- **The roof** is three sheets with six beads each, where one sheet had five.
- **The rear doors** have three hinges each for two.
- **The hood** has the slot the air goes in by across its whole width, and two gaps.
- **The wheels have the muted spokes** the player said yes to on the cars (the record busy-koala-breezy-panda), in place of the
  five holes of the van before.
- Kept from the van before: the paints, the round lamps, the grille with two bars, the blacked-out cab windows, the tall tail lamps,
  the blank plate, the dents, the rust and the odd filler flap. Dents and rust differ from side to side.
- **The room** has a ridged floor, ribs, the boxes over the wheels and a bench for two against the wall behind the seats. It is
  0.92 m wide and in the middle, so whoever steps in at either door has the floor before him and not the bench.

## The door, the man and the one he takes

- **The opening beside a man.** He is 44 pixels high and takes 18 of the ground; the way in is 37.6 high and 26 wide. He goes through with his head
  bent, over a floor 14.4 up. On the screen, heading east, the opening is about 26 by 29 and his picture 42 high, since the camera looks
  down on the van and people are drawn from a lower one. So he still needs the picture of himself bent in the doorway that the entry
  names; it has to hide a third of him, where on the van before the opening was 11 by 10.
- **With the one he takes** he does not fit through side by side: held at 22 pixels from him, the two are 38 wide. One goes after the
  other, the passer-by first, as in the clips.
- **Where he stands.** `EventInstance._door_at()` puts him beside the van's middle, clear of its body by his own reach (9) and 1 more.
  With a body of this width, rounded as today's is, that is 36 pixels from its middle, where it is 23 today. The door's
  middle is 4 pixels behind the van's, so he stands in front of the opening with no change along the van.
- **For the install:** a body that is a rectangle has a `rounding_radius()` of 0, and the same sum would put him 10 pixels from the
  middle, inside the van. It has to be half its width, his reach and 1.
- **On the street** 36 pixels from the van's middle is 4 beyond the curb on a street running up, or 4 over the middle line on its other
  side; on one running across it is 1 short of the curb.
- **The one he holds** may stand toward the rear, by the open door's leaf. The leaf reaches 29 pixels from the van's middle and the
  walker's body, 7 round his feet, begins there: they touch and do not overlap.
- **On her far side** the van now hides nearly all of him: his feet are 23 pixels up the screen from the van's middle and its roof ends
  61 up, so about 5 of his 42 stand over the roof, if his place is foreshortened as the street is. On the van before he stood on the
  roof's line.
- **The lane it stands in** is shut over 138 pixels, a little over 4 tiles, where today's shuts 46.
- **The shut van's shadow serves the open one**: at most 78 of about 7,000 pixels differ.

## What looks weak

- Its paint is near the asphalt, as before: the outline is faint on the road, and the shadow, the lamps and the wheels carry it.
- From the side the roof takes nearly half of the picture, as on every tall vehicle under this camera, and here it is bare.
- The dents and the rust are faint at the game's size.
- Heading south and north the open door is only a strip 3 pixels wide.
- The crowd's cars, which stay 3.5 m long by the player's word (inbox #2442 in plush-yak), look small beside it.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
58e3dbb4541ff80ee8ad380ba9f0aaa2d716577d. The streets are those of f791aec5326abc44aa3e4f9abe6b5d76da8044bf
(`refs/pull/2422/head`), the ground of b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b (`refs/pull/2410/head`) and the fronts of
f736e398283ff062cd9269e3dacbe797432fa666 (`refs/pull/2424/head`), as in the mail truck's README. The scripts here are
at `refs/pull/2540/head`.

```bash
here=docs/evidence/brisk-toad-unmarked-van-real-size-2026-12-21
$here/render.sh DIR/runs    # writes models/, models-open/, measures.json and the .blend beside itself

mkdir -p DIR/all DIR/parts
git fetch origin refs/pull/2422/head refs/pull/2410/head refs/pull/2424/head
git archive f791aec5326abc44aa3e4f9abe6b5d76da8044bf docs/evidence | tar -x -C DIR/all
git archive b99e017a2caa9ef5dbcffddbd7dfdae68bbc184b docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x -C DIR/parts
git archive f736e398283ff062cd9269e3dacbe797432fa666 docs/evidence/azure-lynx-all-the-fronts-2026-12-19 | tar -x -C DIR/parts
uv run python $here/sheets.py --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

A second run of the headings east and north wrote the same pictures, shadows and measures byte for byte, and one of south-west with the
left door open the same picture. A shadow's canvas follows the headings rendered together, so a run of one heading alone gives a
shadow on another canvas. The `.blend` carries a date and differs; it holds no folder of the machine it was made on.
